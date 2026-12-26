// Bagian pendukung panggung: pencahayaan studio, inti chrome, debu bokeh, kartu nama, dan pasca-proses.
import {
  Scene, Mesh, MeshBasicMaterial, MeshStandardMaterial, SphereGeometry, PlaneGeometry, ExtrudeGeometry, Shape, Path, BackSide, Color,
  PMREMGenerator, BufferGeometry, BufferAttribute, Points, ShaderMaterial, CanvasTexture, SRGBColorSpace, Group, Vector2, Vector3,
  WebGLRenderTarget, DepthTexture, UnsignedIntType, HalfFloatType, LinearFilter, NoBlending, OrthographicCamera,
} from '../vendor/three.min.js';

/* ---------- pantulan: studio hitam dengan panel putih dan merah, dirender sekali saat mulai ---------- */
export function studio(renderer) {
  const scene = new Scene(), plane = new PlaneGeometry(1, 1), trash = [plane];
  const room = new Mesh(new SphereGeometry(20, 24, 16), new MeshBasicMaterial({ color: new Color(0.012, 0.01, 0.013), side: BackSide }));
  scene.add(room); trash.push(room.geometry, room.material);
  const panel = (x, y, z, w, h, r, g, b) => {
    const mat = new MeshBasicMaterial({ color: new Color(r, g, b) }), m = new Mesh(plane, mat);
    m.position.set(x, y, z); m.scale.set(w, h, 1); m.lookAt(0, 0, 0); scene.add(m); trash.push(mat);
  };
  panel(0, 11, 3, 13, 5, 7, 7.2, 7.6);        // softbox atas
  panel(-11, 2, 5, 2.2, 12, 11, 11.3, 12);    // strip putih kiri
  panel(-9, -1, -6, 3, 9, 3, 3, 3.3);
  panel(11, 0, 2, 4, 13, 13, 0.55, 0.9);      // panel merah kanan
  panel(5, -10, 3, 12, 4, 5.5, 0.12, 0.25);   // pantulan lantai merah
  panel(0, 2.5, 14, 11, 5, 0.95, 0.95, 1);    // isian lembut dari depan supaya muka kubus tidak hitam
  panel(3.5, 4, 13, 3, 3, 3.6, 3.6, 3.8);     // lampu depan kecil
  panel(-5, -4, 13, 7, 1.1, 1.6, 1.6, 1.75);
  panel(0, 2, -13, 9, 7, 1.7, 0.05, 0.1);
  const pm = new PMREMGenerator(renderer), target = pm.fromScene(scene, 0.02);
  pm.dispose(); trash.forEach((x) => x.dispose());
  return target;
}

/* ---------- inti: bola chrome cair yang tumbuh menjadi bintang ---------- */
export class Core {
  constructor(w, h) {
    const g = this.geometry = new SphereGeometry(1, w, h), n = g.attributes.position.count, src = g.attributes.position, nor = g.attributes.normal;
    const dirs = [];
    for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4; dirs.push([new Vector3(Math.cos(a), Math.sin(a), 0), i % 2 ? 0.92 : 1.22]); }
    dirs.push([new Vector3(0, 0, 1), 0.34], [new Vector3(0, 0, -1), 0.34]);
    const star = g.clone(), sp = star.attributes.position, v = new Vector3();
    for (let i = 0; i < n; i++) {
      v.fromBufferAttribute(src, i).normalize();
      let r = 0;
      for (const [d, len] of dirs) r = Math.max(r, len * Math.exp(-Math.acos(Math.min(1, v.dot(d))) * 5.2));
      v.multiplyScalar(0.36 + r); v.z *= 0.8; sp.setXYZ(i, v.x, v.y, v.z);
    }
    star.computeVertexNormals();
    // rapatkan sambungan dan kutub agar pantulan tidak pecah
    const sn = star.attributes.normal, row = w + 1;
    for (let j = 0; j <= h; j++) { const a = j * row, b = a + w; v.set(sn.getX(a) + sn.getX(b), sn.getY(a) + sn.getY(b), sn.getZ(a) + sn.getZ(b)).normalize(); sn.setXYZ(a, v.x, v.y, v.z); sn.setXYZ(b, v.x, v.y, v.z); }
    g.setAttribute('aStar', sp); g.setAttribute('aStarN', sn);
    nor.needsUpdate = true;
    this.uniforms = { uOpen: { value: 0 }, uTime: { value: 0 }, uWave: { value: 0.03 } };
    this.material = new MeshStandardMaterial({ metalness: 1, roughness: 0.045, color: '#f1f2f6' });
    this.material.onBeforeCompile = (s) => {
      Object.assign(s.uniforms, this.uniforms);
      s.vertexShader = s.vertexShader
        .replace('#include <common>', `#include <common>
          attribute vec3 aStar, aStarN; uniform float uOpen, uTime, uWave;
          float wob(vec3 p){ return sin(p.x*3.1+uTime*1.1)*sin(p.y*2.7-uTime*.9)*sin(p.z*3.3+uTime*.7); }`)
        .replace('#include <beginnormal_vertex>', `
          float w0 = wob(position), e = .06, amp = uWave*(1.-uOpen);
          vec3 grad = vec3(wob(position+vec3(e,0,0)), wob(position+vec3(0,e,0)), wob(position+vec3(0,0,e))) - w0;
          vec3 objectNormal = normalize(mix(normalize(normal - grad/e*amp), aStarN, uOpen));
          #ifdef USE_TANGENT
          vec3 objectTangent = vec3(tangent.xyz);
          #endif`)
        .replace('#include <begin_vertex>', 'vec3 transformed = mix(position*(1.+w0*amp)*.62, aStar, uOpen);');
    };
    this.mesh = new Mesh(g, this.material); this.mesh.frustumCulled = false;
  }
  dispose() { this.geometry.dispose(); this.material.dispose(); }
}

/* ---------- debu dengan bokeh: titik di luar bidang fokus membesar dan memudar ---------- */
export class Dust {
  constructor(n) {
    const g = this.geometry = new BufferGeometry(), p = new Float32Array(n * 3), s = new Float32Array(n * 4);
    for (let i = 0; i < n; i++) { p.set([Math.random() - 0.5, Math.random() - 0.5, Math.random() - 0.5], i * 3); s.set([Math.random(), Math.random(), Math.random(), Math.random()], i * 4); }
    g.setAttribute('position', new BufferAttribute(p, 3)); g.setAttribute('aSeed', new BufferAttribute(s, 4));
    this.uniforms = { uTime: { value: 0 }, uBox: { value: new Vector3(14, 9, 11) }, uPx: { value: 1 }, uFocus: { value: 10 }, uPointer: { value: new Vector3() }, uPush: { value: 0 }, uTravel: { value: new Vector2() }, uInk: { value: 0 }, uMax: { value: 60 } };
    this.material = new ShaderMaterial({
      transparent: true, depthWrite: false, uniforms: this.uniforms,
      vertexShader: `attribute vec4 aSeed; uniform float uTime,uPx,uFocus,uPush,uMax; uniform vec3 uBox,uPointer; uniform vec2 uTravel; varying float vA,vR,vSoft;
        void main(){
          vec3 p = position*uBox; p.y += uTime*(.05+aSeed.x*.12); p.x += sin(uTime*.2+aSeed.y*6.3)*.4;
          p.xy += uTravel*(.35+aSeed.z*.5);
          p.xy = (fract(p.xy/uBox.xy+.5)-.5)*uBox.xy;
          vec2 d = p.xy-uPointer.xy; float l = length(d); p.xy += normalize(d+1e-4)*smoothstep(1.7,0.,l)*.9*uPush;
          vec4 mv = modelViewMatrix*vec4(p,1.); gl_Position = projectionMatrix*mv;
          float z = -mv.z, coc = abs(z-uFocus)/uFocus;
          float px = uPx*(.012+aSeed.w*.02)/z*uFocus, size = px + coc*coc*uPx*.34;
          gl_PointSize = min(size, uMax);
          vA = clamp(px*px/(size*size)*2.4, .022, 1.)*smoothstep(.6,2.2,z); vSoft = clamp(coc*1.6,0.,1.); vR = step(.62,aSeed.y);
        }`,
      fragmentShader: `uniform float uInk; varying float vA,vR,vSoft;
        void main(){ float d = length(gl_PointCoord-.5)*2.; if(d>1.) discard;
          float a = smoothstep(1., mix(.4,.62,vSoft), d)*vA;
          vec3 c = mix(mix(vec3(.75,.77,.82), vec3(.85,.05,.1), vR), mix(vec3(.05), vec3(.72,.03,.08), vR), uInk);
          gl_FragColor = vec4(c, a*.85); }`,
    });
    this.mesh = new Points(g, this.material); this.mesh.frustumCulled = false; this.mesh.renderOrder = 5;
  }
  dispose() { this.geometry.dispose(); this.material.dispose(); }
}

/* ---------- kartu nama yang menggantung di ujung rantai ---------- */
const round = (s, w, h, r, cut = 0) => {
  const x = -w / 2, y = -h / 2;
  s.moveTo(x + r, y); s.lineTo(x + w - r, y); s.quadraticCurveTo(x + w, y, x + w, y + r);
  s.lineTo(x + w, y + h - (cut || r)); if (cut) s.lineTo(x + w - cut, y + h); else s.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
  s.lineTo(x + r, y + h); s.quadraticCurveTo(x, y + h, x, y + h - r); s.lineTo(x, y + r); s.quadraticCurveTo(x, y, x + r, y);
  return s;
};
const slot = (cx, cy, w, h) => { const p = new Path(), r = h / 2; p.absarc(cx - w / 2 + r, cy, r, Math.PI * 1.5, Math.PI / 2, true); p.absarc(cx + w / 2 - r, cy, r, Math.PI / 2, -Math.PI / 2, true); p.closePath(); return p; };

export class Badge {
  static W = 1.5; static H = 2.3;
  constructor(maxTexture) {
    const { W, H } = Badge;
    this.group = new Group(); this.body = new Group(); this.group.add(this.body);
    const s = round(new Shape(), W, H, 0.09, 0.26); s.holes.push(slot(0, H / 2 - 0.17, 0.44, 0.13));
    const g = new ExtrudeGeometry(s, { depth: 0.07, bevelEnabled: true, bevelThickness: 0.018, bevelSize: 0.018, bevelSegments: 2, curveSegments: 8 });
    g.translate(0, 0, -0.035);
    this.shell = new MeshStandardMaterial({ metalness: 1, roughness: 0.28, color: '#26262b' });
    this.body.add(new Mesh(g, this.shell));
    this.canvas = document.createElement('canvas'); const k = this.k = maxTexture; this.canvas.width = 0.625 * k; this.canvas.height = k;
    this.texture = new CanvasTexture(this.canvas); this.texture.colorSpace = SRGBColorSpace; this.texture.anisotropy = 4;
    this.face = new MeshStandardMaterial({ map: this.texture, roughness: 0.5, metalness: 0.12, envMapIntensity: 0.55, emissive: '#ffffff', emissiveMap: this.texture, emissiveIntensity: 0.52 });
    const fg = new PlaneGeometry(1.25, 2), front = new Mesh(fg, this.face), back = new Mesh(fg, this.face);
    front.position.set(0, -0.09, 0.0555); front.scale.set(1.08, 0.93, 1); back.position.set(0, -0.09, -0.0555); back.scale.copy(front.scale); back.rotation.y = Math.PI;
    this.body.add(front, back);
    this.body.position.y = -H / 2 + 0.17;
    this.trash = [g, fg, this.shell, this.face, this.texture];
    // bandul: titik gantung bergerak, kartu ikut berayun
    this.p = new Vector3(0, 0, 0); this.v = new Vector3(); this.pivot = new Vector3(0, 5, 0); this.len = 2; this.yaw = 0; this.yawV = 0; this.roll = 0; this.rollV = 0; this.drag = null;
    this.group.visible = false;
  }
  draw(photo) {
    const c = this.canvas.getContext('2d'), k = this.k, W = this.canvas.width, u = k / 1024;
    c.fillStyle = '#0a090b'; c.fillRect(0, 0, W, k);
    const iw = W - 56 * u, ih = 640 * u;
    if (photo) { const r = Math.max(iw / photo.width, ih / photo.height), w = iw / r, h = ih / r; c.drawImage(photo, (photo.width - w) / 2, (photo.height - h) * 0.4, w, h, 28 * u, 28 * u, iw, ih); }
    c.fillStyle = '#fff'; c.textBaseline = 'alphabetic';
    if ('fontStretch' in c) c.fontStretch = 'ultra-expanded';
    c.font = `900 ${172 * u}px Anybody, sans-serif`;
    const m = c.measureText('SAM').width, sc = iw / m;
    c.save(); c.translate(28 * u, 822 * u); c.scale(sc, 1); c.fillText('SAM', 0, 0); c.restore();
    if ('fontStretch' in c) c.fontStretch = 'normal';
    c.font = `600 ${36 * u}px "Instrument Sans", sans-serif`; c.fillText('Creative Developer', 30 * u, 890 * u); c.fillText('& AI Operator', 30 * u, 934 * u);
    c.fillStyle = '#d21226'; c.fillRect(28 * u, 968 * u, iw, 26 * u);
    this.texture.needsUpdate = true;
  }
  update(t, dt, gust) {
    if (!this.group.visible) return;
    const steps = 3, h = dt / steps;
    for (let i = 0; i < steps; i++) {
      if (this.drag) { this.v.addScaledVector(this.p, -260 * h).addScaledVector(this.drag, 260 * h).multiplyScalar(Math.exp(-h * 18)); }
      else { this.v.y -= 16 * h; this.v.x += (Math.sin(t * 0.7) * 0.35 + gust * 3) * h; this.v.multiplyScalar(Math.exp(-h * 0.9)); }
      this.p.addScaledVector(this.v, h);
      // tali: jarak ke poros tidak boleh melebihi panjang rantai
      const dx = this.p.x - this.pivot.x, dy = this.p.y - this.pivot.y, dz = this.p.z - this.pivot.z, d = Math.hypot(dx, dy, dz);
      if (d > this.len) {
        const nx = dx / d, ny = dy / d, nz = dz / d, e = d - this.len, vn = this.v.x * nx + this.v.y * ny + this.v.z * nz;
        this.p.x -= nx * e; this.p.y -= ny * e; this.p.z -= nz * e;
        if (vn > 0) { this.v.x -= nx * vn * 1.12; this.v.y -= ny * vn * 1.12; this.v.z -= nz * vn * 1.12; }
      }
      const want = Math.atan2(this.p.x - this.pivot.x, this.pivot.y - this.p.y) + this.v.x * 0.035;
      this.rollV += ((want - this.roll) * 70 - this.rollV * 7) * h; this.roll += this.rollV * h;
      this.yawV += ((Math.sin(t * 0.55) * 0.3 + this.v.x * 0.22 - this.yaw) * 14 - this.yawV * 2.6) * h; this.yaw += this.yawV * h;
    }
    this.group.position.copy(this.p); this.group.rotation.set(0, this.yaw, this.roll, 'ZYX');
  }
  dispose() { this.trash.forEach((x) => x.dispose()); this.canvas.width = this.canvas.height = 0; }
}

/* ---------- pasca-proses: depth of field dan bloom, hanya untuk kualitas tinggi ---------- */
const VERT = 'varying vec2 vUv; void main(){ vUv = uv; gl_Position = vec4(position.xy,0.,1.); }';
export class Post {
  constructor(renderer, w, h) {
    this.r = renderer;
    this.full = new WebGLRenderTarget(w, h, { type: HalfFloatType, samples: 4, depthTexture: new DepthTexture(w, h, UnsignedIntType) });
    const small = () => new WebGLRenderTarget(1, 1, { type: HalfFloatType, minFilter: LinearFilter, magFilter: LinearFilter, depthBuffer: false });
    this.dofA = small(); this.dofB = small(); this.blA = small(); this.blB = small();
    this.cam = new OrthographicCamera(-1, 1, 1, -1, 0, 1); this.scene = new Scene();
    this.quad = new Mesh(new PlaneGeometry(2, 2)); this.quad.frustumCulled = false; this.scene.add(this.quad);
    const base = { depthTest: false, depthWrite: false, blending: NoBlending, vertexShader: VERT };
    const lens = 'uniform sampler2D tDepth; uniform vec2 uNF; uniform float uFocus,uRange; float coc(vec2 uv){ float d=texture2D(tDepth,uv).r; float z=uNF.x*uNF.y/(uNF.y-d*(uNF.y-uNF.x)); return clamp(abs(z-uFocus)/uRange-.35,0.,1.)*step(d,.99999); }';
    this.lens = { tDepth: { value: this.full.depthTexture }, uNF: { value: new Vector2(0.1, 60) }, uFocus: { value: 10 }, uRange: { value: 3.4 } };
    this.pick = new ShaderMaterial({ ...base, toneMapped: false, uniforms: { ...this.lens, tScene: { value: this.full.texture }, uMode: { value: 0 }, uStep: { value: new Vector2() } },
      fragmentShader: `${lens} uniform sampler2D tScene; uniform float uMode; uniform vec2 uStep; varying vec2 vUv;
        void main(){ vec4 s=vec4(0.); for(int i=0;i<4;i++){ vec2 u=vUv+uStep*(vec2(float(i-(i/2)*2),float(i/2))-.5); vec4 c=min(texture2D(tScene,u),vec4(14.)); s+= uMode<.5 ? c*coc(u) : vec4(max(c.rgb-1.05,0.),0.); } gl_FragColor=s*.25; }` });
    this.blur = new ShaderMaterial({ ...base, toneMapped: false, uniforms: { t: { value: null }, uDir: { value: new Vector2() } },
      fragmentShader: `uniform sampler2D t; uniform vec2 uDir; varying vec2 vUv;
        void main(){ vec4 s=texture2D(t,vUv)*.1964; vec2 a=uDir*1.411,b=uDir*3.294,c=uDir*5.176;
          s+=(texture2D(t,vUv+a)+texture2D(t,vUv-a))*.2969*.98; s+=(texture2D(t,vUv+b)+texture2D(t,vUv-b))*.0944; s+=(texture2D(t,vUv+c)+texture2D(t,vUv-c))*.0104; gl_FragColor=s; }` });
    this.mix = new ShaderMaterial({ ...base, uniforms: { ...this.lens, tScene: { value: this.full.texture }, tDof: { value: this.dofA.texture }, tBloom: { value: this.blA.texture }, uBloom: { value: 0.8 }, uShift: { value: 0 } },
      fragmentShader: `${lens} uniform sampler2D tScene,tDof,tBloom; uniform float uBloom,uShift; varying vec2 vUv;
        void main(){ vec2 e=(vUv-.5); vec2 o=e*dot(e,e)*uShift; float k=1.-coc(vUv);
          vec4 c=texture2D(tScene,vUv); c.r=texture2D(tScene,vUv+o).r; c.b=texture2D(tScene,vUv-o).b; c*=k; c+=texture2D(tDof,vUv);
          vec3 b=texture2D(tBloom,vUv).rgb*uBloom; c.rgb+=b; float a=clamp(max(c.a,max(b.r,max(b.g,b.b))),0.,1.);
          gl_FragColor=vec4(c.rgb/max(a,1e-3),a);
          #include <tonemapping_fragment>
          #include <colorspace_fragment>
          gl_FragColor.rgb*=a; }` });
    this.setSize(w, h);
  }
  setSize(w, h) {
    this.full.setSize(w, h); const a = Math.max(1, w >> 2), b = Math.max(1, h >> 2);
    for (const t of [this.dofA, this.dofB, this.blA, this.blB]) t.setSize(a, b);
    this.px = new Vector2(1 / a, 1 / b); this.pick.uniforms.uStep.value.set(2 / w, 2 / h);
  }
  pass(mat, target) { this.quad.material = mat; this.r.setRenderTarget(target); this.r.render(this.scene, this.cam); }
  soften(from, a, b, radius) {
    const u = this.blur.uniforms;
    u.t.value = from.texture; u.uDir.value.set(this.px.x * radius, 0); this.pass(this.blur, b);
    u.t.value = b.texture; u.uDir.value.set(0, this.px.y * radius); this.pass(this.blur, a);
  }
  render(scene, camera, focus, bloom, shift) {
    this.lens.uFocus.value = focus; this.lens.uNF.value.set(camera.near, camera.far); this.mix.uniforms.uBloom.value = bloom; this.mix.uniforms.uShift.value = shift;
    this.r.setRenderTarget(this.full); this.r.clear(); this.r.render(scene, camera);
    this.pick.uniforms.uMode.value = 0; this.pass(this.pick, this.dofA); this.soften(this.dofA, this.dofA, this.dofB, 1);
    this.pick.uniforms.uMode.value = 1; this.pass(this.pick, this.blA); this.soften(this.blA, this.blA, this.blB, 1.2); this.soften(this.blA, this.blA, this.blB, 2.6);
    this.pass(this.mix, null);
  }
  dispose() { for (const t of [this.full, this.dofA, this.dofB, this.blA, this.blB]) t.dispose(); this.full.depthTexture?.dispose(); for (const m of [this.pick, this.blur, this.mix]) m.dispose(); this.quad.geometry.dispose(); }
}
