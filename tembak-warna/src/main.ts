import './ui/style.css';
import { GameAudio } from './audio/audio.ts';
import { loadLevel, WORLDS, worldOf } from './data/levels.ts';
import { track } from './platform/data.ts';
import { Input } from './platform/input.ts';
import { isDone, loadProgress, loadSettings, nextLevel, saveProgress, saveSettings, weaponCount, type Progress, type Settings } from './platform/store.ts';
import type { Pig } from './sim/colors.ts';
import { Sim } from './sim/game.ts';
import type { WorldId } from './sim/level.ts';
import { raycast } from './sim/physics.ts';
import { TUTOR_STEPS } from './sim/tutorial.ts';
import { Hud } from './ui/hud.ts';
import { icon } from './ui/icons.ts';
import { Menu } from './ui/menu.ts';
import { Stage } from './view/stage.ts';
import type { Theme } from './view/themes/theme.ts';

const THEMES: Record<WorldId, () => Promise<{ theme: Theme }>> = {
  1: () => import('./view/themes/taman.ts'),
  2: () => import('./view/themes/pasar.ts'),
  3: () => import('./view/themes/pabrik.ts'),
};
const TIPS = ['Simbol di atas musuh adalah resepnya: tekan tombol dengan bentuk yang sama.', 'Lingkaran gelap di lantai berarti ada yang akan jatuh di situ. Keluar dari lingkarannya.', 'Musuh yang gelap sedang kebal. Tunggu cincinnya habis, lalu tembak warna yang cocok.', 'Cat di area ini tidak hilang, jadi percobaan berikutnya lebih ringan.'];
const DT = 1 / 60;

let settings: Settings = loadSettings();
let progress: Progress = loadProgress();
let mode: 'judul' | 'main' | 'jeda' | 'selesai' = 'judul';
let sim: Sim | null = null;
let level = 0;
let acc = 0;
let last = 0;
let demoT = 0;
let endT = -1;
let loading = false;
let broken = false;

const canvas = document.querySelector<HTMLCanvasElement>('#layar')!;
const root = document.querySelector<HTMLElement>('#main')!;
const curtain = document.querySelector<HTMLElement>('#muat')!;
const audio = new GameAudio();
const stage = makeStage();

function makeStage(): Stage {
  try { return new Stage(canvas, stageOpts()); }
  catch (e) { curtain.textContent = 'Browser ini tidak mendukung WebGL 2. Coba Chrome, Edge, Firefox, atau Safari versi terbaru.'; throw e; }
}
function stageOpts(): Stage['opts'] { return { quality: settings.quality, pattern: settings.pattern || settings.mono, bigPlates: settings.pattern || settings.mono, shake: settings.shake ? 1 : 0, flash: settings.flash }; }

const input = new Input(canvas, () => settings, {
  press: b => sim?.press(b), release: b => sim?.release(b), weapon: d => sim?.cycleWeapon(d), pause: () => pause(), mode: () => applySettings(),
});
const hud = new Hud(root, input, { press: b => { if (mode === 'main') sim?.press(b); }, release: b => sim?.release(b), weapon: () => sim?.cycleWeapon(1), pause: () => pause() });
const menu = new Menu(root, {
  play: id => void play(id),
  resume, restart: () => void play(level), toTitle: () => void toTitle(),
  retryArea: () => { if (!sim) return; sim.retry(); input.yaw = sim.player.yaw; input.pitch = -0.12; resume(); },
  settings: () => settings, progress: () => progress,
  setSettings: s => { settings = s; saveSettings(s); applySettings(); },
  setProgress: p => { progress = p; saveProgress(p); },
  sound: k => { audio.unlock(); audio.ui(k); },
});
root.insertAdjacentHTML('beforeend', `<div id="putar"><div>${icon.phone}Putar HP ke posisi mendatar untuk bermain.</div></div>`);

function applySettings(): void {
  stage.opts = stageOpts();
  audio.volMusic = settings.music; audio.volSfx = settings.sfx; audio.volumes();
  document.body.classList.toggle('mono', settings.mono);
  hud.layout(settings, input.touch);
  if (sim) Object.assign(sim.opts, { assist: settings.assist, autofire: settings.autofire && input.touch, slowmix: settings.slowmix, touch: input.touch });
}

async function prepare(id: number): Promise<Sim> {
  const w = worldOf(Math.max(1, id));
  const [def, t] = await Promise.all([loadLevel(id), THEMES[w]()]);
  const s = new Sim(def, { seed: Date.now() % 9973, weapons: id === 0 ? 1 : Math.max(weaponCount(progress), id > 8 ? 3 : id > 4 ? 2 : 1) });
  stage.opts = stageOpts();
  stage.load(s, t.theme);
  // the next world downloads in the background, so walking into it never waits
  if (id % 4 === 3 && w < 3) { const n = (w + 1) as WorldId; void THEMES[n]().catch(() => undefined); void loadLevel(w * 4 + 1).catch(() => undefined); }
  return s;
}

async function play(id: number): Promise<void> {
  if (loading) return;
  loading = true;
  audio.unlock();
  goLandscape();
  input.lock();
  curtain.classList.remove('keluar');
  await new Promise(r => setTimeout(r, 30));
  try {
    sim = await prepare(id);
  } catch (e) {
    loading = false;
    if (navigator.onLine === false || /import|fetch|load/i.test(String(e))) {
      curtain.classList.add('keluar'); void toTitle();
      alertNote('Dunia ini belum terunduh dan koneksi sedang putus. Coba lagi saat tersambung.');
      return;
    }
    throw e;
  }
  level = id; mode = 'main'; endT = -1; acc = 0;
  input.yaw = sim.player.yaw; input.pitch = -0.12; input.clear(); input.active = true;
  menu.close(); applySettings(); hud.start(sim);
  audio.startSong(worldOf(Math.max(1, id))); audio.setLevel(0, false);
  document.body.classList.add('main');
  track('level_mulai', { level: id, hp: input.touch });
  curtain.classList.add('keluar');
  canvas.focus({ preventScroll: true });
  loading = false;
}

function alertNote(t: string): void { const p = menu.el.querySelector('.judul p'); if (p) p.textContent = t; }

function pause(): void {
  if (mode !== 'main' || !sim || sim.state !== 'play') return;
  mode = 'jeda'; input.active = false; input.clear(); input.unlock();
  audio.setLevel(0, false);
  menu.pause(level === 0 ? 'Tutorial' : `Level ${level}: ${sim.def.name}`);
}
function resume(): void { if (!sim) return; mode = 'main'; menu.close(); input.clear(); input.active = true; input.lock(); audio.unlock(); canvas.focus({ preventScroll: true }); }

async function toTitle(): Promise<void> {
  if (sim?.tutorial && mode !== 'selesai') track('tutorial_tahap', { berhenti: TUTOR_STEPS[sim.tutorial.index]?.id ?? 'awal' });
  mode = 'judul'; input.active = false; input.unlock(); hud.hide();
  document.body.classList.remove('main');
  menu.title();
  await showcase();
}

/** Title backdrop: the city of the player's current world, slowly being splashed with paint. */
async function showcase(): Promise<void> {
  const id = nextLevel(progress), w = worldOf(id);
  try { sim = await prepare(w === 1 ? 2 : w === 2 ? 7 : 10); } catch { return; }
  audio.startSong(w); audio.setLevel(0.3, false); demoT = 0;
  for (let i = 0; i < 26; i++) demoSplat(i * 0.24, i % 3 === 0);
}
function demoSplat(a: number, wall = false): void {
  if (!sim) return;
  const c = Stage.center(sim, 0), r = Math.random, pig = sim.def.colors[Math.floor(r() * sim.def.colors.length)] as Pig;
  const yaw = a + r() * 2, down = wall ? 0.02 : -0.25 - r() * 0.5, h = raycast(sim.near, c.x, 3.4, c.z, Math.cos(yaw), down, Math.sin(yaw), 40);
  if (!h) return;
  const x = c.x + Math.cos(yaw) * h.t, y = 3.4 + down * h.t, z = c.z + Math.sin(yaw) * h.t;
  sim.paint.splat(0, x, y, z, 1.3 + r() * 1.7, pig);
  stage.handle([{ t: 'impact', x, y, z, nx: h.nx, ny: h.ny, nz: h.nz, pig, r: 2.5 }]);
}

function finish(): void {
  if (!sim) return;
  mode = 'selesai'; input.active = false; input.unlock(); hud.hide(); document.body.classList.remove('main');
  const before = weaponCount(progress), old = progress.best[String(level)] ?? null, time = Math.round(sim.time * 10) / 10;
  if (level === 0) { progress.tutorial = true; track('tutorial_tamat', { detik: Math.round(sim.time) }); }
  else { progress.tutorial = true; progress.best[String(level)] = old === null ? time : Math.min(old, time); track('level_tamat', { level, detik: time, salah: sim.stats.wrong, ulang: sim.stats.deaths }); }
  const after = weaponCount(progress), ok = saveProgress(progress);
  menu.win({ level, time, wrong: sim.stats.wrong, deaths: sim.stats.deaths, best: old, weapon: after > before ? after - 1 : null, storageOk: ok });
}

function lost(): void {
  if (!sim) return;
  mode = 'selesai'; input.active = false; input.unlock();
  menu.lose(sim.area + 1, TIPS[(sim.stats.deaths - 1) % TIPS.length]!);
}

function consume(): void {
  if (!sim || !sim.events.length) return;
  const ev = sim.events;
  sim.events = [];
  stage.handle(ev); audio.handle(ev); hud.handle(ev, settings.flash);
  for (const e of ev) switch (e.t) {
    case 'wrong': track('warna_salah', { level, dipakai: e.pig, diminta: e.want }); break;
    case 'tutor': if (e.step > 0) track('tutorial_tahap', { selesai: TUTOR_STEPS[e.step - 1]!.id, detik: Math.round(sim.time) }); break;
    case 'lose': track('level_kalah', { level, area: sim.area + 1 }); endT = 1.1; break;
    case 'win': endT = 0.4; break;
    case 'hurt': if (settings.shake && input.touch) navigator.vibrate?.(60); break;
  }
}

function goLandscape(): void {
  if (!input.touch) return;
  const d = document.documentElement;
  const o = screen.orientation as ScreenOrientation & { lock?: (k: string) => Promise<void> };
  try { void d.requestFullscreen?.({ navigationUI: 'hide' }).then(() => o.lock?.('landscape')).catch(() => undefined); } catch { /* iPhone Safari has neither */ }
}

function tick(now: number): void {
  requestAnimationFrame(tick);
  if (broken || loading) { last = now; return; }
  const ms = Math.min(250, now - last), dt = Math.min(0.1, ms / 1000);
  last = now;
  if (!sim) return;
  if (mode === 'judul') {
    demoT += dt;
    const c = Stage.center(sim, 0), a = 0.9 + demoT * 0.05, R = c.w * 0.4;
    if (Math.floor(demoT / 0.9) !== Math.floor((demoT - dt) / 0.9) && sim.paint.log.length < 900) demoSplat(a + 2.2, Math.random() < 0.4);
    stage.frame(dt, 0, { x: c.x + Math.cos(a) * R, y: 4.4, z: c.z + Math.sin(a) * R, tx: c.x - Math.cos(a) * 6, ty: 2.1, tz: c.z - Math.sin(a) * 6 });
    return;
  }
  if (mode === 'main') {
    acc += dt;
    let n = 0;
    while (acc >= DT && n++ < 6) {
      const inp = input.read(DT);
      // on touch screens the view drifts gently onto a nearby target
      if (input.touch && settings.assist && sim.aim.target && performance.now() - input.looked < 700) { const k = Math.min(1, 3.2 * DT); input.yaw += sim.aim.dYaw * k; input.pitch += sim.aim.dPitch * k; }
      sim.step(DT, inp);
      acc -= DT;
    }
    if (n > 6) acc = 0;
    consume();
    audio.setLevel(sim.areaDone[sim.area] ? 1 : Math.min(1, sim.coverage() / 0.8), !!sim.boss);
    if (endT > 0 && (endT -= dt) <= 0) { if (sim.state === 'won') finish(); else lost(); }
    stage.adapt(ms);
  }
  stage.frame(mode === 'jeda' ? 0 : dt, input.pitch);
  if (mode === 'main') hud.update(sim, stage, dt);
}

function fail(e: unknown): void {
  if (broken) return;
  broken = true; input.active = false; input.unlock();
  track('error', { pesan: String((e as Error)?.message ?? e).slice(0, 200), level });
  curtain.classList.add('keluar');
  menu.crash();
}
addEventListener('error', e => { if (e.error) fail(e.error); });
addEventListener('unhandledrejection', e => { console.error(e.reason); fail(e.reason); });
addEventListener('resize', () => stage.resize());
document.addEventListener('visibilitychange', () => { if (document.hidden) { pause(); audio.suspend(true); } else audio.suspend(false); });
for (const t of ['pointerup', 'keydown'] as const) addEventListener(t, () => audio.unlock(), { passive: true });
addEventListener('pagehide', () => { if (mode === 'main' && sim?.tutorial) track('tutorial_tahap', { berhenti: TUTOR_STEPS[sim.tutorial.index]?.id ?? 'awal' }); });

declare global { interface Window { __TW: unknown } }
window.__TW = { get sim() { return sim; }, get mode() { return mode; }, get progress() { return progress; }, get settings() { return settings; }, stage, input, audio, play, WORLDS, isDone };

track('sesi', { hp: input.touch });
applySettings();
stage.resize();
void toTitle().then(() => curtain.classList.add('keluar'));
requestAnimationFrame(tick);
