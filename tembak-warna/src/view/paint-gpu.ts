import * as THREE from 'three';
import { ATLAS } from '../sim/layout.ts';
import { faceCenter, type PaintField, type Splat } from '../sim/paint.ts';
import type { Layout } from '../sim/layout.ts';

const MAX = 512;

/**
 * Paint lives in one mask texture per area: RGB = pigments (merah, kuning, biru), A = coverage.
 * Each splat is one quad per touched face, all drawn in a single call.
 */
export class PaintGPU {
  readonly targets: THREE.WebGLRenderTarget[];
  private readonly scene = new THREE.Scene();
  private readonly cam = new THREE.Camera();
  private readonly geo = new THREE.BufferGeometry();
  private readonly pos = new Float32Array(MAX * 4 * 3);
  private readonly world = new Float32Array(MAX * 4 * 3);
  private readonly ctr = new Float32Array(MAX * 4 * 4);
  private readonly pig = new Float32Array(MAX * 4 * 4);
  private readonly mat: THREE.ShaderMaterial;
  private readonly layout: Layout;
  private readonly paint: PaintField;
  private readonly texel: number;

  constructor(layout: Layout, paint: PaintField, scale: number) {
    this.layout = layout; this.paint = paint; this.texel = 1 / scale;
    this.targets = layout.areas.map(() => new THREE.WebGLRenderTarget(ATLAS * scale, ATLAS * scale, { depthBuffer: false, generateMipmaps: false, minFilter: THREE.LinearFilter, magFilter: THREE.LinearFilter }));
    const add = (name: string, arr: Float32Array, n: number): void => { const a = new THREE.BufferAttribute(arr, n); a.setUsage(THREE.DynamicDrawUsage); this.geo.setAttribute(name, a); };
    add('position', this.pos, 3); add('aWorld', this.world, 3); add('aCtr', this.ctr, 4); add('aPig', this.pig, 4);
    const idx = new Uint16Array(MAX * 6);
    for (let i = 0; i < MAX; i++) idx.set([0, 1, 2, 2, 1, 3].map(k => k + i * 4), i * 6);
    this.geo.setIndex(new THREE.BufferAttribute(idx, 1));
    this.mat = new THREE.ShaderMaterial({
      vertexShader: `attribute vec3 aWorld; attribute vec4 aCtr, aPig; varying vec3 vW; varying vec4 vC, vP;
        void main(){ vW=aWorld; vC=aCtr; vP=aPig; gl_Position=vec4(position.xy*2.-1.,0.,1.); }`,
      // must stay in step with splatDist() in sim/paint.ts
      fragmentShader: `precision highp float; varying vec3 vW; varying vec4 vC, vP; uniform float uSoft;
        void main(){
          vec3 d=vW-vC.xyz; float len=length(d); vec3 n=d/max(len,1e-4); float s=vP.w;
          float w=.11*sin(5.*n.x+s)*sin(5.*n.z+1.7*s)+.06*sin(11.*n.x-9.*n.z+2.3*s)+.05*sin(9.*n.y+s);
          float f=len-vC.w*(.9+w);
          float a=1.-smoothstep(-uSoft,uSoft,f);
          if(a<.01) discard;
          gl_FragColor=vec4(vP.rgb,a);
        }`,
      uniforms: { uSoft: { value: 0.08 } },
      depthTest: false, depthWrite: false, transparent: true, side: THREE.DoubleSide,
      blending: THREE.CustomBlending, blendEquation: THREE.AddEquation, blendSrc: THREE.SrcAlphaFactor, blendDst: THREE.OneMinusSrcAlphaFactor,
      blendEquationAlpha: THREE.MaxEquation, blendSrcAlpha: THREE.OneFactor, blendDstAlpha: THREE.OneFactor,
    });
    const mesh = new THREE.Mesh(this.geo, this.mat);
    mesh.frustumCulled = false;
    this.scene.add(mesh);
  }

  clear(r: THREE.WebGLRenderer): void {
    const c = r.getClearColor(new THREE.Color()), a = r.getClearAlpha();
    r.setClearColor(0x000000, 0);
    for (const t of this.targets) { r.setRenderTarget(t); r.clear(true, false, false); }
    r.setRenderTarget(null);
    r.setClearColor(c, a);
  }

  /** Repaint everything from the splat log (after a lost graphics context). */
  rebuild(r: THREE.WebGLRenderer): void { this.clear(r); this.paint.queue = [...this.paint.log]; this.flush(r, Infinity); }

  flush(r: THREE.WebGLRenderer, budget = 160): void {
    const q = this.paint.queue;
    if (!q.length) return;
    const batch = q.splice(0, Math.max(budget, q.length >> 2));
    for (let a = 0; a < this.targets.length; a++) {
      const mine = batch.filter(s => s.area === a);
      if (mine.length) this.draw(r, a, mine);
    }
  }

  private draw(r: THREE.WebGLRenderer, area: number, splats: Splat[]): void {
    const density = this.layout.areas[area]!.density, pad = 1.5 / density;
    this.mat.uniforms.uSoft!.value = (1.3 / density) * this.texel;
    const c = { x: 0, y: 0, z: 0, u: 0, v: 0, n: 0 };
    let n = 0;
    const submit = (): void => {
      if (!n) return;
      this.geo.setDrawRange(0, n * 6);
      for (const k of ['position', 'aWorld', 'aCtr', 'aPig']) this.geo.getAttribute(k).needsUpdate = true;
      const auto = r.autoClear;
      r.autoClear = false;
      r.setRenderTarget(this.targets[area]!);
      r.render(this.scene, this.cam);
      r.setRenderTarget(null);
      r.autoClear = auto;
      n = 0;
    };
    for (const s of splats) for (const f of this.paint.byArea[area]!) {
      if (!faceCenter(f, s, c)) continue;
      const R = s.r * 1.16 + pad;
      const u0 = Math.max(-pad, c.u - R), u1 = Math.min(f.su + pad, c.u + R), v0 = Math.max(-pad, c.v - R), v1 = Math.min(f.sv + pad, c.v + R);
      if (u0 >= u1 || v0 >= v1) continue;
      for (let k = 0; k < 4; k++) {
        const u = k & 1 ? u1 : u0, v = k & 2 ? v1 : v0, i = n * 4 + k;
        this.pos.set([(f.ax + u * density) / ATLAS, (f.ay + v * density) / ATLAS, 0], i * 3);
        this.world.set([f.O[0] + f.U[0] * u + f.V[0] * v, f.O[1] + f.U[1] * u + f.V[1] * v, f.O[2] + f.U[2] * u + f.V[2] * v], i * 3);
        this.ctr.set([c.x, c.y, c.z, s.r], i * 4);
        this.pig.set([s.pig & 1 ? 1 : 0, s.pig & 2 ? 1 : 0, s.pig & 4 ? 1 : 0, s.seed], i * 4);
      }
      if (++n >= MAX) submit();
    }
    submit();
  }

  /** Painted share of the counted floor as the mask texture shows it; used by the tests. */
  measure(r: THREE.WebGLRenderer, area: number): number {
    const t = this.targets[area]!, k = t.width / ATLAS, buf = new Uint8Array(t.width * t.height * 4);
    r.readRenderTargetPixels(t, 0, 0, t.width, t.height, buf);
    const d = this.layout.areas[area]!.density;
    let hit = 0, all = 0;
    for (const f of this.paint.counted[area]!) {
      const g = f.grid!;
      for (let y = 0; y < f.th; y++) for (let x = 0; x < f.tw; x++) {
        const i = Math.floor((x + 0.5) / d * 2), j = Math.floor((y + 0.5) / d * 2);
        if (i >= g.cw || j >= g.ch || !g.valid[j * g.cw + i]) continue;
        all++;
        const px = Math.floor((f.ax + x + 0.5) * k), py = Math.floor((f.ay + y + 0.5) * k);
        if (buf[(py * t.width + px) * 4 + 3]! > 127) hit++;
      }
    }
    return all ? hit / all : 0;
  }

  dispose(): void { this.targets.forEach(t => t.dispose()); this.geo.dispose(); this.mat.dispose(); }
}
