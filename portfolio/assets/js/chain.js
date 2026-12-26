// Rantai: benang merah halaman. Mata rantai berjalan di sepanjang kurva, ditarik oleh scroll.
import { InstancedMesh, MeshStandardMaterial, TubeGeometry, Curve, Vector3, Matrix4, DynamicDrawUsage, Color } from '../vendor/three.min.js';

// bentuk stadion: dua sisi lurus dan dua setengah lingkaran
class Link extends Curve {
  constructor(a = 0.44, R = 0.42) { super(); this.a = a; this.R = R; }
  getPoint(t, out = new Vector3()) {
    const { a, R } = this, arc = Math.PI * R, len = 4 * a + 2 * arc;
    let d = ((t % 1) + 1) % 1 * len;
    if (d < 2 * a) return out.set(-a + d, R, 0);
    d -= 2 * a;
    if (d < arc) { const g = Math.PI / 2 - d / R; return out.set(a + Math.cos(g) * R, Math.sin(g) * R, 0); }
    d -= arc;
    if (d < 2 * a) return out.set(a - d, -R, 0);
    d -= 2 * a; const g = -Math.PI / 2 - d / R;
    return out.set(-a + Math.cos(g) * R, Math.sin(g) * R, 0);
  }
}
const WIRE = 0.165, PITCH = 2 * (0.44 + 0.42) - 2 * WIRE + 0.02;

export class Chains {
  constructor(max, tubular, radial) {
    this.max = max;
    this.geometry = new TubeGeometry(new Link(), tubular, WIRE, radial, true);
    this.material = new MeshStandardMaterial({ metalness: 1, roughness: 0.16, color: '#c9ccd4' });
    this.light = new Color('#cfd2da'); this.dark = new Color('#1b1b20');
    this.mesh = new InstancedMesh(this.geometry, this.material, max);
    this.mesh.instanceMatrix.setUsage(DynamicDrawUsage);
    this.mesh.frustumCulled = false;
    this.lines = []; this.offset = 0; this.tone = 0;
    this.X = new Vector3(); this.Y = new Vector3(); this.Z = new Vector3(); this.P = new Vector3(); this.M = new Matrix4();
  }

  addLine(share) {
    const line = { share, pts: [], goal: [], size: 0.16, sizeGoal: 0.16, flow: 1, flowGoal: 1, table: new Float32Array(97 * 4), n: 96 };
    this.lines.push(line); return line;
  }

  set(line, goal, size, instant) {
    line.goal = goal; line.sizeGoal = size;
    if (!line.pts.length || instant) { line.pts = goal.map((p) => p.slice()); line.size = size; }
  }

  update(t, dt, pointer, push, travel) {
    const e = 1 - Math.exp(-dt * 2.6), arr = this.mesh.instanceMatrix.array;
    let id = 0;
    this.tone += ((this.toneGoal || 0) - this.tone) * e;
    this.material.color.lerpColors(this.light, this.dark, this.tone);
    for (const L of this.lines) {
      L.size += (L.sizeGoal - L.size) * e; L.flow += (L.flowGoal - L.flow) * e;
      L.pts.forEach((p, i) => { for (let a = 0; a < 3; a++) p[a] += (L.goal[i][a] - p[a]) * (L.fast ? 1 : e); });
      const N = L.pts.length, T = L.table, n = L.n;
      // tabel panjang busur dari Catmull-Rom, dengan ayunan kecil dan dorongan pointer
      let acc = 0, px = 0, py = 0, pz = 0;
      for (let j = 0; j <= n; j++) {
        const u = j / n * (N - 1), i = Math.min(N - 2, Math.floor(u)), f = u - i, f2 = f * f, f3 = f2 * f;
        const a = L.pts[Math.max(0, i - 1)], b = L.pts[i], c = L.pts[i + 1], d = L.pts[Math.min(N - 1, i + 2)], o = j * 4;
        for (let k = 0; k < 3; k++) T[o + k] = 0.5 * (2 * b[k] + (c[k] - a[k]) * f + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * f2 + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * f3);
        const sway = Math.sin(Math.PI * j / n) * (L.still ? 0 : 1);
        T[o + 1] += (Math.sin(t * 0.8 + j * 0.09) * 0.06 + Math.sin(t * 1.7 + j * 0.21) * 0.018) * sway;
        T[o + 2] += Math.sin(t * 0.6 + j * 0.07) * 0.09 * sway;
        if (push > 0.01) {
          const dx = T[o] - pointer.x, dy = T[o + 1] - pointer.y, dd = Math.hypot(dx, dy);
          if (dd < 1.1) { const g = (1 - dd / 1.1) ** 2 * 0.34 * push * sway; T[o] += dx / (dd || 1) * g; T[o + 1] += dy / (dd || 1) * g; }
        }
        if (j) acc += Math.hypot(T[o] - px, T[o + 1] - py, T[o + 2] - pz);
        px = T[o]; py = T[o + 1]; pz = T[o + 2]; T[o + 3] = acc;
      }
      const step = PITCH * L.size, room = Math.floor(this.max * L.share), wrap = step * 2;
      const phase = ((travel * L.flow) % wrap + wrap) % wrap;
      const count = Math.min(room, Math.floor((acc + (L.flow > 0.02 ? wrap : 0)) / step));
      let seg = 1;
      for (let i = 0; i < count; i++) {
        const s = i * step - (L.flow > 0.02 ? phase : 0) + (L.lead || 0);
        if (s < 0 || s > acc) continue;
        const o = id++ * 16;
        while (seg < n && T[seg * 4 + 3] < s) seg++;
        const b = seg * 4, a = b - 4, f = (s - T[a + 3]) / (T[b + 3] - T[a + 3] || 1);
        this.P.set(T[a] + (T[b] - T[a]) * f, T[a + 1] + (T[b + 1] - T[a + 1]) * f, T[a + 2] + (T[b + 2] - T[a + 2]) * f);
        const a0 = Math.max(0, a - 4), b0 = Math.min(n * 4, b + 4);
        this.X.set(T[b0] - T[a0], T[b0 + 1] - T[a0 + 1], T[b0 + 2] - T[a0 + 2]).normalize();
        this.Z.set(0, 0, 1).addScaledVector(this.X, -this.X.z).normalize(); this.Y.crossVectors(this.Z, this.X);
        const roll = (i % 2 ? 1 : 0) * Math.PI / 2 + Math.PI / 5 + (L.still ? 0 : Math.sin(t * 0.5 + i * 0.35) * 0.16), cr = Math.cos(roll), sr = Math.sin(roll), S = L.size;
        const yx = this.Y.x * cr + this.Z.x * sr, yy = this.Y.y * cr + this.Z.y * sr, yz = this.Y.z * cr + this.Z.z * sr;
        const zx = this.Z.x * cr - this.Y.x * sr, zy = this.Z.y * cr - this.Y.y * sr, zz = this.Z.z * cr - this.Y.z * sr;
        arr[o] = this.X.x * S; arr[o + 1] = this.X.y * S; arr[o + 2] = this.X.z * S; arr[o + 3] = 0;
        arr[o + 4] = yx * S; arr[o + 5] = yy * S; arr[o + 6] = yz * S; arr[o + 7] = 0;
        arr[o + 8] = zx * S; arr[o + 9] = zy * S; arr[o + 10] = zz * S; arr[o + 11] = 0;
        arr[o + 12] = this.P.x; arr[o + 13] = this.P.y; arr[o + 14] = this.P.z; arr[o + 15] = 1;
      }
    }
    this.mesh.count = id;
    this.mesh.instanceMatrix.needsUpdate = true;
  }

  dispose() { this.geometry.dispose(); this.material.dispose(); this.mesh.dispose(); }
}
