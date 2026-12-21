// Save slots: three slots with name, day/season, playtime, zone, last saved and cloud status.
// Modes: 'load' (Muat) and 'new' (Main Baru → pick slot → character creation).
// Actions: load, delete (confirm), export (copy / download), import (paste or file), cloud
// copy newer than local → ask which to use; cloud-only copy → restore.
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { t, tr, num } from '../../i18n/i18n.js';
import { h, chrome, sheet, closeSheet, seg, navKeys, iconImg, fmtAgo, fmtPlaytime, seasonName, zoneLabel } from '../shell-kit.js';
import { slotSummaries, cloudReady, cloudCopy, cloudIsNewer, loadAndPlay, startNew, removeSlot, exportSlot, checkImport, importInto, restoreFromCloud, SLOTS } from '../shell-saves.js';
import { getLookOptions, normalizeLook, lookPreview } from '../shell-look.js';
const FEET = new WeakMap(); // preview canvas -> lowest opaque row (ground shadow)

const click = () => G.audio?.sfx?.('ui_click');
let busy = false;

function slotCard(ctx, s) {
  const { n, meta } = s; const mode = ctx.mode;
  const acts = h('div', { class: 'slot-acts' });
  const chips = h('div', { class: 'slot-chips' });
  const card = h('div', { class: 'slot-card' + (meta ? '' : ' empty'), 'data-slot': n });
  const num_ = h('div', { class: 'slot-num', 'aria-hidden': 'true', text: String(n) });
  if (meta) {
    const info = h('div', { class: 'slot-info' },
      h('div', { class: 'slot-name', text: meta.name || t('slots.default_name') }),
      h('div', { class: 'slot-meta' },
        h('span', {}, iconImg('season_' + ((meta.season | 0) % 4), 1), t('slots.day_season', { day: meta.day ?? 1, season: seasonName(meta.season | 0) })),
        h('span', {}, iconImg('map', 1), zoneLabel(meta.zone)),
        h('span', {}, iconImg('clock', 1), t('slots.playtime', { t: fmtPlaytime(meta.playtime) })),
        h('span', {}, iconImg('coin', 1), num(meta.coins || 0))),
      chips);
    chips.append(h('span', { class: 'chip', title: meta.savedAt ? new Date(meta.savedAt).toLocaleString() : '' }, iconImg('save', 1), t('slots.saved_ago', { ago: fmtAgo(meta.savedAt) })));
    if (mode === 'new') {
      acts.append(h('button', { class: 'btn danger', type: 'button', onclick: () => ctx.overwrite(n, meta) }, iconImg('plus', 2), h('span', { text: t('slots.overwrite') })));
    } else {
      acts.append(
        h('button', { class: 'btn primary', type: 'button', 'data-default': n === ctx.recent ? '' : null, onclick: () => ctx.load(n, meta) }, iconImg('play', 2), h('span', { text: t('slots.load') })),
        h('button', { class: 'btn ghost small', type: 'button', onclick: () => ctx.exportSheet(n, meta) }, iconImg('upload', 1), h('span', { text: t('slots.export') })),
        h('button', { class: 'btn ghost small', type: 'button', 'aria-label': t('slots.delete') + ' ' + n, onclick: () => ctx.del(n, meta) }, iconImg('trash', 1), h('span', { text: t('slots.delete') })));
    }
    card.append(num_, info, acts);
  } else {
    const info = h('div', { class: 'slot-info' }, h('div', { class: 'slot-name muted', text: t('slots.empty') }), h('div', { class: 'slot-empty-txt', text: mode === 'new' ? t('slots.empty_new') : t('slots.empty_load') }), chips);
    if (mode === 'new') acts.append(h('button', { class: 'btn primary', type: 'button', 'data-default': '', onclick: () => ctx.create(n) }, iconImg('plus', 2), h('span', { text: t('slots.start_here') })));
    else acts.append(h('button', { class: 'btn ghost small', type: 'button', onclick: () => ctx.importSheet(n) }, iconImg('download', 1), h('span', { text: t('slots.import') })));
    card.append(num_, info, acts);
  }
  card._chips = chips; card._acts = acts;
  return card;
}

function build(params = {}) {
  const mode = params.mode === 'new' ? 'new' : 'load';
  const c = chrome({ title: mode === 'new' ? t('slots.title_new') : t('slots.title_load'), icon: mode === 'new' ? 'plus' : 'book' });
  const root = c.root; root.classList.add('ss-' + mode);
  const list = h('div', { class: 'slots', role: 'list' });
  const foot = h('div', { class: 'slots-foot' });
  const ctx = { mode, root, recent: 0, data: [] };
  let creating = null;

  async function refresh(focusN) {
    const data = await slotSummaries(); ctx.data = data;
    let best = null; for (const s of data) if (s.meta && (!best || s.meta.savedAt > best.meta.savedAt)) best = s; ctx.recent = best ? best.n : 0;
    list.textContent = ''; for (const s of data) list.append(slotCard(ctx, s));
    foot.textContent = '';
    if (mode === 'load') foot.append(h('p', { class: 'muted', text: t('slots.foot_load') }), h('button', { class: 'btn ghost', type: 'button', onclick: () => ctx.importSheet(null) }, iconImg('download', 2), h('span', { text: t('slots.import_any') })));
    else foot.append(h('p', { class: 'muted', text: t('slots.foot_new') }));
    if (focusN) list.querySelector(`[data-slot="${focusN}"] button`)?.focus({ preventScroll: true });
    else if (G.input?.lastDevice !== 'touch') (list.querySelector('[data-default]') || list.querySelector('button'))?.focus({ preventScroll: true });
    cloudPass(data);
  }
  // cloud status chips (async; never blocks the list)
  let cloudOn = null; const copies = new Map();
  async function cloudPass(data) {
    if (cloudOn === null) cloudOn = await cloudReady();
    for (const s of data) {
      const card = list.querySelector(`[data-slot="${s.n}"]`); if (!card) continue;
      const chip = h('span', { class: 'chip' });
      if (!cloudOn) { if (s.meta) { chip.append(iconImg('cloud_off', 1), t('slots.cloud_local')); chip.title = t('slots.cloud_local_tip'); card._chips.append(chip); } continue; }
      chip.append(iconImg('cloud_ok', 1), t('slots.cloud_checking')); card._chips.append(chip);
      const cc = await cloudCopy(s.n); copies.set(s.n, cc);
      chip.textContent = '';
      if (!cc) { if (s.meta) { chip.className = 'chip warn'; chip.append(iconImg('cloud_off', 1), t('slots.cloud_none')); } else chip.remove(); continue; }
      if (!s.meta) {
        chip.className = 'chip ok'; chip.append(iconImg('cloud_ok', 1), t('slots.cloud_only', { day: cc.day ?? '?', ago: fmtAgo(cc.savedAt) }));
        card._acts.prepend(h('button', { class: 'btn vein small', type: 'button', onclick: async () => { click(); if (await restoreFromCloud(s.n, cc)) { G.ui.toast(t('slots.restored'), { kind: 'ok' }); refresh(s.n); } else G.ui.toast(t('slots.cloud_bad'), { kind: 'error' }); } }, iconImg('download', 1), h('span', { text: t('slots.restore') })));
      } else if (cloudIsNewer(s.meta, cc)) { chip.className = 'chip warn'; chip.append(iconImg('cloud_ok', 1), t('slots.cloud_newer')); }
      else if ((s.meta.savedAt || 0) > (cc.savedAt || 0) + 3000) { chip.className = 'chip'; chip.append(iconImg('cloud_ok', 1), t('slots.cloud_behind')); }
      else { chip.className = 'chip ok'; chip.append(iconImg('cloud_ok', 1), t('slots.cloud_synced')); }
    }
  }
  ctx.load = async (n, meta) => {
    if (busy) return; busy = true; click();
    try { G.ui.loading(true, t('loading')); await loadAndPlay(n, { meta, cc: copies.has(n) ? copies.get(n) : undefined }); }
    finally { busy = false; G.ui.loading(false); }
  };
  ctx.del = async (n, meta) => {
    click();
    const ok = await G.ui.dialog({ title: t('slots.del_title', { n }), body: t(cloudOn ? 'slots.del_body' : 'slots.del_body_local', { name: meta.name, day: meta.day ?? 1 }), actions: [{ label: t('btn.cancel'), value: false }, { label: t('slots.delete'), value: true, danger: true }], dismiss: false });
    if (!ok) return;
    await removeSlot(n); G.audio?.sfx?.('ui_close'); G.ui.toast(t('slots.deleted', { n }), { icon: null }); refresh(n);
  };
  ctx.overwrite = async (n, meta) => {
    click();
    const ok = await G.ui.dialog({ title: t('slots.over_title', { n }), body: t('slots.over_body', { name: meta.name, day: meta.day ?? 1 }), actions: [{ label: t('btn.cancel'), value: false }, { label: t('slots.overwrite'), value: true, danger: true }], dismiss: false });
    if (ok) ctx.create(n);
  };
  ctx.create = n => { click(); openCreator(n); };
  // ---- export ----
  ctx.exportSheet = async (n, meta) => {
    click();
    const str = await exportSlot(n);
    if (!str) { G.ui.toast(t('slots.load_failed'), { kind: 'error' }); return; }
    const ta = h('textarea', { rows: 5, readonly: true, 'aria-label': t('slots.export_code') }); ta.value = str;
    const msg = h('div', { class: 'okmsg', role: 'status' });
    const fname = 'stonemining-slot' + n + '-' + (meta.name || 'save').replace(/[^\w-]+/g, '_') + '-day' + (meta.day ?? 1) + '.smsave.txt';
    let dl = null; try { dl = await window.claude?.use?.('downloads'); } catch (_) { dl = null; }
    const actions = [
      { label: t('slots.copy'), icon: 'copy', onClick: async () => { const ok = await copyText(ta, str); msg.className = ok ? 'okmsg' : 'err'; msg.textContent = ok ? t('slots.copied') : t('slots.copy_failed'); return false; } },
    ];
    if (dl && typeof dl.save === 'function') actions.push({ label: t('slots.download'), icon: 'download', onClick: async () => { try { await dl.save({ filename: fname, data: str }); msg.className = 'okmsg'; msg.textContent = t('slots.downloaded'); } catch (_) { msg.className = 'err'; msg.textContent = t('slots.download_failed'); } return false; } });
    actions.push({ label: t('btn.close'), primary: true });
    sheet(root, { title: t('slots.export_title', { n }), body: h('div', { class: 'field' }, h('p', { text: t('slots.export_body') }), ta, msg), actions });
    setTimeout(() => { ta.focus(); ta.select(); }, 60);
  };
  // ---- import ----
  ctx.importSheet = (n) => {
    click();
    const ta = h('textarea', { rows: 5, placeholder: 'SMSAVE1.…', 'aria-label': t('slots.import_code') });
    const err = h('div', { class: 'err', role: 'alert' }), info = h('div', { class: 'okmsg', role: 'status' });
    const file = h('input', { type: 'file', accept: '.txt,.smsave,text/plain', hidden: true });
    const fileBtn = h('button', { class: 'btn ghost small', type: 'button', onclick: () => { click(); file.click(); } }, iconImg('book', 1), h('span', { text: t('slots.choose_file') }));
    let target = n || (ctx.data.find(s => !s.meta)?.n ?? 1);
    const pick = seg({ label: t('slots.target'), value: target, options: SLOTS.map(k => ({ value: k, label: t('slots.slot_n', { n: k }) + (ctx.data.find(s => s.n === k)?.meta ? ' •' : '') })), onChange: v => { target = v; validateNow(); } });
    let parsed = null;
    const validateNow = () => {
      const txt = ta.value.trim(); parsed = null; err.textContent = ''; info.textContent = '';
      if (!txt) return;
      const r = checkImport(txt);
      if (!r.ok) { err.textContent = r.error; return; }
      parsed = r.state; const occ = ctx.data.find(s => s.n === target)?.meta;
      info.textContent = r.summary + (occ ? '  ' + t('slots.imp_will_replace', { n: target }) : '');
    };
    ta.addEventListener('input', validateNow);
    file.addEventListener('change', async () => {
      const f = file.files && file.files[0]; if (!f) return;
      if (f.size > 4e6) { err.textContent = t('slots.imp_err_size'); return; }
      try { ta.value = (await f.text()).trim(); validateNow(); } catch (_) { err.textContent = t('slots.imp_err_read'); }
    });
    const body = h('div', { class: 'field' }, h('p', { text: t('slots.import_body') }), ta, h('div', { class: 'row' }, fileBtn, file), h('label', { text: t('slots.target') }), pick, err, info);
    sheet(root, { title: t('slots.import_title'), body, actions: [
      { label: t('btn.cancel'), ghost: true },
      { label: t('slots.import_do'), primary: true, icon: 'download', onClick: async () => {
        validateNow(); if (!parsed) { if (!err.textContent) err.textContent = t('slots.imp_err_empty'); G.audio?.sfx?.('ui_error'); return false; }
        const occ = ctx.data.find(s => s.n === target)?.meta;
        if (occ) {
          closeSheet(root);
          const ok = await G.ui.dialog({ title: t('slots.over_title', { n: target }), body: t('slots.over_body', { name: occ.name, day: occ.day ?? 1 }), actions: [{ label: t('btn.cancel'), value: false }, { label: t('slots.import_do'), value: true, danger: true }], dismiss: false });
          if (!ok) return;
        }
        const ok = await importInto(target, parsed);
        if (ok) { G.audio?.sfx?.('save'); G.ui.toast(t('slots.imported', { n: target }), { kind: 'ok' }); refresh(target); }
        else { G.ui.toast(t('slots.imp_err_write'), { kind: 'error' }); }
      } },
    ] });
  };
  // ---- character creation ----
  async function openCreator(n) {
    const opts = await getLookOptions();
    let look = normalizeLook(params.look || { hair: 0, hairColor: 0, outfit: 0, skin: 2 }, opts);
    let dir = 'down', frame = 0;
    const DIRS = ['down', 'right', 'up', 'left'];
    const cv = h('canvas', { width: 24, height: 32, 'aria-hidden': 'true' }); const cx2 = cv.getContext('2d');
    const name = h('input', { type: 'text', maxlength: 16, autocomplete: 'off', spellcheck: 'false', placeholder: t('slots.default_name'), id: 'cc-name', value: params.name || '' });
    name.addEventListener('keydown', e => { if (e.key === 'Enter') { e.preventDefault(); go(); } else if (e.key === 'Escape') { e.preventDefault(); click(); closeCreator(); } });
    let pv = 0;
    const paint = async () => {
      const k = ++pv; const c = await lookPreview(look, dir, frame, opts); if (k !== pv || !c) return;
      if (cv.width !== c.width || cv.height !== c.height) {
        cv.width = c.width; cv.height = c.height;
        // integer pixel scale that keeps the sprite's aspect ratio (rig box or fallback chibi)
        const k = Math.max(2, Math.round((matchMedia('(max-height: 560px)').matches ? 128 : 184) / c.height));
        cv.style.width = c.width * k + 'px'; cv.style.height = c.height * k + 'px';
      }
      cx2.clearRect(0, 0, cv.width, cv.height); cx2.imageSmoothingEnabled = false;
      // ground shadow under the feet (lowest opaque row of the sprite), then the sprite
      let fy = FEET.get(c);
      if (fy === undefined) {
        fy = c.height - 1;
        try { const d = c.getContext('2d').getImageData(0, 0, c.width, c.height).data; scan: for (let y = c.height - 1; y >= 0; y--) for (let x = 0; x < c.width; x++) if (d[(y * c.width + x) * 4 + 3] > 0) { fy = y; break scan; } } catch (_) { /* tainted: keep bottom */ }
        FEET.set(c, fy);
      }
      cx2.fillStyle = 'rgba(8,10,20,.45)'; const sw = Math.round(c.width * .42), sx = (c.width - sw) >> 1;
      cx2.fillRect(sx + 2, fy, sw - 4, 1); cx2.fillRect(sx, fy - 1, sw, 1); cx2.fillRect(sx + 2, fy - 2, sw - 4, 1);
      cx2.drawImage(c, 0, 0);
    };
    const rows = [];
    const optRow = (key, label) => {
      const val = h('div', { class: 'cc-val', 'aria-live': 'polite' });
      const show = () => { const o = opts[key][look[key]]; val.textContent = ''; if (o.color) val.append(h('span', { class: 'cc-swatch', style: { background: o.color } })); val.append(tr(o.name)); };
      const step = d => { click(); look[key] = (look[key] + d + opts[key].length) % opts[key].length; show(); paint(); };
      show(); rows.push(show);
      return h('div', { class: 'cc-opt' }, h('span', { class: 'cc-lbl', text: label }),
        h('button', { class: 'btn ghost icon small', type: 'button', 'aria-label': label + ' ' + t('cc.prev'), onclick: () => step(-1) }, iconImg('arrow_left', 2)), val,
        h('button', { class: 'btn ghost icon small', type: 'button', 'aria-label': label + ' ' + t('cc.next'), onclick: () => step(1) }, iconImg('arrow_right', 2)));
    };
    const turn = d => { click(); dir = DIRS[(DIRS.indexOf(dir) + d + 4) % 4]; paint(); };
    const random = () => { click(); for (const k of ['hair', 'hairColor', 'outfit', 'skin']) look[k] = Math.floor(Math.random() * opts[k].length); for (const f of rows) f(); paint(); };
    const go = async () => {
      if (busy) return; busy = true; G.audio?.sfx?.('ui_click');
      const nm = name.value.replace(/[\u0000-\u001f<>]/g, '').trim().slice(0, 16) || t('slots.default_name');
      try { G.ui.loading(true, t('loading')); await startNew(n, nm, { ...look }); } finally { busy = false; G.ui.loading(false); }
    };
    const view = h('div', { class: 'cc' },
      h('div', { class: 'cc-stage' }, cv, h('div', { class: 'cc-turn' },
        h('button', { class: 'btn ghost icon small', type: 'button', 'aria-label': t('cc.turn_left'), onclick: () => turn(-1) }, iconImg('arrow_left', 2)),
        h('button', { class: 'btn ghost small', type: 'button', onclick: random }, iconImg('star', 1), h('span', { text: t('cc.random') })),
        h('button', { class: 'btn ghost icon small', type: 'button', 'aria-label': t('cc.turn_right'), onclick: () => turn(1) }, iconImg('arrow_right', 2)))),
      h('div', { class: 'cc-form' },
        h('div', { class: 'field' }, h('label', { for: 'cc-name', text: t('cc.name') }), name),
        optRow('hair', t('cc.hair')), optRow('hairColor', t('cc.hair_color')), optRow('outfit', t('cc.outfit')), optRow('skin', t('cc.skin')),
        h('p', { class: 'muted', style: { margin: '2px 0 0', fontSize: 'var(--fs-sm)' }, text: t('cc.hint') }),
        h('div', { class: 'row', style: { justifyContent: 'flex-end', marginTop: '6px' } },
          h('button', { class: 'btn ghost', type: 'button', onclick: () => { click(); closeCreator(); } }, iconImg('arrow_left', 1), h('span', { text: t('btn.back') })),
          h('button', { class: 'btn primary', type: 'button', onclick: go }, iconImg('play', 2), h('span', { text: t('cc.start') })))));
    creating = { n, view, tick: dt => { creating.t = (creating.t || 0) + dt; if (creating.t > .42) { creating.t = 0; frame = (frame + 1) % 4; paint(); } }, save: () => { params.look = { ...look }; params.name = name.value; } };
    c.setTitle(t('cc.title', { n })); c.body.textContent = ''; c.body.append(view);
    paint(); setTimeout(() => { if (G.input?.lastDevice !== 'touch') name.focus(); }, 50);
    params.creating = n;
  }
  function closeCreator() { creating = null; params.creating = null; c.setTitle(mode === 'new' ? t('slots.title_new') : t('slots.title_load')); c.body.textContent = ''; c.body.append(list, foot); refresh(); }
  c.body.append(list, foot);
  root._ctx = { get creating() { return creating; }, closeCreator };
  if (params.creating) setTimeout(() => openCreator(params.creating), 0); else refresh();
  return root;
}

async function copyText(ta, str) {
  try { if (navigator.clipboard?.writeText) { await navigator.clipboard.writeText(str); return true; } } catch (_) { }
  try { ta.focus(); ta.select(); return document.execCommand && document.execCommand('copy'); } catch (_) { return false; }
}

registerScreen({
  id: 'saveslots', pause: true, modal: true,
  build,
  onBack(el) { if (closeSheet(el)) return true; const c = el._ctx; if (c && c.creating) { c.closeCreator(); return true; } return false; },
  onClose(el) { const c = el._ctx; if (c && c.creating) c.creating.save(); },
  update(dt, el) { el._ctx?.creating?.tick(dt); },
  onKey(e, el) { return navKeys(e, el); },
});
