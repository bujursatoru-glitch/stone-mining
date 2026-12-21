// Save-slot flows shared by the main menu and the save-slot screen:
// summaries, cloud comparison, load (with "cloud copy is newer" choice), new game, import/export.
import { G } from '../G.js';
import { t } from '../i18n/i18n.js';
import { listSlots, loadSlot, deleteSlot, writeImported, SLOTS } from '../save/manager.js';
import { cloud } from '../save/cloud.js';
import { validate, migrate, exportString, importString, newGame } from '../save/schema.js';
import { log } from '../core/log.js';
import { fmtAgo, zoneLabel } from './shell-kit.js';
export { SLOTS, exportString, importString };

const withTimeout = (p, ms, v = null) => Promise.race([p, new Promise(r => setTimeout(() => r(v), ms))]);

export async function slotSummaries() {
  let list = []; try { list = await listSlots(); } catch (e) { log.warn('listSlots', e); }
  return SLOTS.map((n, i) => ({ n, meta: list[i] || null }));
}
export async function mostRecent() {
  const all = await slotSummaries(); let best = null;
  for (const s of all) if (s.meta && (!best || (s.meta.savedAt || 0) > (best.meta.savedAt || 0))) best = s;
  return best;
}
// Is the cloud mirror usable here? (false quickly when there is no artifact runtime)
export async function cloudReady(ms = 6000) {
  if (!window.claude?.use) return false;
  try { return !!(await withTimeout(cloud.available(), ms, false)); } catch (_) { return false; }
}
// Cloud copy summary for slot n: { savedAt, day, name, data } | null
export async function cloudCopy(n, ms = 8000) {
  try { const d = await withTimeout(cloud.pull(n), ms, null); return d && d.data ? d : null; } catch (_) { return null; }
}
const NEWER_MS = 3000;
export const cloudIsNewer = (meta, cc) => !!cc && (cc.savedAt || 0) > ((meta && meta.savedAt) || 0) + NEWER_MS;

function parseCloud(cc) {
  try { const r = validate(migrate(JSON.parse(cc.data))); return r.ok ? r.state : null; } catch (_) { return null; }
}
// Write a state into slot n while at the title screen without letting a previous session's
// live player/zone leak into it (saveGame captures G.player when present).
export async function writeSlot(n, state) {
  const pl = G.player; G.player = null;
  try { return await writeImported(n, state); } finally { G.player = pl; }
}

// Load slot n and start playing. Asks which copy to use when the cloud copy is newer.
// Returns false when nothing was started (cancelled or failed).
export async function loadAndPlay(n, { meta = null, cc = undefined, cloudWait = 2500 } = {}) {
  G.audio?.unlock?.();
  if (cc === undefined && window.claude?.use) cc = await cloudCopy(n, cloudWait);
  let state = null;
  if (cloudIsNewer(meta, cc)) {
    const choice = await G.ui.dialog({
      title: t('slots.cloud_title'),
      body: t('slots.cloud_body', { cloudDay: cc.day ?? '?', cloudAgo: fmtAgo(cc.savedAt), localDay: meta?.day ?? '?', localAgo: fmtAgo(meta?.savedAt) }),
      actions: [{ label: t('slots.use_local'), value: 'local' }, { label: t('slots.use_cloud'), value: 'cloud', primary: true }],
      dismiss: null,
    });
    if (!choice) return false;
    if (choice === 'cloud') {
      state = parseCloud(cc);
      if (!state) { G.ui.toast(t('slots.cloud_bad'), { kind: 'error', ms: 3500 }); return false; }
      state.slot = n; await writeSlot(n, state).catch(() => false);
    }
  }
  if (!state) {
    let r = null; try { r = await loadSlot(n); } catch (e) { log.warn('loadSlot', e); }
    if (!r) {
      // local copy unreadable: offer the cloud copy if there is one
      const cs = cc && parseCloud(cc);
      if (cs) { cs.slot = n; await writeSlot(n, cs).catch(() => false); state = cs; G.ui.toast(t('slots.from_cloud'), { kind: 'ok', ms: 3000 }); }
      else { G.audio?.sfx?.('ui_error'); G.ui.toast(t('slots.load_failed'), { kind: 'error', ms: 4000 }); return false; }
    } else {
      state = r.state;
      if (r.recoveredFrom) setTimeout(() => G.ui.toast(t('slots.recovered'), { kind: 'warn', ms: 4500 }), 900);
    }
  }
  G.audio?.sfx?.('ui_click');
  await G.startGame(state, { isNew: false });
  return true;
}
export async function startNew(n, name, look) {
  G.audio?.unlock?.();
  const st = newGame({ slot: n, name, look });
  await G.startGame(st, { isNew: true });
  return true;
}
export async function removeSlot(n) { await deleteSlot(n); }
export async function exportSlot(n) {
  const r = await loadSlot(n).catch(() => null); if (!r) return null;
  return exportString(r.state);
}
// Validate an import string -> { ok, state, error, summary }
export function checkImport(text) {
  const r = importString(String(text || '').trim());
  if (!r.ok) return { ok: false, error: t('slots.imp_err_' + r.error) };
  const s = r.state;
  return { ok: true, state: s, summary: t('slots.imp_summary', { name: s.name, day: s.world?.day ?? 1, zone: zoneLabel(s.player?.zone || 'greenhaven') }) };
}
export async function importInto(n, state) {
  state.slot = n; const ok = await writeSlot(n, state);
  return !!ok;
}
// Pull a cloud-only copy into an empty local slot.
export async function restoreFromCloud(n, cc) {
  const s = parseCloud(cc); if (!s) return false; s.slot = n; return !!(await writeSlot(n, s));
}
