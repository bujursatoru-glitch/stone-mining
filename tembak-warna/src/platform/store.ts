import { LEVEL_COUNT } from '../data/levels.ts';
import { OUTFITS } from '../data/looks.ts';

export interface Settings {
  music: number; sfx: number; sens: number; invertY: boolean;
  assist: boolean; autofire: boolean; slowmix: boolean;
  pattern: boolean; mono: boolean; shake: boolean; flash: boolean;
  lefty: boolean; btn: number; quality: 'auto' | 'rendah' | 'tinggi';
}
export const DEFAULTS: Settings = {
  music: 0.6, sfx: 0.85, sens: 1, invertY: false, assist: true, autofire: true, slowmix: false,
  pattern: false, mono: false, shake: true, flash: true, lefty: false, btn: 1, quality: 'auto',
};

/** `drops` and `look` came later: saves without them stay valid, and older versions of the game simply ignore them. */
export interface Progress { v: 1; tutorial: boolean; best: Record<string, number>; weaponsSeen: number; drops: Record<string, number>; look: string }
export const freshProgress = (): Progress => ({ v: 1, tutorial: false, best: {}, weaponsSeen: 1, drops: {}, look: 'hujan' });

/** Three drops per level, each kept once earned: finished, no area repeated, at most three wrong colours. */
export const DROP = { done: 1, clean: 2, exact: 4 } as const;
export const MAX_WRONG = 3;
export const earned = (deaths: number, wrong: number): number => DROP.done | (deaths === 0 ? DROP.clean : 0) | (wrong <= MAX_WRONG ? DROP.exact : 0);
const bits = (n: number): number => (n & 1) + ((n >> 1) & 1) + ((n >> 2) & 1);
export const dropsOf = (p: Progress, id: number): number => p.drops[String(id)] ?? (isDone(p, id) ? DROP.done : 0);
export const dropCount = (p: Progress): number => { let n = 0; for (let i = 1; i <= LEVEL_COUNT; i++) n += bits(dropsOf(p, i)); return n; };

export const isDone = (p: Progress, id: number): boolean => p.best[String(id)] !== undefined;
export const isOpen = (p: Progress, id: number): boolean => id === 1 || isDone(p, id - 1) || isDone(p, id);
export function nextLevel(p: Progress): number { for (let i = 1; i <= LEVEL_COUNT; i++) if (!isDone(p, i)) return i; return LEVEL_COUNT; }
export const weaponCount = (p: Progress): number => (isDone(p, 8) ? 3 : isDone(p, 4) ? 2 : 1);

/** Keep only what a valid save can contain; anything else in the input is dropped. */
export function cleanProgress(raw: unknown): Progress | null {
  if (typeof raw !== 'object' || raw === null) return null;
  const r = raw as Record<string, unknown>;
  if (r.v !== 1) return null;
  const out = freshProgress();
  out.tutorial = r.tutorial === true;
  out.weaponsSeen = typeof r.weaponsSeen === 'number' ? Math.max(1, Math.min(3, Math.floor(r.weaponsSeen))) : 1;
  if (typeof r.best === 'object' && r.best !== null) for (const [k, t] of Object.entries(r.best)) {
    const id = Number(k);
    if (Number.isInteger(id) && id >= 1 && id <= LEVEL_COUNT && typeof t === 'number' && Number.isFinite(t) && t > 0) out.best[k] = Math.round(t * 10) / 10;
  }
  if (typeof r.drops === 'object' && r.drops !== null) for (const [k, d] of Object.entries(r.drops)) {
    // a drop only counts for a finished level
    if (out.best[k] !== undefined && typeof d === 'number' && Number.isInteger(d) && d >= 1 && d <= 7) out.drops[k] = d | DROP.done;
  }
  // an outfit nobody earned is taken off again
  if (typeof r.look === 'string') { const o = OUTFITS.find(q => q.id === r.look); if (o && dropCount(out) >= o.need) out.look = o.id; }
  return out;
}

const sum = (s: string): string => { let h = 2166136261; for (let i = 0; i < s.length; i++) h = Math.imul(h ^ s.charCodeAt(i), 16777619); return (h >>> 0).toString(36); };

/** Text code that carries progress to another browser. */
export function encodeProgress(p: Progress): string {
  const body = btoa(JSON.stringify(p)).replace(/=+$/, '');
  return `TW1.${body}.${sum(body)}`;
}
export function decodeProgress(code: string): Progress | null {
  const m = /^TW1\.([A-Za-z0-9+/]+)\.([a-z0-9]+)$/.exec(code.replace(/\s+/g, ''));
  if (!m || sum(m[1]!) !== m[2]) return null;
  try { return cleanProgress(JSON.parse(atob(m[1]!))); } catch { return null; }
}

function read(key: string): unknown { try { const s = localStorage.getItem(key); return s ? JSON.parse(s) : null; } catch { return null; } }
/** False when the browser refuses to store (private mode, quota). */
function write(key: string, v: unknown): boolean { try { localStorage.setItem(key, JSON.stringify(v)); return true; } catch { return false; } }

export const loadProgress = (): Progress => cleanProgress(read('tw.progres')) ?? cleanProgress(read('tw.progres.lama')) ?? freshProgress();
export function saveProgress(p: Progress): boolean {
  const old = read('tw.progres');
  if (cleanProgress(old)) write('tw.progres.lama', old);
  return write('tw.progres', p);
}
export function loadSettings(): Settings {
  const s: Settings = { ...DEFAULTS }, r = read('tw.setelan');
  if (typeof r === 'object' && r !== null) for (const k of Object.keys(DEFAULTS) as (keyof Settings)[]) {
    const v = (r as Record<string, unknown>)[k];
    if (typeof v === typeof DEFAULTS[k]) (s as unknown as Record<string, unknown>)[k] = v;
  }
  if (!['auto', 'rendah', 'tinggi'].includes(s.quality)) s.quality = 'auto';
  return s;
}
export const saveSettings = (s: Settings): boolean => write('tw.setelan', s);
