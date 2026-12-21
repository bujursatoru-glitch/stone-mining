// Held tools and props painted inside the character rig (so hands overlap the
// handle correctly and the swing arcs line up with the body per frame).
// Tool pose: { kind, tier, x, y (grip, anchor-relative), a (deg, grip -> head), len, head (deg override), tilt }
import { M } from './palettes.js';
import { shade } from '../color.js';

const D2R = Math.PI / 180;
export const TOOL_TIERS = {
  pickaxe: [
    { head: M.stone, handle: M.wood, bind: M.straw },
    { head: M.copper, handle: M.wood, bind: M.leather },
    { head: M.iron, handle: M.wood, bind: M.leather },
    { head: M.gold, handle: M.darkLeather, bind: M.gold },
    { head: M.mythril, handle: M.paleWood, bind: M.mythril, glow: '#a8fff0' },
    { head: M.eclipse, handle: M.ink, bind: M.gold, glow: '#e0b0ff', edge: M.gold },
  ],
  sword: [
    { blade: M.rust, guard: M.leather, grip: M.leather },
    { blade: M.copper, guard: M.copper, grip: M.leather },
    { blade: M.iron, guard: M.brass, grip: M.darkLeather },
    { blade: M.mythril, guard: M.gold, grip: M.ink, glow: '#a8fff0' },
    { blade: M.eclipse, guard: M.gold, grip: M.ink, glow: '#e0b0ff', edge: M.gold },
  ],
  hoe: [{ head: M.tin, handle: M.wood }, { head: M.copper, handle: M.wood }, { head: M.iron, handle: M.paleWood }],
  can: [{ body: M.tin, band: M.iron }, { body: M.copper, band: M.brass }, { body: M.iron, band: M.mythril }],
};

const P = (x, y, a, d) => [x + Math.cos(a) * d, y + Math.sin(a) * d];
const r = Math.round;

// Paint a tool into the rig as parts (z = call order). Returns points for post details.
export function paintTool(rig, t) {
  const a = t.a * D2R; const len = t.len ?? 10; const gx = t.x, gy = t.y;
  const out = { kind: t.kind, tier: t.tier | 0, pts: {} };
  const tiers = TOOL_TIERS[t.kind];
  const T = tiers ? tiers[Math.min(tiers.length - 1, t.tier | 0)] : null;
  if (t.kind === 'pickaxe' || t.kind === 'hoe') {
    const handle = rig.def(T.handle, { shape: 'tool_h', sh: null, edge: null });
    const [bx, by] = P(gx, gy, a, -2); const [ex, ey] = P(gx, gy, a, len);
    rig.line(handle, bx, by, ex, ey, 1);
    const ha = (t.head ?? (t.a + 90)) * D2R; const back = -1;
    const head = rig.def(T.head, { shape: 'tool_m', sh: null, edge: null });
    if (t.kind === 'pickaxe') {
      const fl = t.flat ? 0.45 : 1;   // foreshortened head (front/back views)
      const w = 4 * fl + 0.01;
      const c0 = P(ex, ey, a, 0.5);
      const L1 = P(c0[0], c0[1], ha, w), L2 = P(c0[0], c0[1], ha, -w);
      const T1 = P(L1[0], L1[1], a, back * 1.6), T2 = P(L2[0], L2[1], a, back * 1.6);
      const m1 = P(c0[0], c0[1], ha, w * 0.5), m2 = P(c0[0], c0[1], ha, -w * 0.5);
      rig.line(head, m2[0], m2[1], m1[0], m1[1], 1);
      rig.line(head, c0[0] - Math.cos(a) * 0, c0[1], c0[0], c0[1], 1);
      const c1 = P(c0[0], c0[1], a, 1);
      rig.line(head, P(c1[0], c1[1], ha, -w * 0.45)[0], P(c1[0], c1[1], ha, -w * 0.45)[1], P(c1[0], c1[1], ha, w * 0.45)[0], P(c1[0], c1[1], ha, w * 0.45)[1], 1);
      rig.line(head, m1[0], m1[1], T1[0], T1[1], 1); rig.line(head, m2[0], m2[1], T2[0], T2[1], 1);
      out.pts = { c: c0, t1: T1, t2: T2, m1, m2 };
      // binding wrap where head meets the handle
      const bind = rig.def(T.bind, { shape: 'tool_b', sh: null, edge: null });
      const bb = P(ex, ey, a, -1.5); rig.set(bind, r(bb[0]), r(bb[1]));
      if ((t.tier | 0) >= 3) { const bb2 = P(gx, gy, a, 2.5); rig.set(bind, r(bb2[0]), r(bb2[1])); }
    } else {
      // hoe: blade bent toward the ground on one side
      const fl = t.flat ? 0.6 : 1;
      const c0 = P(ex, ey, a, 0.3);
      const s1 = P(c0[0], c0[1], ha, 3.2 * fl);
      rig.line(head, c0[0], c0[1], s1[0], s1[1], 1);
      const s2 = P(s1[0], s1[1], a, -2.2); rig.line(head, s1[0], s1[1], s2[0], s2[1], 1);
      const s3 = P(c0[0], c0[1], ha, 1.8 * fl); const s4 = P(s3[0], s3[1], a, -1.6); rig.line(head, s3[0], s3[1], s4[0], s4[1], 1);
      out.pts = { c: c0, e: s2 };
    }
    out.pts.g = [gx, gy]; out.pts.end = [ex, ey];
  } else if (t.kind === 'sword') {
    const blade = rig.def(T.blade, { shape: 'tool_m', sh: null, edge: null });
    const guard = rig.def(T.guard, { shape: 'tool_g', sh: null, edge: null });
    const grip = rig.def(T.grip, { shape: 'tool_h', sh: null, edge: null });
    const [px, py] = P(gx, gy, a, -2); rig.line(grip, px, py, gx, gy, 1);
    const [b0x, b0y] = P(gx, gy, a, 2); const [b1x, b1y] = P(gx, gy, a, len);
    const pa = a + Math.PI / 2;
    // two-pixel blade: core line + parallel edge line (short of the tip)
    rig.line(blade, b0x, b0y, b1x, b1y, 1);
    const off = t.flat ? 0 : 1;
    if (off) { const e0 = P(b0x, b0y, pa, -1), e1 = P(b1x, b1y, a, -1.5); const e1b = P(e1[0], e1[1], pa, -1); rig.line(blade, e0[0], e0[1], e1b[0], e1b[1], 1); }
    const [cx, cy] = P(gx, gy, a, 1); const gw = t.flat ? 1.2 : 2.2;
    const g1 = P(cx, cy, pa, gw), g2 = P(cx, cy, pa, -gw); rig.line(guard, g1[0], g1[1], g2[0], g2[1], 1);
    rig.set(guard, r(px), r(py));
    out.pts = { g: [gx, gy], tip: [b1x, b1y], b0: [b0x, b0y], pa };
  } else if (t.kind === 'can') {
    // watering can: body box hanging below the grip, spout toward facing (dirX), tilt 0..2
    const body = rig.def(T.body, { shape: 'tool_m', sh: [1, 1], edge: null, rim: true });
    const band = rig.def(T.band, { shape: 'tool_m', sh: null, edge: null });
    const fx = t.fx ?? 1; const tilt = t.tilt | 0; const view = t.view || 's';
    if (view === 's') {
      const bx0 = gx - 3 * fx, by0 = gy + 1;
      // body leans forward when tilting
      const lean = tilt;
      rig.poly(body, [[bx0 - (fx < 0 ? 5 : 0), by0], [bx0 + (fx < 0 ? 1 : 6), by0], [bx0 + (fx < 0 ? 1 : 6), by0 + 5 - lean], [bx0 - (fx < 0 ? 5 : 0), by0 + 5]]);
      rig.line(band, bx0 - (fx < 0 ? 5 : 0), by0 + 1, bx0 + (fx < 0 ? 0 : 5), by0 + 1, 1);
      // handle arc over the top
      const hd = rig.def(T.band, { shape: 'tool_h', sh: null, edge: null });
      rig.line(hd, gx - 1 * fx, gy, gx + 1 * fx, gy, 1);
      // spout from the front-bottom going up/forward (tilt lowers it)
      const sx = bx0 + (fx > 0 ? 6 : -5), sy = by0 + 3;
      const ang = [-40, -5, 25][tilt] * D2R; const sa = fx > 0 ? ang : Math.PI - ang;
      const [ex, ey] = P(sx, sy, sa, 5); rig.line(body, sx, sy, ex, ey, 1);
      const rose = rig.def(T.band, { shape: 'tool_r', sh: null, edge: null }); rig.set(rose, r(ex), r(ey)); rig.set(rose, r(ex), r(ey) - 1);
      out.pts = { spout: [r(ex), r(ey)] };
    } else {
      // front/back: can seen end-on: body box + spout foreshortened
      const down = view === 'd';
      const bx0 = gx - 2, by0 = gy + 1;
      rig.rect(body, bx0, by0, 5, 5 - (tilt > 0 ? 1 : 0));
      rig.line(band, bx0, by0 + 1, bx0 + 4, by0 + 1, 1);
      const hd = rig.def(T.band, { shape: 'tool_h', sh: null, edge: null }); rig.line(hd, gx - 1, gy, gx + 1, gy, 1);
      const sx = bx0 + 2, sy = down ? by0 + 4 : by0;
      const len2 = [2, 3, 4][tilt]; const ex = sx + (down ? -1 : 1), ey = down ? sy + len2 : sy - len2;
      if (down) { rig.line(body, sx, sy, ex, ey, 1); const rose = rig.def(T.band, { shape: 'tool_r', sh: null, edge: null }); rig.set(rose, ex, ey); rig.set(rose, ex - 1, ey); }
      out.pts = { spout: [ex, ey] };
    }
  } else if (t.kind === 'hammer') {
    const handle = rig.def(M.wood, { shape: 'tool_h', sh: null, edge: null });
    const [ex, ey] = P(gx, gy, a, len); const [bx, by] = P(gx, gy, a, -1);
    rig.line(handle, bx, by, ex, ey, 1);
    const head = rig.def(M.iron, { shape: 'tool_m', sh: [1, 1], edge: null, rim: true });
    const pa = a + Math.PI / 2; const fl = t.flat ? 0.5 : 1;
    const h1 = P(ex, ey, pa, 2.5 * fl), h2 = P(ex, ey, pa, -2.5 * fl);
    rig.line(head, h1[0], h1[1], h2[0], h2[1], 2);
    out.pts = { h: [ex, ey] };
  } else if (t.kind === 'broom') {
    const handle = rig.def(M.paleWood, { shape: 'tool_h', sh: null, edge: null });
    const [ex, ey] = P(gx, gy, a, len); const [bx, by] = P(gx, gy, a, -4);
    rig.line(handle, bx, by, ex, ey, 1);
    const br = rig.def(M.straw, { shape: 'tool_m', sh: [1, 1], edge: null });
    const pa = a + Math.PI / 2;
    for (let i = -2; i <= 2; i++) { const s = P(ex, ey, pa, i * 0.9); const e = P(s[0], s[1], a + i * 0.12, 4 + (i & 1)); rig.line(br, s[0], s[1], e[0], e[1], 1); }
    const tie = rig.def(M.red, { shape: 'tool_b', sh: null, edge: null }); const tp = P(ex, ey, a, 0.5);
    rig.set(tie, r(tp[0]), r(tp[1])); rig.set(tie, r(tp[0]) + 1, r(tp[1]));
  } else if (t.kind === 'trowel') {
    const handle = rig.def(M.wood, { shape: 'tool_h', sh: null, edge: null });
    const [ex, ey] = P(gx, gy, a, 2); rig.line(handle, P(gx, gy, a, -1)[0], P(gx, gy, a, -1)[1], ex, ey, 1);
    const bl = rig.def(M.iron, { shape: 'tool_m', sh: null, edge: null, rim: true });
    const [tx, ty] = P(ex, ey, a, 3); rig.line(bl, ex, ey, tx, ty, 2);
  } else if (t.kind === 'spyglass') {
    const tube = rig.def(M.brass, { shape: 'tool_m', sh: [0, 1], edge: null, rim: true });
    const [ex, ey] = P(gx, gy, a, len); rig.line(tube, gx, gy, ex, ey, 2);
    const lens = rig.def(M.leather, { shape: 'tool_b', sh: null, edge: null }); const m = P(gx, gy, a, len * 0.45);
    rig.set(lens, r(m[0]), r(m[1])); rig.set(lens, r(m[0]), r(m[1]) + 1);
  } else if (t.kind === 'quill') {
    const q = rig.def(M.white, { shape: 'tool_h', sh: null, edge: null });
    const [ex, ey] = P(gx, gy, a, 4); rig.line(q, gx, gy, ex, ey, 1);
    const [fx, fy] = P(ex, ey, a, 1); rig.set(q, r(fx) + 1, r(fy));
  }
  return out;
}

// Post-resolve highlights & glints on tools (edge light, glow pixels).
export function toolDetails(rig, t, info) {
  if (!info) return;
  const tiers = TOOL_TIERS[t.kind];
  const T = tiers ? tiers[Math.min(tiers.length - 1, t.tier | 0)] : null;
  const p = info.pts;
  if ((t.kind === 'pickaxe') && p.c) {
    rig.dot(r(p.c[0]), r(p.c[1]), T.head.h, 'tool_m');
    rig.dot(r(p.m1[0]), r(p.m1[1]), T.head.l, 'tool_m');
    if (T.edge) { rig.dot(r(p.t1[0]), r(p.t1[1]), T.edge.l, 'tool_m'); rig.dot(r(p.t2[0]), r(p.t2[1]), T.edge.l, 'tool_m'); }
    if (T.glow) rig.dot(r(p.c[0]), r(p.c[1]), T.glow, 'tool_m');
    if ((t.tier | 0) === 0) { rig.dot(r(p.m2[0]), r(p.m2[1]), T.head.s, 'tool_m'); }
  }
  if (t.kind === 'sword' && p.tip) {
    // bright edge glint along the blade + tip spark
    const a = Math.atan2(p.tip[1] - p.b0[1], p.tip[0] - p.b0[0]);
    for (let d = 1; d < 7; d += 2) { const q = P(p.b0[0], p.b0[1], a, d); rig.dot(r(q[0]), r(q[1]), T.blade.h, 'tool_m'); }
    if (T.glow) { const q = P(p.b0[0], p.b0[1], a, 3); rig.dot(r(q[0]), r(q[1]), T.glow, 'tool_m'); }
    if ((t.tier | 0) === 0) { const q = P(p.b0[0], p.b0[1], a, 4); rig.dot(r(q[0]), r(q[1]), '#7a3a1e', 'tool_m'); }
    if (T.edge) { const q = P(p.b0[0], p.b0[1], a, 0); rig.dot(r(q[0]), r(q[1]), T.edge.h, 'tool_m'); }
  }
  if (t.kind === 'hoe' && p.c) rig.dot(r(p.c[0]), r(p.c[1]), T.head.h, 'tool_m');
}

// Motion smear (sword / pickaxe swing): solid light pixels along an arc behind the tool.
export function smear(rig, cx, cy, rad, a0, a1, color, color2) {
  // crescent: thin at the start, 2px in the middle/end, outer edge bright, inner edge tinted
  const n = Math.max(4, Math.round(Math.abs(a1 - a0) * D2R * rad));
  for (let i = 0; i <= n; i++) {
    const k = i / n; const a = (a0 + (a1 - a0) * k) * D2R;
    const x = r(cx + Math.cos(a) * rad), y = r(cy + Math.sin(a) * rad);
    const i0 = rig.idx(x, y); if (i0 < 0) continue;
    if (!rig.part[i0] || rig.isShape(x, y, 'tool_m')) rig.dot(x, y, k > 0.3 ? color : color2);
    if (k > 0.35 && k < 0.95) { const x2 = r(cx + Math.cos(a) * (rad - 1)), y2 = r(cy + Math.sin(a) * (rad - 1)); const i2 = rig.idx(x2, y2); if (i2 >= 0 && !rig.part[i2]) rig.dot(x2, y2, color2); }
  }
}
export const lighten = (c, k) => shade(c, k);
