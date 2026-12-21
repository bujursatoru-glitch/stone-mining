// Sprite-scale hair styles. Each style is parametric (cap, fringe, side locks,
// back length, tufts) so the front / side / back views stay consistent, plus
// style-specific extras (ponytail, buns, braid, twin tails) that carry the
// secondary motion (sway/bounce) of the pose.
// Head box: 14 x 13 skull at (H.x, H.y) (top-left). Columns c=0..13, rows r=0..12.

// Skull row spans (front/back view): start column for each row (row width = 14 - 2*start)
export const SKULL = [4, 2, 1, 0, 0, 0, 0, 0, 0, 0, 1, 2, 4];
// Side view skull (facing right): [start, end] per row (inclusive)
export const SKULL_S = [[4, 9], [2, 11], [1, 12], [0, 13], [0, 13], [0, 13], [0, 13], [0, 13], [0, 13], [0, 13], [1, 13], [2, 12], [4, 10]];

// fringe: rows of hair below the cap line per skull column (front view, c 0..13)
// sides: rows the side locks reach (skull row index), back: nape row (side/back view)
// tufts: extra pixels above the crown per column (-1..14 -> index 0..15)
export const STYLES = {
  short: {
    cap: 4, fringe: [5, 4, 2, 2, 3, 2, 1, 2, 3, 2, 2, 1, 3, 5], sides: 9, back: 10, flare: 0,
    tufts: [0, 0, 0, 0, 0, 1, 0, 0, 1, 2, 1, 0, 0, 0, 0, 0], sideFringe: [3, 2, 2, 1, 2],
  },
  spiky: {
    cap: 4, fringe: [5, 3, 1, 2, 3, 1, 3, 1, 3, 1, 2, 1, 3, 5], sides: 8, back: 10, flare: 0, spikySides: true,
    tufts: [0, 0, 1, 2, 0, 1, 3, 1, 0, 2, 3, 1, 0, 2, 1, 0], sideFringe: [3, 1, 2, 1, 2],
  },
  bob: {
    cap: 4, fringe: [6, 5, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 5, 6], sides: 12, back: 12, flare: 1,
    tufts: [0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0], sideFringe: [3, 2, 2, 2, 3],
  },
  ponytail: {
    cap: 4, fringe: [6, 4, 2, 2, 2, 1, 1, 2, 3, 3, 2, 2, 4, 5], sides: 10, back: 8, flare: 0, tail: 'pony',
    tufts: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], sideFringe: [3, 2, 2, 1, 1],
  },
  long: {
    cap: 4, fringe: [7, 6, 2, 2, 2, 3, 1, 1, 3, 2, 2, 2, 6, 7], sides: 16, back: 20, flare: 0, longBack: 9,
    tufts: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], sideFringe: [3, 2, 2, 2, 2],
  },
  twintails: {
    cap: 4, fringe: [5, 4, 2, 2, 2, 3, 2, 2, 3, 2, 2, 2, 4, 5], sides: 10, back: 9, flare: 0, tail: 'twin',
    tufts: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], sideFringe: [3, 2, 2, 2, 2],
  },
  braid: {
    cap: 4, fringe: [6, 5, 2, 2, 3, 2, 2, 1, 1, 2, 2, 1, 3, 4], sides: 10, back: 9, flare: 0, tail: 'braid',
    tufts: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], sideFringe: [3, 2, 2, 2, 1],
  },
  bun: {
    cap: 4, fringe: [5, 3, 2, 1, 2, 1, 1, 2, 1, 2, 1, 2, 3, 4], sides: 9, back: 8, flare: 0, tail: 'bun',
    tufts: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], sideFringe: [2, 2, 1, 2, 1],
  },
  tied: {
    cap: 4, fringe: [4, 3, 1, 1, 2, 1, 1, 2, 1, 1, 1, 1, 2, 3], sides: 9, back: 9, flare: 0, tail: 'low',
    tufts: [0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0], sideFringe: [2, 1, 2, 1, 1],
  },
  bald: { cap: -1, fringe: null, sides: 0, back: 0, flare: 0, bald: true, tufts: null },
};

// Paint the parts of the hair that sit BEHIND the head (long hair, tails behind).
export function hairBack(rig, spec, dir, H, pose, id) {
  const st = STYLES[spec.hairStyle] || STYLES.short; if (st.bald) return;
  const sw = pose.sway | 0, bo = pose.bounce | 0;
  const x0 = H.x, y0 = H.y;
  if (dir === 'd') {
    if (st.longBack) {
      // long curtain behind the shoulders
      for (let r = 6; r <= 6 + st.longBack + 4; r++) {
        const sway = r > 12 ? Math.round(sw * (r - 12) / 6) : 0;
        const w0 = r < 10 ? -1 : -2, w1 = r < 10 ? 14 : 15;
        for (let c = w0; c <= w1; c++) rig.set(id, x0 + c + sway, y0 + r + (r > 14 ? bo : 0));
      }
      // ragged tips
      const yb = y0 + 6 + st.longBack + 5 + bo;
      for (let c = -2; c <= 15; c += 2) rig.set(id, x0 + c + sw, yb);
    }
    if (st.flare) { rig.rect(id, x0 - 1, y0 + 7, 16, 6); }
    if (st.tail === 'pony') {
      // ponytail peeking behind the head (screen-right side), swinging
      const tx = x0 + 12 + sw, ty = y0 + 2;
      rig.stamp(id, ['.##.', '####', '####', '.###', '.###', '..##', '..##', '...#'], tx, ty + bo);
    }
    if (st.tail === 'twin') twinTails(rig, id, x0, y0, sw, bo, 'd');
    if (st.tail === 'low') { rig.rect(id, x0 + 3, y0 + 11, 8, 2); }
  } else if (dir === 's') {
    if (st.longBack) {
      for (let r = 4; r <= 6 + st.longBack + 4; r++) {
        const sway = r > 12 ? Math.round(sw * (r - 12) / 6) : 0;
        const c0 = r < 8 ? -1 : -2 - (r > 14 ? 1 : 0), c1 = r < 12 ? 8 : 6;
        for (let c = c0; c <= c1; c++) rig.set(id, x0 + c + sway, y0 + r + (r > 14 ? bo : 0));
      }
      const yb = y0 + 6 + st.longBack + 5 + bo;
      for (let c = -3; c <= 5; c += 2) rig.set(id, x0 + c + sw, yb);
    }
    if (st.tail === 'pony') {
      // high ponytail from the crown back, falling down behind
      const tx = x0 - 4 + sw, ty = y0 + 1 + bo;
      rig.stamp(id, ['..####', '.#####', '######', '#####.', '####..', '####..', '.###..', '.###..', '..##..', '..#...'], tx, ty);
    }
    if (st.tail === 'twin') twinTails(rig, id, x0, y0, sw, bo, 's');
    if (st.tail === 'braid') {
      // braid falls behind the shoulder
      braid(rig, id, x0 + 1 + sw, y0 + 10, 7, bo);
    }
    if (st.tail === 'low') rig.stamp(id, ['.###', '####', '###.', '##..', '#...'], x0 - 3 + sw, y0 + 8 + bo);

  } else {
    if (st.tail === 'twin') twinTails(rig, id, x0, y0, sw, bo, 'u');
  }
}

function bunPart(rig, spec) { return rig.def(spec.hair, { shape: 'bun', sh: [1, 1], edge: 'd', rim: true }); }
function twinTails(rig, id, x0, y0, sw, bo, dir) {
  const T = ['.###.', '#####', '#####', '.####', '.####', '..###', '..###', '...##', '...##', '....#'];
  if (dir === 'd' || dir === 'u') {
    rig.stamp(id, T, x0 - 4 - Math.max(0, -sw), y0 + 3 + bo, true);
    rig.stamp(id, T, x0 + 13 + Math.max(0, sw), y0 + 3 + bo, false);
  } else {
    rig.stamp(id, T, x0 - 4 + sw, y0 + 2 + bo, true);
  }
}
function braid(rig, id, x, y, n, bo) {
  for (let i = 0; i < n; i++) {
    const yy = y + i * 2 + (i > 1 ? bo : 0), xx = x + (i & 1);
    rig.rect(id, xx, yy, 3, 2);
  }
  rig.rect(id, x + (n & 1), y + n * 2 + bo, 2, 1);
}

// Cap + fringe + side locks (in FRONT of the face). Returns highlight helpers via rig marks.
export function hairFront(rig, spec, dir, H, pose, id) {
  const st = STYLES[spec.hairStyle] || STYLES.short;
  const x0 = H.x, y0 = H.y; const sw = pose.sway | 0, bo = pose.bounce | 0;
  if (st.bald) { baldFringe(rig, dir, x0, y0, id); return; }
  const cap = st.cap;
  if (dir === 'd' || dir === 'u') {
    // volume above the skull
    rig.rect(id, x0 + 4, y0 - 2, 6, 1); rig.rect(id, x0 + 2, y0 - 1, 10, 1);
    rig.rect(id, x0 + 1, y0, 12, 1); rig.rect(id, x0, y0 + 1, 14, 1);
    rig.rect(id, x0 - 1, y0 + 2, 16, cap - 1);
    if (st.tufts) for (let i = 0; i < 16; i++) for (let k = 1; k <= st.tufts[i]; k++) {
      const c = i - 1; const top = c < 2 || c > 11 ? y0 + 1 : c < 4 || c > 9 ? y0 - 1 : y0 - 2;
      rig.set(id, x0 + c, top - k);
    }
    if (dir === 'd') {
      // fringe
      for (let c = 0; c < 14; c++) for (let k = 1; k <= st.fringe[c]; k++) rig.set(id, x0 + c, y0 + cap + k);
      // side locks
      const sl = st.sides;
      for (let r = cap + 1; r <= sl; r++) {
        const out = st.flare && r >= sl - 2 ? 1 : 0;
        const jag = st.spikySides && r === sl ? 1 : 0;
        rig.rect(id, x0 - 1 - out + jag, y0 + r, 2 + out - jag, 1); rig.rect(id, x0 + 13, y0 + r, 2 + out - jag, 1);
      }
      if (st.spikySides) { rig.set(id, x0 - 2, y0 + 4); rig.set(id, x0 + 15, y0 + 5); rig.set(id, x0 - 2, y0 + 7); rig.set(id, x0 + 15, y0 + 8); }
      if (st.longBack) { for (let r = sl + 1; r <= sl + 3; r++) { rig.rect(id, x0 - 2 + sw, y0 + r + bo, 3, 1); rig.rect(id, x0 + 13 + sw, y0 + r + bo, 3, 1); } }
      if (st.tail === 'braid') braid(rig, id, x0 - 2 + Math.min(0, sw), y0 + 10, 6, bo);
      if (st.tail === 'bun') { const b = bunPart(rig, spec); rig.stamp(b, ['.####.', '######', '######', '.####.'], x0 + 4, y0 - 6); }
      if (st.tail === 'twin') { rig.rect(id, x0 - 2, y0 + 2, 2, 2); rig.rect(id, x0 + 14, y0 + 2, 2, 2); }
    } else {
      // back view: everything covered down to the nape
      for (let r = cap + 1; r <= st.back; r++) {
        const s = SKULL[Math.min(12, r)] || 0; const w = 14 - 2 * s;
        const c0 = r <= 9 ? -1 : s, c1 = r <= 9 ? 14 : s + w - 1;
        for (let c = c0; c <= c1; c++) rig.set(id, x0 + c, y0 + r);
      }
      // jagged nape: clumps ending in points
      if (!st.flare && !st.longBack) for (const c of [0, 2, 5, 8, 11, 13]) if (rig.at(x0 + c, y0 + st.back)) rig.set(id, x0 + c, y0 + st.back + 1);
      if (st.flare) rig.rect(id, x0 - 2, y0 + 10, 18, 3);
      if (st.longBack) {
        for (let r = 9; r <= 6 + st.longBack + 4; r++) {
          const sway = r > 12 ? Math.round(sw * (r - 12) / 6) : 0;
          const w0 = r < 13 ? -1 : -2, w1 = r < 13 ? 14 : 15;
          for (let c = w0; c <= w1; c++) rig.set(id, x0 + c + sway, y0 + r + (r > 14 ? bo : 0));
        }
        const yb = y0 + 6 + st.longBack + 5 + bo;
        for (let c = -2; c <= 15; c += 2) rig.set(id, x0 + c + sw, yb);
      }
      if (st.tail === 'pony') rig.stamp(id, ['.####.', '######', '######', '.####.', '.####.', '..###.', '..##..', '..##..', '...#..'], x0 + 4 + sw, y0 + 3 + bo);
      if (st.tail === 'braid') braid(rig, id, x0 + 12 + Math.max(0, sw), y0 + 10, 6, bo);
      if (st.tail === 'bun') { const b = bunPart(rig, spec); rig.stamp(b, ['.####.', '######', '######', '######', '.####.'], x0 + 4, y0 - 5); }
      if (st.tail === 'low') rig.stamp(id, ['.####.', '######', '.####.', '..##..', '..##..', '...#..'], x0 + 4 + sw, y0 + 9 + bo);
      if (st.tail === 'twin') { rig.rect(id, x0 - 2, y0 + 2, 2, 2); rig.rect(id, x0 + 14, y0 + 2, 2, 2); }
      if (st.spikySides) { rig.set(id, x0 - 2, y0 + 4); rig.set(id, x0 + 15, y0 + 5); rig.set(id, x0 + 2, y0 + 11); rig.set(id, x0 + 7, y0 + 11); rig.set(id, x0 + 11, y0 + 11); }
    }
  } else {
    // side view (facing right): volume
    rig.rect(id, x0 + 3, y0 - 2, 6, 1); rig.rect(id, x0 + 1, y0 - 1, 11, 1);
    rig.rect(id, x0, y0, 13, 1); rig.rect(id, x0 - 1, y0 + 1, 15, 1);
    rig.rect(id, x0 - 1, y0 + 2, 16, cap - 1);
    if (st.tufts) for (let i = 0; i < 16; i++) for (let k = 1; k <= st.tufts[i]; k++) {
      const c = i - 2; const top = c < 1 ? y0 + 1 : c < 3 || c > 8 ? y0 - 1 : y0 - 2;
      rig.set(id, x0 + c, top - k);
    }
    // back of the head covered to the nape
    for (let r = cap + 1; r <= st.back; r++) {
      const sk = SKULL_S[Math.min(12, r)]; const c0 = r <= 9 ? -1 : sk[0];
      const c1 = r <= 7 ? 8 : r <= 9 ? 7 : 6;
      for (let c = c0; c <= c1; c++) rig.set(id, x0 + c, y0 + r);
    }
    if (!st.flare && !st.longBack) for (const c of [0, 2, 4]) rig.set(id, x0 + c, y0 + st.back + 1);
    if (st.flare) { rig.rect(id, x0 - 2, y0 + 9, 9, 4); rig.rect(id, x0 + 7, y0 + 9, 2, 3); }
    if (st.spikySides) { rig.set(id, x0 - 2, y0 + 3); rig.set(id, x0 - 3, y0 + 6); rig.set(id, x0 - 2, y0 + 9); rig.set(id, x0, y0 + 11); rig.set(id, x0 + 3, y0 + 11); }
    // side lock in front of the ear
    for (let r = cap + 1; r <= Math.min(st.sides, 12); r++) rig.rect(id, x0 + 7, y0 + r, 2, 1);
    // fringe toward the face (columns 9..13 and beyond)
    const sf = st.sideFringe;
    for (let i = 0; i < 5; i++) for (let k = 1; k <= sf[i]; k++) rig.set(id, x0 + 9 + i, y0 + cap + k);
    rig.set(id, x0 + 14, y0 + 3); rig.set(id, x0 + 14, y0 + 4);
    if (st.longBack) for (let r = Math.min(st.sides, 12) + 1; r <= Math.min(st.sides, 12) + 4; r++) rig.rect(id, x0 + 6 + Math.round(sw / 2), y0 + r + bo, 3, 1);
    if (st.tail === 'bun') { const b = bunPart(rig, spec); rig.stamp(b, ['.####.', '######', '######', '.####.'], x0 + 1, y0 - 5); }
    if (st.tail === 'twin') { rig.rect(id, x0 - 2, y0 + 2, 3, 2); }
  }
}

function baldFringe(rig, dir, x0, y0, id) {
  // horseshoe of hair around the back/sides (under a hat it peeks out)
  if (dir === 'd') { rig.rect(id, x0 - 1, y0 + 6, 2, 3); rig.rect(id, x0 + 13, y0 + 6, 2, 3); }
  else if (dir === 's') { rig.rect(id, x0 - 1, y0 + 5, 6, 4); rig.rect(id, x0, y0 + 9, 4, 1); }
  else { rig.rect(id, x0 - 1, y0 + 5, 16, 4); rig.rect(id, x0 + 1, y0 + 9, 12, 1); }
}

// Highlights and strands painted after resolve (post pass), on the hair shape only.
export function hairShine(rig, spec, dir, H) {
  const st = STYLES[spec.hairStyle] || STYLES.short; if (st.bald) return;
  const r = spec.hair; const x0 = H.x, y0 = H.y; const cap = st.cap;
  const dot = (x, y, c) => rig.dot(x, y, c, 'hair');
  if (dir === 'd') {
    // angel ring: arc across the crown, strongest top-left
    for (const [c, rr, t] of [[1, 2, 'l'], [2, 1, 'l'], [3, 1, 'h'], [4, 0, 'h'], [5, 0, 'l'], [6, 0, 'l'], [7, 0, 'l'], [9, 0, 'l'], [10, 1, 'l'], [12, 2, 's']]) dot(x0 + c, y0 + rr, r[t]);
    // clumps: strand line up from every valley, light above every point
    const L = st.fringe;
    for (let c = 1; c < 13; c++) {
      const l = L[c], lp = L[c - 1], ln = L[c + 1];
      if (l < lp && l <= ln) { dot(x0 + c, y0 + cap + l, r.s); dot(x0 + c, y0 + cap + l - 1, r.s); if (l >= 2) dot(x0 + c, y0 + cap + l - 2, r.s); }
      if (l > lp && l >= ln && l >= 2) dot(x0 + c, y0 + cap + l - 2, r.l);
    }
    // side locks: inner shadow line
    for (let rr = cap + 2; rr <= Math.min(st.sides, cap + 6); rr++) { dot(x0, y0 + rr, r.s); dot(x0 + 13, y0 + rr, r.d); }
  } else if (dir === 's') {
    for (const [c, rr, t] of [[2, 1, 'l'], [3, 0, 'l'], [4, 0, 'h'], [5, 0, 'h'], [6, 0, 'l'], [7, 1, 'l'], [9, 1, 'l']]) dot(x0 + c, y0 + rr, r[t]);
    // strands flowing back over the head
    dot(x0 + 1, y0 + 4, r.s); dot(x0 + 2, y0 + 5, r.s); dot(x0 + 0, y0 + 7, r.s); dot(x0 + 4, y0 + 6, r.s); dot(x0 + 5, y0 + 7, r.s);
    const L = st.sideFringe;
    for (let i = 1; i < 4; i++) if (L[i] < L[i - 1] && L[i] <= L[i + 1]) { dot(x0 + 9 + i, y0 + cap + L[i], r.s); dot(x0 + 9 + i, y0 + cap + L[i] - 1, r.s); }
  } else {
    for (const [c, rr, t] of [[2, 1, 'l'], [3, 1, 'l'], [4, 0, 'h'], [5, 0, 'h'], [6, 0, 'l'], [7, 0, 'l'], [9, 1, 'l'], [10, 1, 'l']]) dot(x0 + c, y0 + rr, r[t]);
    // clump shadows toward the nape
    const b = st.back;
    for (const c of [2, 6, 10]) { dot(x0 + c, y0 + b, r.s); dot(x0 + c, y0 + b - 1, r.s); }
    for (const c of [4, 8, 12]) dot(x0 + c, y0 + b - 2, r.l);
  }
}
