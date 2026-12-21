// Pets (owner: SYS life): a stray cat and dog turn up by the homestead (day PET_TUNING.strayDay or
// flag pet_offer); the player adopts one and names it. The companion follows the player into every
// zone, can be petted once a day for friendship, finds small items (surface: next morning by the
// bed; mines: the cat sniffs out ore), and the dog barks when monsters approach.
//   state.pets = [{id: 'cat'|'dog', v: variant, name, pts, petDay, find, adopted}]
//   state.petStrays = { cat: variant, dog: variant }   (chosen once per save)
// Animations: a:<variant>:<anim>:<d|u|s>:<f> (creature art) else lf:<variant>:... (life fallback).
import { G } from '../G.js';
import { events } from '../core/events.js';
import { log } from '../core/log.js';
import { registerSpawner } from '../world/world.js';
import { Pet } from '../world/entities/pet.js';
import { PETS, PET_TUNING } from '../data/crops.js';
import * as petArt from '../art/creatures/pets.js';
import { LIFE_CRITTERS } from './life/critters-art.js';
import { t, tr } from '../i18n/i18n.js';
import { rng, strSeed } from '../core/rng.js';
import { S, today, zoneKey, itemName, itemIconURL, el, toastOnce } from './life/util.js';

const T = PET_TUNING;
const STRAY_SPOTS = { cat: [21, 47], dog: [17, 48] };     // greenhaven tiles by the house / farm gate
const pets = () => { const s = S(); if (!Array.isArray(s.pets)) s.pets = []; return s.pets; };
const companion = () => pets()[0] || null;
let ent = null, sniffT = 60, barkCd = 0, offerShown = false;

function variantsOf(kind) {
  const art = petArt.PET_VARIANTS;
  let list = Array.isArray(art) ? art.filter(v => String(v).startsWith(kind)) : (art && Array.isArray(art[kind]) ? art[kind] : null);
  if (!list || !list.length) list = Object.keys(LIFE_CRITTERS).filter(v => v.startsWith(kind + '_'));
  return list;
}
function strays() {
  const s = S();
  if (!s.petStrays || typeof s.petStrays !== 'object') {
    const r = rng(strSeed('pets|' + (s.seed >>> 0)));
    s.petStrays = { cat: r.pick(variantsOf('cat')), dog: r.pick(variantsOf('dog')) };
  }
  return s.petStrays;
}
const offerOpen = () => !companion() && (today() >= T.strayDay || !!(G.systems.quests?.flag?.('pet_offer') || S().flags?.pet_offer));
const strayMark = () => offerOpen();

function spawnPets(zone) {
  ent = null;
  if (!G.state) return;
  const p = companion();
  if (p) {
    const pl = G.player; const def = PETS[p.id] || PETS.cat;
    let x = pl.x - 10, y = pl.y + 4;
    if (zone.solidTile(Math.floor(x / 16), Math.floor((y - 2) / 16))) { x = pl.x; y = pl.y; }
    // morning at home with a find: waiting by the bed
    ent = new Pet(p, x, y, { speed: def.speed, sfx: def.sfx });
    zone.add(ent);
    return;
  }
  if (zoneKey(zone) === 'greenhaven' && offerOpen()) {
    const v = strays();
    for (const kind of ['cat', 'dog']) {
      const [tx, ty] = STRAY_SPOTS[kind];
      const rec = { id: kind, v: v[kind], name: tr(PETS[kind].name), pts: 0 };
      zone.add(new Pet(rec, tx * 16 + 8, ty * 16 + 12, { stray: true, speed: PETS[kind].speed, sfx: PETS[kind].sfx }));
    }
  }
}

// --- interaction ---------------------------------------------------------------------------------
async function adopt(e) {
  const kind = e.rec.id; const def = PETS[kind];
  const names = def.names.slice(); const r = Math.floor(Math.random() * names.length);
  const pick = [names[r], names[(r + 2) % names.length], names[(r + 4) % names.length]];
  e.happy(2); G.audio?.sfx(def.sfx, { x: e.x, y: e.y });
  const body = el('div', {}, el('p', { text: t('pet.adopt_body', { kind: tr(def.name).toLowerCase(), perk: G.settings?.lang === 'en' ? def.perkEn : def.perk }) }), el('p', { text: t('pet.adopt_name'), style: { marginBottom: '4px' } }));
  const v = await G.ui.dialog({ title: t('pet.adopt_title', { kind: tr(def.name) }), body, actions: [{ label: t('pet.not_now'), value: false }, ...pick.map((n, i) => ({ label: n, value: n, primary: i === 0 }))], dismiss: false });
  if (!v) { G.audio?.sfx(def.sfx, { x: e.x, y: e.y, pitch: 0.85, vol: 0.6 }); return; }
  const rec = { id: kind, v: e.rec.v, name: v, pts: 40, petDay: today(), find: null, adopted: today() };
  pets().push(rec);
  // the other stray wanders off, the new friend joins the player
  const z = G.zone;
  for (const o of z.entities) if (o.kind === 'pet' && o.alive && o.stray) { G.particles?.emit('dust', o.x, o.y, { n: 4 }); o.alive = false; }
  ent = new Pet(rec, e.x, e.y, { speed: def.speed, sfx: def.sfx }); z.add(ent); ent.happy(3);
  G.particles?.emit('heart', e.x, e.y - 14, { n: 6 }); G.audio?.sfx('quest_done', { vol: 0.7 });
  G.ui.toast(t('pet.adopted', { name: v }), { kind: 'good', ms: 4000 });
  events.emit('pet:adopted', { id: kind, name: v, variant: rec.v });
  G.systems.save?.autosave?.('pet');
}
function interactPet(e, player) {
  if (e.stray) { adopt(e); return; }
  const rec = e.rec; const def = PETS[rec.id] || PETS.cat;
  player?.anim?.play?.('interact', { restart: true });
  if (rec.find) {
    const item = rec.find; const added = G.inventory.add(item, 1, { source: 'pet' }) || 0;
    if (added) {
      rec.find = null; e.happy(2);
      G.particles?.popup('+1 ' + itemName(item), e.x, e.y - 22, '#ffe8a8'); G.audio?.sfx('pickup', { x: e.x, y: e.y });
      G.ui.toast(t('pet.found', { name: rec.name, item: itemName(item) }), { icon: itemIconURL(item) });
      return;
    }
    toastOnce('bag_full', t('farm.bag_full'), { kind: 'warn' });
  }
  const first = rec.petDay !== today();
  if (first) { rec.petDay = today(); rec.pts = Math.min(T.heartsMax, (rec.pts | 0) + T.pet); }
  e.happy(first ? 3 : 1);
  G.audio?.sfx(def.sfx, { x: e.x, y: e.y, pitch: 0.95 + Math.random() * 0.15 });
  G.particles?.emit('heart', e.x, e.y - 14, { n: first ? 4 : 1 });
  if (first && rec.pts >= 1000) toastOnce('pet_max', t('pet.best_friend', { name: rec.name }), { kind: 'good' }, 600);
  events.emit('pet:petted', { id: rec.id, first });
}

// --- daily + perks -----------------------------------------------------------------------------
function weighted(list, r) { let tot = 0; for (const e of list) tot += e[1]; let x = r * tot; for (const e of list) { x -= e[1]; if (x <= 0) return e[0]; } return list[0][0]; }
function night(ctx) {
  const p = companion(); if (!p) return;
  if (p.petDay !== ctx.prevDay) p.pts = Math.max(0, (p.pts | 0) - 4);       // a little lonely without a pat
  if (!p.find && (p.pts | 0) >= T.findHearts && Math.random() < T.findChance) {
    p.find = weighted(T.finds, Math.random());
    ctx.summary?.notes?.push({ text: t('pet.has_find', { name: p.name }) });
  }
}
function mineFloor(z) { return typeof z?.id === 'string' && z.id.startsWith('mine:'); }
function perks(dt) {
  const p = companion(); if (!p || !ent || !ent.alive || G.mode !== 'play') return;
  const z = G.zone; if (!z) return;
  barkCd -= dt;
  if (p.id === 'dog' && barkCd <= 0 && (G.frame & 15) === 0) {
    for (const e of z.entities) {
      if ((e.kind === 'monster' || e.kind === 'boss') && e.alive && e.st !== 'dead' && Math.abs(e.x - G.player.x) < T.barkRange && Math.abs(e.y - G.player.y) < T.barkRange) {
        barkCd = 9; ent.dir = e.x < ent.x ? 'left' : 'right'; ent.happy(1);
        G.audio?.sfx('bark', { x: ent.x, y: ent.y }); G.particles?.popup('!', ent.x, ent.y - 20, '#ffcf6a');
        toastOnce('bark', t('pet.bark', { name: p.name }), { kind: 'warn', ms: 1800 }, 20);
        break;
      }
    }
  }
  if (p.id === 'cat' && mineFloor(z)) {
    sniffT -= dt;
    if (sniffT <= 0) {
      sniffT = 75 + Math.random() * 60;
      if ((p.pts | 0) < T.findHearts * 0.5) return;
      const item = weighted(T.mineFinds, Math.random());
      import('../world/entities/pickup.js').then(({ Pickup }) => {
        if (!ent || !ent.alive || G.zone !== z) return;
        z.add(new Pickup(item, 1, ent.x, ent.y - 2, { vz: 70, vx: (Math.random() - 0.5) * 40, vy: 12 }));
        ent.happy(2); G.audio?.sfx('meow', { x: ent.x, y: ent.y });
        G.particles?.popup(t('pet.sniffed', { name: p.name }), ent.x, ent.y - 24, '#ffe8a8');
      }).catch(e => log.error('pet find', e));
    }
  }
}

const system = {
  id: 'pets',
  init() {
    registerSpawner((zone) => { try { spawnPets(zone); } catch (e) { log.error('pet spawn', e); } }, 50);
    events.on('flag', p => { if (p && p.name === 'pet_offer' && G.state && G.zone && zoneKey(G.zone) === 'greenhaven' && !companion() && !G.zone.entities.some(e => e.kind === 'pet' && e.alive)) spawnPets(G.zone); });
  },
  start() { ent = null; pets(); sniffT = 60; barkCd = 0; offerShown = false; for (const p of pets()) { p.v ??= (variantsOf(p.id || 'cat')[0]); p.pts ??= 0; p.name ??= tr(PETS[p.id]?.name) || 'Pip'; } },
  update(dt) {
    if (!G.state) return;
    perks(dt);
    // first sight of the strays: a gentle hint
    if (!offerShown && !companion() && ent === null && G.zone && zoneKey(G.zone) === 'greenhaven' && offerOpen() && G.mode === 'play' && (G.frame % 60) === 0) {
      const pl = G.player; const [tx, ty] = STRAY_SPOTS.cat;
      if (pl && Math.abs(pl.x - (tx * 16 + 8)) < 120 && Math.abs(pl.y - (ty * 16)) < 80) { offerShown = true; G.ui?.toast?.(t('pet.strays_hint'), { ms: 3800 }); }
    }
  },
  night, interactPet, strayMark,
  companion: () => companion(), entity: () => ent,
  hearts: () => Math.floor((companion()?.pts | 0) / 100),
  // QA helper: adopt directly (dev eval)
  devAdopt(kind = 'cat', name = 'Mochi') {
    if (companion()) return companion();
    const rec = { id: kind, v: strays()[kind], name, pts: 120, petDay: 0, find: null, adopted: today() };
    pets().push(rec); if (G.zone) { for (const o of G.zone.entities) if (o.kind === 'pet') o.alive = false; spawnPets(G.zone); }
    events.emit('pet:adopted', { id: kind, name }); return rec;
  },
};
export default system;
