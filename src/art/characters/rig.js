// Character rig: bakes chibi player/NPC frames into the 'chars' atlas group and
// draws them. Public API (used by src/world/entities/player.js, NPC entities, UI):
//   drawChar(ctx, charId, anim, dir, frame, x, y, {tool, flash, alpha})
//   drawNpc(ctx, npcId, anim, dir, frame, x, y, {flash, alpha})
//   bakePlayerLook(look)            -> (re)bakes c:player:* (+ portraits) for a save look
//   previewCanvas(look, anim, dir, frame, scale) -> canvas for UI previews
//   LOOK_OPTIONS, DEFAULT_LOOK
// Sprites: 'c:<charId>:<anim>:<d|u|s>:<frame>' (anchor = feet; s faces right, left = flip).
// Held tools: 'c:player:<anim>:<d>:<f>:<tool>' baked lazily per tool tier (pickaxe_0..5 ...).
import { registerBaker, atlas } from '../../render/atlas.js';
import { events } from '../../core/events.js';
import { PLAYER_ANIMS, NPC_ANIMS } from '../../anim/defs.js';
import { PixelCanvas, makeCanvas } from '../pixel.js';
import { Rig } from './canvas.js';
import { paintFigure } from './body.js';
import { pose, ANIM_TOOL } from './poses.js';
import { resolveLook, npcSpec, LOOK_OPTIONS, DEFAULT_LOOK, lookKey, normLook, NPC_ART_IDS } from './looks.js';
import { bakePlayerPortraits } from './portraits.js';
import { G } from '../../G.js';

export { LOOK_OPTIONS, DEFAULT_LOOK };
const DIRS = ['d', 'u', 's'];
const BLINK_ANIMS = { idle: 1, talk: 1, work: 1 };
// fixed boxes for the player so a new look can be re-baked in place (no atlas growth)
const BOX = { w: 40, h: 44, ox: 20, oy: 38 };
const TBOX = { w: 60, h: 60, ox: 30, oy: 50 };
const rig = new Rig(64, 64, 32, 52);

function rotLying(pc) {
  // rotate 90deg CCW: head ends on the left, face up (lying on the back)
  const out = new PixelCanvas(pc.h, pc.w);
  for (let y = 0; y < pc.h; y++) for (let x = 0; x < pc.w; x++) out.data[(pc.w - 1 - x) * pc.h + y] = pc.data[y * pc.w + x];
  return out;
}
// Paint one frame and return {pc, ox, oy} cropped to box (or trimmed when box null).
export function paintFrame(spec, anim, dir, f, toolKind, tier, box, blink) {
  const p = pose(anim, dir, f, spec, toolKind, tier);
  if (blink && p.eyes === 'open') p.eyes = 'closed';
  if (p.special === 'lying') return lyingFrame(spec, p, box);
  paintFigure(rig, spec, dir, p);
  return rig.crop(box);
}
const lyRig = new Rig(64, 64, 32, 52);
function lyingFrame(spec, p, box) {
  const q = Object.assign({}, p, { special: null, hands: [[1, -1], [-1, -1]], fx: null });
  paintFigure(lyRig, spec, 's', q);
  const src = lyRig.crop(null).pc; const r = rotLying(src);
  // place on the ground: rotated figure centred on the anchor, bottom on the feet line
  const out = new Rig(64, 64, 32, 52); const pc = out.pc;
  const dx = out.ax - Math.floor(r.w / 2), dy = out.ay - r.h + (p.lift | 0);
  pc.draw(r, dx, dy);
  if (p.fx) for (const f of p.fx) if (f.kind === 'stars') {
    for (const [sx, sy] of [[-9, -11], [-4, -13], [1, -11]]) { pc.set(out.ax + sx, out.ay + sy, '#fff4a0'); pc.set(out.ax + sx - 1, out.ay + sy, '#f2cd4c'); pc.set(out.ax + sx + 1, out.ay + sy, '#f2cd4c'); pc.set(out.ax + sx, out.ay + sy - 1, '#f2cd4c'); pc.set(out.ax + sx, out.ay + sy + 1, '#f2cd4c'); }
  }
  // dust puff on impact
  if ((p.lift | 0) < 0) for (const [sx, c] of [[-12, '#d9c8a8'], [12, '#d9c8a8'], [-13, '#efe2c4'], [13, '#efe2c4']]) pc.set(out.ax + sx, out.ay - 1, c);
  return out.crop(box);
}

// ---------------- baking ----------------
const toolRe = /^(pickaxe|sword|hoe|can)_(\d)$/;
function addOrReplace(name, fr, group = 'chars') {
  const s = atlas.get(name);
  if (s && s.w === fr.pc.w && s.h === fr.pc.h) {
    const c = s.img.getContext('2d'); c.clearRect(s.sx, s.sy, s.w, s.h); c.drawImage(fr.pc.toCanvas(), s.sx, s.sy);
    s.ox = fr.ox; s.oy = fr.oy; return;
  }
  if (atlas.loaded(group)) atlas.addTo(group, name, fr.pc, { ox: fr.ox, oy: fr.oy });
}
function bakeAnims(add, id, spec, anims, box) {
  for (const anim in anims) {
    const n = anims[anim].frames;
    for (const d of DIRS) for (let f = 0; f < n; f++) {
      add(`c:${id}:${anim}:${d}:${f}`, paintFrame(spec, anim, d, f, null, 0, box, false));
      if (BLINK_ANIMS[anim] && d !== 'u') add(`c:${id}:${anim}:${d}:${f}b`, paintFrame(spec, anim, d, f, null, 0, box, true));
    }
  }
}
let playerSpec = resolveLook(DEFAULT_LOOK); let playerKey = lookKey(DEFAULT_LOOK);
const bakedTools = new Set();     // tool sprite suffixes baked for the current look
// Bake the held-tool variants of the tool's animations (lazy, per tier).
function bakeTool(toolName) {
  const m = toolRe.exec(toolName); if (!m) return false;
  const kind = m[1], tier = +m[2];
  const add = (name, fr) => addOrReplace(name, fr);
  for (const anim in ANIM_TOOL) {
    if (ANIM_TOOL[anim] !== kind) continue;
    const n = PLAYER_ANIMS[anim].frames;
    for (const d of DIRS) for (let f = 0; f < n; f++) add(`c:player:${anim}:${d}:${f}:${toolName}`, paintFrame(playerSpec, anim, d, f, kind, tier, TBOX, false));
  }
  bakedTools.add(toolName); return true;
}
// (Re)bake the player for a save look. Fast path when the look is unchanged.
export function bakePlayerLook(look) {
  const key = lookKey(look);
  if (!atlas.loaded('chars')) { playerSpec = resolveLook(look); playerKey = key; return; }
  if (key === playerKey && atlas.has('c:player:idle:d:0')) { bakePlayerPortraits(normLook(look), false); return; }
  playerSpec = resolveLook(look); playerKey = key;
  bakeAnims((n, fr) => addOrReplace(n, fr), 'player', playerSpec, PLAYER_ANIMS, BOX);
  const prev = [...bakedTools]; bakedTools.clear();
  for (const t of prev) bakeTool(t);
  bakePlayerPortraits(normLook(look), true);
  previewCache.clear();
}
function prebakeTools(state) {
  const t = state && state.tools; if (!t) return;
  for (const [k, n] of [['pickaxe', 'pickaxe'], ['sword', 'sword'], ['hoe', 'hoe'], ['can', 'can']]) {
    const lv = Math.max(0, Math.min(k === 'pickaxe' ? 5 : k === 'sword' ? 4 : 2, t[k] | 0));
    const name = n + '_' + lv; if (!bakedTools.has(name)) bakeTool(name);
  }
}

registerBaker('chars', A => {
  bakeAnims((n, fr) => A.add(n, fr.pc, { ox: fr.ox, oy: fr.oy }), 'player', playerSpec, PLAYER_ANIMS, BOX);
});
for (const id of NPC_ART_IDS) registerBaker('chars', A => {
  const spec = npcSpec(id);
  bakeAnims((n, fr) => A.add(n, fr.pc, { ox: fr.ox, oy: fr.oy }), id, spec, NPC_ANIMS, null);
});

events.on('game:prestart', ({ state } = {}) => {
  try {
    bakePlayerLook(state && state.player && state.player.look);
    prebakeTools(state);
  } catch (e) { console.error('bakePlayerLook', e); }
});
events.on('upgrade:done', ({ key, level } = {}) => {
  const base = { pickaxe: 'pickaxe', sword: 'sword', hoe: 'hoe', can: 'can' }[key];
  if (base && atlas.loaded('chars')) { const n = base + '_' + (level | 0); if (!bakedTools.has(n)) bakeTool(n); }
});

// ---------------- drawing ----------------
// name cache: id -> anim -> dir -> [frame names] (+ blink + tool variants) — zero allocations per draw
const names = new Map();
function nameFor(id, anim, d, f, suffix) {
  let a = names.get(id); if (!a) names.set(id, a = {});
  let b = a[anim]; if (!b) a[anim] = b = { d: [], u: [], s: [], db: [], sb: [], t: {} };
  if (suffix === 'b') { const arr = b[d + 'b']; return arr[f] || (arr[f] = `c:${id}:${anim}:${d}:${f}b`); }
  if (suffix) { let t = b.t[suffix]; if (!t) b.t[suffix] = t = { d: [], u: [], s: [] }; const arr = t[d]; return arr[f] || (arr[f] = `c:${id}:${anim}:${d}:${f}:${suffix}`); }
  const arr = b[d]; return arr[f] || (arr[f] = `c:${id}:${anim}:${d}:${f}`);
}
const phaseOf = id => { let h = 0; for (let i = 0; i < id.length; i++) h = (h * 31 + id.charCodeAt(i)) | 0; return ((h >>> 0) % 1000) / 1000 * 4.1; };
const phases = new Map();
function blinking(id) {
  let ph = phases.get(id); if (ph == null) phases.set(id, ph = phaseOf(id));
  const t = (G.time || (typeof performance !== 'undefined' ? performance.now() / 1000 : 0)) + ph;
  const m = t % 4.1;                      // blink every ~4 s, a double blink every other cycle
  return m < 0.11 || (Math.floor(t / 4.1) % 2 === 1 && m > 0.24 && m < 0.33);
}
let scratch = null, sctx = null;
const DRAW_OPT = { flip: false, alpha: 1 };
export function drawChar(ctx, id, anim, dir, frame, x, y, o) {
  const d = dir === 'up' ? 'u' : dir === 'down' ? 'd' : 's';
  const flip = dir === 'left';
  const defs = id === 'player' ? PLAYER_ANIMS : NPC_ANIMS;
  if (!defs[anim]) anim = 'idle';
  const nF = defs[anim].frames; if (!(frame >= 0 && frame < nF)) frame = 0;
  let name = null;
  const tool = o && o.tool;
  if (tool && id === 'player' && ANIM_TOOL[anim]) {
    const tn = nameFor(id, anim, d, frame, tool);
    if (atlas.has(tn) || (atlas.loaded('chars') && bakeTool(tool) && atlas.has(tn))) name = tn;
  }
  if (!name) {
    if (BLINK_ANIMS[anim] && d !== 'u' && blinking(id)) { const bn = nameFor(id, anim, d, frame, 'b'); if (atlas.has(bn)) name = bn; }
    if (!name) name = nameFor(id, anim, d, frame, null);
  }
  const alpha = o && o.alpha != null ? o.alpha : 1;
  if (o && o.flash) {
    // low graphics: skip the scratch-canvas tint and just flicker the sprite
    if (G.settings && G.settings.graphics === 'low') { DRAW_OPT.flip = flip; DRAW_OPT.alpha = alpha * 0.5; atlas.draw(ctx, name, x, y, DRAW_OPT); return; }
    return drawFlash(ctx, name, x, y, flip, alpha);
  }
  DRAW_OPT.flip = flip; DRAW_OPT.alpha = alpha;
  if (!atlas.draw(ctx, name, x, y, DRAW_OPT) && id !== 'player') atlas.draw(ctx, nameFor('player', 'idle', d, 0, null), x, y, DRAW_OPT);
}
export function drawNpc(ctx, id, anim, dir, frame, x, y, o) {
  if (!NPC_ANIMS[anim]) anim = anim === 'run' ? 'walk' : 'idle';
  drawChar(ctx, id, anim, dir, frame, x, y, o);
}
// white hit-flash: sprite silhouette tinted on a reusable scratch canvas
function drawFlash(ctx, name, x, y, flip, alpha) {
  const s = atlas.get(name); if (!s) return;
  if (!scratch) { scratch = makeCanvas(64, 64); sctx = scratch.getContext('2d'); }
  sctx.globalCompositeOperation = 'copy'; sctx.drawImage(s.img, s.sx, s.sy, s.w, s.h, 0, 0, s.w, s.h);
  sctx.globalCompositeOperation = 'source-atop'; sctx.fillStyle = 'rgba(255,246,236,0.82)'; sctx.fillRect(0, 0, s.w, s.h);
  sctx.globalCompositeOperation = 'source-over';
  const dx = Math.round(x) - (flip ? s.w - s.ox : s.ox), dy = Math.round(y) - s.oy;
  if (alpha < 1) ctx.globalAlpha = alpha;
  if (flip) { ctx.save(); ctx.translate(dx + s.w, dy); ctx.scale(-1, 1); ctx.drawImage(scratch, 0, 0, s.w, s.h, 0, 0, s.w, s.h); ctx.restore(); }
  else ctx.drawImage(scratch, 0, 0, s.w, s.h, dx, dy, s.w, s.h);
  if (alpha < 1) ctx.globalAlpha = 1;
}

// ---------------- UI preview ----------------
const previewCache = new Map();
export function previewCanvas(look, anim = 'idle', dir = 'down', frame = 0, scale = 3) {
  const d = dir === 'up' ? 'u' : dir === 'down' ? 'd' : dir === 'u' || dir === 'd' || dir === 's' ? dir : 's';
  const flip = dir === 'left';
  const defs = PLAYER_ANIMS[anim] ? PLAYER_ANIMS : NPC_ANIMS; if (!defs[anim]) anim = 'idle';
  frame = Math.max(0, Math.min(defs[anim].frames - 1, frame | 0));
  const key = lookKey(look) + '|' + anim + '|' + d + '|' + frame + '|' + scale + '|' + flip;
  let c = previewCache.get(key); if (c) return c;
  const fr = paintFrame(resolveLook(look), anim, d, frame, null, 0, BOX, false);
  const src = fr.pc.toCanvas();
  c = makeCanvas(BOX.w * scale, BOX.h * scale); const x = c.getContext('2d'); x.imageSmoothingEnabled = false;
  if (flip) { x.translate(c.width, 0); x.scale(-1, 1); }
  x.drawImage(src, 0, 0, BOX.w, BOX.h, 0, 0, BOX.w * scale, BOX.h * scale);
  if (previewCache.size > 160) previewCache.delete(previewCache.keys().next().value);
  previewCache.set(key, c); return c;
}
// NPC preview (journal / relationship screens)
export function npcPreviewCanvas(id, anim = 'idle', dir = 'down', frame = 0, scale = 3) {
  const name = `c:${id}:${anim}:${dir === 'up' ? 'u' : dir === 'down' ? 'd' : 's'}:${frame}`;
  const s = atlas.get(name); const c = makeCanvas(BOX.w * scale, BOX.h * scale); if (!s) return c;
  const x = c.getContext('2d'); x.imageSmoothingEnabled = false;
  x.drawImage(s.img, s.sx, s.sy, s.w, s.h, (BOX.ox - s.ox) * scale, (BOX.oy - s.oy) * scale, s.w * scale, s.h * scale);
  return c;
}
