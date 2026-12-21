// Ranch (owner: SYS life): chickens (coop) and cows (barn). Buy animals, keep the feeder stocked
// with hay (or let them graze outside on fair days), pet them for friendship, collect eggs / milk
// each morning (bonus product with high friendship), upgrade the buildings for more room.
//   state.animals = [{uid, kind, v, name, pts, prod, fedDay, petDay, bought}]
//   state.ranch = { hay }
// Animals roam their yard (src/data/crops.js YARDS) between RANCH.hours on fair weather;
// otherwise they stay inside (products are collected from the building menu).
// Interaction handlers: coop, barn.
import { G } from '../G.js';
import { events } from '../core/events.js';
import { log } from '../core/log.js';
import { registerSpawner } from '../world/world.js';
import { onInteract } from './interact.js';
import { Animal } from '../world/entities/animal.js';
import { ANIMALS, RANCH, YARDS } from '../data/crops.js';
import { t, tr } from '../i18n/i18n.js';
import { walkable } from './life/path.js';
import { isWet, calendar } from './life/clock.js';
import { S, today, zoneKey, itemName, itemIconURL, canPay, pay, el, toastOnce } from './life/util.js';

const list = () => { const s = S(); if (!Array.isArray(s.animals)) s.animals = []; return s.animals; };
const ranch = () => { const s = S(); const r = s.ranch && typeof s.ranch === 'object' ? s.ranch : (s.ranch = { hay: RANCH.hayStart }); if (typeof r.hay !== 'number' || !isFinite(r.hay)) r.hay = RANCH.hayStart; return r; };
const level = b => Math.max(0, Math.min(RANCH[b].levels.length - 1, S().fac?.[b] | 0));
const capacity = b => RANCH[b].levels[level(b)].capacity;
const housed = b => list().filter(a => ANIMALS[a.kind]?.home === b);
const kindOf = b => RANCH[b].kind;
let checkT = 0;

function outsideNow() {
  const w = S().world; if (!w) return false;
  const season = calendar(w.day).seasonName;
  return !isWet(w.weather) && w.weather !== 'snow' && RANCH.grazeSeasons.includes(season) && w.min >= RANCH.hours[0] && w.min < RANCH.hours[1];
}
const yardOf = (z, b) => YARDS[zoneKey(z)]?.[b] || null;

// random walkable point inside the animal's yard (never the door tile or right next to it)
function yardPoint(a) {
  const z = a.zone, y = a.yard; if (!z || !y) return null;
  const g = G.systems.npcs?.walkGrid?.(z);
  for (let i = 0; i < 8; i++) {
    const tx = y.x + Math.floor(Math.random() * y.w), ty = y.y + Math.floor(Math.random() * y.h);
    if (y.door && Math.abs(tx - y.door[0]) <= 1 && Math.abs(ty - y.door[1]) <= 1) continue;
    if (g && !walkable(g, z.w, z.h, tx, ty)) continue;
    return { x: tx * 16 + 4 + Math.random() * 8, y: ty * 16 + 10 + Math.random() * 4 };
  }
  return null;
}
function spawnAnimals(z, fromDoor = false) {
  if (!YARDS[zoneKey(z)] || !G.state || !outsideNow()) return;
  for (const b of ['coop', 'barn']) {
    const y = yardOf(z, b); if (!y) continue;
    for (const rec of housed(b)) {
      if (z.entities.some(e => e.kind === 'animal' && e.alive && e.rec === rec)) continue;
      let x, yy;
      if (fromDoor && y.door) { x = y.door[0] * 16 + 8; yy = y.door[1] * 16 + 14; }
      else { const p = yardPoint({ zone: z, yard: y }) || { x: (y.x + 1) * 16, y: (y.y + 1) * 16 }; x = p.x; yy = p.y; }
      const a = new Animal(rec, x, yy, y); z.add(a);
      if (fromDoor) a.goal = yardPoint(a);
    }
  }
}
// Hourly-ish: animals go in at dusk / bad weather, come out in the morning.
function refreshYard() {
  const z = G.zone; if (!z || !YARDS[zoneKey(z)]) return;
  const out = outsideNow();
  if (out) spawnAnimals(z, true);
  else for (const e of z.entities) if (e.kind === 'animal' && e.alive && !e.leaving) { const y = e.yard; if (y?.door) e.goHome(y.door); else e.alive = false; }
}

// --- interaction ------------------------------------------------------------------------------
function collect(rec, x, y) {
  const item = ANIMALS[rec.kind].product; const q = rec.prod | 0; if (q <= 0) return 0;
  const added = G.inventory.add(item, q, { source: 'animal' }) || 0;
  if (!added) { toastOnce('bag_full', t('farm.bag_full'), { kind: 'warn' }); G.audio?.sfx('ui_error'); return 0; }
  rec.prod = q - added;
  if (x != null) { G.particles?.popup('+' + added + ' ' + itemName(item), x, y - 26, '#fff4d0'); G.particles?.emit('sparkle', x, y - 10, { color: '#fff4c0', n: 4 }); }
  G.audio?.sfx('pickup', { x, y });
  for (let i = 0; i < added; i++) events.emit('animal:product', { id: item, kind: rec.kind });
  return added;
}
function petAnimal(e, rec) {
  const first = rec.petDay !== today();
  if (first) { rec.petDay = today(); rec.pts = Math.min(RANCH.heartsMax, (rec.pts | 0) + RANCH.pet); }
  e.setAnim('happy'); e.mood = 2;
  G.audio?.sfx(ANIMALS[rec.kind].sfx, { x: e.x, y: e.y, pitch: 0.95 + Math.random() * 0.15 });
  G.particles?.emit('heart', e.x, e.y - (rec.kind === 'cow' ? 22 : 14), { n: first ? 3 : 1 });
  if (first) G.particles?.popup(rec.name, e.x, e.y - (rec.kind === 'cow' ? 30 : 22), '#ffd0dc');
}
function interactAnimal(e, player) {
  const rec = e.rec; player?.anim?.play?.('interact', { restart: true });
  if (rec.prod > 0) { collect(rec, e.x, e.y); e.setAnim('happy'); e.mood = 1; G.audio?.sfx(ANIMALS[rec.kind].sfx, { x: e.x, y: e.y, vol: 0.6 }); return; }
  petAnimal(e, rec);
}

// --- building menu ----------------------------------------------------------------------------
const heartsOf = rec => Math.floor((rec.pts | 0) / 100);
function animalRow(rec) {
  const hearts = heartsOf(rec); const fed = rec.fedDay === today() || rec.fedDay === today() - 1;
  return el('li', { style: { display: 'flex', justifyContent: 'space-between', gap: '10px', padding: '2px 0' } },
    el('span', { text: rec.name + ' — ' + t('ranch.kind_' + rec.kind) }),
    el('span', { text: '♥'.repeat(Math.min(10, hearts)) + '♡'.repeat(Math.max(0, 5 - hearts)) + (rec.prod > 0 ? '  ✦' : '') + (fed ? '' : '  ' + t('ranch.hungry')), style: { color: '#ffb0c0', whiteSpace: 'nowrap' } }));
}
async function buildingMenu(b, prop) {
  if (!G.state) return;
  G.audio?.sfx?.('door', { x: prop.x, y: prop.y, vol: 0.5 });
  for (let guard = 0; guard < 20; guard++) {
    const kind = kindOf(b); const def = ANIMALS[kind]; const animals = housed(b); const cap = capacity(b); const r = ranch();
    const ready = animals.reduce((n, a) => n + (a.prod | 0), 0);
    const lvl = level(b); const next = RANCH[b].levels[lvl + 1] || null;
    const body = el('div', { style: { textAlign: 'left' } },
      el('p', { text: t('ranch.' + b + '_desc', { n: animals.length, cap }) }),
      animals.length ? el('ul', { style: { listStyle: 'none', margin: '0 0 10px', padding: 0 } }, animals.map(animalRow)) : el('p', { text: t('ranch.empty_' + b), style: { opacity: 0.8 } }),
      el('p', { text: t('ranch.hay', { n: r.hay, max: RANCH.hayMax }) + (outsideNow() ? ' ' + t('ranch.grazing') : ''), style: { marginBottom: '6px' } }));
    const actions = [{ label: t('btn.close'), value: false }];
    if (ready > 0) actions.push({ label: t('ranch.collect', { n: ready, item: itemName(def.product) }), value: 'collect', primary: true });
    if (r.hay < RANCH.hayMax) actions.push({ label: t('ranch.buy_hay', { n: RANCH.hayBundle, price: RANCH.hayBundle * RANCH.hayPrice }), value: 'hay' });
    if (animals.length < cap) actions.push({ label: t('ranch.buy', { kind: t('ranch.kind_' + kind), price: def.price }), value: 'buy' });
    if (next) actions.push({ label: t('ranch.upgrade', { name: tr(next.name) }), value: 'upgrade' });
    const v = await G.ui.dialog({ title: tr(RANCH[b].levels[lvl].name), body, actions, dismiss: false });
    if (!v) return;
    if (v === 'collect') {
      let n = 0; for (const a of animals) n += collect(a, prop.x, prop.y - 4);
      if (n) G.ui.toast(t('ranch.collected', { n, item: itemName(def.product) }), { icon: itemIconURL(def.product) });
    } else if (v === 'hay') {
      const price = RANCH.hayBundle * RANCH.hayPrice;
      if (!pay({ coins: price }, 'hay')) { G.audio?.sfx('ui_error'); G.ui.toast(t('ranch.no_coins'), { kind: 'warn' }); continue; }
      r.hay = Math.min(RANCH.hayMax, r.hay + RANCH.hayBundle); G.audio?.sfx('buy');
    } else if (v === 'buy') {
      if (!pay({ coins: def.price }, 'animal')) { G.audio?.sfx('ui_error'); G.ui.toast(t('ranch.no_coins'), { kind: 'warn' }); continue; }
      const rec = newAnimal(kind);
      list().push(rec); G.audio?.sfx(def.sfx); G.audio?.sfx('buy', { vol: 0.6 });
      G.ui.toast(t('ranch.bought', { name: rec.name, kind: t('ranch.kind_' + kind) }), { kind: 'good', ms: 3400 });
      events.emit('animal:bought', { kind, uid: rec.uid });
      if (G.zone) spawnAnimals(G.zone, true);
    } else if (v === 'upgrade' && next) {
      const { costList } = await import('../ui/components.js');
      const ok = canPay(next.cost);
      const c = await G.ui.dialog({ title: t('ranch.upgrade_title', { name: tr(next.name) }), body: el('div', {}, el('p', { text: t('ranch.upgrade_body', { cap: next.capacity }) }), costList(next.cost)), actions: [{ label: t('btn.cancel'), value: false }, { label: t('ranch.upgrade_do'), value: true, primary: ok }], dismiss: false });
      if (!c) continue;
      if (!ok || !pay(next.cost, 'ranch')) { G.audio?.sfx('ui_error'); G.ui.toast(t('ranch.cannot'), { kind: 'warn' }); continue; }
      S().fac[b] = lvl + 1; G.audio?.sfx('upgrade');
      G.particles?.emit('ring', prop.x, prop.y - 20, { color: '#ffd866' }); G.particles?.emit('sparkle', prop.x, prop.y - 30, { color: '#fff0b0', n: 12 });
      G.ui.toast(t('ranch.upgraded', { name: tr(next.name) }), { kind: 'good', ms: 3600 });
      events.emit('upgrade:done', { key: b, level: lvl + 1 });
      G.systems.save?.autosave?.('upgrade');
    }
  }
}
function newAnimal(kind) {
  const names = RANCH.names[kind] || ['Pip']; const used = new Set(list().map(a => a.name));
  const free = names.filter(n => !used.has(n)); const name = free.length ? free[Math.floor(Math.random() * free.length)] : names[0] + ' ' + (list().length + 1);
  const v = kind === 'chicken' ? (Math.random() < 0.35 ? 'chicken_brown' : 'chicken') : (Math.random() < 0.3 ? 'cow_brown' : 'cow');
  return { uid: Date.now().toString(36) + Math.floor(Math.random() * 1e4).toString(36), kind, v, name, pts: 0, prod: 0, fedDay: today(), petDay: 0, bought: today() };
}

// --- night ------------------------------------------------------------------------------------
function night(ctx) {
  const r = ranch(); const sum = ctx.summary || {};
  const graze = RANCH.grazeSeasons.includes(calendar(ctx.prevDay).seasonName) && !isWet(ctx.prevWeather || 'sun');
  for (const a of list()) {
    if (!ANIMALS[a.kind]) continue;
    let fed = graze && a.bought <= ctx.prevDay;
    if (!fed && r.hay > 0) { r.hay -= 1; fed = true; }
    if (fed) {
      a.fedDay = ctx.prevDay; a.pts = Math.min(RANCH.heartsMax, (a.pts | 0) + RANCH.fed + (graze ? RANCH.outsideBonus : 0));
      if (a.bought < ctx.day) {
        const bonus = (a.pts | 0) >= RANCH.goodQuality && Math.random() < 0.35 ? 1 : 0;
        const before = a.prod | 0; a.prod = Math.min(3, before + 1 + bonus); sum.products = (sum.products || 0) + (a.prod - before);
      }
    } else a.pts = Math.max(0, (a.pts | 0) + RANCH.hungry);
  }
  if (list().length && r.hay <= 2) sum.notes?.push({ text: t('ranch.low_hay', { n: r.hay }) });
}

const system = {
  id: 'animals',
  init() {
    registerSpawner((zone) => { try { spawnAnimals(zone); } catch (e) { log.error('animal spawn', e); } }, 40);
    onInteract('coop', (pl, p) => buildingMenu('coop', p));
    onInteract('barn', (pl, p) => buildingMenu('barn', p));
    events.on('time:hour', () => { if (G.state) refreshYard(); });
  },
  start(state) { ranch(); list(); for (const a of list()) { a.pts ??= 0; a.prod ??= 0; a.v ??= a.kind; a.name ??= 'Pip'; a.uid ??= Math.random().toString(36).slice(2); } checkT = 0; },
  update(dt) { checkT -= dt; if (checkT <= 0) { checkT = 5; if (G.state) refreshYard(); } },
  night, yardPoint, interactAnimal,
  list: () => list().slice(), hay: () => ranch().hay, capacity, level,
  // QA helper: add an animal directly (dev eval / tests)
  devAdd(kind = 'chicken') { const rec = newAnimal(kind); list().push(rec); if (G.zone) spawnAnimals(G.zone); return rec; },
};
export default system;
