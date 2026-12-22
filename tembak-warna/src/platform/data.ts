/**
 * Play data from the PRD: level start/finish/loss, wrong colours, tutorial drop-off, and errors.
 * Nothing personal is recorded. Events stay in this browser unless the build sets VITE_DATA_URL.
 */
export type DataEvent = 'sesi' | 'level_mulai' | 'level_tamat' | 'level_kalah' | 'warna_salah' | 'tutorial_tahap' | 'tutorial_tamat' | 'error';
interface Row { e: DataEvent; t: number; [k: string]: unknown }

const KEY = 'tw.data', MAX = 600;
const url = (import.meta.env?.VITE_DATA_URL as string | undefined) || '';
let rows: Row[] = [];
try { const r: unknown = JSON.parse(localStorage.getItem(KEY) ?? '[]'); if (Array.isArray(r)) rows = r as Row[]; } catch { rows = []; }

export function track(e: DataEvent, info: Record<string, unknown> = {}): void {
  const row: Row = { ...info, e, t: Date.now() };
  rows.push(row);
  if (rows.length > MAX) rows = rows.slice(-MAX);
  try { localStorage.setItem(KEY, JSON.stringify(rows)); } catch { /* storage full or blocked: keep in memory */ }
  if (url && navigator.sendBeacon) navigator.sendBeacon(url, JSON.stringify(row));
}
export const dataAsText = (): string => rows.map(r => JSON.stringify(r)).join('\n');
export const dataCount = (): number => rows.length;
