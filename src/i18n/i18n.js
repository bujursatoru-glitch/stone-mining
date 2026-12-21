// i18n: Indonesian is the default language, English optional (PRD bilingual).
// Strings live in domain modules under ./strings/ exporting { id: {...}, en: {...} }.
// t('key', {n: 3}) -> interpolates {n}. tr({id, en}) picks inline bilingual data.
import core from './strings/core.js';
const dicts = { id: {}, en: {} };
let lang = 'id';
const listeners = [];
export function addStrings(mod) { for (const l of ['id', 'en']) Object.assign(dicts[l], mod[l] || {}); }
addStrings(core);
export function setLang(l) { lang = l === 'en' ? 'en' : 'id'; document.documentElement.lang = lang; for (const f of listeners) f(lang); }
export const getLang = () => lang;
export const onLang = fn => listeners.push(fn);
export function t(key, vars) {
  let s = dicts[lang][key] ?? dicts.id[key] ?? dicts.en[key];
  if (s == null) { missing.add(key); return key; }
  if (vars) s = s.replace(/\{(\w+)\}/g, (m, k) => vars[k] ?? m);
  return s;
}
export const tr = o => o == null ? '' : typeof o === 'string' ? o : (o[lang] ?? o.id ?? o.en ?? '');
export const missing = new Set();
// Number formatting with thousands separators per language.
export const num = n => Math.round(n).toLocaleString(lang === 'id' ? 'id-ID' : 'en-US');
// Load every string module (called at boot so missing keys are visible in QA)
export async function loadAllStrings() {
  const mods = ['menu', 'ui', 'ui2', 'story', 'dialogue', 'quests', 'tutorial', 'systems', 'life', 'combat', 'zones', 'help'];
  for (const m of mods) { try { addStrings((await import(`./strings/${m}.js`)).default); } catch (e) { /* optional module */ } }
}
