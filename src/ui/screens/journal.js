// Journal (L / J): quests, ore book, museum, story replay (cinematics + Mara's pages), achievements
// and local statistics. Owner: UI screens B.
// params: { tab: 'quests'|'collection'|'museum'|'story'|'ach'|'stats', item?: itemId, quest?: id }
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { ITEMS } from '../../data/items.js';
import { ZONES } from '../../data/zones.js';
import { NPCS } from '../../data/npcs.js';
import { RECIPES } from '../../data/recipes.js';
import { TOOLS, FACILITIES } from '../../data/tools.js';
import { zoneUnlocked } from '../../systems/unlock.js';
import { fmtPlaytime, sheet, seasonName } from '../shell-kit.js';
import {
  h, t, tr, num, chrome, navKeys, closeSheet, uiImg, itemImg, itemName, zoneName, hubOf, tabBar, cycleTab, bar, btn, empty, safe, sfx, click, portrait, dur, reveal, RARITIES,
} from './u2-kit.js';
import { glyphImg } from './u2-glyphs.js';

const sys = id => G.systems?.[id];
const S0 = () => G.state;
const RK = r => Math.max(0, RARITIES.indexOf(r));
const CAT_LABEL = { ore: 'u2.j.cat_ore', fossil: 'u2.j.cat_fossil', relic: 'u2.j.cat_relic', geode: 'u2.j.cat_geode' };
// scene id -> zone style for the replay card art
const SCENE_ZONE = {
  opening: 'greenhaven', first_mine: 'greenhaven', first_rare: 'greenhaven', chapter_2: 'greenhaven', bridge: 'mosslight', arrive_mosslight: 'mosslight',
  chapter_3: 'mosslight', lift_repaired: 'emberdeep', arrive_emberdeep: 'emberdeep', boss_ember_golem: 'emberdeep', chapter_4: 'sunscar', arrive_sunscar: 'sunscar',
  chapter_5: 'frostglass', arrive_frostglass: 'frostglass', chapter_6: 'verdant', pump_restored: 'verdant', arrive_verdant: 'verdant', chapter_7: 'starfall',
  observatory: 'starfall', arrive_starfall: 'starfall', gate: 'veinbelow', chapter_8: 'veinbelow', arrive_veinbelow: 'veinbelow', boss_deep_warden: 'veinbelow', ending: 'greenhaven',
};
const SCENE_GLYPH = id => id.startsWith('boss_') ? 'gate' : id.startsWith('arrive_') ? 'exit' : id.startsWith('chapter_') ? 'board' : id === 'bridge' ? 'bridge' : id === 'lift_repaired' ? 'lift' : id === 'observatory' ? 'star' : id === 'gate' ? 'gate' : id === 'first_mine' ? 'mine' : id === 'first_rare' ? 'star' : id === 'pump_restored' ? 'well' : 'home';

// ---------------------------------------------------------------------------------------------
function build(params = {}) {
  const st = { tab: params.tab || 'quests', quest: params.quest || null, item: params.item || null, cat: 'all', showDone: false };
  if (params.item && !params.tab) st.tab = 'collection';
  const c = chrome({ title: t('u2.j.title'), icon: 'journal', cls: 'u2-panel u2-jp', wide: 'min(1240px, 100%)' });
  c.body.classList.remove('scroll'); c.body.classList.add('u2-body');
  const tabs = tabBar([
    { id: 'quests', label: t('u2.j.quests'), icon: 'quest' }, { id: 'collection', label: t('u2.j.collection'), icon: 'gem' },
    { id: 'museum', label: t('u2.j.museum'), icon: 'g:museum' }, { id: 'story', label: t('u2.j.story'), icon: 'book' },
    { id: 'ach', label: t('u2.j.ach'), icon: 'star' }, { id: 'stats', label: t('u2.j.stats'), icon: 'clock' },
  ], st.tab, id => { st.tab = id; render(); }, t('u2.j.title'));
  const pane = h('div', { class: 'u2-jpane' });
  c.body.append(h('div', { class: 'u2-toprow' }, tabs), pane);
  c.root._tabs = tabs;
  const render = () => {
    closeSheet(c.root);
    pane.replaceChildren();
    try {
      ({ quests: renderQuests, collection: renderBook, museum: renderMuseum, story: renderStory, ach: renderAch, stats: renderStats }[st.tab] || renderQuests)();
    } catch (e) { console.error('journal tab ' + st.tab, e); pane.replaceChildren(empty(t('u2.j.unavailable'), 'journal')); }
  };
  c.root._render = render;

  // ---------------------------------------------------------------- quests
  function renderQuests() {
    const Q = sys('quests');
    const active = safe(() => Q.active(), []) || [];
    const done = safe(() => Q.completed(), []) || [];
    const avail = (safe(() => Q.available(), []) || []).filter(v => v.ready);
    const groups = [
      ['main', t('quest.main'), active.filter(v => v.kind === 'main')],
      ['side', t('quest.side'), active.filter(v => v.kind === 'side')],
      ['daily', t('u2.j.requests'), active.filter(v => v.kind === 'daily')],
      ['avail', t('u2.j.available'), avail],
    ];
    const list = h('div', { class: 'u2-qcol scroll', role: 'listbox', 'aria-label': t('u2.j.quests') });
    const det = h('div', { class: 'u2-qdet scroll' });
    pane.append(h('div', { class: 'u2-split' }, list, det));
    const all = [...active, ...avail, ...done];
    if (!st.quest || !all.some(v => v.id === st.quest)) st.quest = (safe(() => Q.tracked(), null)?.id) || active[0]?.id || avail[0]?.id || done[0]?.id || null;
    const rows = [];
    const row = (v, kind) => {
      const pr = kind === 'done' ? 1 : kind === 'avail' ? 0 : (safe(() => Q.progress(v.id), null)?.frac ?? 0);
      const b = h('button', { class: 'u2-qrow k-' + kind + (v.tracked ? ' tracked' : ''), type: 'button', role: 'option', 'data-id': v.id, 'aria-selected': String(v.id === st.quest), onclick: () => { if (st.quest !== v.id) { sfx('ui_tab'); st.quest = v.id; sel(); } } },
        glyphImg(kind === 'main' ? 'quest' : kind === 'daily' ? 'board' : kind === 'avail' ? 'npc' : kind === 'done' ? 'star' : 'mail', 2),
        h('span', { class: 'u2-qrow-t' }, h('b', { text: v.title }), h('small', { text: kind === 'main' && v.chapter ? t('quest.chapter', { n: v.chapter }) + (v.chapterTitle ? ' · ' + v.chapterTitle : '') : kind === 'avail' ? t('u2.j.talk_to', { npc: v.giverName }) : v.giverName ? t('quest.giver', { npc: v.giverName }) : '' }),
          kind !== 'avail' && kind !== 'done' ? bar(Math.round(pr * 100), 100, kind === 'main' ? 'gold' : 'vein') : null),
        v.tracked ? h('span', { class: 'u2-pin', title: t('quest.tracked') }, uiImg('map', 1)) : null);
      rows.push(b); return b;
    };
    let any = false;
    for (const [k, title, items] of groups) {
      if (!items.length) continue; any = true;
      list.append(h('h4', { class: 'u2-gh' }, h('span', { text: title }), h('span', { class: 'u2-count', text: String(items.length) })), ...items.map(v => row(v, k)));
    }
    if (done.length) {
      const tg = h('button', { class: 'u2-gh u2-toggle', type: 'button', 'aria-expanded': String(st.showDone), onclick: () => { click(); st.showDone = !st.showDone; render(); } },
        h('span', { text: t('u2.j.completed') }), h('span', { class: 'u2-count', text: String(done.length) }), h('span', { class: 'u2-chev', text: st.showDone ? '▾' : '▸' }));
      list.append(tg); if (st.showDone) list.append(...done.slice().reverse().map(v => row(v, 'done')));
    }
    if (!any && !done.length) list.append(empty(t('quest.none'), 'quest'));
    const sel = () => {
      for (const b of rows) b.setAttribute('aria-selected', String(b.dataset.id === st.quest));
      const v = all.find(x => x.id === st.quest);
      det.replaceChildren(v ? questDetail(v, done.includes(v) ? 'done' : avail.includes(v) ? 'avail' : v.kind) : empty(t('quest.none'), 'quest'));
      det.scrollTop = 0;
    };
    sel();
  }
  function questDetail(v, kind) {
    const Q = sys('quests'); const out = h('div', { class: 'u2-qd' });
    const kindLabel = kind === 'main' ? t('quest.main') : kind === 'daily' ? t('u2.j.requests') : kind === 'avail' ? t('u2.j.available') : kind === 'done' ? t('u2.j.completed') : t('quest.side');
    out.append(h('div', { class: 'u2-qd-k k-' + kind }, h('span', { text: kindLabel }), v.chapter ? h('span', { text: t('quest.chapter', { n: v.chapter }) + (v.chapterTitle ? ' — ' + v.chapterTitle : '') }) : null));
    out.append(h('h3', { class: 'u2-qd-t', text: v.title }));
    if (v.giver) out.append(h('div', { class: 'u2-giver' }, portrait(v.giver, kind === 'done' ? 'happy' : 'neutral', 'u2-por'), h('div', {}, h('b', { text: v.giverName }), h('small', { text: t('u2.j.giver') }))));
    if (v.desc) out.append(h('p', { class: 'u2-qd-d', text: v.desc }));
    const objs = v.objectives || [];
    if (objs.length) {
      out.append(h('h4', { text: t('u2.j.objectives') }));
      out.append(h('ol', { class: 'u2-objs' }, objs.map(o => h('li', { class: (o.done ? 'done' : o.current ? 'cur' : 'todo') },
        h('span', { class: 'u2-chk', 'aria-hidden': 'true' }, o.done ? uiImg('check', 1) : null),
        h('div', { class: 'u2-obj' },
          h('span', { text: o.text }),
          o.items ? h('div', { class: 'u2-oitems' }, o.items.map(it => h('span', { class: 'u2-oitem' + (it.have >= it.n ? ' ok' : '') }, itemImg(it.id, 2), h('span', { text: num(it.have) + '/' + num(it.n) })))) : null,
          !o.done && o.n > 1 ? h('div', { class: 'u2-oprog' }, bar(Math.min(o.cur, o.n), o.n, 'vein'), h('small', { text: num(Math.min(o.cur, o.n)) + ' / ' + num(o.n) })) : null,
          o.whereName && !o.done ? h('small', { class: 'u2-where2' }, glyphImg('pin', 1), h('span', { text: o.whereName })) : null)))));
    }
    if (kind === 'avail' && v.prereq?.length) out.append(h('h4', { text: t('quest.prereq') }), h('ul', { class: 'u2-reqs dark' }, v.prereq.map(p => h('li', {}, h('span', { text: p })))));
    const r = v.rewards || {};
    if (r.coins || r.items?.length || r.hearts) {
      out.append(h('h4', { text: t('quest.rewards') }));
      out.append(h('div', { class: 'u2-rewards' },
        r.coins ? h('span', { class: 'u2-rw coin' }, uiImg('coin', 2), h('b', { text: num(r.coins) })) : null,
        ...(r.items || []).map(([id, q]) => h('span', { class: 'u2-rw r-' + (ITEMS[id]?.rarity || 'common'), title: itemName(id) }, itemImg(id, 2), h('span', { text: (q > 1 ? q + '× ' : '') + itemName(id) }))),
        ...(r.hearts ? Object.keys(r.hearts).map(n => h('span', { class: 'u2-rw heart' }, uiImg('heart', 2), h('span', { text: t('u2.j.friend', { npc: tr(NPCS[n]?.name) || n.charAt(0).toUpperCase() + n.slice(1) }) }))) : [])));
    }
    const acts = h('div', { class: 'u2-acts' });
    if ((kind === 'main' || kind === 'side' || kind === 'daily') && !v.done) {
      const on = !!v.tracked;
      acts.append(btn(on ? t('u2.j.untrack') : t('quest.track'), () => {
        const ok = safe(() => Q.track(on ? null : v.id), false);
        if (ok !== false) { G.ui.toast(on ? t('u2.j.untracked') : t('u2.j.now_tracking', { title: v.title }), { icon: null, kind: 'quest', ms: 1600 }); render(); }
        else sfx('ui_error');
      }, on ? 'ghost' : 'primary', 'map'));
    }
    const cur = objs[Math.max(0, v.current ?? 0)];
    if (cur?.where && !v.done && kind !== 'done') {
      const hub = hubOf(cur.where);
      if (ZONES[hub]) acts.append(btn(t('u2.j.show_map'), () => { G.ui.close('journal'); setTimeout(() => G.ui.open('map', { tab: hub === hubOf(G.zone?.id) ? 'local' : 'world', zone: hub }), 170); }, '', 'globe'));
    }
    if (acts.children.length) out.append(acts);
    return out;
  }

  // ---------------------------------------------------------------- ore book
  function renderBook() {
    const C = sys('collection');
    const list = safe(() => C.list(), []) || [];
    const pr = safe(() => C.progress(), null) || { found: list.filter(e => e.found).length, total: list.length };
    const cats = ['all', ...new Set(list.map(e => e.cat))];
    const head = h('div', { class: 'u2-bookhead' },
      h('div', { class: 'u2-prog' }, h('b', { text: t('u2.j.found_n', { n: pr.found, total: pr.total }) }), bar(pr.found, pr.total, 'gold')),
      h('div', { class: 'u2-filters', role: 'radiogroup', 'aria-label': t('u2.j.category') }, cats.map(k => h('button', {
        class: 'u2-fchip', type: 'button', role: 'radio', 'aria-checked': String(st.cat === k),
        onclick: () => { if (st.cat !== k) { sfx('ui_tab'); st.cat = k; render(); } },
      }, k === 'all' ? t('u2.j.all') : t(CAT_LABEL[k] || ('u2.j.cat_' + k))))));
    const grid = h('div', { class: 'u2-book scroll' });
    const det = h('div', { class: 'u2-idet scroll' });
    pane.append(head, h('div', { class: 'u2-split book' }, grid, det));
    const shown = list.filter(e => st.cat === 'all' || e.cat === st.cat);
    if (!shown.length) { grid.append(empty(t('u2.j.book_empty'), 'gem')); det.append(empty(t('u2.j.pick_item'), 'gem')); return; }
    if (!st.item || !shown.some(e => e.id === st.item)) st.item = (shown.find(e => e.found) || shown[0]).id;
    const cells = [];
    for (const r of RARITIES) {
      const items = shown.filter(e => e.rarity === r); if (!items.length) continue;
      const n = items.filter(e => e.found).length;
      grid.append(h('h4', { class: 'u2-gh r-' + r }, h('span', { class: 'badge r-' + r, text: t('rarity.' + r) }), h('span', { class: 'u2-count', text: n + '/' + items.length })));
      grid.append(h('div', { class: 'u2-cells' }, items.map(e => {
        const b = h('button', { class: 'u2-cell u2-rf r-' + e.rarity + (e.found ? '' : ' unknown') + (e.donated ? ' donated' : ''), type: 'button', 'data-id': e.id, 'aria-pressed': String(e.id === st.item), 'aria-label': e.found ? itemName(e.id) + ' — ' + t('rarity.' + e.rarity) : t('u2.col.unknown') + ' — ' + t('rarity.' + e.rarity),
          onclick: () => { if (st.item !== e.id) { sfx('ui_tab'); st.item = e.id; sel(); } } }, itemImg(e.id, 3), e.donated ? h('i', { class: 'u2-don', title: t('u2.j.donated') }, glyphImg('museum', 1)) : null);
        b.addEventListener('focus', () => { if (st.item !== e.id) { st.item = e.id; sel(); } });
        cells.push(b); return b;
      })));
    }
    const sel = () => {
      for (const b of cells) b.setAttribute('aria-pressed', String(b.dataset.id === st.item));
      const e = list.find(x => x.id === st.item); det.replaceChildren(e ? itemDetail(e) : empty(t('u2.j.pick_item'), 'gem'));
    };
    sel();
    requestAnimationFrame(() => reveal(cells.find(b => b.dataset.id === st.item)));
  }
  function itemDetail(e) {
    const C = sys('collection'); const it = ITEMS[e.id]; const out = h('div', { class: 'u2-id' });
    const known = e.found;
    out.append(h('div', { class: 'u2-id-top' },
      h('div', { class: 'u2-id-ico u2-rf r-' + e.rarity + (known ? '' : ' unknown') }, itemImg(e.id, 4)),
      h('div', { class: 'u2-id-h' }, h('h3', { class: known ? 'r-' + e.rarity : '', text: known ? itemName(e.id) : t('col.unknown') }),
        h('div', { class: 'u2-chips' }, h('span', { class: 'badge r-' + e.rarity, text: t('rarity.' + e.rarity) }), h('span', { class: 'chip', text: t(CAT_LABEL[e.cat] || 'u2.j.cat_ore') }), e.donated ? h('span', { class: 'chip ok', text: t('u2.j.donated') }) : null))));
    out.append(h('p', { class: 'u2-qd-d', text: known ? tr(it.desc) : t('u2.j.unknown_desc') }));
    const rows = h('dl', { class: 'u2-dl' });
    const kv = (k, v) => rows.append(h('dt', { text: k }), h('dd', {}, v));
    if (known) {
      const en = e.entry || {};
      kv(t('u2.j.first_found'), h('span', { text: safe(() => C.foundText(e.id), '') || '—' }));
      kv(t('u2.j.times_found'), h('span', { text: num(en.n || 0) }));
      if (en.deep) kv(t('u2.j.deepest'), h('span', { text: t('hud.floor', { n: en.deep }) }));
      kv(t('u2.j.best_quality'), h('span', { class: 'q' + (en.q | 0), text: t('col.quality.' + (en.q | 0)) }));
      kv(t('col.value'), h('span', { class: 'u2-price' }, uiImg('coin', 1), h('b', { text: num(it.price || e.price || 0) })));
    }
    const locs = e.locations || [];
    kv(t('col.where'), locs.length ? h('ul', { class: 'u2-locs' }, locs.map(l => {
      const open = S0() && zoneUnlocked(S0(), l.zone);
      return h('li', {}, glyphImg(open ? 'mine' : 'gate', 1), h('span', { text: open || known ? zoneName(l.zone) + ' · ' + t('u2.j.floors', { a: l.f0, b: l.f1 }) : t('u2.j.unknown_place') }));
    })) : h('span', { class: 'muted', text: t('u2.j.special_find') }));
    if (known) {
      const uses = (e.uses || []).slice(0, 6);
      const outOf = u => (typeof u.out === 'string' ? u.out : u.out?.[0]) || RECIPES[u.id]?.out?.[0];
      kv(t('col.uses'), uses.length ? h('ul', { class: 'u2-locs' }, uses.map(u => h('li', {}, u.kind === 'recipe' ? itemImg(outOf(u), 1) : uiImg(u.kind === 'tool' ? 'pickaxe' : 'home', 1),
        h('span', { text: u.kind === 'recipe' ? (itemName(outOf(u)) + ' (' + u.q + '×)') : (tr((u.kind === 'tool' ? TOOLS : FACILITIES)[u.id]?.levels?.[u.level]?.name) || u.id) + ' (' + u.q + '×)' })))) : h('span', { class: 'muted', text: t('u2.j.collect_only') }));
    }
    out.append(rows);
    if (known && !e.donated && safe(() => C.museumEligible(e.id), false)) out.append(h('p', { class: 'u2-note', text: t('u2.j.donate_hint') }));
    return out;
  }

  // ---------------------------------------------------------------- museum
  function renderMuseum() {
    const C = sys('collection');
    const pr = safe(() => C.progress(), null);
    if (!pr) { pane.append(empty(t('u2.j.unavailable'), 'g:museum')); return; }
    const ids = C.MUSEUM_IDS || [];
    const wrap = h('div', { class: 'u2-museum scroll' });
    pane.append(wrap);
    wrap.append(h('div', { class: 'u2-mhead' },
      h('div', { class: 'u2-mico' }, glyphImg('museum', 4)),
      h('div', { class: 'u2-prog' }, h('b', { text: t('col.museum_progress', { n: pr.donated, total: pr.museumTotal }) }), bar(pr.donated, pr.museumTotal, 'gold'),
        h('small', { class: 'muted', text: pr.next ? t('u2.j.next_ms', { n: pr.next.n, left: pr.next.n - pr.donated }) : t('u2.j.all_ms') }))));
    // milestone track
    wrap.append(h('h4', { class: 'u2-gh' }, h('span', { text: t('u2.j.milestones') })));
    wrap.append(h('div', { class: 'u2-ms' }, pr.milestones.map(m => h('div', { class: 'u2-msc' + (m.claimed ? ' claimed' : m.reached ? ' reached' : '') },
      h('div', { class: 'u2-msn' }, h('b', { text: String(m.n) }), h('small', { text: t('u2.j.pieces') })),
      h('div', { class: 'u2-msr' },
        m.coins ? h('span', { class: 'u2-rw coin' }, uiImg('coin', 1), h('b', { text: num(m.coins) })) : null,
        ...Object.entries(m.items || {}).map(([id, q]) => h('span', { class: 'u2-rw', title: itemName(id) }, itemImg(id, 2), h('span', { text: (q > 1 ? q + '× ' : '') + itemName(id) }))),
        m.title ? h('span', { class: 'u2-rw title' }, uiImg('star', 1), h('span', { text: t('u2.j.title_reward') })) : null),
      h('span', { class: 'u2-mss' }, m.claimed ? uiImg('check', 1) : uiImg('lock', 1), h('small', { text: m.claimed ? t('u2.j.claimed') : t('u2.j.locked_ms') }))))));
    // exhibits
    const have = id => safe(() => G.inventory?.count?.(id), 0) > 0;
    wrap.append(h('h4', { class: 'u2-gh' }, h('span', { text: t('u2.j.exhibits') }), h('span', { class: 'u2-count', text: pr.donated + '/' + pr.museumTotal })));
    wrap.append(h('div', { class: 'u2-exh' }, ids.map(id => {
      const d = safe(() => C.donated(id), false); const found = safe(() => C.found(id), false); const r = ITEMS[id]?.rarity || 'common';
      const can = !d && have(id);
      return h('button', { class: 'u2-ex' + (d ? ' on' : '') + (can ? ' can' : ''), type: 'button', title: found ? itemName(id) : t('u2.col.unknown'),
        onclick: () => { sfx('ui_tab'); st.item = id; st.tab = 'collection'; st.cat = 'all'; tabs.select('collection'); render(); } },
        h('span', { class: 'u2-ex-case u2-rf r-' + r + (found ? '' : ' unknown') }, itemImg(id, 2)),
        h('span', { class: 'u2-ex-plinth' }),
        h('small', { text: d ? t('u2.j.on_display') : can ? t('u2.j.can_donate') : found ? t('u2.j.not_donated') : '???' }));
    })));
    wrap.append(h('p', { class: 'u2-note', text: t('u2.j.donate_where') }));
  }

  // ---------------------------------------------------------------- story
  function renderStory() {
    const story = sys('story');
    const scenes = safe(() => story.scenes(), []) || [];
    const pages = safe(() => story.pages(), []) || [];
    const wrap = h('div', { class: 'u2-storyw scroll' }); pane.append(wrap);
    const seen = scenes.filter(s => s.unlocked).length;
    wrap.append(h('h4', { class: 'u2-gh' }, h('span', { text: t('u2.j.cinematics') }), h('span', { class: 'u2-count', text: seen + '/' + scenes.length })));
    if (!scenes.length) wrap.append(empty(t('u2.j.unavailable'), 'book'));
    wrap.append(h('div', { class: 'u2-scenes' }, scenes.map((s, i) => {
      const z = SCENE_ZONE[s.id] || 'greenhaven';
      return h('button', { class: 'u2-scene z-' + z + (s.unlocked ? '' : ' locked'), type: 'button', disabled: !s.unlocked, 'aria-label': s.unlocked ? t('u2.j.replay', { title: s.title }) : t('u2.j.scene_locked'),
        onclick: () => { if (!s.unlocked) return; G.ui.closeAll(); setTimeout(() => safe(() => story.play(s.id, { replay: true })), 180); } },
        h('span', { class: 'u2-scene-art' }, glyphImg(s.unlocked ? SCENE_GLYPH(s.id) : 'gate', 3), h('i', { class: 'u2-scene-n', text: String(i + 1).padStart(2, '0') }), s.unlocked ? h('span', { class: 'u2-play', 'aria-hidden': 'true' }, uiImg('play', 2)) : null),
        h('span', { class: 'u2-scene-t', text: s.unlocked ? s.title : t('u2.j.scene_locked') }));
    })));
    const pn = pages.filter(p => p.unlocked).length;
    wrap.append(h('h4', { class: 'u2-gh' }, h('span', { text: t('u2.j.pages') }), h('span', { class: 'u2-count', text: pn + '/' + pages.length })));
    if (!pages.length) wrap.append(empty(t('u2.j.no_pages'), 'scroll'));
    wrap.append(h('div', { class: 'u2-pages' }, pages.map((p, i) => h('button', { class: 'u2-page' + (p.unlocked ? '' : ' locked'), type: 'button', disabled: !p.unlocked,
      onclick: () => { if (!p.unlocked) return; sfx('ui_open', { pitch: 1.1 }); sheet(c.root, { title: p.title, cls: 'u2-pagesheet', body: h('div', { class: 'u2-pagebody' }, h('p', { text: p.text }), h('small', { class: 'u2-sign', text: '— M. V.' })), actions: [{ label: t('btn.close'), primary: true }] }); } },
      h('span', { class: 'u2-page-n', text: String(i + 1) }), h('span', { class: 'u2-page-t', text: p.unlocked ? p.title : t('u2.j.page_missing') })))));
  }

  // ---------------------------------------------------------------- achievements
  function renderAch() {
    const A = sys('achievements');
    const list = safe(() => A.list(), []) || [];
    const titles = (safe(() => A.titles(), []) || []).filter(x => x.unlocked);
    const wrap = h('div', { class: 'u2-achw scroll' }); pane.append(wrap);
    const n = list.filter(a => a.unlocked).length;
    wrap.append(h('div', { class: 'u2-bookhead' }, h('div', { class: 'u2-prog' }, h('b', { text: t('u2.j.ach_n', { n, total: list.length }) }), bar(n, list.length, 'gold'))));
    // titles
    wrap.append(h('h4', { class: 'u2-gh' }, h('span', { text: t('u2.j.titles') })));
    if (!titles.length) wrap.append(h('p', { class: 'u2-note', text: t('u2.j.no_titles') }));
    else {
      const cur = titles.find(x => x.active)?.id || null;
      const opts = [{ id: null, name: t('u2.j.no_title') }, ...titles];
      wrap.append(h('div', { class: 'u2-titles', role: 'radiogroup', 'aria-label': t('u2.j.titles') }, opts.map(o => h('button', {
        class: 'u2-fchip', type: 'button', role: 'radio', 'aria-checked': String(o.id === cur), title: o.from || '',
        onclick: () => { if (o.id === cur) return; if (safe(() => A.setTitle(o.id), false)) { G.ui.toast(o.id ? t('u2.j.title_set', { title: o.name }) : t('u2.j.title_cleared'), { ms: 1600 }); render(); } else sfx('ui_error'); },
      }, o.id ? uiImg('star', 1) : null, h('span', { text: o.name })))));
    }
    wrap.append(h('h4', { class: 'u2-gh' }, h('span', { text: t('u2.j.ach') })));
    const sorted = list.slice().sort((a, b) => (b.unlocked - a.unlocked) || (b.cur / b.goal - a.cur / a.goal));
    wrap.append(h('div', { class: 'u2-achs' }, sorted.map(a => h('div', { class: 'u2-ach' + (a.unlocked ? ' on' : '') },
      h('span', { class: 'u2-ach-i' }, uiImg(a.icon || 'star', 2)),
      h('div', { class: 'u2-ach-b' }, h('b', { text: a.name }), h('small', { text: a.desc }),
        a.unlocked ? h('small', { class: 'u2-ach-when' }, uiImg('check', 1), h('span', { text: a.at != null ? t('u2.j.ach_at', { t: fmtPlaytime(a.at) }) : t('u2.j.ach_done') })) : h('div', { class: 'u2-oprog' }, bar(a.cur, a.goal, 'gold'), h('small', { text: num(a.cur) + ' / ' + num(a.goal) })),
        a.title ? h('span', { class: 'chip title' }, uiImg('star', 1), h('span', { text: t('u2.j.title_is', { title: a.title }) })) : null)))));
  }

  // ---------------------------------------------------------------- stats
  function renderStats() {
    const s = S0() || {}; const sx = s.stats || {}; const w = s.world || {};
    const m = safe(() => sys('metrics')?.report?.(), null) || {};
    const pr = safe(() => sys('collection')?.progress?.(), null);
    const deep = {}; for (const z in (s.zones?.mines || {})) deep[z] = s.zones.mines[z]?.deepest | 0;
    const deepest = Object.entries(deep).sort((a, b) => (ZONES[b[0]]?.order || 0) - (ZONES[a[0]]?.order || 0) || b[1] - a[1]);
    const card = (icon, label, value, sub) => h('div', { class: 'u2-stat' }, uiImg(icon, 2), h('div', {}, h('b', { text: value }), h('span', { text: label }), sub ? h('small', { text: sub }) : null));
    const wrap = h('div', { class: 'u2-statw scroll' }); pane.append(wrap);
    wrap.append(h('h4', { class: 'u2-gh' }, h('span', { text: t('u2.j.st_journey') })));
    wrap.append(h('div', { class: 'u2-stats2' },
      card('clock', t('u2.j.st_play'), fmtPlaytime(s.playtime || 0), t('u2.j.st_sessions', { n: num(m.sessions || 1) })),
      card('day', t('u2.j.st_day'), t('u2.j.st_day_v', { d: w.day || 1 }), seasonName(w.season || 0) + ' · ' + t('u2.j.st_year', { y: w.year || 1 })),
      card('globe', t('u2.j.st_zones'), (s.zones?.visited || []).filter(z => ZONES[z]).length + ' / ' + Object.keys(ZONES).length, t('u2.j.st_unlocked', { n: (s.zones?.unlocked || []).length })),
      card('quest', t('u2.j.st_quests'), num(safe(() => sys('quests').completed().length, 0)), t('u2.j.st_requests', { n: num(m.requests || 0) })),
      card('heart', t('u2.j.st_talks'), num(m.talks || 0), null),
      card('star', t('u2.j.ach'), num((s.ach || []).length), null)));
    wrap.append(h('h4', { class: 'u2-gh' }, h('span', { text: t('u2.j.st_mining') })));
    wrap.append(h('div', { class: 'u2-stats2' },
      card('pickaxe', t('u2.j.st_mined'), num(sx.mined || 0), null),
      card('gem', t('u2.j.st_found'), pr ? pr.found + ' / ' + pr.total : '—', t('u2.j.st_first', { n: num(m.firstDiscoveries || 0) })),
      card('arrow_right', t('u2.j.st_trips'), num(m.trips || 0), m.trips ? t('u2.j.st_trip_avg', { t: dur(m.avgTripSec), f: m.avgTripDepth || 0 }) : null),
      card('bag', t('u2.j.st_bagfull'), num(m.bagFull || 0), null),
      card('sword', t('u2.j.st_kills'), num(sx.kills || 0), t('u2.j.st_deaths', { n: num(m.deaths ?? sx.deaths ?? 0) })),
      card('map', t('u2.j.st_steps'), num(sx.steps || 0), null)));
    if (deepest.length) wrap.append(h('div', { class: 'u2-deep' }, deepest.map(([z, f]) => h('div', { class: 'u2-deepr' }, glyphImg('mine', 1), h('span', { text: zoneName(z) }), bar(f, ZONES[z]?.mine?.floors || f || 1, 'gold'), h('small', { text: t('u2.j.st_floor', { n: f, max: ZONES[z]?.mine?.floors || '?' }) })))));
    wrap.append(h('h4', { class: 'u2-gh' }, h('span', { text: t('u2.j.st_economy') })));
    wrap.append(h('div', { class: 'u2-stats2' },
      card('coin', t('u2.j.st_earned'), num(sx.earned || 0), null),
      card('coin', t('u2.j.st_spent'), num(sx.spent || 0), null),
      card('arrow_right', t('u2.j.st_sold'), num(sx.sold || 0), null),
      card('gear', t('u2.j.st_crafted'), num(sx.crafted || 0), null),
      card('leaf', t('u2.j.st_harvest'), num(sx.harvested || 0), null),
      card('arrow_left', t('u2.j.st_upgrades'), num(m.upgrades ?? s.metrics?.upgrades ?? 0), m.timeToFirstUpgrade != null ? t('u2.j.st_first_up', { t: fmtPlaytime(m.timeToFirstUpgrade) }) : null)));
    wrap.append(h('p', { class: 'u2-note', text: t('u2.j.st_local') }));
  }

  render();
  return c.root;
}

registerScreen({
  id: 'journal', pause: true, modal: true, className: 'u2-screen',
  build,
  onKey(e, el) {
    if (el._sheet) return navKeys(e, el);
    if (cycleTab(e, el._tabs)) return true;
    return navKeys(e, el);
  },
  onBack(el) { return closeSheet(el); },
});
