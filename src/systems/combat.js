// Combat system (owner: SYS combat): sword, monster/boss spawning, hazards, defeat & victory.
//
// Sword
//   - attack key (K / X, mouse right, touch attack button) or the Use button aimed at a monster
//     (registerAction 'attack') -> light swing; a second press inside COMBAT.light.comboWindow chains
//     the mirrored 2nd hit (x1.25).
//   - keep holding attack after a swing -> charged heavy swing ('heavy' anim freezes on its windup frame
//     while charging; full charge after COMBAT.heavy.chargeTime = x2.6 damage, wider arc).
//   - hits use an arc in the facing direction (pointer aim when the mouse is used), damage from the sword
//     level (TOOLS.sword), crits, knockback, hitstop, white flash, damage popups, fx:slash_* arcs, sfx.
// Monsters: spawned from def.monsters (mine floors) with depth scaling; killed ones stay gone for the
//   rest of the in-game day (G.state.combat.cleared). Boss: def.boss unless flag boss_<id> is set.
// Defeat (player:defeated): fade, wake at home (bed) with full HP, lose a little coin and part of up to
//   two common/uncommon unkept stacks (never key items, never kept or rare stacks). Gentle by design.
// API: attack(player, held) · defense() · victory() · spawn(id, dx, dy) (dev/QA) · hazards
import { G } from '../G.js';
import { events } from '../core/events.js';
import { registerAction } from './actions.js';
import { registerSpawner } from '../world/world.js';
import { ENEMIES, BOSSES, COMBAT, DEFEAT } from '../data/enemies.js';
import { ITEMS } from '../data/items.js';
import { TOOLS } from '../data/tools.js';
import { ZONES } from '../data/zones.js';
import { TILE } from '../core/math.js';
import { t, tr, num } from '../i18n/i18n.js';
import { Monster } from '../world/entities/monster.js';
import { Boss, updateBossTimers, clearBossTimers, cine } from '../world/entities/boss.js';
import { hazards, FxSprite, GK } from '../world/entities/projectile.js';
import { hideBossBar } from '../ui/combat-bossbar.js';

const TAU = Math.PI * 2;
const DIRV = { down: [0, 1], up: [0, -1], left: [-1, 0], right: [1, 0] };
const SLASH = { down: 'd', up: 'u', left: 's', right: 's' };
const gfx = () => G.settings?.graphics || 'medium';
const S = () => { const st = G.state; if (!st) return null; st.combat ??= { cleared: {} }; st.combat.cleared ??= {}; return st.combat; };
const today = () => G.state?.world?.day ?? 1;
const isFoe = e => (e.kind === 'monster' || e.kind === 'boss') && e.alive && e.st !== 'dead';

let swingCombo = 0, lastLightEnd = -9, holdT = 0, heavyArmed = true, mouseHeld = false;
let charging = false, chargeT = 0, chargeFull = false, chargeLevel = 0, defeating = false;
const P_CHIPS = { n: 5, color: '#ffffff' }, P_SPARK = { n: 2, color: '#ffd877' }, P_RING = { color: '#ffd877', r: 14, r0: 2, life: 0.3 };
const POP = { big: false };

// --- helpers ---------------------------------------------------------------------------------------
function swordLevel() { return G.state?.tools?.sword ?? 0; }
function swordDmg() { const L = TOOLS.sword.levels; return (L[Math.min(L.length - 1, swordLevel())] || L[0]).dmg; }
function facingAngle(p) {
  if (G.input?.pointerAimActive?.()) { const w = G.input.pointerWorld(); const a = Math.atan2(w.y - (p.y - 7), w.x - p.x); if (Math.hypot(w.x - p.x, w.y - p.y) < 90) return a; }
  const v = DIRV[p.dir] || DIRV.down; return Math.atan2(v[1], v[0]);
}
// Nearest foe in front of the player within range (auto aim / Use-button target)
function foeAhead(p, range, arc = 1.4) {
  const z = p.zone; if (!z) return null;
  const fa = facingAngle(p); let best = null, bd = 1e9;
  for (const e of z.entities) {
    if (!isFoe(e)) continue;
    const dx = e.x - p.x, dy = (e.y - (e.z || 0) * 0.4) - p.y, d = Math.hypot(dx, dy) - e.r;
    if (d > range) continue;
    let da = Math.abs(Math.atan2(dy, dx) - fa); if (da > Math.PI) da = TAU - da;
    if (da > arc && d > 6) continue;
    if (d < bd) { bd = d; best = e; }
  }
  return best;
}
function nearestFoe(p, range) {
  const z = p.zone; if (!z) return null; let best = null, bd = range * range;
  for (const e of z.entities) { if (!isFoe(e)) continue; const d = (e.x - p.x) ** 2 + (e.y - p.y) ** 2; if (d < bd) { bd = d; best = e; } }
  return best;
}

// --- sword actions -------------------------------------------------------------------------------------
const LIGHT = {
  id: 'attack', priority: 55, anim: 'attack', tool: 'sword',
  stamina: () => COMBAT.light.stamina,
  // Use button: attack when a monster is right in front (mining keeps working otherwise)
  test(p) { return foeAhead(p, COMBAT.light.reach + 4, 1.1); },
  speed() { return 1 + Math.min(0.25, swordLevel() * 0.05); },
  start(p) {
    swingCombo = (G.time - lastLightEnd < COMBAT.light.comboWindow && swingCombo === 0) ? 1 : 0;
    lunge(p, COMBAT.light.lunge);
    G.audio?.sfx('whoosh', { x: p.x, y: p.y, vol: 0.55, pitch: swingCombo ? 1.18 : 1.02 });
    slashFx(p, false, swingCombo === 1);
  },
  impact(p) { swing(p, false); },
  end() { lastLightEnd = G.time; if (swingCombo === 1) { swingCombo = 0; lastLightEnd = -9; } },
};
const HEAVY = {
  id: 'attack_heavy', anim: 'heavy', tool: 'sword',
  stamina: () => COMBAT.heavy.stamina,
  start(p) { charging = true; chargeT = 0; chargeFull = false; chargeLevel = 0; },
  impact(p) { swing(p, true); },
  end() { charging = false; swingCombo = 0; lastLightEnd = -9; },
};
const VICTORY = { id: 'victory', anim: 'victory', tool: 'sword' };

function lunge(p, v) {
  // step into the swing unless a foe is already in your face
  const fa = facingAngle(p), near = foeAhead(p, 7, 1.2);
  if (near) return;
  p.vx += Math.cos(fa) * v; p.vy += Math.sin(fa) * v;
}
function slashFx(p, heavy, mirror) {
  const z = p.zone; if (!z) return;
  const d = p.dir, k = SLASH[d] || 'd';
  const name = (heavy ? 'heavy_' : 'slash_') + k;
  z.add(new FxSprite(name, p.x, p.y - 8, { flip: d === 'left', flipY: mirror && k === 's', follow: p, sortBias: d === 'up' ? -4 : 6, alpha: 0.95 }));
}
function swing(p, heavy) {
  const cfg = heavy ? COMBAT.heavy : COMBAT.light, z = p.zone; if (!z) return;
  if (heavy) { slashFx(p, true, false); lunge(p, cfg.lunge * (0.5 + chargeLevel * 0.5)); }
  const fa = facingAngle(p), reach = cfg.reach + (heavy ? chargeLevel * 6 : 0), arc = cfg.arc;
  let mult = heavy ? cfg.mult + (cfg.chargeMult - cfg.mult) * (chargeFull ? 1 : chargeLevel * 0.6) : cfg.mult[swingCombo] || 1;
  const base = swordDmg();
  const ox = p.x, oy = p.y - 7;
  let hits = 0, crits = 0;
  for (let i = 0; i < z.entities.length; i++) {
    const e = z.entities[i]; if (!isFoe(e)) continue;
    const ex = e.x, ey = e.kind === 'boss' ? e.y - 16 : e.y - e.hh * 0.5 - (e.z || 0) * 0.6;
    const dx = ex - ox, dy = ey - oy, dist = Math.hypot(dx, dy) - e.r;
    if (dist > reach) continue;
    let da = Math.abs(Math.atan2(dy, dx) - fa); if (da > Math.PI) da = TAU - da;
    if (da > arc && dist > 3) continue;
    const crit = Math.random() < COMBAT.crit.chance + (heavy && chargeFull ? 0.12 : 0);
    const raw = base * mult * (crit ? COMBAT.crit.mult : 1) * (0.92 + Math.random() * 0.16);
    const stunned = e.stunned;
    const dealt = e.hit(raw, p.x, p.y, { knock: cfg.knock * (heavy ? 1 + chargeLevel * 0.4 : 1), heavy, crit });
    if (!dealt) continue;
    hits++; if (crit) crits++;
    const hx = ex - Math.cos(fa) * Math.min(6, e.r * 0.5), hy = ey - Math.sin(fa) * Math.min(6, e.r * 0.5);
    z.add(new FxSprite('impact', hx, hy, { sortBias: 30 }));
    P_CHIPS.color = e.def.colors?.[1] || '#ffffff'; P_CHIPS.n = heavy ? 8 : 5; G.particles?.emit('chips', hx, hy, P_CHIPS);
    if (gfx() !== 'low') { P_SPARK.color = e.def.colors?.[2] || '#ffd877'; P_SPARK.n = crit ? 6 : 3; G.particles?.emit('spark', hx, hy, P_SPARK); }
    POP.big = crit || heavy || stunned;
    G.particles?.popup(crit ? dealt + '!' : String(dealt), ex + (Math.random() * 6 - 3), ey - 6, crit ? '#ffd877' : stunned ? '#ff9a5a' : '#fff4e6', POP);
    G.audio?.sfx('monster_hit', { x: ex, y: ey, pitch: (heavy ? 0.8 : 1) + Math.random() * 0.15 });
  }
  if (hits) {
    const cs = S(); if (cs && !heavy && !cs.hintCharge && (cs.hits = (cs.hits || 0) + 1) >= 3) { cs.hintCharge = true; G.ui?.toast?.(t('cb.charge'), { icon: G.atlas?.has?.('ui:sword') ? G.atlas.dataURL('ui:sword', 2) : null, ms: 3600 }); }
    G.audio?.sfx('hit', { x: p.x, y: p.y, vol: heavy ? 1 : 0.8, pitch: heavy ? 0.75 : 1 });
    G.hitstop = Math.max(G.hitstop | 0, cfg.hitstop + (crits ? 2 : 0) + (heavy && chargeFull ? 2 : 0));
    G.camera?.shake(cfg.shake + (crits ? 0.06 : 0));
    p.vx *= 0.3; p.vy *= 0.3;            // stop the lunge on contact
    if (G.settings?.vibration !== false && heavy) try { navigator.vibrate && navigator.vibrate(25); } catch (_) { }
  } else if (heavy) {
    G.camera?.shake(0.08);
    G.particles?.emit('dust', p.x + Math.cos(fa) * 16, p.y + Math.sin(fa) * 10, P_CHIPS);
  }
}
// Called by the player controller (attack key / buffered attack) and the touch attack button.
function attack(p) {
  if (!p || G.mode !== 'play' || G.paused) return false;
  if (p.state !== 'move') { p.buffer = 'attack'; return false; }
  heavyArmed = true; holdT = 0;
  const tgt = G.input?.pointerAimActive?.() ? null : nearestFoe(p, COMBAT.autoAim.range);
  if (tgt) p.faceToward(tgt.x, tgt.y - 4);
  p.startAction(LIGHT, tgt, null);
  return true;
}
function startHeavy(p) {
  if (!p || p.state !== 'move') return;
  const tgt = G.input?.pointerAimActive?.() ? null : nearestFoe(p, COMBAT.autoAim.range + 10);
  if (tgt) p.faceToward(tgt.x, tgt.y - 4);
  p.startAction(HEAVY, tgt, null);
}
// Hold-to-charge: runs every fixed step.
function updateSword(dt) {
  const p = G.player, inp = G.input; if (!p || !inp) return;
  const held = !!(inp.held?.('attack') || mouseHeld) && G.mode === 'play' && !G.paused;
  if (held) holdT += dt; else { holdT = 0; heavyArmed = true; }
  if (held && heavyArmed && p.state === 'move' && holdT >= Math.max(COMBAT.heavy.holdToHeavy, 0.2)) { heavyArmed = false; startHeavy(p); }
  const act = p.act?.action;
  if (act === HEAVY && charging && p.state === 'action') {
    const top = 2;
    if (p.anim.frame === top) {
      if (held && chargeT < 1.6) {
        p.anim.speed = 0; chargeT += dt;
        chargeLevel = Math.min(1, chargeT / COMBAT.heavy.chargeTime);
        if (!chargeFull && chargeLevel >= 1) {
          chargeFull = true; G.audio?.sfx('pick_gem', { x: p.x, y: p.y, pitch: 1.6, vol: 0.6 });
          P_RING.color = '#ffd877'; G.particles?.emit('ring', p.x, p.y - 10, P_RING); p.flash = 0.08;
        }
        if (gfx() !== 'low' && ((G.frame & 3) === 0)) { P_SPARK.color = chargeFull ? '#fff4b0' : '#ffb050'; P_SPARK.n = 1; G.particles?.emit('spark', p.x + (Math.random() * 16 - 8), p.y - 10 - Math.random() * 10, P_SPARK); }
      } else { p.anim.speed = 1; charging = false; }
    }
  } else if (act !== HEAVY) charging = false;
}

// --- spawning ----------------------------------------------------------------------------------------
function depthScale(def) {
  const floor = def.floor || 1, floors = def.floors || ZONES[def.zone || def.parent]?.mine?.floors || 1;
  const k = floors > 1 ? (floor - 1) / (floors - 1) : 0;
  const hpMul = 1 + k * 0.9;
  return { hpMul, dmgMul: 1 + (hpMul - 1) * COMBAT.dmgFloorScale, coinMul: 1 + k * 0.8 };
}
function spawnZone(zone) {
  hazards.clear(); clearBossTimers(); hideBossBar();
  const def = zone.def, cs = S(); if (!cs) return;
  const key = zone.id;
  let cl = cs.cleared[key]; if (cl && cl.day !== today()) { delete cs.cleared[key]; cl = null; }
  // keep the cleared map small: forget other days' entries
  for (const k in cs.cleared) if (cs.cleared[k].day !== today()) delete cs.cleared[k];
  const sc = depthScale(def);
  const list = def.monsters || [];
  for (let i = 0; i < list.length; i++) {
    const [id, tx, ty] = list[i]; const d = ENEMIES[id]; if (!d) continue;
    if (cl && cl.ids.includes(i)) continue;
    zone.add(new Monster(d, tx * TILE + 8, ty * TILE + 14, { ...sc, dark: zone.dark, idx: i, onDeath: () => markCleared(key, i) }));
  }
  const b = def.boss;
  if (b) {
    const id = b.id || b[0], bd = BOSSES[id];
    if (bd && !G.state.flags?.['boss_' + id]) zone.add(new Boss(bd, b.x ?? (b[1] * TILE + 8), b.y ?? (b[2] * TILE + 14)));
  }
}
function markCleared(key, i) {
  const cs = S(); if (!cs) return;
  let cl = cs.cleared[key]; if (!cl || cl.day !== today()) cl = cs.cleared[key] = { day: today(), ids: [] };
  if (!cl.ids.includes(i)) cl.ids.push(i);
}

// --- defeat -------------------------------------------------------------------------------------------
const wait = ms => new Promise(r => setTimeout(r, ms));
async function onDefeated() {
  if (defeating || !G.state) return; defeating = true;
  const st = G.state, p = G.player;
  try {
    st.stats ??= {}; st.stats.deaths = (st.stats.deaths || 0) + 1;
    await wait(500);
    if (G.ui?.fade) await G.ui.fade(1, 700);
    hazards.clear(); clearBossTimers(); hideBossBar();
    // gentle losses
    const lost = [];
    G.txLock = (G.txLock || 0) + 1;
    try {
      const coinLoss = Math.min(DEFEAT.coinMax, Math.floor((st.coins || 0) * DEFEAT.coinPct));
      if (coinLoss > 0 && G.systems.economy?.spendCoins?.(coinLoss, 'defeat')) lost.push(t('cb.lost_coins', { n: num(coinLoss) }));
      const slots = st.inv?.slots || [];
      const cand = [];
      for (let i = 0; i < slots.length; i++) {
        const s = slots[i]; if (!s || s.keep) continue; const d = ITEMS[s.id];
        if (!d || d.key || d.cat === 'quest' || d.cat === 'tool' || (d.rarity !== 'common' && d.rarity !== 'uncommon')) continue;
        if (s.q < 2) continue;
        cand.push(i);
      }
      for (let k = 0; k < DEFEAT.itemStacks && cand.length; k++) {
        const i = cand.splice(Math.floor(Math.random() * cand.length), 1)[0], s = slots[i];
        const q = Math.max(1, Math.floor(s.q * DEFEAT.itemPct)), id = s.id;
        const got = G.inventory?.takeFromSlot ? G.inventory.takeFromSlot(i, q, { reason: 'defeat' }) : 0;
        if (got) lost.push(`${got}× ${tr(ITEMS[id].name)}`);
      }
      st.player.hp = Math.max(1, Math.round(st.player.hpMax * DEFEAT.hp));
      st.player.st = Math.round(st.player.stMax * DEFEAT.st);
    } finally { G.txLock--; }
    G.systems.time?.advance?.(DEFEAT.minutes);
    if (p) { p._deadSent = false; p.state = 'move'; p.act = null; p.tool = null; p.vx = p.vy = 0; p.anim?.play('idle', { restart: true }); }
    if (G.world?.travel) await G.world.travel(DEFEAT.zone, DEFEAT.at, { fade: false, reason: 'defeat' });
    if (p) { p.iframes = COMBAT.wakeIframes; p.dir = 'down'; }
    if (G.ui?.fade) G.ui.fade(0, 700);
    await wait(750);
    events.emit('combat:woke', { lost });
    const body = document.createElement('div');
    for (const line of [t('cb.defeat_body'), lost.length ? t('cb.defeat_lost', { list: lost.join(', ') }) : t('cb.defeat_nolost')]) { const el = document.createElement('p'); el.textContent = line; body.append(el); }
    if (G.ui?.dialog) await G.ui.dialog({ title: t('cb.defeat_title'), body, actions: [{ label: t('cb.defeat_ok'), value: true, primary: true }] });
    G.systems.save?.autosave?.('defeat');
  } catch (e) { console.error(e); }
  finally { defeating = false; if (p && p.state === 'dead') { p.state = 'move'; p._deadSent = false; } }
}

// --- victory pose ---------------------------------------------------------------------------------------
function victory() {
  const p = G.player; if (!p || p.state === 'dead') return;
  setTimeout(() => {
    if (!G.player || G.player.state === 'dead' || G.mode !== 'play') return;
    const pl = G.player; if (pl.state === 'action' || pl.state === 'hurt' || pl.state === 'dodge') { pl.act = null; pl.state = 'move'; }
    pl.dir = 'down'; pl.startAction(VICTORY, null, null);
    G.audio?.stinger?.('quest_done') || G.audio?.sfx('quest_done', { x: pl.x, y: pl.y });
    G.particles?.emit('sparkle', pl.x, pl.y - 18, { n: 10, color: '#ffd877' });
  }, 900);
}

// --- overlays (after lighting): HP bars, alerts, stun stars, telegraph glow -------------------------------
function drawOverlay(ctx, cam) {
  const z = G.zone; if (!z || (!hazards.count && !hasFoes(z))) return;
  ctx.setTransform(1, 0, 0, 1, -cam.ox, -cam.oy);
  hazards.drawOverlay(ctx);
  const vx = cam.ox - 24, vy = cam.oy - 24, vw = cam.w + 48, vh = cam.h + 64;
  for (let i = 0; i < z.entities.length; i++) {
    const e = z.entities[i]; if (!e.drawOverlay || !e.alive || (e.kind !== 'monster' && e.kind !== 'boss')) continue;
    if (e.x < vx || e.x > vx + vw || e.y < vy || e.y > vy + vh) continue;
    e.drawOverlay(ctx);
  }
  ctx.setTransform(1, 0, 0, 1, 0, 0);
}
function hasFoes(z) { for (let i = 0; i < z.entities.length; i++) { const k = z.entities[i].kind; if (k === 'monster' || k === 'boss') return true; } return false; }

// --- dev / QA helper: spawn a monster near the player -------------------------------------------------
function spawn(id, dx = 40, dy = 0, o = {}) {
  const p = G.player, z = G.zone; if (!p || !z) return null;
  if (BOSSES[id]) { const b = new Boss(BOSSES[id], p.x + dx, p.y + dy); z.add(b); return b; }
  const d = ENEMIES[id]; if (!d) return null;
  const m = new Monster(d, p.x + dx, p.y + dy, { ...depthScale(z.def), dark: z.dark, ...o }); z.add(m); return m;
}

const combat = {
  id: 'combat',
  hazards,
  init() {
    registerAction(LIGHT);
    registerSpawner(zone => spawnZone(zone), 30);
    if (G.renderer?.on) { G.renderer.on('beforeEntities', ctx => hazards.drawGround(ctx)); G.renderer.on('overlay', drawOverlay); }
    events.on('zone:leave', () => { hazards.clear(); clearBossTimers(); hideBossBar(); charging = false; });
    events.on('player:defeated', () => { onDefeated(); });
    events.on('cinematic:start', p => { cine.id = p?.id || null; });
    events.on('cinematic:end', () => { cine.id = null; });
    events.on('monster:killed', p => { const st = G.state; if (st && !p?.summoned) { st.stats ??= {}; st.stats.kills = (st.stats.kills || 0) + 1; S().kills ??= {}; S().kills[p.id] = (S().kills[p.id] || 0) + 1; } });
    // mouse right button hold (the input layer only reports the press edge for the mouse)
    if (typeof window !== 'undefined') {
      window.addEventListener('pointerdown', e => { if (e.pointerType === 'mouse' && e.button === 2) mouseHeld = true; });
      window.addEventListener('pointerup', e => { if (e.pointerType === 'mouse' && e.button === 2) mouseHeld = false; });
      window.addEventListener('blur', () => { mouseHeld = false; });
    }
  },
  start() { S(); defeating = false; charging = false; holdT = 0; swingCombo = 0; lastLightEnd = -9; },
  update(dt) {
    if (G.mode !== 'play') return;
    hazards.update(dt);
    updateBossTimers(dt);
    updateSword(dt);
  },
  attack,
  // Flat damage reduction from the sword level (player.damage subtracts it, minimum 1 damage)
  defense() { return Math.floor(swordLevel() * COMBAT.defensePerSword); },
  victory,
  spawn,
  get charging() { return charging ? chargeLevel : 0; },
};
export default combat;
