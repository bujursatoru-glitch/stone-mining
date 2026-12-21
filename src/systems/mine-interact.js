// Prop interaction handlers owned by mining + economy (CONTRACTS §11):
// bin shop furnace workshop kitchen storage chest lift ladder_down ladder_up mine_entrance travel museum dig.
import { G } from '../G.js';
import { onInteract } from './interact.js';
import { h } from '../ui/ui.js';
import { ITEMS } from '../data/items.js';
import { ZONES } from '../data/zones.js';
import { FACILITIES } from '../data/tools.js';
import { SHOPS, shopIdForProp } from '../data/shops.js';
import { registerSpawner } from '../world/world.js';
import { RARITY } from '../art/palette.js';
import { t, tr, num } from '../i18n/i18n.js';

const icon = (id, s = 2) => G.atlas?.dataURL?.(id.includes(':') ? id : 'i:' + id, s) || '';
const zoneIdOf = () => { const id = G.zone?.id || 'greenhaven'; if (id.startsWith('mine:')) return id.split(':')[1]; return ZONES[id] ? id : (G.zone?.def?.parent || id); };
// Open a UI screen; if it is not available, run the fallback (keeps every interaction functional).
function openOr(id, params, fallback) {
  const el = G.ui?.open?.(id, params);
  if (!el && !G.ui?.isOpen?.(id) && fallback) fallback();
}
function itemRow(id, q, extra) {
  const d = ITEMS[id];
  return h('div', { class: 'sm-row r-' + (d?.rarity || 'common'), style: { display: 'flex', alignItems: 'center', gap: '8px', minHeight: '36px' } },
    h('img', { src: icon(id, 2), alt: '', width: 32, height: 32, style: { imageRendering: 'pixelated' } }),
    h('span', { style: { flex: '1', color: RARITY[d?.rarity]?.color || 'inherit' }, text: (q > 1 ? q + '× ' : '') + tr(d?.name) }),
    extra ? h('span', { text: extra }) : null);
}

// --- shipping bin: quick sell-all (with preview + rare warning) or the full sell screen ----------
async function binFlow(prop) {
  const E = G.systems.economy; const pv = E.previewSellAll();
  if (!pv.items.length) { G.ui.toast(t('econ.bin_nothing'), { icon: icon('ui:sell') }); openOr('shop', { shopId: 'bin', mode: 'sell' }); return; }
  const shown = pv.items.slice(0, 6);
  const body = h('div', { class: 'sm-preview' },
    h('p', { text: t('econ.bin_body') }),
    ...shown.map(e => itemRow(e.id, e.q, num(e.coins))),
    pv.items.length > shown.length ? h('p', { class: 'muted', text: t('econ.and_more', { n: pv.items.length - shown.length }) }) : null,
    pv.rare ? h('p', { class: 'warn', text: '⚠ ' + t('econ.rare_warning') }) : null,
    h('p', { class: 'total', text: t('econ.total', { coins: num(pv.coins) }) }));
  const tok = E.token();
  const v = await G.ui.dialog({ title: t('econ.bin_title'), body, dismiss: null, actions: [
    { label: t('econ.sell_all', { coins: num(pv.coins) }), value: 'all', primary: !pv.rare, danger: pv.rare },
    { label: t('econ.choose'), value: 'choose' },
    { label: t('btn.cancel'), value: null }] });
  if (v === 'all') {
    const coins = E.sellAllUnkept({ tx: tok });
    if (coins > 0) {
      G.audio?.sfx('sell'); setTimeout(() => G.audio?.sfx('coin'), 120);
      G.particles?.emit('coin', prop.x, prop.y - 12, { n: Math.min(16, 4 + Math.floor(coins / 100)) });
      G.particles?.popup('+' + num(coins), prop.x, prop.y - 24, '#ffd866');
      G.ui.toast(t('econ.sold_total', { coins: num(coins) }), { icon: icon('ui:coin'), kind: 'good' });
    } else if (E.lastError && E.lastError !== 'stale') G.ui.toast(E.errorText(), { kind: 'warn' });
  } else if (v === 'choose') openOr('shop', { shopId: 'bin', mode: 'sell' });
}

// --- shops ---------------------------------------------------------------------------------------
function shopIdFor(prop) { return shopIdForProp(prop, zoneIdOf()); }
// Merchant props (prompt 'prompt.merchant': hub stalls, the Emberdeep tent, the Sunscar dig camp) show the
// name of the shop they open in the interaction prompt / touch button instead of a fixed label.
registerSpawner(zone => {
  for (const p of zone.props) if (p.def?.interact === 'shop' && p.def.prompt === 'prompt.merchant') {
    const id = shopIdFor(p); p.promptText = () => tr(SHOPS[id]?.name) || t('prompt.merchant');
  }
});
async function shopFlow(prop) {
  const id = shopIdFor(prop), sh = SHOPS[id];
  if (!sh) return;
  if (sh.upgrades) {
    // Edda's forge: upgrade tools or buy supplies
    const v = await G.ui.dialog({ title: tr(sh.name), body: t('econ.forge_body'), dismiss: null, actions: [
      { label: t('econ.forge_upgrade'), value: 'up', primary: true }, { label: t('econ.forge_buy'), value: 'buy' }, { label: t('btn.close'), value: null }] });
    if (v === 'up') openOr('upgrade', { shopId: id, keys: sh.upgrades, title: tr(sh.name) }, () => G.ui.toast(tr(sh.name)));
    else if (v === 'buy') openOr('shop', { shopId: id });
    return;
  }
  openOr('shop', { shopId: id });
}

// --- museum: donate new specimens (toggle each), milestone rewards, open the ore book ------------
async function museumFlow() {
  const C = G.systems.collection; const list = C.donatable(); const pr = C.progress();
  const head = h('p', { text: t('col.museum_progress', { n: pr.donated, total: pr.museumTotal }) + (pr.next ? ' · ' + t('col.next_milestone', { n: pr.next.n }) : '') });
  if (!list.length) {
    const v = await G.ui.dialog({ title: t('col.museum'), body: h('div', {}, head, h('p', { text: t('col.nothing_new') })), dismiss: null,
      actions: [{ label: t('col.open_book'), value: 'book', primary: true }, { label: t('btn.close'), value: null }] });
    if (v === 'book') openOr('journal', { tab: 'collection' });
    return;
  }
  const kept = new Set(G.inventory.slots.filter(s => s && s.keep).map(s => s.id));
  const chosen = new Set(list.filter(id => !kept.has(id)));
  const rows = list.map(id => {
    const cb = h('input', { type: 'checkbox', style: { width: '22px', height: '22px' } }); cb.checked = chosen.has(id);
    cb.addEventListener('change', () => { if (cb.checked) chosen.add(id); else chosen.delete(id); });
    return h('label', { style: { display: 'flex', alignItems: 'center', gap: '6px', minHeight: '44px', cursor: 'pointer' } }, cb, itemRow(id, 1, kept.has(id) ? t('col.kept') : ''));
  });
  const body = h('div', { class: 'sm-museum' }, head, h('p', { text: t('col.donate_body') }), h('div', { style: { maxHeight: '46vh', overflowY: 'auto' } }, ...rows));
  const v = await G.ui.dialog({ title: t('col.museum'), body, dismiss: null, actions: [
    { label: t('col.donate'), value: 'donate', primary: true }, { label: t('col.open_book'), value: 'book' }, { label: t('btn.close'), value: null }] });
  if (v === 'donate') {
    let n = 0; for (const id of chosen) if (C.donate(id).ok) n++;
    if (!n) G.ui.toast(t('col.none_selected'));
  } else if (v === 'book') openOr('journal', { tab: 'collection' });
}

// --- home storage ----------------------------------------------------------------------------------
async function storageFlow() {
  const lv = G.state.fac?.home | 0; const size = FACILITIES.home.levels[Math.min(FACILITIES.home.levels.length - 1, lv)].storage || 0;
  if (!size) {
    const v = await G.ui.dialog({ title: t('craft.storage'), body: t('craft.storage_broken'), dismiss: null, actions: [
      { label: t('craft.repair_house'), value: 'up', primary: true }, { label: t('btn.close'), value: null }] });
    if (v === 'up') openOr('upgrade', { keys: ['home'], title: tr(FACILITIES.home.levels[lv].name) });
    return;
  }
  openOr('storage', { key: 'home', size, title: t('craft.storage') });
}

// --- lifts ---------------------------------------------------------------------------------------
async function liftMenu(M, zoneId, cur) {
  const floors = M.liftFloors(zoneId);
  const params = { zone: zoneId, floors, current: cur, surface: cur > 0 };
  openOr('lift', params, async () => {
    const acts = []; if (cur > 0) acts.push({ label: t('mine.surface'), value: 0 });
    for (const f of floors) if (f !== cur) acts.push({ label: t('hud.floor', { n: f }), value: f, primary: f === Math.max(...floors) });
    acts.push({ label: t('btn.cancel'), value: null });
    const v = await G.ui.dialog({ title: t('mine.lift_title', { zone: tr(ZONES[zoneId].name) }), body: t('mine.lift_body'), actions: acts, dismiss: null });
    if (v != null) M.liftTo(zoneId, v);
  });
}
async function liftFlow(M, prop) {
  const cur = M.current();
  if (cur) return liftMenu(M, cur.zone, cur.floor);
  const to = prop.opts?.to;
  if (to && ZONES[to]) {
    // hub lift (e.g. Mara's sealed lift in the Greenhaven quarry -> Emberdeep)
    if ((G.state.fac?.lift | 0) < 1) {
      G.audio?.sfx('ui_error');
      const v = await G.ui.dialog({ title: t('mine.lift_broken_title'), body: t('mine.lift_broken'), dismiss: null, actions: [
        { label: t('mine.repair_lift'), value: 'up', primary: true }, { label: t('btn.close'), value: null }] });
      if (v === 'up') openOr('upgrade', { keys: ['lift'], title: t('mine.lift_broken_title') });
      return;
    }
    const { zoneUnlocked, requirementList } = await import('./unlock.js');
    if (!zoneUnlocked(G.state, to)) {
      const reqs = requirementList(G.state, to).filter(r => !r.done).map(r => t(r.key, r));
      G.ui.toast(t('toast.locked_zone', { zone: tr(ZONES[to].name) }) + (reqs.length ? ' — ' + reqs.join(', ') : ''), { kind: 'warn', icon: icon('ui:lock') });
      G.audio?.sfx('ui_error'); return;
    }
    G.audio?.sfx('lift'); G.world.travel(to, prop.opts.at || 'lift', { reason: 'lift' });
    return;
  }
  const zid = prop.opts?.zone || zoneIdOf();
  if (ZONES[zid]?.mine) liftMenu(M, zid, 0);
}
function entranceFlow(M, prop) {
  const to = prop.opts?.to; let zid = zoneIdOf(), floor = 1;
  if (typeof to === 'string' && to.startsWith('mine:')) { const p = to.split(':'); zid = p[1]; floor = +p[2] || 1; }
  else if (to && ZONES[to]) zid = to;
  if (!ZONES[zid]?.mine) return;
  if (M.liftFloors(zid).length > 1) liftMenu(M, zid, 0);
  else M.enterMine(zid, floor);
}
// --- cart station ------------------------------------------------------------------------------------
function travelFlow(M) {
  openOr('travel', { from: zoneIdOf(), destinations: M.cartDestinations() }, async () => {
    const list = M.cartDestinations().filter(d => d.unlocked && !d.here);
    if (!list.length) { G.ui.toast(t('mine.no_destinations')); return; }
    const v = await G.ui.dialog({ title: t('prompt.travel'), body: t('mine.travel_body'), dismiss: null, actions: [...list.map(d => ({ label: d.name, value: d.id })), { label: t('btn.cancel'), value: null }] });
    if (v) M.cartTravel(v);
  });
}

export function installInteractions(M) {
  onInteract('mine_entrance', (pl, p) => entranceFlow(M, p));
  onInteract('ladder_down', () => M.descend());
  onInteract('ladder_up', () => M.ascend());
  onInteract('lift', (pl, p) => liftFlow(M, p));
  onInteract('dig', (pl, p) => M.dig(pl, p));
  onInteract('chest', (pl, p) => M.openChest(pl, p));
  onInteract('bin', (pl, p) => binFlow(p));
  onInteract('shop', (pl, p) => shopFlow(p));
  onInteract('furnace', (pl, p) => {
    const got = G.systems.crafting.collect();
    if (got.length) { G.audio?.sfx('pickup_rare'); got.forEach((g, i) => G.particles?.popup('+' + g.q + ' ' + tr(ITEMS[g.id]?.name), p.x, p.y - 24 - i * 9, '#ffd866')); G.particles?.emit('ember', p.x, p.y - 10, { n: 8 }); }
    openOr('crafting', { station: 'furnace', upgradeKey: 'furnace' });
  });
  onInteract('workshop', () => openOr('crafting', { station: 'workshop', upgradeKey: 'workshop' }));
  onInteract('kitchen', () => openOr('crafting', { station: 'kitchen' }));
  onInteract('storage', () => storageFlow());
  onInteract('museum', () => museumFlow());
  onInteract('travel', () => travelFlow(M));
}
