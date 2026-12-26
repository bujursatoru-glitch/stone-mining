// Panggung WebGL. Satu kanvas tetap di belakang halaman; posisi objek mengikuti elemen [data-anchor] di HTML,
// jadi tata letaknya diatur dari CSS, bukan dari angka di sini.
import { WebGLRenderer, Scene, PerspectiveCamera, Group, Vector2, Vector3, Raycaster, DirectionalLight, ACESFilmicToneMapping } from '../vendor/three.min.js';
import { Swarm } from './swarm.js';
import { Chains } from './chain.js';
import { studio, Core, Dust, Badge, Post } from './parts.js';

export const TIERS = {
  high: { dpr: 1.75, post: true, cubes: 480, seg: 2, links: 142, tub: 36, rad: 10, core: [128, 96], dust: 420, tex: 1024, fps: 0 },
  mid: { dpr: 1.5, post: false, cubes: 380, seg: 2, links: 136, tub: 26, rad: 8, core: [96, 64], dust: 200, tex: 1024, fps: 0 },
  low: { dpr: 1, post: false, cubes: 230, seg: 1, links: 122, tub: 16, rad: 6, core: [64, 48], dust: 70, tex: 512, fps: 31 },
};
const DIST = 10, HALF = Math.tan((35 / 2) * Math.PI / 180) * DIST;
const clamp = (v, a, b) => Math.min(b, Math.max(a, v));
export const logoWidth = () => Math.min(innerWidth * 0.7, 680);

export class Stage {
  constructor(canvas, { tier = 'mid', still = false, onSlow } = {}) {
    this.canvas = canvas; this.tier = tier; this.T = TIERS[tier]; this.still = still; this.onSlow = onSlow;
    const T = this.T;
    this.r = new WebGLRenderer({ canvas, alpha: true, antialias: !T.post, powerPreference: tier === 'low' ? 'low-power' : 'high-performance' });
    this.r.toneMapping = ACESFilmicToneMapping; this.r.toneMappingExposure = 1.08; this.r.setClearColor(0, 0);
    this.scene = new Scene(); this.camera = new PerspectiveCamera(35, 1, 0.1, 60);
    this.env = studio(this.r); this.scene.environment = this.env.texture;
    const key = new DirectionalLight('#ffffff', 2.2); key.position.set(-4, 6, 6);
    const rim = new DirectionalLight('#ff1c35', 5); rim.position.set(6, -1, -2); this.scene.add(key, rim);

    this.rig = new Group(); this.spin = new Group(); this.rig.add(this.spin); this.scene.add(this.rig);
    this.swarm = new Swarm(T.cubes, T.seg); this.spin.add(this.swarm.mesh);
    this.core = new Core(...T.core); this.coreRig = new Group(); this.coreRig.add(this.core.mesh); this.spin.add(this.coreRig);
    this.chains = new Chains(T.links, T.tub, T.rad); this.scene.add(this.chains.mesh);
    this.A = this.chains.addLine(0.52); this.B = this.chains.addLine(0.48);
    this.dust = new Dust(T.dust); this.scene.add(this.dust.mesh);
    this.badge = new Badge(T.tex); this.scene.add(this.badge.group);
    this.post = T.post ? new Post(this.r, 4, 4) : null;

    this.t = 0; this.acc = 0; this.travel = 0; this.gust = 0; this.p = 0; this.index = 0; this.scale = 1;
    this.mouse = new Vector2(0, 0); this.look = new Vector2(0, 0); this.world = new Vector3(); this.push = 0; this.pushGoal = 0;
    this.ray = new Raycaster(); this.yaw = 0; this.pitch = 0;
    this.off = { x: 0, y: 0, s: 1 }; this.coreNow = { x: 0, y: 0, s: 0.001, open: 0 };
    this.anchors = {}; document.querySelectorAll('[data-anchor]').forEach((el) => { this.anchors[el.dataset.anchor] = el; });
    this.dpr = Math.min(devicePixelRatio || 1, T.dpr); this.slow = { n: 0, sum: 0, warm: 0 };
    this.resize();
    this.go('intro', { instant: true });
    this.lost = (e) => { e.preventDefault(); this.dead = true; };
    canvas.addEventListener('webglcontextlost', this.lost);
  }

  /* ---------- adegan ---------- */

  // spesifikasi tiap adegan: formasi kubus, jangkar DOM, ukuran relatif terhadap jangkar, sikap inti dan putaran
  static SCENES = {
    intro: { form: 'sam', span: 3.4, core: [0, 0, 0.001, 0], sway: 0.0 },
    closed: { form: 'shell', anchor: 'hero', span: 3.5, core: [0, 0, 0.9, 0], turn: 0.35, sway: 0.3 },
    hero: { form: 'ring', anchor: 'hero', span: 3.5, core: [0, 0, 0.82, 1], sway: 0.42, coreTurn: 0.32 },
    who: { form: 'question', anchor: 'who', span: 2.5, core: [0.1, -0.98, 0.5, 0], sway: 0.38 },
    about: { form: 'orbit', anchor: 'about', span: 4.4, core: [0, 0, 0.001, 0], sway: 0.1, tilt: 0.42 },
    skills: { form: null, anchor: 'skills', span: 2.75, core: [0, 0, 0.001, 0], sway: 0.46 },
    works: { form: 'stream', anchor: 'works', span: 6, core: [0, 0, 0.001, 0], sway: 0.04 },
    process: { form: null, anchor: 'process', span: 2.75, core: [0, 0, 0.001, 0], sway: 0.46, ink: 1 },
    contact: { form: 'drift', anchor: 'contact', span: 6, core: [0, 0, 0.001, 0], sway: 0.04 },
  };

  go(name, { form, instant = this.still, spread } = {}) {
    const S = Stage.SCENES[name], before = this.now && this.target();
    const changed = this.now !== name;
    this.now = name; this.S = S;
    if (changed && before && !instant) {
      const a = this.target();
      this.off.x += before.x - a.x; this.off.y += before.y - a.y; this.off.s *= before.s / a.s;
    } else if (instant) { this.off.x = this.off.y = 0; this.off.s = 1; }
    const f = form || S.form; if (f) this.swarm.go(f, { instant, spread });
    this.badge.group.visible = name === 'contact';
    if (name === 'contact' && changed) this.dropBadge = true;
    if (instant) { const c = S.core; Object.assign(this.coreNow, { x: c[0], y: c[1], s: c[2], open: c[3] }); this.placeChains(true); }
    this.dirty = true;
  }

  // titik tengah dan skala adegan dalam satuan dunia pada bidang z = 0
  target() {
    const el = this.anchors[this.S.anchor], k = 2 * HALF / this.h;
    if (!el) return { x: 0, y: 0, s: logoWidth() * k / this.S.span };
    const b = el.getBoundingClientRect();
    if (b.height > this.h * 1.5) return { x: 0, y: 0, s: Math.min(this.w, this.h) * k / this.S.span }; // jangkar lebih tinggi dari layar
    return { x: (b.left + b.width / 2 - this.w / 2) * k, y: (this.h / 2 - b.top - b.height / 2) * k, s: Math.min(b.width, b.height) * k / this.S.span };
  }

  toWorld(px, py, out) { const k = 2 * HALF / this.h; return out.set((px - this.w / 2) * k, (this.h / 2 - py) * k, 0); }

  placeChains(instant) {
    const W = HALF * this.w / this.h, H = HALF, port = this.w < this.h, u = Math.min(W * 0.115, Math.max(0.2, W * 0.0375)), n = this.now;
    const A = this.A, B = this.B, x = (v) => v * W, y = (v) => v * H;
    const set = (L, pts, size, dx = 0) => this.chains.set(L, pts.map((p) => [x(p[0]) + dx, y(p[1]), p[2]]), size, instant);
    const cx = this.goalX / W || 0, cy = this.goalY / H || 0;
    A.still = B.still = false; A.flowGoal = 1; B.flowGoal = -0.7; A.fast = false; A.lead = 0; this.chains.toneGoal = this.S.ink || 0;
    const heroA = [[-1.35, 0.72 + cy, 0.4], [-0.72, 0.52 + cy, 1.1], [cx - 0.1, cy + 0.06, 2.1], [cx + 0.34, cy - 0.3, 1.7], [0.86, cy - 0.22, 0.5], [1.4, cy - 0.5, -0.6]];
    const heroB = port ? [[-2, cy - 0.5, 1.2], [-1.15, cy - 0.4, 0.8], [cx - 0.3, cy - 0.2, -1.5], [cx + 0.3, cy + 0.22, -1.7], [1.05, cy + 0.42, -1.3], [2, cy + 0.6, -1]] : [[cx - 0.95, -1.45, 1.5], [cx - 0.62, cy - 0.72, 0.8], [cx - 0.28, cy - 0.28, -1.5], [cx + 0.24, cy + 0.34, -1.7], [0.82, 0.72, -1.3], [1.4, 1.25, -1]];
    const park = 2.9 * W + 2;
    const size = port ? u * 0.84 : u;
    if (n === 'intro' || n === 'closed') { set(A, heroA, size, -park); set(B, heroB, size * 0.92, park); return; }
    if (n === 'hero') { set(A, heroA, size); set(B, heroB, size * 0.92); return; }
    set(B, heroB, size * 0.92, park);
    if (n === 'who') set(A, [[-1.35, -0.55, 1.6], [-0.7, -0.92, 1.1], [0, -0.7, 0.2], [0.5, -0.92, -0.6], [0.92, -0.35, -1.4], [1.35, 0.4, -2.2]], size);
    if (n === 'about') set(A, port ? [[1.5, 1.4, -2.6], [0.9, 0.8, -2], [1.05, 0.2, -1.8], [0.8, -0.3, -1.6], [1.05, -0.9, -1.2], [0.7, -1.5, -0.6]] : [[0.1, 1.5, -2.6], [0.3, 0.8, -2], [0.02, 0.1, -1.7], [0.26, -0.5, -1.4], [-0.04, -1, -1], [0.2, -1.6, -0.4]], size);
    if (n === 'skills') set(A, port ? [[-1.5, 1.05, -1.5], [-0.8, 0.55, -1.6], [-0.2, 0.75, -1.9], [0.4, 0.35, -1.9], [0.9, 0.6, -1.4], [1.5, 0.2, -1]] : [[1.25, 1.4, -1.4], [0.86, 0.75, -1.2], [0.98, 0.1, -0.8], [0.84, -0.5, -0.2], [0.98, -1, 0.6], [0.8, -1.5, 1.4]], size);
    if (n === 'works') {
      if (port) this.chains.toneGoal = clamp(this.p * 6 - 0.3, 0, 1); // rantai gelap di balik teks supaya deskripsi tetap terbaca
      const w = (i) => Math.sin(i * 1.25 + this.p * 7) * 0.24 + (port ? 0 : 0.02);
      set(A, [-1.4, -0.82, -0.26, 0.28, 0.82, 1.4].map((v, i) => [v, w(i), Math.cos(i * 1.1 + this.p * 5) * 0.8 - 0.2]), size * 1.12);
    }
    if (n === 'process') {
      // rantai menjadi garis waktu: panjangnya mengikuti kemajuan tahap
      const el = this.anchors.rail, v = this._v ||= new Vector3();
      if (el) {
        const b = el.getBoundingClientRect(), end = b.left + b.width * this.p; this.toWorld(end, b.top + b.height / 2, v);
        const x0 = -1.15 * W, len = Math.max(0.01, v.x - x0);
        this.chains.set(A, [0, 0.2, 0.4, 0.6, 0.8, 1].map((f) => [x0 + len * f, v.y, 0]), Math.min(size * 0.72, b.height / 2 * (2 * HALF / this.h) / 0.62), instant);
        A.still = true; A.flowGoal = 0; A.fast = this.railOn > 0.98;
      }
    }
    if (n === 'contact') {
      const b = this.badge, q = b.p, pv = b.pivot;
      this.chains.set(A, [0, 0.2, 0.4, 0.6, 0.8, 1].map((f) => { const bow = Math.sin(f * Math.PI) * -b.v.x * 0.045; return [pv.x + (q.x - pv.x) * f + bow, pv.y + (q.y - pv.y) * f, pv.z + (q.z - pv.z) * f]; }), Math.min(size * 0.78, 0.135), instant);
      A.still = true; A.flowGoal = 0; A.fast = this.hang > 0.98;
    }
  }

  /* ---------- masukan ---------- */

  pointer(px, py, strength = 1) { this.mouse.set(px / this.w * 2 - 1, -(py / this.h) * 2 + 1); this.pushGoal = strength; this.touched = this.t; }
  release() { this.pushGoal = 0; }
  scrolled(delta) { if (this.still) return; this.travel += delta * 0.0042; this.gust = clamp(this.gust + delta * 0.0022, -1, 1); }
  overObject(px, py) {
    if (this.now !== 'hero' && this.now !== 'closed') return false;
    const el = this.anchors.hero.getBoundingClientRect(), r = Math.min(el.width, el.height) / 2;
    return Math.hypot(px - el.left - el.width / 2, py - el.top - el.height / 2) < r * 0.95;
  }
  burst() {
    this.swarm.burst(10); this.gust = 0.6;
    if (this.still) return;
    const next = this.now === 'hero' ? 'closed' : 'hero';
    if (this.now === 'hero' || this.now === 'closed') { this.go(next); clearTimeout(this._re); if (next === 'closed') this._re = setTimeout(() => this.now === 'closed' && this.go('hero'), 1700); }
  }
  grab(px, py) { if (px === null) { this.badge.drag = null; return; } this.badge.drag = this.toWorld(px, py, this.badge.drag || new Vector3()); this.badge.drag.y += 0.9 * this.badgeScale; this.badge.drag.z = 0.5; }

  resize() {
    this.w = this.canvas.clientWidth || innerWidth; this.h = this.canvas.clientHeight || innerHeight;
    this.camera.aspect = this.w / this.h; this.camera.updateProjectionMatrix();
    this.r.setPixelRatio(this.dpr); this.r.setSize(this.w, this.h, false);
    this.post?.setSize(Math.floor(this.w * this.dpr), Math.floor(this.h * this.dpr));
    const u = this.dust.uniforms; u.uPx.value = this.h * this.dpr / (2 * HALF) ; u.uMax.value = (this.tier === 'low' ? 26 : 74) * this.dpr;
    u.uBox.value.set(Math.max(7, 2.9 * HALF * this.camera.aspect), 2.7 * HALF, 11);
    this.dirty = true;
  }

  /* ---------- bingkai ---------- */

  frame(now, delta) {
    if (this.dead || this.paused) return;
    this.acc += Math.min(delta, 0.1);
    if (this.T.fps && this.acc < 1 / this.T.fps) return;
    const raw = this.acc, dt = Math.min(raw, 1 / 20); this.acc = 0;
    if (!this.still) this.t += dt;
    this.watch(raw);
    const t = this.t, S = this.S, e3 = 1 - Math.exp(-dt * 3.1), e5 = 1 - Math.exp(-dt * 5);

    // rig mengikuti jangkar; selisih dari adegan sebelumnya meluruh ke nol
    const g = this.target(), o = this.off, k = 1 - e3;
    o.x *= k; o.y *= k; o.s = 1 + (o.s - 1) * k;
    this.goalX = g.x; this.goalY = g.y;
    this.rig.position.set(g.x + o.x, g.y + o.y, 0); this.rig.scale.setScalar(Math.max(0.01, g.s * o.s));

    this.look.lerp(this.mouse, e3); this.push += (this.pushGoal - this.push) * e5; this.gust *= Math.exp(-dt * 2.4);
    if (S.turn) this.yaw += dt * S.turn; else { const near = Math.round(this.yaw / (Math.PI * 2)) * Math.PI * 2; this.yaw += (near - this.yaw) * e3; }
    const sway = S.sway || 0, breathe = Math.sin(t * 0.55) * 0.5;
    this.pitch += (((S.tilt || 0) - this.look.y * sway * 0.55 + Math.cos(t * 0.43) * sway * 0.16) - this.pitch) * e3;
    this.spin.rotation.set(this.pitch, this.yaw + this.look.x * sway * 0.9 + breathe * sway * 0.7, this.gust * 0.12);

    const c = this.coreNow, C = S.core;
    c.x += (C[0] - c.x) * e3; c.y += (C[1] - c.y) * e3; c.s += (C[2] - c.s) * e3; c.open += (C[3] - c.open) * e3;
    this.coreRig.position.set(c.x, c.y, 0); this.coreRig.scale.setScalar(c.s); this.core.mesh.visible = c.s > 0.01;
    if (S.coreTurn) this.core.mesh.rotation.z += dt * S.coreTurn * 0.5; this.core.mesh.rotation.y = Math.sin(t * 0.4) * 0.5 * c.open;
    const cu = this.core.uniforms; cu.uOpen.value = c.open; cu.uTime.value = t; cu.uWave.value = 0.045 + Math.abs(this.gust) * 0.09 + this.push * 0.025;

    this.camera.position.set(this.look.x * 0.55, this.look.y * 0.34, DIST); this.camera.lookAt(0, 0, 0); this.camera.rotation.z += this.gust * 0.012;
    this.camera.updateMatrixWorld();
    this.ray.setFromCamera(this.mouse, this.camera);
    this.world.copy(this.ray.ray.direction).multiplyScalar(-this.ray.ray.origin.z / this.ray.ray.direction.z).add(this.ray.ray.origin);

    this.rig.updateMatrixWorld(true);
    this.swarm.travel = this.travel * 0.35;
    this.swarm.update(t, dt, this.ray.ray, this.now === 'intro' ? 0 : this.push);

    if (this.badge.group.visible) {
      const el = this.anchors.badge.getBoundingClientRect(), b = this.badge, v = this._b ||= new Vector3();
      this.toWorld(el.left + el.width / 2, el.top, v);
      const s = this.badgeScale = Math.min(el.height / 2.55, el.width / 1.62) * 2 * HALF / this.h;
      b.group.scale.setScalar(s); b.pivot.set(v.x, Math.max(HALF + 0.8, v.y + 1.2), 0.5); b.len = Math.max(0.6, b.pivot.y - v.y);
      if (this.dropBadge) { b.p.set(v.x + 0.45, b.pivot.y + 0.2, 0.5); b.v.set(0, 0, 0); this.dropBadge = false; if (this.still) b.p.set(v.x, v.y, 0.5); }
      if (this.still) { b.group.position.set(v.x, v.y, 0.5); b.p.copy(b.group.position); } else b.update(t, dt, this.gust);
    }
    this.hang = this.now === 'contact' ? (this.hang || 0) + (1 - (this.hang || 0)) * e3 : 0;
    this.railOn = this.now === 'process' ? (this.railOn || 0) + (1 - (this.railOn || 0)) * e3 : 0;
    this.placeChains(false);
    this.chains.update(t, dt, this.world, this.push, this.travel + t * 0.05);

    const u = this.dust.uniforms; u.uTime.value = t; u.uPointer.value.copy(this.world); u.uPush.value = this.push; u.uTravel.value.y = this.travel * 0.35; u.uInk.value += ((S.ink || 0) - u.uInk.value) * e3;
    this.scene.environmentRotation.set(this.look.y * 0.18, t * 0.06 + this.look.x * 0.35 + this.travel * 0.05, 0);

    if (this.post) this.post.render(this.scene, this.camera, DIST - 0.6, S.ink ? 0 : 0.6, 0.007);
    else this.r.render(this.scene, this.camera);
    this.drawn = (this.drawn || 0) + 1;
  }

  // bila perangkat kewalahan: turunkan resolusi, lalu lepas efek, lalu minta mode hemat
  watch(dt) {
    const s = this.slow;
    if ((s.warm += dt) < 2.5) return;
    s.sum += dt; if (++s.n < 75) return;
    const avg = s.sum / s.n; s.n = s.sum = 0;
    if (avg < (this.T.fps ? 1 / 24 : 1 / 44)) return;
    s.warm = 1;
    if (this.dpr > 0.85) { this.dpr = Math.max(0.8, this.dpr * 0.8); this.resize(); }
    else if (this.post) { this.post.dispose(); this.post = null; }
    else if (this.tier !== 'low') this.onSlow?.();
  }

  async warm() { try { await this.r.compileAsync(this.scene, this.camera); } catch { /* kompilasi terjadi di bingkai pertama */ } }

  dispose() {
    clearTimeout(this._re); this.dead = true;
    this.canvas.removeEventListener('webglcontextlost', this.lost);
    for (const x of [this.swarm, this.chains, this.core, this.dust, this.badge, this.post]) x?.dispose();
    this.env.dispose(); this.r.renderLists.dispose(); this.r.dispose(); this.r.forceContextLoss?.();
  }
}
