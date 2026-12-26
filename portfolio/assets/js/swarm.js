// Swarm: satu kumpulan kubus yang membangun semuanya. Logo, bola, tanda tanya, ikon skill, dan arus di galeri
// adalah kubus yang sama; yang berubah hanya titik tujuannya.
import { InstancedMesh, MeshStandardMaterial, RoundedBoxGeometry, DynamicDrawUsage, Color, Matrix4, Vector3, InstancedBufferAttribute } from '../vendor/three.min.js';
import { SAM, QUESTION, ICONS, STEPS, parse } from './shapes.js';

const TAU = Math.PI * 2;
const PALETTE = { '#': new Color('#d9dbe2'), r: new Color('#c40d1e'), k: new Color('#17171b'), dim: new Color('#6d6f78') };
const INK = { '#': new Color('#141417'), r: new Color('#f4f5f8'), k: new Color('#6d6f78') };
const rnd = (a, b) => a + Math.random() * (b - a);

// quaternion yang memutar sumbu +z ke arah (x,y,z), ditulis ke out[o..]
function faceTo(out, o, x, y, z) {
  const l = Math.hypot(x, y, z) || 1; x /= l; y /= l; z /= l;
  if (z < -0.9999) { out[o] = 1; out[o + 1] = out[o + 2] = out[o + 3] = 0; return; }
  const w = 1 + z, m = Math.hypot(-y, x, w);
  out[o] = -y / m; out[o + 1] = x / m; out[o + 2] = 0; out[o + 3] = w / m;
}

export class Swarm {
  constructor(count, segments) {
    this.n = count;
    this.geometry = new RoundedBoxGeometry(1, 1, 1, segments, 0.13);
    this.material = new MeshStandardMaterial({ metalness: 1, roughness: 0.2 });
    this.mesh = new InstancedMesh(this.geometry, this.material, count);
    this.mesh.instanceMatrix.setUsage(DynamicDrawUsage);
    this.mesh.instanceColor = new InstancedBufferAttribute(new Float32Array(count * 3), 3).setUsage(DynamicDrawUsage);
    this.mesh.frustumCulled = false;

    const F = (k) => new Float32Array(count * k);
    this.pos = F(3); this.vel = F(3); this.tgt = F(3);
    this.q = F(4); this.qt = F(4);
    this.s = F(1); this.st = F(1);
    this.col = F(3); this.ct = F(3);
    this.wait = F(1); this.k = F(1); this.seed = F(1); this.spin = F(1);
    this.next = null; this.form = null; this.settled = false;
    this.axis = F(3);
    for (let i = 0; i < count; i++) {
      this.k[i] = rnd(26, 52); this.seed[i] = Math.random(); this.q[i * 4 + 3] = this.qt[i * 4 + 3] = 1;
      const v = new Vector3().randomDirection(); this.axis.set([v.x, v.y, v.z], i * 3);
    }
    this.inv = new Matrix4(); this.ro = new Vector3(); this.rd = new Vector3();
    this.cache = {};
  }

  /* ---------- formasi ---------- */

  get(name) { return (this.cache[name] ||= this.build(name)); }

  build(name) {
    if (name === 'scatter') return this.scatter();
    if (name === 'shell') return this.shell();
    if (name === 'ring') return this.ring();
    if (name === 'stream') return this.stream();
    if (name === 'orbit') return this.orbit();
    if (name === 'drift') return this.drift();
    if (name === 'sam') return this.pixels(SAM, 3.4);
    if (name === 'question') return this.pixels(QUESTION, 2.5);
    return this.pixels(ICONS[name], 2.6, STEPS.includes(name) ? INK : PALETTE);
  }

  blank() {
    const n = this.n;
    return { p: new Float32Array(n * 3), q: new Float32Array(n * 4), s: new Float32Array(n), c: new Float32Array(n * 3), w: new Float32Array(n), dyn: null };
  }

  put(f, i, x, y, z, s, color, spin = 0) {
    f.p[i * 3] = x; f.p[i * 3 + 1] = y; f.p[i * 3 + 2] = z; f.s[i] = s; f.w[i] = spin;
    f.c[i * 3] = color.r; f.c[i * 3 + 1] = color.g; f.c[i * 3 + 2] = color.b;
    if (!f.q[i * 4 + 3] && !f.q[i * 4] && !f.q[i * 4 + 1]) f.q[i * 4 + 3] = 1;
  }

  // sisa kubus menjadi debu kecil yang mengorbit
  dust(f, from, r0, r1, flat = 1) {
    for (let i = from; i < this.n; i++) {
      const a = Math.random() * TAU, r = rnd(r0, r1), t = rnd(-1, 1) * flat;
      this.put(f, i, Math.cos(a) * r, t * r * 0.7, Math.sin(a) * r * 0.8, rnd(0.018, 0.055), Math.random() < 0.35 ? PALETTE.r : PALETTE.dim, rnd(0.3, 1.4));
    }
  }

  pixels(map, width, pal = PALETTE) {
    const { cells, w, h } = parse(map);
    const f = this.blank(), room = this.n * 0.92;
    const sub = cells.length * 4 <= room ? 2 : 1;
    const layers = Math.max(1, Math.min(3, Math.floor(room / (cells.length * sub * sub))));
    const cell = width / Math.max(w, h), u = cell / sub;
    const order = [...Array(this.n).keys()].sort(() => Math.random() - 0.5);
    let k = 0;
    for (const c of cells) for (let a = 0; a < sub; a++) for (let b = 0; b < sub; b++) for (let l = 0; l < layers; l++) {
      const i = order[k++];
      const x = c.x * cell + (a - (sub - 1) / 2) * u, y = c.y * cell + (b - (sub - 1) / 2) * u, z = (l - (layers - 1) / 2) * u;
      faceTo(f.q, i * 4, rnd(-0.07, 0.07), rnd(-0.07, 0.07), 1);
      this.put(f, i, x, y, c.c === 'k' ? z - u * 0.45 : z, u * 0.93, pal[c.c]);
    }
    // debu hanya memakai indeks yang belum terpakai
    const rest = order.slice(k);
    for (const i of rest) {
      const a = Math.random() * TAU, r = rnd(width * 0.62, width * 1.05);
      this.put(f, i, Math.cos(a) * r, rnd(-0.5, 0.5) * width * 0.8, Math.sin(a) * r * 0.7, rnd(0.018, 0.05), Math.random() < 0.35 ? PALETTE.r : pal === INK ? INK['#'] : PALETTE.dim, rnd(0.3, 1.4));
    }
    f.cell = cell; f.w0 = w;
    return f;
  }

  keyColor(i) { const r = ((i * 7919) % 97) / 97; return r < 0.44 ? PALETTE.k : r < 0.84 ? PALETTE.r : PALETTE['#']; }

  get big() { return Math.min(168, Math.floor(this.n * 0.7)); }

  shell() {
    const f = this.blank(), n = this.big, R = 1.45, rows = Math.round(Math.sqrt(n / 1.32));
    const lat = [...Array(rows)].map((_, r) => Math.PI * (r + 0.5) / rows);
    const total = lat.reduce((s, t) => s + Math.sin(t), 0);
    let i = 0;
    lat.forEach((t, r) => {
      const m = r === rows - 1 ? n - i : Math.min(n - i, Math.max(1, Math.round(n * Math.sin(t) / total)));
      for (let j = 0; j < m; j++, i++) {
        const a = TAU * (j + (r % 2) * 0.5) / m, x = Math.sin(t) * Math.cos(a), y = Math.cos(t), z = Math.sin(t) * Math.sin(a);
        faceTo(f.q, i * 4, x, y, z);
        this.put(f, i, x * R, y * R, z * R, 3.05 / Math.sqrt(n), this.keyColor(i));
      }
    });
    this.dust(f, n, 1.9, 3.4, 0.7);
    return f;
  }

  // cincin yang terus menggulung seperti cincin asap
  ring() {
    const f = this.blank(), n = this.big, tube = 5, around = Math.floor(n / tube), R = 1.42, r = 0.27, size = (TAU * R) / around * 0.98;
    for (let i = 0; i < n; i++) this.put(f, i, 0, 0, 0, i < around * tube ? size * rnd(0.86, 1) : 0.04, this.keyColor(i));
    this.dust(f, n, 1.9, 3.4, 0.7);
    const dust = f.p.slice();
    f.dyn = (i, t, p, q) => {
      const o = i * 3;
      if (i >= n) { orbit(i, t); return; }
      const j = i % around, k = Math.floor(i / around);
      const a = TAU * (j + (k % 2) * 0.5) / around + t * 0.07, b = TAU * k / tube + t * 0.42 + a * 2;
      const cb = Math.cos(b), sb = Math.sin(b), ca = Math.cos(a), sa = Math.sin(a), rr = R + r * cb;
      p[o] = ca * rr; p[o + 1] = sa * rr; p[o + 2] = r * sb;
      faceTo(q, i * 4, ca * cb, sa * cb, sb);
    };
    const orbit = (i, t) => {
      const o = i * 3, w = 0.05 + this.seed[i] * 0.07, c = Math.cos(t * w), s = Math.sin(t * w);
      this.tgt[o] = dust[o] * c - dust[o + 2] * s; this.tgt[o + 1] = dust[o + 1]; this.tgt[o + 2] = dust[o] * s + dust[o + 2] * c;
    };
    return f;
  }

  scatter() {
    const f = this.blank();
    for (let i = 0; i < this.n; i++) {
      const v = new Vector3().randomDirection().multiplyScalar(rnd(2.6, 6.5));
      this.put(f, i, v.x * 1.5, v.y, v.z * 0.7 - 0.5, i < this.big ? rnd(0.12, 0.3) : rnd(0.02, 0.06), this.keyColor(i), rnd(0.4, 1.6));
    }
    return f;
  }

  // arus horizontal di belakang galeri proyek
  stream() {
    const f = this.blank(), n = this.n, span = 15, base = [];
    for (let i = 0; i < n; i++) {
      const big = i % 6 === 0;
      base.push([Math.random() * span, rnd(-1, 1), rnd(-1.4, 0.6), rnd(0.1, 0.5)]);
      this.put(f, i, 0, 0, 0, big ? rnd(0.08, 0.22) : rnd(0.02, 0.06), i % 3 ? PALETTE['#'] : PALETTE.k, rnd(0.4, 1.8));
    }
    f.dyn = (i, t, p) => {
      const b = base[i], o = i * 3, x = ((b[0] - t * b[3] * 0.55 - this.travel * (0.5 + b[3])) % span + span) % span - span / 2;
      if (Math.abs(x - this.pos[o]) > span / 2) this.pos[o] = x;
      p[o] = x; p[o + 1] = b[1] * 2.1 + Math.sin(x * 0.6 + b[0]) * 0.35; p[o + 2] = b[2] * 1.4;
    };
    return f;
  }

  // sabuk asteroid tipis untuk bagian teks panjang
  orbit() {
    const f = this.blank(), n = this.n, base = [];
    for (let i = 0; i < n; i++) {
      const big = i % 5 === 0;
      base.push([Math.random() * TAU, rnd(1.5, 2.5), rnd(-0.16, 0.16), rnd(0.05, 0.12)]);
      this.put(f, i, 0, 0, 0, big ? rnd(0.07, 0.17) : rnd(0.018, 0.05), this.keyColor(i), rnd(0.3, 1.2));
    }
    f.dyn = (i, t, p) => {
      const b = base[i], a = b[0] + t * b[3], o = i * 3;
      p[o] = Math.cos(a) * b[1]; p[o + 1] = b[2]; p[o + 2] = Math.sin(a) * b[1];
    };
    return f;
  }

  // naik perlahan di belakang kartu nama
  drift() {
    const f = this.blank(), n = this.n, span = 7, base = [];
    for (let i = 0; i < n; i++) {
      const big = i % 7 === 0;
      base.push([rnd(-4.4, 4.4), Math.random() * span, rnd(-3, 0.4), rnd(0.06, 0.24)]);
      this.put(f, i, 0, 0, 0, big ? rnd(0.06, 0.18) : rnd(0.015, 0.045), i % 2 ? PALETTE.r : PALETTE.k, rnd(0.3, 1.2));
    }
    f.dyn = (i, t, p) => {
      const b = base[i], o = i * 3, y = (b[1] + t * b[3]) % span - span / 2;
      if (Math.abs(y - this.pos[o + 1]) > span / 2) this.pos[o + 1] = y;
      p[o] = b[0] + Math.sin(t * 0.3 + b[1]) * 0.15; p[o + 1] = y; p[o + 2] = b[2];
    };
    return f;
  }

  /* ---------- perpindahan ---------- */

  travel = 0;

  go(name, { instant = false, spread = 0.45 } = {}) {
    const f = this.get(name);
    if (f === this.form) return;
    this.form = f; this.name = name;
    for (let i = 0; i < this.n; i++) this.wait[i] = instant ? 0 : this.seed[i] * spread + 1e-4;
    if (instant) {
      for (let i = 0; i < this.n; i++) this.adopt(i, f);
      if (f.dyn) for (let i = 0; i < this.n; i++) f.dyn(i, 0, this.tgt, this.qt);
      this.pos.set(this.tgt); this.q.set(this.qt); this.s.set(this.st); this.col.set(this.ct); this.vel.fill(0);
    }
  }

  adopt(i, f) {
    for (let a = 0; a < 3; a++) { this.tgt[i * 3 + a] = f.p[i * 3 + a]; this.ct[i * 3 + a] = f.c[i * 3 + a]; }
    for (let a = 0; a < 4; a++) this.qt[i * 4 + a] = f.q[i * 4 + a];
    this.st[i] = f.s[i]; this.spin[i] = f.w[i];
  }

  // dorong semua kubus menjauh dari pusat, lalu pegas menariknya kembali
  burst(power = 9) {
    for (let i = 0; i < this.n; i++) {
      const o = i * 3, l = Math.hypot(this.pos[o], this.pos[o + 1], this.pos[o + 2]) || 1, f = power * rnd(0.5, 1.3) / l;
      this.vel[o] += this.pos[o] * f; this.vel[o + 1] += this.pos[o + 1] * f; this.vel[o + 2] += this.pos[o + 2] * f + rnd(0, 3);
    }
  }

  update(t, dt, ray, push) {
    const { pos, vel, tgt, q, qt, s, st, col, ct, wait, k, seed, spin, axis, form: f } = this;
    const m = this.mesh.instanceMatrix.array, c = this.mesh.instanceColor.array;
    this.inv.copy(this.mesh.matrixWorld).invert();
    const ro = this.ro.copy(ray.origin).applyMatrix4(this.inv), rd = this.rd.copy(ray.direction).transformDirection(this.inv);
    const rad = 0.75, ease = 1 - Math.exp(-dt * 7), easeC = 1 - Math.exp(-dt * 4.5);
    for (let i = 0; i < this.n; i++) {
      const o = i * 3, o4 = i * 4;
      if (wait[i] > 0 && (wait[i] -= dt) <= 0) this.adopt(i, f);
      if (wait[i] <= 0 && f.dyn) f.dyn(i, t, tgt, qt);
      // dorongan pointer: jarak kubus ke garis pandang kursor
      let ax = 0, ay = 0, az = 0;
      if (push > 0.01) {
        const px = pos[o] - ro.x, py = pos[o + 1] - ro.y, pz = pos[o + 2] - ro.z, d = px * rd.x + py * rd.y + pz * rd.z;
        const dx = px - rd.x * d, dy = py - rd.y * d, dz = pz - rd.z * d, l = Math.hypot(dx, dy, dz) || 1e-3;
        if (l < rad) { const g = (1 - l / rad) ** 2 * 62 * push / l; ax = dx * g; ay = dy * g; az = dz * g + (1 - l / rad) * 9 * push; }
      }
      const kk = k[i], damp = 7.4;
      for (let a = 0; a < 3; a++) {
        const e = o + a;
        vel[e] += ((tgt[e] - pos[e]) * kk - vel[e] * damp + (a === 0 ? ax : a === 1 ? ay : az)) * dt;
        pos[e] += vel[e] * dt;
        col[e] += (ct[e] - col[e]) * easeC; c[e] = col[e];
      }
      s[i] += (st[i] - s[i]) * easeC;
      // orientasi
      let x, y, z, w;
      if (spin[i]) {
        const h = (t * spin[i] + seed[i] * TAU) * 0.5, sn = Math.sin(h);
        x = axis[o] * sn; y = axis[o + 1] * sn; z = axis[o + 2] * sn; w = Math.cos(h);
      } else {
        x = qt[o4]; y = qt[o4 + 1]; z = qt[o4 + 2]; w = qt[o4 + 3];
        const v = Math.min(1.4, Math.hypot(vel[o], vel[o + 1], vel[o + 2]) * 0.16); // berguling selama terbang
        x += axis[o] * v; y += axis[o + 1] * v; z += axis[o + 2] * v;
      }
      const sign = x * q[o4] + y * q[o4 + 1] + z * q[o4 + 2] + w * q[o4 + 3] < 0 ? -1 : 1;
      x = q[o4] + (x * sign - q[o4]) * ease; y = q[o4 + 1] + (y * sign - q[o4 + 1]) * ease;
      z = q[o4 + 2] + (z * sign - q[o4 + 2]) * ease; w = q[o4 + 3] + (w * sign - q[o4 + 3]) * ease;
      const l = 1 / (Math.hypot(x, y, z, w) || 1); x *= l; y *= l; z *= l; w *= l;
      q[o4] = x; q[o4 + 1] = y; q[o4 + 2] = z; q[o4 + 3] = w;
      // matriks instance, ditulis langsung tanpa objek sementara
      const S = s[i], b = i * 16, x2 = x + x, y2 = y + y, z2 = z + z, xx = x * x2, xy = x * y2, xz = x * z2, yy = y * y2, yz = y * z2, zz = z * z2, wx = w * x2, wy = w * y2, wz = w * z2;
      m[b] = (1 - yy - zz) * S; m[b + 1] = (xy + wz) * S; m[b + 2] = (xz - wy) * S;
      m[b + 4] = (xy - wz) * S; m[b + 5] = (1 - xx - zz) * S; m[b + 6] = (yz + wx) * S;
      m[b + 8] = (xz + wy) * S; m[b + 9] = (yz - wx) * S; m[b + 10] = (1 - xx - yy) * S;
      m[b + 12] = pos[o]; m[b + 13] = pos[o + 1]; m[b + 14] = pos[o + 2]; m[b + 15] = 1;
    }
    this.mesh.instanceMatrix.needsUpdate = true; this.mesh.instanceColor.needsUpdate = true;
  }

  dispose() { this.geometry.dispose(); this.material.dispose(); this.mesh.dispose(); }
}
