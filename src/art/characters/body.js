// Chibi figure painter (24x32 class sprites, anchor = feet bottom-centre).
// paintFigure(rig, spec, dir, pose) paints one frame into rig.pc (resolved + details).
// dir: 'd' (front), 'u' (back), 's' (side, facing right).
// Pose: { by, bx, hx, hy, lift, sq, feet:[[dx,dy]x2], hands:[[dx,dy]x2] (R, L rel. to rest),
//         abs:[[x,y]|null x2], eyes, mouth, blush, sway, bounce, tool:{...,layer,grip}, item, fx, special }
import { hairBack, hairFront, hairShine, SKULL, SKULL_S, STYLES } from './hair.js';
import { M, INK, WHITE } from './palettes.js';
import { paintTool, toolDetails, smear } from './tools.js';
import { shade, mix } from '../color.js';

const EMPTY = [0, 0];
export function geom(spec, dir, pose) {
  const B = spec.build;
  const lift = pose.lift | 0, by = pose.by | 0, bx = pose.bx | 0;
  const th = B.th + (pose.sq | 0);
  const legTop = -(2 + B.leg) + by + lift;
  const shY = legTop - th;
  const H = { x: -7 + bx + (pose.hx | 0) + (dir === 's' ? B.hunch : 0), y: shY - 12 + (pose.hy | 0) + B.hunch };
  const tw = dir === 's' ? B.tw - 2 : B.tw;
  const tx0 = -tw / 2 + bx;
  let sR, sL;
  if (dir === 'd') { sR = [tx0 - 2, shY + 1]; sL = [tx0 + tw, shY + 1]; }
  else if (dir === 'u') { sR = [tx0 + tw, shY + 1]; sL = [tx0 - 2, shY + 1]; }
  else { sR = [-1 + bx + (B.tw > 10 ? 0 : 0), shY + 1]; sL = [-2 + bx, shY + 1]; }
  const rest = th - 3;
  const hands = pose.hands || [EMPTY, EMPTY];
  const hR = pose.abs && pose.abs[0] ? pose.abs[0] : [sR[0] + hands[0][0], sR[1] + rest + hands[0][1]];
  const hL = pose.abs && pose.abs[1] ? pose.abs[1] : [sL[0] + hands[1][0], sL[1] + rest + hands[1][1]];
  return { B, lift, by, bx, th, legTop, shY, H, tw, tx0, sR, sL, hR, hL };
}

// ---------- parts ----------
function legs(rig, spec, dir, g, pose) {
  const f = pose.feet || [EMPTY, EMPTY]; const lift = g.lift;
  const kneel = g.legTop > -3 + lift;      // crouched below the knee line
  const pantsR = spec.pants, shoeR = spec.shoes;
  const skinLeg = spec.shorts ? spec.skin : null;
  const leg = (x, top, bottom, back) => {
    const id = rig.def(pantsR, { shape: back ? 'legB' : 'pants', sh: [1, 0], edge: 'd' });
    if (bottom >= top) rig.rect(id, x, top, 3, bottom - top + 1);
    if (skinLeg && bottom - top >= 1) { const sk = rig.def(skinLeg, { shape: back ? 'legBs' : 'legs' + x, sh: [1, 0], edge: 'd' }); rig.rect(sk, x, top + 1, 3, bottom - top); }
    return id;
  };
  const shoe = (x, y, w, back) => { const id = rig.def(shoeR, { shape: back ? 'shoeB' : 'shoeF' + x, sh: [1, 1], edge: 'd' }); rig.rect(id, x, y, w, 1); rig.rect(id, x, y + 1, w, 1); rig.mark(x, y, 'l', id); return id; };
  if (dir === 's') {
    // far leg (L) then near leg (R)
    const L = f[1], R = f[0];
    const sL = -2 + L[0], sR = -2 + R[0];
    const yL = -2 + lift + L[1], yR = -2 + lift + R[1];
    if (kneel) {
      const k = rig.def(pantsR, { shape: 'legF', sh: [1, 1], edge: 'd' }); rig.rect(k, -3 + g.bx, g.legTop, 7, Math.max(2, -1 + lift - g.legTop + 1));
      shoe(-5 + g.bx, -2 + lift, 3, true);
      return;
    }
    const top = g.legTop;
    leg(sL - 0, top, yL - 1, true); shoe(sL, yL, 4, true);
    // hips
    const hp = rig.def(pantsR, { shape: 'pants', sh: [1, 0], edge: 'd' }); rig.rect(hp, -3 + g.bx, top, 6, 1);
    leg(sR, top, yR - 1, false); shoe(sR, yR, 4, false);
  } else {
    const R = f[0], L = f[1];
    const xR = dir === 'd' ? -4 : 1, xL = dir === 'd' ? 1 : -4;
    if (kneel) {
      const k = rig.def(pantsR, { shape: 'knees', sh: [1, 1], edge: 'd' });
      const y0 = g.legTop, h = Math.max(2, -1 + lift - y0 + 1);
      rig.rect(k, -6, y0, 5, h); rig.rect(k, 1, y0, 5, h);
      shoe(-5, -2 + lift, 3, true); shoe(2, -2 + lift, 3, true);
      return;
    }
    const top = g.legTop;
    const yR = -2 + lift + R[1], yL = -2 + lift + L[1];
    const hp = rig.def(pantsR, { shape: 'pants', sh: [1, 0], edge: 'd' }); rig.rect(hp, -4, top, 8, 1);
    leg(xR + R[0], top, yR - 1, false); leg(xL + L[0], top, yL - 1, false);
    shoe(xR + R[0], yR, 3, false); shoe(xL + L[0], yL, 3, false);
  }
}

function skirt(rig, spec, dir, g) {
  if (!spec.skirt && !(spec.coat)) return;
  const lift = g.lift;
  if (spec.skirt) {
    const id = rig.def(spec.skirt, { shape: 'skirt', sh: [1, 1], edge: 'd' });
    const top = g.legTop - 1, bot = Math.min(-3 + lift, top + 5);
    if (dir === 's') rig.poly(id, [[-4 + g.bx, top], [3 + g.bx, top], [5 + g.bx, bot + 1], [-5 + g.bx, bot + 1]]);
    else rig.poly(id, [[g.tx0, top], [g.tx0 + g.tw, top], [g.tx0 + g.tw + 1, bot + 1], [g.tx0 - 1, bot + 1]]);
  }
}

function coatHem(rig, spec, dir, g) {
  if (!spec.coat) return;
  const id = rig.def(spec.coat, { shape: 'coat', sh: [1, 1], edge: 'd' });
  const top = g.legTop - 1, bot = Math.min(-3 + g.lift, top + 3);
  if (dir === 'd') { rig.poly(id, [[g.tx0, top], [g.tx0 + 3, top], [g.tx0 + 3, bot + 1], [g.tx0 - 1, bot + 1]]); rig.poly(id, [[g.tx0 + g.tw - 3, top], [g.tx0 + g.tw, top], [g.tx0 + g.tw + 1, bot + 1], [g.tx0 + g.tw - 3, bot + 1]]); }
  else if (dir === 'u') rig.poly(id, [[g.tx0, top], [g.tx0 + g.tw, top], [g.tx0 + g.tw + 1, bot + 1], [g.tx0 - 1, bot + 1]]);
  else rig.poly(id, [[-4 + g.bx, top], [2 + g.bx, top], [2 + g.bx, bot + 1], [-6 + g.bx, bot + 1]]);
}

function torso(rig, spec, dir, g) {
  const shirt = rig.def(spec.shirt, { shape: 'torso', sh: [1, 0], edge: 'd', recv: { head: 1, hair: 1 } });
  const x0 = g.tx0, w = g.tw, y0 = g.shY, h = g.th;
  rig.rect(shirt, x0 + 1, y0, w - 2, 1); rig.rect(shirt, x0, y0 + 1, w, h - 1);
  if (dir === 's') { rig.set(shirt, x0 + w, y0 + 2); rig.set(shirt, x0 + w, y0 + 3); }   // chest
  // coat / vest panels
  const panel = spec.coat || spec.vest;
  if (panel) {
    const c = rig.def(panel, { shape: 'coatT', sh: [1, 0], edge: 'd', recv: { head: 1, hair: 1 } });
    if (dir === 'd') {
      rig.rect(c, x0 + 1, y0, 2, 1); rig.rect(c, x0, y0 + 1, 3, h - 1);
      rig.rect(c, x0 + w - 3, y0, 2, 1); rig.rect(c, x0 + w - 3, y0 + 1, 3, h - 1);
    } else if (dir === 'u') { rig.rect(c, x0 + 1, y0, w - 2, 1); rig.rect(c, x0, y0 + 1, w, h - 1); }
    else { rig.rect(c, x0 + 1, y0, w - 3, 1); rig.rect(c, x0, y0 + 1, w - 2, h - 1); }
  }
  if (spec.apron && dir !== 'u') {
    const a = rig.def(spec.apron, { shape: 'apron', sh: [1, 1], edge: 'd' });
    if (dir === 'd') { rig.rect(a, x0 + 2, y0 + 2, w - 4, h - 2); rig.rect(a, x0 + 1, g.legTop, w - 2, 3); }
    else { rig.rect(a, x0 + w - 2, y0 + 2, 3, h - 2); rig.rect(a, x0 + w - 2, g.legTop, 3, 3); }
  }
  // belt
  const belt = rig.def(spec.belt, { shape: 'belt', sh: null, edge: 'd' });
  rig.rect(belt, x0, g.legTop - 1, w, 1);
  if (spec.sash && dir !== 'u') { const s = rig.def(spec.sash, { shape: 'belt', sh: null, edge: 'd' }); rig.rect(s, x0, g.legTop - 1, w, 1); rig.rect(s, dir === 'd' ? x0 + w - 3 : x0, g.legTop, 2, 2); }
  return shirt;
}

function neckwear(rig, spec, dir, g, pose) {
  const y0 = g.shY; const sw = pose.sway | 0, bo = pose.bounce | 0;
  if (spec.hood) {
    const hd = rig.def(spec.shirt, { shape: 'hood', sh: [1, 1], edge: 'd' });
    if (dir === 'd') { rig.rect(hd, g.tx0 - 1, y0 - 1, g.tw + 2, 2); }
    else if (dir === 'u') { rig.rect(hd, g.tx0 + 1, y0 - 2, g.tw - 2, 4); rig.rect(hd, g.tx0 + 2, y0 + 2, g.tw - 4, 1); }
    else { rig.rect(hd, g.tx0 - 2, y0 - 2, 5, 4); rig.rect(hd, g.tx0 - 1, y0 + 2, 3, 1); }
  }
  if (!spec.scarf) return;
  const sc = rig.def(spec.accent, { shape: 'scarf', sh: [1, 1], edge: 'd', recv: { head: 1 } });
  if (dir === 'd') {
    rig.rect(sc, g.tx0, y0 - 1, g.tw, 2); rig.rect(sc, g.tx0 + 1, y0 + 1, g.tw - 2, 1);
  } else if (dir === 'u') {
    rig.rect(sc, g.tx0, y0 - 1, g.tw, 2);
  } else {
    rig.rect(sc, g.tx0, y0 - 1, g.tw, 2);
    // tail streams behind (left), a ribbon that lifts with speed
    const k = Math.min(0, sw);
    rig.rect(sc, g.tx0 - 2, y0 - 1 + bo, 2, 2);
    rig.rect(sc, g.tx0 - 3 + k, y0 + bo - (k < -1 ? 1 : 0), 2, 2);
    rig.set(sc, g.tx0 - 4 + k * 2, y0 + 1 + bo - (k < -1 ? 2 : 0));
  }
}

function scarfTail(rig, spec, dir, g, pose) {
  if (!spec.scarf || dir === 's') return;
  const sw = pose.sway | 0, bo = pose.bounce | 0; const y0 = g.shY;
  const sc = rig.def(spec.accent, { shape: 'scarfT', sh: [1, 1], edge: 'd' });
  const x = dir === 'd' ? g.tx0 - 1 : g.tx0 + g.tw - 1;
  rig.rect(sc, x, y0, 2, 2);                                   // knot on the right shoulder
  rig.rect(sc, x + (dir === 'd' ? -1 : 1) + Math.round(sw * 0.5), y0 + 2 + bo, 2, 2);
  rig.set(sc, x + (dir === 'd' ? -1 : 2) + sw, y0 + 4 + bo);
}

function strap(rig, spec, dir, g) {
  const st = spec.strap; const bag = spec.acc && spec.acc.satchel;
  if (st) {
    const id = rig.def(st, { shape: 'strap', sh: null, edge: 'd' });
    if (dir === 'd') rig.line(id, g.tx0 + 2, g.shY, g.tx0 + g.tw - 2, g.legTop - 2, 1);
    else if (dir === 'u') rig.line(id, g.tx0 + 2, g.shY, g.tx0 + g.tw - 2, g.legTop - 2, 1);
    else rig.line(id, g.tx0 + 3, g.shY, g.tx0 + 1, g.legTop - 2, 1);
  }
  if (bag) {
    const b = rig.def(bag, { shape: 'bag', sh: [1, 1], edge: 'd', rim: true });
    if (dir === 'd') rig.rect(b, g.tx0 + g.tw - 1, g.legTop - 3, 3, 3);
    else if (dir === 'u') rig.rect(b, g.tx0 - 2, g.legTop - 3, 3, 3);
    else rig.rect(b, g.tx0 - 2, g.legTop - 3, 3, 4);
  }
  if (spec.acc && spec.acc.pouch && dir !== 'u') { const p = rig.def(M.leather, { shape: 'bag', sh: [1, 1], edge: 'd' }); rig.rect(p, dir === 'd' ? g.tx0 + g.tw - 3 : g.tx0 + 3, g.legTop - 1, 2, 2); }
}

function head(rig, spec, dir, g) {
  const H = g.H;
  const id = rig.def(spec.skin, { shape: 'head', sh: [1, 1], edge: 's', recv: { hair: 1, hat: 1 } });
  if (dir === 's') {
    for (let r = 0; r < 13; r++) { const [a, b] = SKULL_S[r]; rig.rect(id, H.x + a, H.y + r, b - a + 1, 1); }
    const ear = rig.def(spec.skin, { shape: 'ear', sh: [1, 1], edge: 's' }); rig.rect(ear, H.x + 5, H.y + 7, 2, 2);
  } else {
    for (let r = 0; r < 13; r++) { const s = SKULL[r]; rig.rect(id, H.x + s, H.y + r, 14 - 2 * s, 1); }
    const ear = rig.def(spec.skin, { shape: 'ear', sh: [1, 1], edge: 's' });
    rig.rect(ear, H.x - 1, H.y + 7, 1, 2); rig.rect(ear, H.x + 14, H.y + 7, 1, 2);
  }
  return id;
}

function beard(rig, spec, dir, g) {
  if (!spec.acc.beard) return;
  const H = g.H; const id = rig.def(spec.hair, { shape: 'beard', sh: [1, 1], edge: 'd' });
  if (dir === 'd') {
    rig.rect(id, H.x + 1, H.y + 9, 12, 3); rig.rect(id, H.x + 2, H.y + 12, 10, 1); rig.rect(id, H.x + 4, H.y + 13, 6, 1); rig.rect(id, H.x + 5, H.y + 14, 4, 1);
    rig.erase(H.x + 6, H.y + 10); rig.erase(H.x + 7, H.y + 10);   // mouth gap filled after resolve
    rig.rect(id, H.x + 4, H.y + 9, 6, 1);
  } else if (dir === 's') {
    rig.rect(id, H.x + 6, H.y + 9, 8, 3); rig.rect(id, H.x + 7, H.y + 12, 6, 1); rig.rect(id, H.x + 8, H.y + 13, 4, 1); rig.rect(id, H.x + 5, H.y + 8, 2, 3);
  }
}

function headwear(rig, spec, dir, g, pose) {
  const H = g.H, A = spec.acc || {};
  const x0 = H.x, y0 = H.y;
  if (A.helmet) {
    const hm = rig.def(M.helmet, { shape: 'hat', sh: [1, 1], edge: 'd', rim: true });
    if (dir === 's') { rig.ellipse(hm, x0 + 6, y0 + 3, 7, 5); rig.rect(hm, x0 - 2, y0 + 5, 18, 2); }
    else { rig.ellipse(hm, x0 + 6.5, y0 + 3, 7.5, 5); rig.rect(hm, x0 - 2, y0 + 5, 18, 2); }
    for (let x = -4; x <= 18; x++) for (let y = 9; y <= 12; y++) if (rig.isShape(x0 + x, y0 + y - 13, 'hat') && y0 + y - 13 > y0 + 6) rig.erase(x0 + x, y0 + y - 13);
    if (dir !== 'u') { const lp = rig.def(M.lamp, { shape: 'lamp', sh: null, edge: null }); if (dir === 'd') rig.rect(lp, x0 + 6, y0 + 1, 2, 2); else rig.rect(lp, x0 + 13, y0 + 2, 2, 2); }
  }
  if (A.sunhat) {
    const hat = rig.def(M.straw, { shape: 'hat', sh: [1, 1], edge: 'd', rim: true });
    if (dir === 's') { rig.ellipse(hat, x0 + 6, y0 + 1, 6, 4); rig.rect(hat, x0 - 4, y0 + 3, 22, 2); rig.rect(hat, x0 - 3, y0 + 5, 20, 1); }
    else { rig.ellipse(hat, x0 + 6.5, y0 + 1, 6.5, 4); rig.rect(hat, x0 - 4, y0 + 3, 22, 2); rig.rect(hat, x0 - 3, y0 + 5, 20, 1); }
    const band = rig.def(M.blossom, { shape: 'hatband', sh: null, edge: null });
    rig.rect(band, x0 + 1, y0 + 2, 12, 1);
  }
  if (A.bandana) {
    const b = rig.def(A.bandana, { shape: 'bandana', sh: [1, 1], edge: 'd', rim: true });
    if (dir === 'd') { rig.rect(b, x0 + 1, y0 - 1, 12, 1); rig.rect(b, x0, y0, 14, 2); }
    else if (dir === 'u') { rig.rect(b, x0 + 1, y0 - 1, 12, 1); rig.rect(b, x0, y0, 14, 2); rig.rect(b, x0 + 5, y0 + 2, 4, 2); rig.set(b, x0 + 4 + (pose.sway | 0), y0 + 4); rig.set(b, x0 + 9 + (pose.sway | 0), y0 + 4); }
    else { rig.rect(b, x0 + 1, y0 - 1, 11, 1); rig.rect(b, x0, y0, 14, 2); rig.rect(b, x0 - 2 + (pose.sway | 0), y0 + 2, 3, 2); rig.set(b, x0 - 3 + (pose.sway | 0), y0 + 4); }
  }
  if (A.goggles) {
    const strapI = rig.def(M.darkLeather, { shape: 'gstrap', sh: null, edge: null });
    const lens = rig.def(M.glass, { shape: 'glens', sh: [1, 1], edge: null, rim: true });
    const rim = rig.def(M.brass, { shape: 'grim', sh: null, edge: null });
    if (dir === 'd') { rig.rect(strapI, x0 - 1, y0 + 3, 16, 1); rig.rect(rim, x0 + 2, y0 + 2, 4, 3); rig.rect(rim, x0 + 8, y0 + 2, 4, 3); rig.rect(lens, x0 + 3, y0 + 3, 2, 1); rig.rect(lens, x0 + 9, y0 + 3, 2, 1); }
    else if (dir === 'u') rig.rect(strapI, x0 - 1, y0 + 3, 16, 1);
    else { rig.rect(strapI, x0 - 1, y0 + 3, 12, 1); rig.rect(rim, x0 + 10, y0 + 2, 4, 3); rig.rect(lens, x0 + 11, y0 + 3, 2, 1); }
  }
}

function arm(rig, spec, dir, g, which, front) {
  // which: 0 = right (tool) arm, 1 = left
  const s = which === 0 ? g.sR : g.sL, h = which === 0 ? g.hR : g.hL;
  const sleeveR = spec.coat || spec.shirt;
  const name = 'arm' + which;
  const sl = rig.def(sleeveR, { shape: name, sh: [1, 0], edge: 'd' });
  rig.line(sl, s[0], s[1], h[0], h[1], 2);
  // rolled / short sleeves: skin forearm on the lower part of the arm
  if (spec.sleeves !== 'long') {
    const k = spec.sleeves === 'short' ? 0.45 : 0.6;
    const fx = Math.round(s[0] + (h[0] - s[0]) * k), fy = Math.round(s[1] + (h[1] - s[1]) * k);
    const fa = rig.def(spec.skin, { shape: name, sh: [1, 0], edge: 'd' });
    rig.line(fa, fx, fy, h[0], h[1], 2);
    if (spec.sleeves === 'rolled') { const cuff = rig.def(sleeveR, { shape: name + 'c', sh: null, edge: 'd' }); rig.rect(cuff, fx, fy, 2, 1); }
  }
  const handR = (spec.acc && spec.acc.gloves) || spec.skin;
  const hd = rig.def(handR, { shape: name + 'h', sh: [1, 1], edge: 'd', rim: true });
  rig.rect(hd, h[0], h[1], 2, 2);
  return hd;
}

// hands drawn on top (arms hidden behind the head when raised overhead)
function handsOnly(rig, spec, g, onlyR) {
  const handR = (spec.acc && spec.acc.gloves) || spec.skin;
  for (const [i, h] of [[0, g.hR], [1, g.hL]]) {
    if (onlyR && i === 1) continue;
    const hd = rig.def(handR, { shape: 'armh' + i, sh: [1, 1], edge: 'd', rim: true }); rig.rect(hd, h[0], h[1], 2, 2);
  }
}

// ---------- held items ----------
function item(rig, it, dir, g) {
  if (!it) return;
  const x = it.x, y = it.y;
  if (it.kind === 'food') {
    const rice = rig.def(M.rice, { shape: 'item', sh: [1, 1], edge: null, rim: true });
    const nori = rig.def(M.nori, { shape: 'item2', sh: null, edge: null });
    if (it.bitten) { rig.stamp(rice, ['.##', '###', '###'], x - 1, y - 1); } else rig.stamp(rice, ['.#.', '###', '###'], x - 1, y - 1);
    rig.rect(nori, x - 1, y + 1, 3, 1);
  } else if (it.kind === 'seed') {
    const s = rig.def(M.food, { shape: 'item', sh: null, edge: null }); rig.set(s, x, y); rig.set(s, x + 1, y + 1);
  } else if (it.kind === 'map') {
    const p = rig.def(M.paper, { shape: 'item', sh: [1, 1], edge: 'd' });
    const w = it.w || 8, h = it.h || 5; rig.rect(p, x, y, w, h);
  } else if (it.kind === 'book') {
    const c = rig.def(M.red, { shape: 'item', sh: [1, 1], edge: 'd' }); const p = rig.def(M.paper, { shape: 'item2', sh: [0, 1], edge: 'd' });
    rig.rect(c, x, y, 6, 4); rig.rect(p, x + 1, y, 4, 3);
  } else if (it.kind === 'gem') {
    const gm = rig.def(M.gem, { shape: 'item', sh: [1, 1], edge: null, rim: true }); rig.stamp(gm, ['.#.', '###', '.#.'], x - 1, y - 1);
  } else if (it.kind === 'cloth') {
    const c = rig.def(M.white, { shape: 'item2', sh: [1, 1], edge: 'd' }); rig.rect(c, x, y, 3, 2);
  }
}

// ---------- face details (post-resolve) ----------
function face(rig, spec, dir, g, pose) {
  if (dir === 'u') return;
  const H = g.H; const sk = spec.skin, er = spec.eye;
  const lash = mix(er.dark, INK, 0.55);
  const eyes = pose.eyes || 'open';
  const fd = (x, y, c) => rig.dot(x, y, c, 'head');
  const eye = (x, y, side) => {         // x,y = top-left of the 2x3 eye; side -1 left / +1 right (outer side)
    const ox = side < 0 ? x - 1 : x + 2;   // outer lash column
    switch (eyes) {
      case 'closed': fd(x, y + 2, lash); fd(x + 1, y + 2, lash); fd(ox, y + 1, lash); break;
      case 'half': fd(x, y + 1, lash); fd(x + 1, y + 1, lash); fd(x, y + 2, er.dark); fd(x + 1, y + 2, er.base); if (spec.lash) fd(ox, y + 1, lash); break;
      case 'happy': fd(x, y + 1, lash); fd(x + 1, y + 1, lash); fd(x - 1 + (side < 0 ? 0 : 0), y + 2, lash); fd(x + 2, y + 2, lash); break;
      case 'hurt': if (side < 0) { fd(x, y, lash); fd(x + 1, y + 1, lash); fd(x, y + 2, lash); } else { fd(x + 1, y, lash); fd(x, y + 1, lash); fd(x + 1, y + 2, lash); } break;
      case 'dizzy': fd(x, y, lash); fd(x + 1, y + 1, lash); fd(x, y + 2, lash); fd(x + 1, y, lash); fd(x + 1, y + 2, lash); break;
      case 'focus': fd(x, y + 1, lash); fd(x + 1, y + 1, lash); fd(side < 0 ? x + 2 : x - 1, y + 1, lash); fd(x, y + 2, er.dark); fd(x + 1, y + 2, WHITE); break;
      case 'wide':
        fd(x, y - 1, lash); fd(x + 1, y - 1, lash); fd(x, y, er.dark); fd(x + 1, y, WHITE); fd(x, y + 1, er.dark); fd(x + 1, y + 1, er.dark); fd(x, y + 2, er.light); fd(x + 1, y + 2, er.base); break;
      default:
        fd(x, y, lash); fd(x + 1, y, lash); if (spec.lash) fd(ox, y, lash);
        fd(x, y + 1, er.dark); fd(x + 1, y + 1, WHITE);
        fd(x, y + 2, er.light); fd(x + 1, y + 2, er.base);
    }
  };
  const blush = pose.blush || (eyes === 'happy' ? 2 : 1);
  const mouth = pose.mouth || 'none';
  const mDark = sk.o, mIn = '#a83a4a';
  if (dir === 'd') {
    eye(H.x + 2, H.y + 7, -1); eye(H.x + 10, H.y + 7, 1);
    if (blush) { fd(H.x + 1, H.y + 10, spec.blush); fd(H.x + 12, H.y + 10, spec.blush); if (blush > 1) { fd(H.x + 2, H.y + 10, spec.blush); fd(H.x + 11, H.y + 10, spec.blush); } }
    const mx = H.x + 6, my = H.y + 11;
    switch (mouth) {
      case 'smile': fd(mx, my, mDark); fd(mx + 1, my, mDark); fd(mx - 1, my - 1, sk.s); fd(mx + 2, my - 1, sk.s); break;
      case 'open': fd(mx, my, mDark); fd(mx + 1, my, mDark); fd(mx, my + 1, mIn); fd(mx + 1, my + 1, mIn); break;
      case 'o': fd(mx, my, mDark); fd(mx + 1, my, mDark); fd(mx, my + 1, mDark); fd(mx + 1, my + 1, mIn); break;
      case 'grit': fd(mx - 1, my, mDark); fd(mx, my, WHITE); fd(mx + 1, my, WHITE); fd(mx + 2, my, mDark); break;
      case 'chew': fd(mx, my, mDark); fd(mx + 1, my, sk.s); fd(H.x + 2, H.y + 10, sk.l); fd(H.x + 11, H.y + 10, sk.l); break;
      case 'frown': fd(mx, my, mDark); fd(mx + 1, my, mDark); fd(mx - 1, my + 1, sk.s); fd(mx + 2, my + 1, sk.s); break;
      case 'flat': fd(mx, my, sk.d); fd(mx + 1, my, sk.d); break;
      default: fd(mx, my, sk.d); fd(mx + 1, my, sk.s);
    }
    if (spec.acc && spec.acc.glasses) {
      const fr = '#cfc6e0';
      for (const ex of [H.x + 1, H.x + 9]) { rig.dot(ex, H.y + 6, fr); rig.dot(ex + 1, H.y + 6, fr); rig.dot(ex + 2, H.y + 6, fr); rig.dot(ex + 3, H.y + 6, fr); rig.dot(ex, H.y + 7, fr); rig.dot(ex + 3, H.y + 7, fr); rig.dot(ex, H.y + 8, fr); rig.dot(ex + 3, H.y + 8, fr); rig.dot(ex + 1, H.y + 9, fr); rig.dot(ex + 2, H.y + 9, fr); }
      rig.dot(H.x + 5, H.y + 7, fr); rig.dot(H.x + 6, H.y + 7, fr); rig.dot(H.x + 7, H.y + 7, fr); rig.dot(H.x + 8, H.y + 7, fr);
      rig.dot(H.x + 4, H.y + 7, '#e8f4ff'); rig.dot(H.x + 12, H.y + 7, '#e8f4ff');
    }
    if (spec.acc && spec.acc.beard) { rig.dot(H.x + 6, H.y + 10, '#8a3a40'); rig.dot(H.x + 7, H.y + 10, '#8a3a40'); }
  } else {
    eye(H.x + 10, H.y + 7, 1);
    if (blush) fd(H.x + 9, H.y + 10, spec.blush);
    const mx = H.x + 12, my = H.y + 11;
    switch (mouth) {
      case 'open': case 'o': fd(mx, my, mDark); fd(mx, my + 1, mIn); fd(mx + 1, my, mDark); break;
      case 'smile': fd(mx, my, mDark); fd(mx - 1, my - 1, sk.s); break;
      case 'grit': fd(mx, my, mDark); fd(mx + 1, my, WHITE); break;
      case 'chew': fd(mx, my, mDark); fd(H.x + 10, H.y + 10, sk.l); break;
      default: fd(mx, my, sk.d);
    }
    if (spec.acc && spec.acc.glasses) { const fr = '#cfc6e0'; for (const [a, b] of [[9, 6], [10, 6], [11, 6], [12, 6], [9, 7], [12, 7], [9, 8], [12, 8], [10, 9], [11, 9], [8, 7], [7, 7], [6, 7]]) rig.dot(H.x + a, H.y + b, fr); }
    if (spec.acc && spec.acc.earring) rig.dot(H.x + 6, H.y + 9, '#f2cd4c');
  }
  if (dir === 'd' && spec.acc && spec.acc.earring) { rig.dot(H.x - 1, H.y + 9, '#f2cd4c'); }
}

// ---------- detail pass (cloth folds, buttons, buckle, highlights) ----------
function clothDetails(rig, spec, dir, g) {
  const s = spec.shirt; const x0 = g.tx0, w = g.tw, y0 = g.shY;
  if (dir === 'd') {
    // collar
    if (spec.collar === 'v') { rig.dot(x0 + w / 2 - 1, y0, spec.skin.s, 'torso'); rig.dot(x0 + w / 2, y0, spec.skin.s, 'torso'); rig.dot(x0 + w / 2 - 1, y0 + 1, spec.skin.d, 'torso'); }
    else if (spec.collar === 'high') { rig.dot(x0 + w / 2 - 1, y0 + 1, s.l, 'torso'); rig.dot(x0 + w / 2, y0 + 1, s.l, 'torso'); }
    else { rig.dot(x0 + w / 2 - 1, y0, s.s, 'torso'); rig.dot(x0 + w / 2, y0, s.s, 'torso'); }
    // folds
    rig.dot(x0 + 2, y0 + g.th - 3, s.s, 'torso'); rig.dot(x0 + w - 4, y0 + g.th - 3, s.s, 'torso'); rig.dot(x0 + w / 2 - 1, y0 + 3, s.l, 'torso');
    // buckle
    rig.dot(x0 + w / 2 - 1, g.legTop - 1, '#f2cd4c', 'belt'); rig.dot(x0 + w / 2, g.legTop - 1, '#c89a38', 'belt');
    if (spec.coat || spec.vest) { const c = spec.coat || spec.vest; rig.dot(x0 + 2, y0 + 1, c.l, 'coatT'); rig.dot(x0 + w - 3, y0 + 1, c.s, 'coatT'); if (spec.trim) { for (let y = y0 + 1; y < g.legTop - 1; y++) { rig.dot(x0 + 2, y, spec.trim.b, 'coatT'); rig.dot(x0 + w - 3, y, spec.trim.s, 'coatT'); } } }
    if (spec.apron) { rig.dot(x0 + 3, y0 + 3, spec.apron.l, 'apron'); rig.dot(x0 + w - 4, g.legTop, spec.apron.s, 'apron'); rig.dot(x0 + w / 2 - 1, g.legTop + 1, spec.apron.d, 'apron'); }
    if (spec.scarf) { rig.dot(g.tx0 - 1, y0, spec.accent.h, 'scarfT'); rig.dot(x0 + 3, y0, spec.accent.l, 'scarf'); }
  } else if (dir === 's') {
    rig.dot(x0 + 2, y0 + 3, s.s, 'torso'); rig.dot(x0 + 5, y0 + 1, s.l, 'torso');
    if (spec.trim) for (let y = y0 + 1; y < g.legTop - 1; y++) rig.dot(x0 + w - 3, y, spec.trim.b, 'coatT');
  } else {
    rig.dot(x0 + w / 2 - 1, y0 + 2, s.s, 'torso'); rig.dot(x0 + w / 2 - 1, y0 + 3, s.s, 'torso');
    if (spec.apron) { rig.dot(x0 + w / 2 - 1, g.legTop - 1, spec.apron.b); rig.dot(x0 + w / 2, g.legTop - 1, spec.apron.l); rig.dot(x0 + w / 2 - 2, g.legTop, spec.apron.s); }
  }
}

// ---------- main ----------
export function paintFigure(rig, spec, dir, pose) {
  rig.reset();
  if (pose.special === 'tuck') return paintTuck(rig, spec, dir, pose);
  const g = geom(spec, dir, pose);
  const tool = pose.tool; let tInfo = null;
  const doTool = layer => { if (tool && (tool.layer || 'front') === layer) tInfo = paintTool(rig, tool); };
  const A = spec.acc || {};
  if (dir === 'd') {
    doTool('back');
    if (pose.armBack) arm(rig, spec, dir, g, pose.armBack, false);
    rig._hairB = rig.def(spec.hair, { shape: 'hair', sh: [1, 1], edge: 'd' }); hairBack(rig, spec, dir, g.H, pose, rig._hairB);
    legs(rig, spec, dir, g, pose); skirt(rig, spec, dir, g); coatHem(rig, spec, dir, g);
    torso(rig, spec, dir, g); strap(rig, spec, dir, g); neckwear(rig, spec, dir, g, pose);
    if (pose.armsBehind) { arm(rig, spec, dir, g, 0, false); arm(rig, spec, dir, g, 1, false); }
    head(rig, spec, dir, g); beard(rig, spec, dir, g);
    const hf = rig.def(spec.hair, { shape: 'hair', sh: [1, 1], edge: 'd', recv: { hat: 1 } }); hairFront(rig, spec, dir, g.H, pose, hf);
    headwear(rig, spec, dir, g, pose);
    doTool('mid');
    if (pose.armsBehind) handsOnly(rig, spec, g);
    else {
      if (pose.armBack !== 0) arm(rig, spec, dir, g, 0, true);
      if (pose.armBack !== 1) arm(rig, spec, dir, g, 1, true);
    }
    scarfTail(rig, spec, dir, g, pose);
    doTool('front'); item(rig, pose.item, dir, g);
  } else if (dir === 'u') {
    doTool('back'); item(rig, pose.itemBack, dir, g);
    if (pose.armBack != null) arm(rig, spec, dir, g, pose.armBack, false);
    legs(rig, spec, dir, g, pose); skirt(rig, spec, dir, g); coatHem(rig, spec, dir, g);
    torso(rig, spec, dir, g); strap(rig, spec, dir, g);
    head(rig, spec, dir, g);
    neckwear(rig, spec, dir, g, pose);
    const hf = rig.def(spec.hair, { shape: 'hair', sh: [1, 1], edge: 'd', recv: { hat: 1 } }); hairFront(rig, spec, dir, g.H, pose, hf); hairBack(rig, spec, dir, g.H, pose, hf);
    headwear(rig, spec, dir, g, pose);
    doTool('mid');
    if (pose.armBack !== 0) arm(rig, spec, dir, g, 0, true);
    if (pose.armBack !== 1) arm(rig, spec, dir, g, 1, true);
    scarfTail(rig, spec, dir, g, pose);
    doTool('front'); item(rig, pose.item, dir, g);
  } else {
    doTool('back'); item(rig, pose.itemBack, dir, g);
    arm(rig, spec, dir, g, 1, false);
    const hb = rig.def(spec.hair, { shape: 'hair', sh: [1, 1], edge: 'd' }); hairBack(rig, spec, dir, g.H, pose, hb);
    legs(rig, spec, dir, g, pose); skirt(rig, spec, dir, g); coatHem(rig, spec, dir, g);
    torso(rig, spec, dir, g); strap(rig, spec, dir, g); neckwear(rig, spec, dir, g, pose);
    if (pose.armsBehind) arm(rig, spec, dir, g, 0, false);
    head(rig, spec, dir, g); beard(rig, spec, dir, g);
    const hf = rig.def(spec.hair, { shape: 'hair', sh: [1, 1], edge: 'd', recv: { hat: 1 } }); hairFront(rig, spec, dir, g.H, pose, hf);
    headwear(rig, spec, dir, g, pose);
    doTool('mid');
    if (pose.armsBehind) handsOnly(rig, spec, g, true); else arm(rig, spec, dir, g, 0, true);
    doTool('front'); item(rig, pose.item, dir, g);
  }
  rig.resolve();
  hairShine(rig, spec, dir, g.H);
  face(rig, spec, dir, g, pose);
  clothDetails(rig, spec, dir, g);
  if (A.sunhat) { const H = g.H; if (dir !== 'u') { rig.dot(H.x + (dir === 's' ? 10 : 9), H.y + 1, A.flower || '#f0aebe'); rig.dot(H.x + (dir === 's' ? 11 : 10), H.y + 1, '#fff4a0'); } }
  if (A.hairpin) { const H = g.H; const px = dir === 's' ? H.x + 1 : H.x + 9, py = H.y - 4; if (dir !== 'u') { rig.dot(px, py, '#f2cd4c'); rig.dot(px + 1, py - 1, '#fff09a'); rig.dot(px - 1, py + 1, '#a8701a'); } else { rig.dot(H.x + 9, H.y - 3, '#f2cd4c'); rig.dot(H.x + 10, H.y - 4, '#fff09a'); } }
  if (A.flower && !A.sunhat) { const H = g.H; if (dir === 'd') { rig.dot(H.x + 12, H.y + 3, A.flower); rig.dot(H.x + 13, H.y + 3, '#fff4a0'); rig.dot(H.x + 12, H.y + 4, A.flower); } }
  if (tool) toolDetails(rig, tool, tInfo);
  if (pose.fx) fxPass(rig, spec, pose, tInfo);
  return g;
}

function fxPass(rig, spec, pose, tInfo) {
  for (const f of pose.fx) {
    if (f.kind === 'smear') smear(rig, f.x, f.y, f.r, f.a0, f.a1, f.c || '#fff8ee', f.c2 || '#c8e0f0');
    else if (f.kind === 'pour' && tInfo && tInfo.pts.spout) {
      // continuous arcing stream (falls faster as it goes), lit core + darker edge, splash at the end
      const [sx, sy] = tInfo.pts.spout; const w = M.water; const steps = 4 * (Math.abs(f.dx) + Math.abs(f.dy) + 2);
      let ex = sx, ey = sy;
      for (let i = 1; i <= steps; i++) {
        const t = i / steps; const x = Math.round(sx + f.dx * Math.sqrt(t)), y = Math.round(sy + f.dy * t);
        ex = x; ey = y; if (rig.at(x, y)) continue;
        rig.dot(x, y, t < 0.25 ? w.h : w.l);
        const ox = f.dir === 'd' ? 1 : 0, oy = f.dir === 'd' ? 0 : 1;
        if (!rig.at(x + ox, y + oy) && t > 0.15) rig.dot(x + ox, y + oy, w.b);
      }
      const sp = f.ph ? [[-2, 0, w.l], [2, -1, w.h], [3, 1, w.b], [-3, 1, w.b]] : [[-1, -1, w.h], [1, -2, w.l], [-2, 1, w.b], [2, 1, w.b], [0, 1, w.l]];
      for (const [dx, dy, c] of sp) if (!rig.at(ex + dx, ey + dy)) rig.dot(ex + dx, ey + dy, c);
    } else if (f.kind === 'spark') { for (const [dx, dy, c] of [[0, -2, '#fff8ee'], [0, 2, '#fff8ee'], [-2, 0, '#fff8ee'], [2, 0, '#fff8ee'], [0, 0, '#fff4a0'], [0, -1, '#ffe070'], [0, 1, '#ffe070'], [-1, 0, '#ffe070'], [1, 0, '#ffe070']]) rig.dot(f.x + dx, f.y + dy, c); }
    else if (f.kind === 'glint') { rig.dot(f.x, f.y, '#ffffff'); rig.dot(f.x - 1, f.y, '#c2ecff'); rig.dot(f.x + 1, f.y, '#c2ecff'); rig.dot(f.x, f.y - 1, '#c2ecff'); rig.dot(f.x, f.y + 1, '#c2ecff'); }
    else if (f.kind === 'sweat') { rig.dot(f.x, f.y, '#c4ece0'); rig.dot(f.x, f.y + 1, '#7ccbc8'); }
    else if (f.kind === 'stars') { for (const [dx, dy] of [[0, 0], [5, -2], [10, 0]]) { rig.dot(f.x + dx, f.y + dy, '#fff4a0'); rig.dot(f.x + dx - 1, f.y + dy, '#f2cd4c'); rig.dot(f.x + dx + 1, f.y + dy, '#f2cd4c'); rig.dot(f.x + dx, f.y + dy - 1, '#f2cd4c'); rig.dot(f.x + dx, f.y + dy + 1, '#f2cd4c'); } }
    else if (f.kind === 'lines') { for (let i = 0; i < f.n; i++) { const y = f.y + i * 3; for (let k = 0; k < f.len; k++) { const x = f.x + k * f.dir; if (!rig.at(x, y)) rig.dot(x, y, k < 2 ? '#fff8ee' : '#c8c0cc'); } } }
    else if (f.kind === 'dust') { for (const [dx, dy, c] of [[0, 0, '#d9c8a8'], [1, -1, '#efe2c4'], [-2, 0, '#d9c8a8'], [3, 0, '#c4b090'], [-3, -1, '#efe2c4']]) if (!rig.at(f.x + dx, f.y + dy)) rig.dot(f.x + dx, f.y + dy, c); }
  }
}

// Dodge roll: curled ball (head tucked, knees up), drawn as a compact form.
function paintTuck(rig, spec, dir, pose) {
  const lift = pose.lift | 0; const ph = pose.phase | 0;
  const cx = 0, cy = -7 + lift;
  const body = rig.def(spec.coat || spec.shirt, { shape: 'torso', sh: [1, 1], edge: 'd' });
  rig.ellipse(body, cx - 0.5, cy, 6, 5.5);
  const lg = rig.def(spec.pants, { shape: 'legs', sh: [1, 1], edge: 'd' });
  const sh = rig.def(spec.shoes, { shape: 'shoes', sh: [1, 1], edge: 'd' });
  const hairI = rig.def(spec.hair, { shape: 'hair', sh: [1, 1], edge: 'd' });
  const skin = rig.def(spec.skin, { shape: 'head', sh: [1, 1], edge: 's' });
  const side = dir === 's';
  // roll phase rotates where head/feet appear around the ball
  if (side) {
    if (ph === 0) { rig.ellipse(skin, cx + 3, cy - 1, 4, 4); rig.ellipse(hairI, cx + 2, cy - 3, 5, 3.5); rig.rect(lg, cx - 6, cy - 2, 4, 4); rig.rect(sh, cx - 7, cy - 4, 3, 2); }
    else { rig.ellipse(hairI, cx - 1, cy - 2, 5.5, 4); rig.rect(lg, cx + 1, cy + 1, 4, 3); rig.rect(sh, cx + 3, cy + 3, 3, 2); }
  } else if (dir === 'd') {
    if (ph === 0) { rig.ellipse(skin, cx - 0.5, cy + 1, 4, 3); rig.ellipse(hairI, cx - 0.5, cy - 2, 6, 3.5); rig.rect(sh, cx - 5, cy + 4, 3, 2); rig.rect(sh, cx + 2, cy + 4, 3, 2); }
    else { rig.ellipse(hairI, cx - 0.5, cy - 1, 6, 4.5); rig.rect(lg, cx - 4, cy - 6, 3, 2); rig.rect(lg, cx + 1, cy - 6, 3, 2); rig.rect(sh, cx - 4, cy - 7, 3, 1); rig.rect(sh, cx + 1, cy - 7, 3, 1); }
  } else {
    if (ph === 0) { rig.ellipse(hairI, cx - 0.5, cy - 1, 6, 4.5); rig.rect(sh, cx - 5, cy + 4, 3, 2); rig.rect(sh, cx + 2, cy + 4, 3, 2); }
    else { rig.ellipse(hairI, cx - 0.5, cy + 1, 5.5, 3.5); rig.rect(lg, cx - 4, cy - 6, 3, 2); rig.rect(lg, cx + 1, cy - 6, 3, 2); rig.rect(sh, cx - 4, cy - 7, 3, 1); rig.rect(sh, cx + 1, cy - 7, 3, 1); }
  }
  const arm = rig.def(spec.skin, { shape: 'arm', sh: [1, 1], edge: 'd', rim: true });
  rig.rect(arm, cx + (side ? 0 : -1), cy + 2, 2, 2);
  rig.resolve();
  // motion streaks behind the roll
  if (pose.fx) fxPass(rig, spec, pose, null);
  // hair highlight
  const r = spec.hair; rig.dot(cx - 2, cy - 4, r.l, 'hair'); rig.dot(cx - 1, cy - 4, r.h, 'hair');
  return { H: { x: -7, y: -24 } };
}

export { STYLES };
