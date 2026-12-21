// Dialogue line resolution shared by NPC talk and cinematics.
// Line spec forms:
//   ['bram', 'happy', 'dlg.key', vars?]                    who, expression, i18n key (or {id,en} object)
//   { who, expr, key | text, vars, choices: [{ key | label, value, cancel }], speed }
// who: npc id | 'player' | 'narrator' | 'journal' | 'warden'. Text may use *gold emphasis* and _blue emphasis_.
import { G } from '../G.js';
import { t, tr } from '../i18n/i18n.js';
import { NPCS } from '../data/npcs.js';

export const ACCENT = { edda: '#c0673a', niko: '#4271c4', sera: '#58b060', bram: '#946140', wira: '#c8901f', ilse: '#8044b0', mara: '#358a46', warden: '#ea3f7e', player: '#e08f5c', journal: '#8a6c48' };
const EXPRS = ['neutral', 'happy', 'sad', 'surprised', 'angry', 'worried'];

export function playerName() { return G.state?.name || t('story.player_default'); }
const baseVars = () => ({ player: playerName() });

function text(v, vars) {
  if (v == null) return '';
  if (typeof v === 'object') return fill(tr(v), vars);
  return t(v, vars);
}
const fill = (s, vars) => s.replace(/\{(\w+)\}/g, (m, k) => vars[k] ?? m);

export function makeLine(spec, defWho = 'narrator') {
  if (typeof spec === 'string') spec = { who: defWho, key: spec };
  else if (Array.isArray(spec)) spec = { who: spec[0], expr: spec[1], key: spec[2], vars: spec[3] };
  const who = spec.who || defWho;
  const vars = { ...baseVars(), ...(spec.vars || {}) };
  const out = { who, expr: EXPRS.includes(spec.expr) ? spec.expr : 'neutral', text: spec.text != null ? text(spec.text, vars) : text(spec.key, vars), speed: spec.speed || 1 };
  if (NPCS[who]) {
    out.name = tr(NPCS[who].name); out.role = tr(NPCS[who].role);
    out.portrait = `por:${who}:${out.expr}`;
    if (G.atlas && !G.atlas.has(out.portrait)) out.portrait = `por:${who}:neutral`;
  } else if (who === 'player') { out.name = playerName(); out.portrait = `por:player:${out.expr}`; if (G.atlas && !G.atlas.has(out.portrait)) out.portrait = 'por:player:neutral'; }
  else if (who === 'warden') { out.name = t('story.warden_name'); out.portrait = 'por:warden:neutral'; }
  else if (who === 'journal') { out.name = t('story.journal_name'); }
  out.accent = ACCENT[who] || '#7d4a2b';
  if (spec.choices) out.choices = spec.choices.map(c => ({ label: c.label != null ? text(c.label, vars) : text(c.key, vars), value: c.value, cancel: !!c.cancel }));
  return out;
}
export const makeLines = (list, defWho) => list.map(s => makeLine(s, defWho));
