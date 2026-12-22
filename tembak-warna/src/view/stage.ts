import * as THREE from 'three';
import type { Boss } from '../sim/boss.ts';
import type { Pig } from '../sim/colors.ts';
import { SHIFT_WARN, type Enemy } from '../sim/enemies.ts';
import type { Sim, SimEvent } from '../sim/game.ts';
import { CELL } from '../sim/layout.ts';
import { makeRng } from '../sim/rng.ts';
import { GeoBuilder } from './builder.ts';
import { Particles } from './fx.ts';
import { creatureMaterial, fillUniforms, pigColor, shared, worldMaterial, type AreaUniforms, type FillUniforms } from './materials.ts';
import { bossRig, enemyRig, partGeometry, PlayerModel, type Rig } from './models.ts';
import { PaintGPU } from './paint-gpu.ts';
import { Plate } from './plates.ts';
import type { Theme } from './themes/theme.ts';
import { PIG_HEX } from '../sim/colors.ts';

export type Quality = 'auto' | 'rendah' | 'tinggi';
export interface StageOpts { quality: Quality; pattern: boolean; bigPlates: boolean; shake: number; flash: boolean }

interface EnemyView { rig: Rig; u: FillUniforms; mat: THREE.Material; plate: Plate; anchor: THREE.Group; t: number; land: THREE.Mesh | null }
interface BossView { rig: Rig; u: FillUniforms; mat: THREE.Material; plate: Plate; parts: { mesh: THREE.Mesh; u: FillUniforms; mat: THREE.Material; plate: Plate }[]; kind: Boss['kind'] }
interface Melt { obj: THREE.Object3D; u: FillUniforms; mats: THREE.Material[]; t: number; T: number; y: number }

const ASH = new THREE.Color('#6f727a'), DARK = new THREE.Color('#3b3d44'), WHITE = new THREE.Color('#ffffff');
const PIGC = Object.fromEntries(([1, 2, 3, 4, 5, 6] as Pig[]).map(p => [p, pigColor(p)])) as Record<Pig, THREE.Color>;

export function deviceIsWeak(): boolean {
  const n = navigator as Navigator & { deviceMemory?: number };
  return matchMedia('(pointer: coarse)').matches || (n.deviceMemory ?? 8) <= 4 || (n.hardwareConcurrency || 8) <= 2;
}

export class Stage {
  readonly renderer: THREE.WebGLRenderer;
  readonly camera = new THREE.PerspectiveCamera(62, 1, 0.08, 220);
  opts: StageOpts;
  paint: PaintGPU | null = null;
  private scene = new THREE.Scene();
  private low = false;
  private ratio = 1;
  private sim: Sim | null = null;
  private theme: Theme | null = null;
  private world = new THREE.Group();
  private areas: AreaUniforms[] = [];
  private waveT: number[] = [];
  private sun = new THREE.DirectionalLight();
  private hemi = new THREE.HemisphereLight();
  private sky!: THREE.Mesh<THREE.SphereGeometry, THREE.ShaderMaterial>;
  private skyK = 0;
  private enemies = new Map<number, EnemyView>();
  private boss: BossView | null = null;
  private melts: Melt[] = [];
  private gates: THREE.Group[] = [];
  private arrows = new THREE.Group();
  private marks: { g: THREE.Group; fill: THREE.Mesh; rock: THREE.Mesh }[] = [];
  private marker!: THREE.Group;
  private shots!: THREE.InstancedMesh;
  private ashes!: THREE.InstancedMesh;
  private blobs!: THREE.InstancedMesh;
  private motes!: THREE.Points<THREE.BufferGeometry, THREE.PointsMaterial>;
  private fx = new Particles();
  private player: PlayerModel | null = null;
  private dist = 4;
  private shake = 0;
  private fov = 0;
  private frames = 0;
  private slow = 0;
  private raiseAt = 0;
  private raiseWait = 8;
  private m = new THREE.Matrix4();
  private mats: THREE.Material[] = [];
  private env: THREE.Texture | null = null;
  time = 0;

  constructor(canvas: HTMLCanvasElement, opts: StageOpts) {
    this.opts = opts;
    this.renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
    this.renderer.outputColorSpace = THREE.SRGBColorSpace;
    this.renderer.toneMapping = THREE.NoToneMapping;
    this.renderer.shadowMap.type = THREE.PCFShadowMap;
    canvas.addEventListener('webglcontextrestored', () => { this.paint?.rebuild(this.renderer); });
    this.applyQuality();
  }

  private applyQuality(): void {
    this.low = this.opts.quality === 'rendah' || (this.opts.quality === 'auto' && deviceIsWeak());
    this.ratio = Math.min(devicePixelRatio || 1, this.low ? 1.25 : 2);
    this.renderer.shadowMap.enabled = !this.low;
    this.fx.budget = this.low ? 0.5 : 1;
  }
  get isLow(): boolean { return this.low; }
  get pixelRatio(): number { return this.ratio; }

  resize(): void {
    const w = innerWidth, h = innerHeight;
    this.renderer.setPixelRatio(this.ratio);
    this.renderer.setSize(w, h, false);
    this.camera.aspect = w / Math.max(1, h);
    this.camera.updateProjectionMatrix();
  }

  // ---------------------------------------------------------------- level
  load(sim: Sim, theme: Theme): void {
    this.unload();
    this.applyQuality();
    this.sim = sim; this.theme = theme; this.time = 0; this.skyK = 0;
    const scene = this.scene = new THREE.Scene();
    this.world = new THREE.Group();
    scene.add(this.world);
    this.paint = new PaintGPU(sim.layout, sim.paint, this.low ? 0.5 : 1);
    this.paint.clear(this.renderer);
    const L = theme.light;
    this.renderer.toneMappingExposure = L.exposure;
    shared.uPaintGlow.value = L.paintGlow;
    this.buildSky(theme);
    this.sun = new THREE.DirectionalLight(L.sun, L.sunPower);
    // the low tier has no environment light, so the sky light makes up for it
    this.hemi = new THREE.HemisphereLight(L.hemiSky, L.hemiGround, L.hemiPower * (this.low ? 1.45 : 1));
    scene.add(this.sun, this.sun.target, this.hemi);
    if (!this.low) {
      this.sun.castShadow = true;
      this.sun.shadow.mapSize.set(2048, 2048);
      const c = this.sun.shadow.camera;
      c.left = c.bottom = -24; c.right = c.top = 24; c.near = 1; c.far = 90;
      this.sun.shadow.bias = -0.0006; this.sun.shadow.normalBias = 0.05;
      this.env ??= this.makeEnv();
      scene.environment = this.env;
      scene.environmentIntensity = theme.sky.stars ? 0.2 : 0.24;
    }
    scene.fog = new THREE.Fog(theme.sky.greyLow, theme.fog[0], theme.fog[1]);

    // static world: one merged mesh per area
    const rng = makeRng(sim.def.id * 7 + 3);
    this.areas = sim.layout.areas.map((a, i) => {
      const u: AreaUniforms = { uMask: { value: this.paint!.targets[i]!.texture }, uWave: { value: new THREE.Vector3(0, 0, -5) } };
      const b = new GeoBuilder();
      b.density = a.density;
      for (const f of sim.layout.faces) if (f.area === i && !f.box) b.face(f, theme.floor.color, theme.floor.fx);
      for (const box of sim.layout.boxes) if (box.area === i && box.kind !== 'tiang') theme.box(b, box, sim.layout.faces.filter(f => f.box === box && f.area === i), rng);
      // faces of a neighbour's wall that look into this area
      for (const f of sim.layout.faces) if (f.area === i && f.box && f.box.area !== i) b.face(f, '#b9ada0', 0);
      theme.backdrop(b, sim.layout, a, rng);
      const mat = worldMaterial(u, this.low), mesh = new THREE.Mesh(b.build(), mat);
      mesh.receiveShadow = mesh.castShadow = !this.low;
      this.mats.push(mat);
      this.world.add(mesh);
      return u;
    });
    this.waveT = sim.layout.areas.map(() => -1);
    this.buildGround(theme);
    this.buildGates(sim);
    this.buildPools(theme);
    this.player = new PlayerModel(this.low, [PIG_HEX[1], PIG_HEX[2], PIG_HEX[4]]);
    scene.add(this.player.root, this.fx.mesh);
    this.fx.clear();
    this.dist = 4; this.shake = 0; this.frames = this.slow = this.raiseAt = 0; this.raiseWait = 8;
    this.resize();
  }

  private makeEnv(): THREE.Texture {
    const s = new THREE.Scene();
    const add = (color: string, k: number, p: [number, number, number], w: number, h: number): void => {
      const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(color).multiplyScalar(k), side: THREE.DoubleSide }));
      m.position.set(...p); m.lookAt(0, 0, 0); s.add(m);
    };
    s.background = new THREE.Color('#8f959e');
    add('#ffffff', 5, [0, 9, 0], 9, 5); add('#fff1dc', 4, [8, 5, 4], 3, 6); add('#dfe9ff', 2.5, [-8, 4, -4], 5, 5); add('#55585f', 1, [0, -6, 0], 30, 30);
    const g = new THREE.PMREMGenerator(this.renderer), t = g.fromScene(s, 0.03).texture;
    g.dispose();
    return t;
  }

  private buildSky(t: Theme): void {
    const c = (h: string): { value: THREE.Color } => ({ value: new THREE.Color(h) });
    const mat = new THREE.ShaderMaterial({
      side: THREE.BackSide, depthWrite: false, fog: false,
      uniforms: { uTop: c(t.sky.top), uLow: c(t.sky.low), uGT: c(t.sky.greyTop), uGL: c(t.sky.greyLow), uK: { value: 0 }, uStars: { value: t.sky.stars ? 1 : 0 }, uTime: shared.uTime },
      vertexShader: 'varying vec3 vD; void main(){ vD=position; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
      fragmentShader: `varying vec3 vD; uniform vec3 uTop,uLow,uGT,uGL; uniform float uK,uStars,uTime;
        float h(vec2 p){ return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5); }
        float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
        void main(){ vec3 d=normalize(vD); float y=clamp(d.y*1.5,0.,1.);
          vec3 c=mix(mix(uGL,uGT,pow(y,.7)),mix(uLow,uTop,pow(y,.7)),uK);
          if(d.y>.03){ vec2 p=d.xz/(d.y+.25)*1.6+uTime*.012; float cl=smoothstep(.52,.62,n(p*1.3)*.65+n(p*3.1)*.35)*smoothstep(.03,.25,d.y); c=mix(c,mix(uGL*1.12,mix(uLow,vec3(1.),.6),uK),cl*mix(.75,.15,uStars)); }
          if(uStars>.5&&d.y>.05){ vec2 g=d.xz/(d.y+.4)*26.; vec2 id=floor(g); float s=step(.965,h(id))*smoothstep(.22,.05,length(fract(g)-.5)); c+=s*(.35+.65*uK)*(.7+.3*sin(uTime*2.+h(id+3.)*40.)); }
          gl_FragColor=vec4(c,1.);
          #include <colorspace_fragment>
        }`,
    });
    this.mats.push(mat);
    this.sky = new THREE.Mesh(new THREE.SphereGeometry(180, 24, 14), mat);
    this.sky.frustumCulled = false; this.sky.renderOrder = -10;
    this.scene.add(this.sky);
  }

  private buildGround(t: Theme): void {
    const m = new THREE.MeshLambertMaterial({ color: t.sky.greyLow });
    m.color.multiplyScalar(0.62);
    this.mats.push(m);
    const g = new THREE.Mesh(new THREE.CircleGeometry(170, 32).rotateX(-Math.PI / 2), m);
    g.position.y = -0.06;
    this.scene.add(g);
  }

  private buildGates(sim: Sim): void {
    const panel = new THREE.MeshLambertMaterial({ color: '#4a4d55' }), rib = new THREE.MeshLambertMaterial({ color: '#7e828b' }), white = new THREE.MeshBasicMaterial({ color: '#ffffff', toneMapped: false });
    this.mats.push(panel, rib, white);
    this.gates = sim.layout.gates.map((b, i) => {
      const g = new THREE.Group(), w = 2, exit = sim.layout.areas[i]!.exit!;
      g.add(new THREE.Mesh(new THREE.BoxGeometry(w, 3.6, 0.3).translate(0, 1.8, 0), panel));
      for (let y = 0.25; y < 3.5; y += 0.42) g.add(new THREE.Mesh(new THREE.BoxGeometry(w, 0.14, 0.38).translate(0, y, 0), rib));
      g.position.set((b.x0 + b.x1) / 2, 0, (b.z0 + b.z1) / 2);
      g.rotation.y = exit.dx ? Math.PI / 2 : 0;
      this.scene.add(g);
      return g;
    });
    this.arrows = new THREE.Group();
    const tri = new THREE.Shape([new THREE.Vector2(-0.62, 0), new THREE.Vector2(0, 0.55), new THREE.Vector2(0.62, 0), new THREE.Vector2(0.62, 0.32), new THREE.Vector2(0, 0.88), new THREE.Vector2(-0.62, 0.32)]);
    const ag = new THREE.ShapeGeometry(tri).rotateX(-Math.PI / 2);
    for (let i = 0; i < 3; i++) this.arrows.add(new THREE.Mesh(ag, white));
    const down = new THREE.Mesh(new THREE.ConeGeometry(0.42, 0.8, 4).rotateX(Math.PI), white);
    down.name = 'down';
    this.arrows.add(down);
    this.arrows.visible = false;
    this.scene.add(this.arrows);
  }

  private buildPools(t: Theme): void {
    const inst = (g: THREE.BufferGeometry, m: THREE.Material, n: number): THREE.InstancedMesh => {
      const q = new THREE.InstancedMesh(g, m, n);
      q.count = 0; q.frustumCulled = false; q.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
      this.mats.push(m); this.scene.add(q);
      return q;
    };
    this.shots = inst(new THREE.IcosahedronGeometry(1, 1), new THREE.MeshLambertMaterial({ emissive: '#ffffff', emissiveIntensity: 0.06 }), 160);
    this.shots.setColorAt(0, WHITE);
    this.ashes = inst(new THREE.IcosahedronGeometry(1, 0), new THREE.MeshLambertMaterial({ color: '#2c2e35', emissive: '#6d707a', emissiveIntensity: 0.35 }), 64);
    this.blobs = inst(new THREE.CircleGeometry(1, 14).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: '#000000', transparent: true, opacity: 0.32, depthWrite: false }), 16);
    this.marks = [];
    const dark = new THREE.MeshBasicMaterial({ color: '#14161c', transparent: true, opacity: 0.38, depthWrite: false }), fill = new THREE.MeshBasicMaterial({ color: '#14161c', transparent: true, opacity: 0.55, depthWrite: false });
    const line = new THREE.MeshBasicMaterial({ color: '#ffffff', toneMapped: false }), rock = new THREE.MeshLambertMaterial({ color: '#3a3c44' });
    this.mats.push(dark, fill, line, rock);
    const disc = new THREE.CircleGeometry(1, 28).rotateX(-Math.PI / 2), rim = new THREE.RingGeometry(0.93, 1.03, 32).rotateX(-Math.PI / 2);
    for (let i = 0; i < 14; i++) {
      const g = new THREE.Group(), f = new THREE.Mesh(disc, fill), r = new THREE.Mesh(new THREE.IcosahedronGeometry(0.55, 0), rock);
      f.position.y = 0.01;
      const l = new THREE.Mesh(rim, line); l.position.y = 0.02;
      g.add(new THREE.Mesh(disc, dark), f, l);
      g.visible = r.visible = false;
      this.scene.add(g, r);
      this.marks.push({ g, fill: f, rock: r });
    }
    this.marker = new THREE.Group();
    const beam = new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, opacity: 0.28, side: THREE.DoubleSide, depthWrite: false });
    this.mats.push(beam);
    this.marker.add(new THREE.Mesh(new THREE.CylinderGeometry(1.2, 1.2, 2.4, 24, 1, true).translate(0, 1.2, 0), beam), new THREE.Mesh(rim.clone().scale(1.25, 1, 1.25).translate(0, 0.04, 0), line));
    this.marker.visible = false;
    this.scene.add(this.marker);
    const n = this.low ? 60 : 150, p = new Float32Array(n * 3);
    for (let i = 0; i < n * 3; i++) p[i] = Math.random();
    const pg = new THREE.BufferGeometry();
    pg.setAttribute('position', new THREE.BufferAttribute(p.map((v, i) => (i % 3 === 1 ? v * 9 : (v - 0.5) * 30)), 3));
    const pm = new THREE.PointsMaterial({ color: t.motes, size: 0.075, transparent: true, opacity: 0.75, depthWrite: false });
    this.mats.push(pm);
    this.motes = new THREE.Points(pg, pm);
    this.motes.frustumCulled = false;
    this.scene.add(this.motes);
  }

  unload(): void {
    for (const id of [...this.enemies.keys()]) this.dropEnemy(id);
    this.dropBoss();
    this.melts = [];
    this.player?.dispose(); this.player = null;
    this.paint?.dispose(); this.paint = null;
    this.scene.remove(this.fx.mesh);
    const keep = new Set<unknown>([this.fx.mesh]);
    this.scene.traverse(o => { if (!keep.has(o) && (o instanceof THREE.Mesh || o instanceof THREE.Points)) o.geometry.dispose(); });
    this.sun.shadow?.map?.dispose();
    for (const m of this.mats) m.dispose();
    this.mats = [];
    this.sim = null;
  }

  // ---------------------------------------------------------------- events from the simulation
  handle(events: SimEvent[]): void {
    const s = this.opts.shake;
    for (const e of events) switch (e.t) {
      case 'shoot': this.player?.recoil(e.weapon === 1 ? 0.35 : e.weapon === 2 ? 1 : 0.7); this.fx.burst(e.x, e.y, e.z, PIGC[e.pig], e.weapon === 1 ? 1 : 3, 2.5, 0.045); break;
      case 'impact': this.fx.burst(e.x + e.nx * 0.1, e.y + e.ny * 0.1, e.z + e.nz * 0.1, PIGC[e.pig], e.r > 2 ? 34 : e.r > 0.9 ? 6 : 1, e.r > 2 ? 7 : 3.4, e.r > 2 ? 0.13 : 0.075, 0.6, e.nx, e.nz); break;
      case 'match': this.fx.burst(e.x, e.y, e.z, PIGC[e.pig], 9, 4, 0.09); break;
      case 'wrong': this.fx.puff(e.x, e.y, e.z, DARK, 12, 0.2, 0.6); this.shake = Math.max(this.shake, 0.12 * s); break;
      case 'blocked': this.fx.puff(e.x, e.y, e.z, ASH, 3, 0.1, 0.2); break;
      case 'melt': this.fx.burst(e.x, e.y + 0.8, e.z, PIGC[e.pig], 40, 7.5, 0.14, 0.8); this.shake = Math.max(this.shake, 0.1 * s); break;
      case 'spawn': this.fx.puff(e.x, e.y, e.z, ASH, 14, 0.28, 0.7); break;
      case 'spit': case 'leap': this.fx.puff(e.x, e.y, e.z, ASH, 5, 0.16, 0.3); break;
      case 'land': this.fx.puff(e.x, e.y, e.z, ASH, 10, 0.24, e.r ?? 1); if ((e.r ?? 0) > 2) this.shake = Math.max(this.shake, 0.4 * s); break;
      case 'boom': this.fx.puff(e.x, e.y, e.z, ASH, 5, 0.2, 0.4); break;
      case 'shift': this.fx.puff(e.x, e.y + 0.6, e.z, WHITE, 6, 0.14, 0.5); break;
      case 'hurt': this.shake = Math.max(this.shake, 0.35 * s); break;
      case 'areaDone': this.waveT[e.area] = 0; { const p = this.sim!.player; this.areas[e.area]!.uWave.value.set(p.x, p.z, 0); } this.shake = Math.max(this.shake, 0.2 * s); break;
      case 'bossPhase': this.fx.burst(e.x, e.y, e.z, PIGC[e.pig], 80, 10, 0.2, 0.7); this.shake = Math.max(this.shake, 0.4 * s); break;
      case 'bossDown': this.fx.burst(e.x, e.y, e.z, PIGC[e.pig], 140, 13, 0.24, 0.8); this.shake = Math.max(this.shake, 0.5 * s); break;
    }
  }

  // ---------------------------------------------------------------- frame
  frame(dt: number, pitch: number, orbit: { x: number; y: number; z: number; tx: number; ty: number; tz: number } | null = null): void {
    const sim = this.sim;
    if (!sim || !this.player) return;
    this.time += dt;
    shared.uTime.value = this.time;
    shared.uPattern.value = this.opts.pattern ? 1 : 0;
    this.paint!.flush(this.renderer);
    const p = sim.player, cam = this.camera;

    if (orbit) { cam.position.set(orbit.x, orbit.y, orbit.z); cam.lookAt(orbit.tx, orbit.ty, orbit.tz); this.player.root.visible = false; }
    else {
      const c = sim.cam;
      this.dist = c.dist < this.dist ? c.dist : this.dist + (c.dist - this.dist) * (1 - Math.exp(-6 * dt));
      cam.position.set(c.px - c.fx * this.dist, c.py - c.fy * this.dist, c.pz - c.fz * this.dist);
      if (this.shake > 0.001) { cam.position.x += (Math.random() - 0.5) * this.shake; cam.position.y += (Math.random() - 0.5) * this.shake; }
      this.shake *= Math.exp(-7 * dt);
      cam.lookAt(cam.position.x + c.fx, cam.position.y + c.fy, cam.position.z + c.fz);
      this.player.root.position.set(p.x, p.y, p.z);
      this.player.tint.color.copy(PIGC[sim.mixer.color]);
      this.player.update(dt, { yaw: p.yaw, pitch, speed: p.moving, tanks: sim.tanks, blink: p.inv > 0 && sim.state === 'play' && Math.floor(p.inv * 12) % 2 === 1 && this.opts.flash });
      if (this.dist < 1.1) this.player.root.visible = false;
    }
    const wide = innerWidth < innerHeight ? 78 : 62;
    if (this.fov !== wide) { this.fov = wide; cam.fov = wide; cam.updateProjectionMatrix(); }

    this.syncEnemies(sim, dt);
    this.syncBoss(sim, dt);
    this.syncShots(sim);
    this.syncMarks(sim);
    this.syncMelts(dt);
    this.fx.update(dt);

    // colour returns to a finished area as a wave from where the player stands
    let restored = 0;
    this.waveT.forEach((t, i) => {
      if (t < 0) return;
      this.waveT[i] = t + dt;
      const k = Math.min(1, (t + dt) / 2.6);
      this.areas[i]!.uWave.value.z = k * k * 130;
      restored += k;
    });
    const goal = restored / this.waveT.length;
    this.skyK += (goal - this.skyK) * (1 - Math.exp(-2 * dt));
    const T = this.theme!, k = this.skyK;
    this.sky.material.uniforms.uK!.value = k;
    this.sky.position.copy(cam.position);
    (this.scene.fog as THREE.Fog).color.set(T.sky.greyLow).lerp(TMP.set(T.sky.low), k);
    this.sun.color.set('#ffffff').lerp(TMP.set(T.light.sun), k);
    this.sun.position.set(p.x + T.light.dir[0] * 34, T.light.dir[1] * 34, p.z + T.light.dir[2] * 34);
    this.sun.target.position.set(p.x, 0, p.z);

    this.gates.forEach((g, i) => { const open = !sim.layout.gates[i]!.solid; const y = open ? -3.75 : 0; g.position.y += (y - g.position.y) * (1 - Math.exp(-5 * dt)); g.visible = g.position.y > -3.6; });
    const ex = sim.info().exit, show = !!ex && sim.areaDone[sim.area]! && !sim.boss;
    this.arrows.visible = show;
    if (show && ex) {
      this.arrows.rotation.y = Math.atan2(-ex.dx, -ex.dz);
      this.arrows.position.set(ex.x, 0.06, ex.z);
      this.arrows.children.forEach((c, i) => { if (c.name === 'down') { c.position.set(0, 3 + Math.sin(this.time * 4) * 0.2, 0); c.rotation.y = this.time * 2; } else c.position.set(0, 0, 3.4 - ((this.time * 1.6 + i * 1.3) % 3.9)); });
    }
    const mk = sim.tutorial?.marker;
    this.marker.visible = !!mk;
    if (mk) { this.marker.position.set(mk.x, 0, mk.z); const s = 1 + Math.sin(this.time * 4) * 0.06; this.marker.scale.set(s, 1, s); }

    const mp = this.motes.geometry.getAttribute('position') as THREE.BufferAttribute, a = mp.array as Float32Array;
    for (let i = 0; i < a.length; i += 3) {
      a[i]! += Math.sin(this.time * 0.7 + i) * dt * 0.25; a[i + 1]! -= dt * (0.25 + (i % 7) * 0.05);
      if (a[i + 1]! < -1) a[i + 1] = 8;
    }
    mp.needsUpdate = true;
    this.motes.position.set(cam.position.x, 0, cam.position.z);
    this.renderer.render(this.scene, cam);
  }

  /** Lower the render resolution when frames take too long, raise it again when there is headroom. */
  adapt(ms: number): void {
    if (this.opts.quality !== 'auto') return;
    this.slow += ms; this.frames++;
    if (this.frames < 45) return;
    const avg = this.slow / this.frames;
    this.frames = 0; this.slow = 0;
    const cap = Math.min(devicePixelRatio || 1, this.low ? 1.25 : 2);
    let r = this.ratio;
    if (this.time < 2) return; // shader compilation, not a real frame rate
    // a raise that did not hold makes the next attempt wait twice as long
    if (avg > 26 && r > 0.6) { r = Math.max(0.6, r * 0.82); if (this.time - this.raiseAt < 6) this.raiseWait = Math.min(120, this.raiseWait * 2); this.raiseAt = this.time; }
    else if (avg > 30 && this.renderer.shadowMap.enabled) { this.renderer.shadowMap.enabled = false; this.sun.castShadow = false; for (const m of this.mats) m.needsUpdate = true; }
    else if (avg < 17.6 && r < cap && this.time - this.raiseAt > this.raiseWait) { r = Math.min(cap, r * 1.15); this.raiseAt = this.time; }
    if (r !== this.ratio) { this.ratio = r; this.resize(); }
  }

  /** Screen position in CSS pixels; `behind` when the point is in back of the camera. */
  project(x: number, y: number, z: number): { x: number; y: number; behind: boolean } {
    V.set(x, y, z).applyMatrix4(this.camera.matrixWorldInverse);
    const behind = V.z > 0;
    V.applyMatrix4(this.camera.projectionMatrix);
    return { x: (V.x * 0.5 + 0.5) * innerWidth, y: (-V.y * 0.5 + 0.5) * innerHeight, behind };
  }

  // ---------------------------------------------------------------- actors
  private newCreature(kind: Enemy['kind'], h: number): EnemyView {
    const u = fillUniforms(0, h), mat = creatureMaterial(u, this.low), rig = enemyRig(kind, mat), plate = new Plate();
    const anchor = new THREE.Group();
    anchor.add(rig.root, plate.sprite);
    this.scene.add(anchor);
    return { rig, u, mat, plate, anchor, t: Math.random() * 9, land: null };
  }

  private syncEnemies(sim: Sim, dt: number): void {
    const seen = new Set<number>();
    let bi = 0;
    if (this.low) this.blobs.setMatrixAt(bi++, this.m.compose(V.set(sim.player.x, sim.player.y + 0.03, sim.player.z), QI, S.set(0.5, 1, 0.5)));
    for (const e of sim.enemies) {
      seen.add(e.id);
      let v = this.enemies.get(e.id);
      const top = e.kind === 'papan' ? 2.15 : e.kind === 'pelompat' ? 2.3 : 1.7;
      if (!v) { v = this.newCreature(e.kind, top); this.enemies.set(e.id, v); }
      v.t += dt;
      const { rig, u } = v, r = rig.root, P = rig.parts, t = v.t;
      v.anchor.position.set(e.x, e.y, e.z);
      r.rotation.y = e.yaw;
      const rise = e.born > 0 ? 1 - e.born / 0.8 : 1;
      let sy = rise, sx = 0.6 + 0.4 * rise, tilt = 0;
      const wind = e.state === 'wind' ? 1 : 0, speed = Math.hypot(e.vx, e.vz);
      switch (e.kind) {
        case 'kelabu': {
          const w = Math.sin(t * (4 + speed * 2.4));
          sy *= 1 + w * 0.06 - wind * 0.18; sx *= 1 - w * 0.04 + wind * 0.1;
          tilt = wind ? 0.35 : e.state === 'act' ? -0.5 : 0;
          P.body!.rotation.z = Math.sin(t * (2 + speed * 1.2)) * 0.12;
          P.legL!.position.z = Math.sin(t * (2 + speed * 1.2)) * 0.18; P.legR!.position.z = -P.legL!.position.z;
          break;
        }
        case 'pelompat': {
          const air = !!e.jump, sq = air ? 1.35 : e.cool < 0.3 ? 0.55 : 0.92 + Math.sin(t * 6) * 0.05;
          P.spring!.scale.y += (sq - P.spring!.scale.y) * (1 - Math.exp(-18 * dt));
          P.body!.position.y = 0.95 * P.spring!.scale.y;
          break;
        }
        case 'tameng': {
          const w = Math.sin(t * (2 + speed * 1.6));
          P.legL!.position.z = 0.1 + w * 0.2; P.legR!.position.z = 0.1 - w * 0.2;
          P.body!.position.y = Math.abs(w) * 0.05;
          P.shield!.position.z = -0.62 + wind * 0.28 - (e.state === 'act' ? 0.2 : 0);
          tilt = wind ? 0.18 : e.state === 'act' ? -0.22 : e.state === 'rest' ? 0.12 : 0;
          break;
        }
        case 'bunglon':
          P.tail!.rotation.x = Math.sin(t * 2.2) * 0.12; P.tail!.rotation.z = Math.sin(t * 1.6) * 0.15;
          P.body!.position.y = Math.abs(Math.sin(t * (3 + speed * 2))) * 0.05;
          tilt = wind ? 0.22 : 0;
          break;
        case 'papan': tilt = e.flash > 0 ? 0.25 : 0; break;
      }
      const fl = e.flash > 0 ? 1.1 : 1;
      r.scale.set(sx * fl, Math.max(0.05, sy), sx * fl);
      r.rotation.x += (tilt - r.rotation.x) * (1 - Math.exp(-14 * dt));
      u.uBottom.value = e.y; u.uTop.value = e.y + top;
      u.uFill.value += (Math.min(1, e.fill) - u.uFill.value) * (1 - Math.exp(-14 * dt));
      u.uPig.value.copy(PIGC[e.pig]);
      u.uRage.value += ((e.rage > 0 ? 1 : 0) - u.uRage.value) * (1 - Math.exp(-12 * dt));
      u.uFlash.value = this.opts.flash && e.flash > 0 ? 0.6 : 0;
      v.plate.sprite.position.set(0, top + 0.62, 0);
      v.plate.sprite.visible = e.born <= 0;
      v.plate.set(e.pig, e.rage, this.camera.position, this.opts.bigPlates, e.next, e.kind === 'bunglon' && e.shiftT < SHIFT_WARN ? 1 : 0, this.time);
      if (e.rage > 0 && Math.random() < dt * 14) this.fx.puff(e.x, e.y + top * 0.8, e.z, DARK, 1, 0.14, 0.4);
      if (this.low && bi < 16) this.blobs.setMatrixAt(bi++, this.m.compose(V.set(e.x, (e.jump ? 0 : e.y) + 0.03, e.z), QI, S.set(e.r * 1.2, 1, e.r * 1.2)));
      if (e.jump) {
        if (!v.land) { v.land = new THREE.Mesh(LAND, LANDM); this.scene.add(v.land); }
        v.land.visible = true; v.land.position.set(e.jump.x1, e.jump.y1 + 0.05, e.jump.z1);
        const q = 1.45 - 0.5 * (e.jump.t / e.jump.T); v.land.scale.set(q, 1, q);
      } else if (v.land) v.land.visible = false;
    }
    this.blobs.count = this.low ? bi : 0;
    this.blobs.instanceMatrix.needsUpdate = true;
    for (const [id, v] of this.enemies) if (!seen.has(id)) {
      if (v.u.uFill.value > 0.05 || sim.areaDone[sim.area]) {
        v.anchor.remove(v.plate.sprite); v.plate.dispose();
        if (v.land) this.scene.remove(v.land);
        v.u.uFill.value = 1.1; v.u.uRage.value = 0; v.u.uFlash.value = 0;
        this.melts.push({ obj: v.anchor, u: v.u, mats: [v.mat], t: 0, T: 0.55, y: v.anchor.position.y });
        this.enemies.delete(id);
      } else this.dropEnemy(id);
    }
  }

  private dropEnemy(id: number): void {
    const v = this.enemies.get(id);
    if (!v) return;
    this.scene.remove(v.anchor); if (v.land) this.scene.remove(v.land);
    v.plate.dispose(); v.mat.dispose();
    this.enemies.delete(id);
  }

  /** Beaten creatures sink into a puddle of their own colour. */
  private syncMelts(dt: number): void {
    this.melts = this.melts.filter(m => {
      m.t += dt;
      const k = Math.min(1, m.t / m.T), e = k * k;
      m.obj.scale.set(1 + e * 1.3, Math.max(0.02, 1 - e), 1 + e * 1.3);
      m.u.uTop.value = 99;
      if (k < 1) return true;
      this.scene.remove(m.obj); m.mats.forEach(q => q.dispose());
      return false;
    });
  }

  private syncBoss(sim: Sim, dt: number): void {
    const b = sim.boss;
    if (!b) { if (this.boss) { const v = this.boss; v.plate.sprite.visible = false; this.melts.push({ obj: v.rig.root, u: v.u, mats: [v.mat], t: 0, T: 0.4, y: 0 }); this.dropBoss(false); } return; }
    if (!this.boss) {
      const u = fillUniforms(0, 4), mat = creatureMaterial(u, this.low), rig = bossRig(b.kind, mat), plate = new Plate(true);
      this.scene.add(rig.root, plate.sprite);
      this.boss = { rig, u, mat, plate, parts: [], kind: b.kind };
    }
    const v = this.boss, r = v.rig.root, P = v.rig.parts, t = this.time;
    if (v.parts.length !== b.parts.length) {
      for (const p of v.parts) { this.scene.remove(p.mesh, p.plate.sprite); p.plate.dispose(); p.mat.dispose(); }
      v.parts = b.parts.map(() => { const u = fillUniforms(0, 1), mat = creatureMaterial(u, this.low), mesh = new THREE.Mesh(partGeometry(b.kind), mat), plate = new Plate(true); mesh.castShadow = true; this.scene.add(mesh, plate.sprite); return { mesh, u, mat, plate }; });
    }
    const intro = b.state === 'intro' ? Math.max(0, b.st / 1.8) : 0;
    r.position.set(b.x, b.y - intro * 5, b.z);
    r.rotation.y = b.yaw;
    const wind = b.state === 'wind' ? 1 : 0, act = b.state === 'act' ? 1 : 0, speed = Math.hypot(b.vx, b.vz), stag = b.state === 'stagger' ? Math.sin(t * 30) * 0.06 : 0;
    const melt = b.state === 'melt' ? 1 - Math.max(0, b.st / 1.6) : 0;
    r.scale.set(1 + melt * 0.8, Math.max(0.05, 1 - melt * 0.9 - wind * 0.08), 1 + melt * 0.8);
    r.rotation.z = stag;
    if (b.kind === 'merpati') {
      const flap = b.y > 0.2 ? Math.sin(t * 22) * 0.9 : wind ? 0.6 : Math.sin(t * 2) * 0.06;
      P.wingL!.rotation.z = -flap; P.wingR!.rotation.z = flap;
      P.body!.position.z = Math.sin(t * 5) * 0.06 * Math.min(1, speed); P.body!.rotation.x = act && b.attack === 'charge' ? -0.25 : wind ? 0.12 : Math.sin(t * 3) * 0.03;
      r.position.y += Math.abs(Math.sin(t * 6)) * 0.16 * Math.min(1, speed / 2);
    } else if (b.kind === 'lampion') {
      r.position.y += Math.sin(t * 2) * 0.25;
      P.body!.rotation.z = Math.sin(t * 1.6) * 0.06; P.skirt!.rotation.y = t * 0.8; P.skirt!.position.y = 1.3 + Math.sin(t * 2.4) * 0.06;
    } else {
      const w = Math.sin(t * 5) * Math.min(1, speed / 1.2);
      P.legL!.position.z = w * 0.4; P.legR!.position.z = -w * 0.4;
      P.armL!.rotation.x = wind ? -1.6 : w * 0.5; P.armR!.rotation.x = wind ? -1.6 : -w * 0.5;
      P.body!.position.y = Math.abs(w) * 0.08 + Math.sin(t * 9) * 0.015;
    }
    v.u.uBottom.value = r.position.y; v.u.uTop.value = r.position.y + (b.kind === 'lampion' ? 4.6 : 4);
    v.u.uFill.value += (Math.min(1, b.fill) - v.u.uFill.value) * (1 - Math.exp(-10 * dt));
    v.u.uPig.value.copy(PIGC[b.core]); v.u.uRage.value = b.rage > 0 ? 1 : 0; v.u.uFlash.value = this.opts.flash && b.flash > 0 ? 0.4 : 0;
    // signs hang in front of the body, where the player is already aiming, not above the screen edge
    const front = (x: number, y: number, z: number, out: number, sp: THREE.Sprite): void => { const dx = this.camera.position.x - x, dz = this.camera.position.z - z, l = Math.hypot(dx, dz) || 1; sp.position.set(x + (dx / l) * out, y, z + (dz / l) * out); };
    front(b.x, r.position.y + (b.kind === 'mandor' ? 1.5 : 1.75), b.z, 1.9, v.plate.sprite);
    v.plate.sprite.visible = b.state !== 'intro' && b.state !== 'melt' && !b.locked;
    v.plate.set(b.core, b.rage, this.camera.position, true, b.next, b.next !== b.core ? 1 : 0, t);
    b.parts.forEach((q, i) => {
      const w = v.parts[i]!;
      w.mesh.visible = w.plate.sprite.visible = q.alive && b.state !== 'intro';
      w.mesh.position.set(q.x, q.y + (b.kind === 'lampion' ? 0 : r.position.y - b.y), q.z); w.mesh.rotation.y = b.kind === 'lampion' ? t : b.yaw;
      w.u.uBottom.value = q.y - 0.8; w.u.uTop.value = q.y + 0.8; w.u.uFill.value = q.fill; w.u.uPig.value.copy(PIGC[q.pig]); w.u.uRage.value = b.rage > 0 ? 1 : 0;
      front(q.x, q.y - 0.05, q.z, 0.8, w.plate.sprite);
      w.plate.set(q.pig, b.rage, this.camera.position, false);
    });
  }

  private dropBoss(body = true): void {
    const v = this.boss;
    if (!v) return;
    if (body) { this.scene.remove(v.rig.root); v.mat.dispose(); }
    this.scene.remove(v.plate.sprite); v.plate.dispose();
    for (const p of v.parts) { this.scene.remove(p.mesh, p.plate.sprite); p.plate.dispose(); p.mat.dispose(); }
    this.boss = null;
  }

  private syncShots(sim: Sim): void {
    let n = 0;
    for (const s of sim.shots) {
      if (n >= 160) break;
      const l = Math.hypot(s.vx, s.vy, s.vz) || 1, r = s.kind === 0 ? 0.1 : s.kind === 1 ? 0.085 : 0.28;
      Q1.setFromUnitVectors(Z, V.set(s.vx / l, s.vy / l, s.vz / l));
      this.shots.setMatrixAt(n, this.m.compose(V.set(s.x, s.y, s.z), Q1, S.set(r, r, s.kind === 0 ? r * 3.4 : r)));
      this.shots.setColorAt(n++, PIGC[s.pig]);
    }
    this.shots.count = n; this.shots.instanceMatrix.needsUpdate = true;
    if (this.shots.instanceColor) this.shots.instanceColor.needsUpdate = true;
    n = 0;
    for (const a of sim.ash) { if (n >= 64) break; Q1.setFromAxisAngle(Z, this.time * 5 + n); this.ashes.setMatrixAt(n++, this.m.compose(V.set(a.x, a.y, a.z), Q1, S.setScalar(a.r * 1.15))); }
    this.ashes.count = n; this.ashes.instanceMatrix.needsUpdate = true;
  }

  private syncMarks(sim: Sim): void {
    this.marks.forEach((v, i) => {
      const m = sim.marks[i];
      v.g.visible = !!m; v.rock.visible = !!m && m.fall;
      if (!m) return;
      const k = Math.min(1, m.t / m.delay);
      v.g.position.set(m.x, m.y + 0.05, m.z); v.g.scale.set(m.r, 1, m.r); v.fill.scale.set(k, 1, k);
      if (m.fall) { v.rock.position.set(m.x, (1 - k) * 14 + 0.3, m.z); v.rock.rotation.set(this.time * 5, this.time * 3, 0); }
    });
  }

  /** World-space centre of an area, for the title scene. */
  static center(sim: Sim, i: number): { x: number; z: number; w: number } {
    const a = sim.layout.areas[i]!;
    return { x: (a.cx0 + a.cx1 + 1) * CELL / 2, z: (a.cz0 + a.cz1 + 1) * CELL / 2, w: (a.cx1 - a.cx0 + 1) * CELL };
  }
}

const TMP = new THREE.Color(), V = new THREE.Vector3(), S = new THREE.Vector3(), Z = new THREE.Vector3(0, 0, 1), QI = new THREE.Quaternion(), Q1 = new THREE.Quaternion();
const LAND = new THREE.RingGeometry(0.82, 1, 24).rotateX(-Math.PI / 2), LANDM = new THREE.MeshBasicMaterial({ color: '#ffffff', toneMapped: false });
