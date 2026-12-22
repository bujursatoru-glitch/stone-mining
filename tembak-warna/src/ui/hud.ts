import { BOSS_NAME } from '../sim/boss.ts';
import { BASES, PIG_HEX, PIG_NAME, recipe, type Base, type Pig } from '../sim/colors.ts';
import { MAX_HEARTS, WEAPONS, type Sim, type SimEvent } from '../sim/game.ts';
import { TUTOR_STEPS } from '../sim/tutorial.ts';
import type { Input, Move } from '../platform/input.ts';
import type { Settings } from '../platform/store.ts';
import type { Stage } from '../view/stage.ts';
import { icon, symbol, symbols } from './icons.ts';

const $ = <T extends Element = HTMLElement>(r: ParentNode, q: string): T => r.querySelector(q) as T;
const VAR: Record<Base, string> = { 1: 'var(--merah)', 2: 'var(--kuning)', 4: 'var(--biru)' };

export class Hud {
  readonly el: HTMLElement;
  private readonly input: Input;
  private readonly cans: HTMLElement[];
  private readonly edges: HTMLElement[] = [];
  private last: Record<string, string | number | boolean> = {};
  private shoutT = 0;
  private hintT = 0;
  private dryT = -9;
  private clock = 0;
  /** Explain a wrong colour in words only the first few times per level. */
  private wrongs = 0;
  private sim: Sim | null = null;

  constructor(parent: HTMLElement, input: Input, on: { press(b: Base): void; release(b: Base): void; weapon(): void; pause(): void }) {
    this.input = input;
    const el = this.el = document.createElement('div');
    el.id = 'hud'; el.hidden = true;
    el.innerHTML = `
      <div id="luka"></div>
      <div class="zona" id="zona-gerak"></div><div class="zona" id="zona-bidik"></div>
      <div id="tepian"></div>
      <div id="hati" role="img">${`<span>${icon.heart}</span>`.repeat(MAX_HEARTS)}</div>
      <div id="ukur"><div class="baris teks"><span class="nama"></span><span class="persen"></span></div><div class="tabung"><div class="isi"></div><div class="target"></div></div></div>
      <div id="kartu" hidden><b></b><span></span><div class="maju"></div></div>
      <div id="seru" hidden><b></b><span></span></div>
      <div id="bidik"><svg class="silang" viewBox="-23 -23 46 46"><circle class="luar" r="11"/><circle class="cin" r="11"/><circle class="titik" r="3.4"/><path class="paku" d="M0-21v4M0 21v-4M-21 0h4M21 0h-4"/></svg><div class="resep"></div></div>
      <div id="racik"></div><div id="klik" hidden>Klik layar untuk membidik</div>
      <div id="tongkat"><i></i></div>
      <button id="tembak" aria-label="Tembak">${icon.drop}</button>
      <div id="gerak"><button data-g="jump" aria-label="Lompat">${icon.jump}</button><button data-g="dodge" aria-label="Menghindar">${icon.dodge}</button><button data-g="melee" aria-label="Sapuan kuas">${icon.brush}</button></div>
      <div id="cat">${BASES.map((b, i) => `<button class="kaleng" data-b="${b}" style="--c:${VAR[b]}" aria-label="Cat ${PIG_NAME[b]}"><span class="cairan"></span>${symbol(b)}<kbd>${i + 1}</kbd></button>`).join('')}</div>
      <button id="senjata" hidden aria-label="Ganti senjata"></button>
      <button id="jeda" aria-label="Jeda">${icon.pause}</button>`;
    parent.append(el);
    this.cans = [...el.querySelectorAll<HTMLElement>('.kaleng')];
    for (const c of this.cans) {
      const b = Number(c.dataset.b) as Base;
      c.addEventListener('pointerdown', e => { e.preventDefault(); c.setPointerCapture(e.pointerId); on.press(b); });
      for (const t of ['pointerup', 'pointercancel']) c.addEventListener(t, () => on.release(b));
    }
    for (const b of el.querySelectorAll<HTMLElement>('#gerak button')) b.addEventListener('pointerdown', e => { e.preventDefault(); input.move(b.dataset.g as Move); });
    $(el, '#senjata').addEventListener('pointerdown', e => { e.preventDefault(); on.weapon(); });
    $(el, '#jeda').addEventListener('click', () => on.pause());
    this.bindTouch();
    const box = $(el, '#tepian');
    for (let i = 0; i < 6; i++) { const d = document.createElement('div'); d.className = 'tepi'; d.innerHTML = `${icon.arrow}<div class="tag"></div>`; d.hidden = true; box.append(d); this.edges.push(d); }
  }

  private bindTouch(): void {
    const move = $(this.el, '#zona-gerak'), look = $(this.el, '#zona-bidik'), fire = $(this.el, '#tembak'), st = $(this.el, '#tongkat'), knob = $(st, 'i');
    let id = -1, ox = 0, oy = 0, run = false;
    const end = (): void => { id = -1; run = false; st.classList.remove('lari'); this.input.setStick(0, 0); knob.style.translate = '-50% -50%'; this.restStick(); };
    move.addEventListener('pointerdown', e => {
      if (id >= 0 || !this.input.active) return;
      id = e.pointerId; ox = e.clientX; oy = e.clientY; move.setPointerCapture(id);
      st.style.left = `${ox}px`; st.style.top = `${oy}px`; st.style.opacity = '1';
    });
    move.addEventListener('pointermove', e => {
      if (e.pointerId !== id) return;
      const R = st.offsetWidth * 0.42, dx = e.clientX - ox, dy = e.clientY - oy, l = Math.hypot(dx, dy), k = l > R ? R / l : 1;
      knob.style.translate = `calc(-50% + ${dx * k}px) calc(-50% + ${dy * k}px)`;
      const m = Math.min(1, l / R), dead = m < 0.12 ? 0 : (m - 0.12) / 0.88;
      // pushing well past the ring starts a sprint, coming back inside it ends one
      const fast = l > R * (run ? 1.15 : 1.5) && dy < 0;
      if (fast !== run) { run = fast; st.classList.toggle('lari', run); }
      this.input.setStick(l ? (dx / l) * dead : 0, l ? (dy / l) * dead : 0, run);
    });
    for (const t of ['pointerup', 'pointercancel']) move.addEventListener(t, e => { if ((e as PointerEvent).pointerId === id) end(); });
    // the fire button also aims, so one thumb can sweep paint across the floor
    const track = (z: HTMLElement, isFire: boolean): void => {
      let p = -1, x = 0, y = 0;
      z.addEventListener('pointerdown', e => { if (p >= 0 || !this.input.active) return; e.preventDefault(); p = e.pointerId; x = e.clientX; y = e.clientY; z.setPointerCapture(p); if (isFire) { this.input.setFire(true); z.classList.add('tekan'); } });
      z.addEventListener('pointermove', e => { if (e.pointerId !== p) return; this.input.look(e.clientX - x, e.clientY - y, 0.0058); x = e.clientX; y = e.clientY; });
      for (const t of ['pointerup', 'pointercancel']) z.addEventListener(t, e => { if ((e as PointerEvent).pointerId !== p) return; p = -1; if (isFire) { this.input.setFire(false); z.classList.remove('tekan'); } });
    };
    track(look, false); track(fire, true);
    addEventListener('resize', () => this.restStick());
  }
  private restStick(): void {
    const st = $(this.el, '#tongkat'), left = !this.el.classList.contains('kidal');
    st.style.left = left ? '104px' : `${innerWidth - 104}px`; st.style.top = `${innerHeight - 96}px`; st.style.opacity = '.55';
  }

  layout(s: Settings, touch: boolean): void {
    this.el.classList.toggle('sentuh', touch); this.el.classList.toggle('kidal', s.lefty);
    this.el.style.setProperty('--b', String(s.btn));
    this.restStick();
  }

  start(sim: Sim): void {
    this.sim = sim; this.last = {}; this.el.hidden = false; this.el.classList.remove('usai'); this.shoutT = this.hintT = this.wrongs = 0; this.dryT = -9;
    $(this.el, '#seru').hidden = true; $(this.el, '#kartu').hidden = true; $(this.el, '#luka').className = '';
    this.edges.forEach(e => { e.hidden = true; });
  }
  /** The fight is over: the screen belongs to Rona, who celebrates or falls. */
  curtainCall(): void { this.el.classList.add('usai'); $(this.el, '#kartu').hidden = true; this.hintT = 0; }
  hide(): void { this.el.hidden = true; }

  shout(big: string, small: string, sec = 2.4): void {
    const s = $(this.el, '#seru');
    $(s, 'b').textContent = big; $(s, 'span').textContent = small; $(s, 'span').hidden = !small;
    s.hidden = false; s.className = ''; void s.offsetWidth; s.className = 'masuk';
    this.shoutT = sec;
  }
  hint(title: string, text: string, sec: number): void {
    const k = $(this.el, '#kartu');
    $(k, 'b').textContent = title; $(k, 'span').textContent = text; $(k, '.maju').innerHTML = '';
    k.hidden = false; this.hintT = sec;
  }

  handle(events: SimEvent[], flash: boolean): void {
    const sim = this.sim!, aim = $(this.el, '#bidik');
    const pulse = (n: Element, c: string): void => { n.classList.remove(c); void (n as HTMLElement).offsetWidth; n.classList.add(c); };
    for (const e of events) switch (e.t) {
      case 'match': pulse(aim, 'kena'); break;
      case 'wrong': pulse(aim, 'salah'); if (this.wrongs++ < 3) this.hint('Warna tidak cocok', `Musuh kebal 3 detik. Resepnya: ${recipe(e.want).map(b => PIG_NAME[b].toLowerCase()).join(' + ')}.`, 2.6); break;
      case 'hurt': pulse($(this.el, '#hati'), 'kena'); if (flash) pulse($(this.el, '#luka'), 'kena'); break;
      case 'dry':
        this.cans.forEach((c, i) => { if (sim.tanks[i]! < 5 && sim.mixer.color & BASES[i]!) pulse(c, 'kering'); });
        if (this.clock - this.dryT > 7) { this.dryT = this.clock; this.hint('Tangki kering', 'Berdiri di lantai yang sudah berwarna untuk mengisi ulang.', 3); }
        break;
      case 'areaEnter':
        if (sim.tutorial) break;
        if (e.area === 0) this.shout(sim.def.name, sim.def.hint, 3.6);
        else if (sim.boss) this.shout(BOSS_NAME[sim.boss.kind], sim.boss.locked ? 'Kalahkan bagian kecilnya dulu.' : 'Simbolnya berganti di setiap babak.', 3);
        else this.shout(`Area ${e.area + 1}`, 'Warnai sampai 80%.', 2);
        // one new move at a time, when there is a moment to try it
        if (sim.def.id === 1 && e.area === 1) this.hint('Lari cepat', this.input.touch ? 'Dorong tongkat jauh ke depan.' : 'Tahan Shift sambil maju.', 5);
        if (sim.def.id === 2 && e.area === 1) this.hint('Sapuan kuas', `${this.input.touch ? 'Ketuk tombol kuas' : 'Tekan F'} saat musuh dekat. Tidak memakai cat dan menepis bola abu.`, 6);
        break;
      case 'areaDone': {
        const more = e.area < sim.layout.areas.length - 1;
        this.shout(sim.tutorial ? 'Siap bertugas!' : sim.def.areas[e.area]!.boss ? 'Bos luntur!' : more ? 'Area berwarna!' : 'Kota berwarna lagi!', more ? 'Gerbang terbuka. Ikuti panah.' : '', 2.4);
        break;
      }
      case 'bossPhase': this.shout('Babak baru', 'Simbolnya berganti.', 1.5); break;
    }
  }

  private put(key: string, v: string | number | boolean, f: () => void): void { if (this.last[key] !== v) { this.last[key] = v; f(); } }

  update(sim: Sim, stage: Stage, dt: number): void {
    this.clock += dt;
    const el = this.el, pig = sim.mixer.color;
    if (this.shoutT > 0 && (this.shoutT -= dt) <= 0) { const s = $(el, '#seru'); s.className = 'keluar'; setTimeout(() => { if (this.shoutT <= 0) s.hidden = true; }, 420); }
    this.put('hati', sim.hearts, () => { const h = $(el, '#hati'); [...h.children].forEach((c, i) => c.classList.toggle('hilang', i >= sim.hearts)); h.setAttribute('aria-label', `${sim.hearts} hati`); $(el, '#luka').classList.toggle('gawat', sim.hearts === 1); });

    // coverage or boss bar
    const boss = sim.boss, ukur = $(el, '#ukur');
    this.put('ukurAda', !sim.tutorial, () => { ukur.hidden = !!sim.tutorial; });
    this.put('mode', boss ? boss.kind : `a${sim.area}`, () => {
      $(ukur, '.nama').textContent = boss ? BOSS_NAME[boss.kind] : sim.areaDone[sim.area] && sim.info().def.boss ? 'Selesai' : `Area ${sim.area + 1} dari ${sim.layout.areas.length}`;
      $(ukur, '.target').hidden = !!boss;
      ukur.querySelectorAll('.batas').forEach(b => b.remove());
      if (boss) for (let i = 1; i < boss.phases; i++) { const d = document.createElement('div'); d.className = 'batas'; d.style.left = `${(i / boss.phases) * 100}%`; $(ukur, '.tabung').append(d); }
    });
    const val = boss ? boss.left : sim.coverage(), pct = Math.floor(val * 100 + 1e-6);
    this.put('persen', boss ? `b${boss.locked}${boss.core}${boss.parts.map(q => (q.alive ? q.pig : 0)).join('')}` : pct, () => {
      $(ukur, '.persen').innerHTML = boss ? (boss.locked ? boss.parts.filter(q => q.alive).map(q => `<span class="tag">${symbols(q.pig)}</span>`).join('') : `<span class="tag">${symbols(boss.core)}</span>`) : `${pct}%`;
    });
    this.put('isi', Math.round(val * 500), () => { $(ukur, '.isi').style.width = `${val * 100}%`; });
    this.put('isiWarna', boss ? 99 : pig, () => { $(ukur, '.isi').style.background = boss ? '#fff' : PIG_HEX[pig]; });

    // paint buttons and the mixing chip
    this.cans.forEach((c, i) => {
      const l = Math.round(sim.tanks[i]!) / 100;
      this.put(`t${i}`, l, () => c.style.setProperty('--l', String(l)));
      this.put(`k${i}`, (pig & BASES[i]!) !== 0, () => c.classList.toggle('aktif', (pig & BASES[i]!) !== 0));
    });
    this.put('gulung', sim.player.rollWait > 0, () => $(el, '#gerak [data-g=dodge]').classList.toggle('tunggu', sim.player.rollWait > 0));
    this.put('isiulang', sim.refilling, () => $(el, '#cat').classList.toggle('isi', sim.refilling));
    const open = sim.mixer.openness(sim.time), chip = $(el, '#racik');
    this.put('chip', `${pig}${open > 0}`, () => {
      const parts = recipe(pig);
      chip.innerHTML = parts.map(b => symbol(b)).join('<b>+</b>') + (open > 0 ? '<b>+</b><span class="slot"></span>' : '') + `<span class="contoh" style="background:${PIG_HEX[pig]}"></span><span>${PIG_NAME[pig]}</span>`;
      $(el, '#bidik .resep').innerHTML = symbols(pig);
      $<SVGElement>(el, '#bidik .titik').style.fill = PIG_HEX[pig];
    });
    if (open > 0) chip.style.setProperty('--w', open.toFixed(2));
    this.put('cocok', sim.aim.match, () => $(el, '#bidik').classList.toggle('cocok', sim.aim.match));
    this.put('senjata', sim.weapon * 10 + sim.opts.weapons, () => {
      const b = $(el, '#senjata');
      b.hidden = sim.opts.weapons < 2;
      b.innerHTML = `<kbd>Q</kbd>${icon.guns[sim.weapon]}<span>${WEAPONS[sim.weapon]!.short}</span>`;
    });

    // hint card: tutorial steps take precedence
    const card = $(el, '#kartu'), step = sim.tutorial?.step_;
    if (this.hintT > 0) this.hintT -= dt;
    if (step && this.hintT <= 0) this.put('langkah', `${step.id}${this.input.touch}`, () => {
      $(card, 'b').textContent = step.title; $(card, 'span').textContent = this.input.touch ? step.hp : step.desk;
      $(card, '.maju').innerHTML = TUTOR_STEPS.map((_, i) => `<i class="${i < sim.tutorial!.index ? 'ok' : ''}"></i>`).join('');
    });
    else if (this.hintT > 0) this.last.langkah = '';
    const show = !!step || this.hintT > 0;
    this.put('kartu', show, () => { card.hidden = !show; });
    this.put('klik', this.input.needsClick, () => { $(el, '#klik').hidden = !this.input.needsClick; });
    this.put('sorot', step ? step.keys.join() : '', () => {
      const k = step?.keys ?? [];
      this.cans.forEach((c, i) => c.classList.toggle('sorot', k.includes(`cat${i + 1}` as 'cat1') || (k.includes('campur') && i < 2)));
      for (const [g, n] of [['jump', 'lompat'], ['dodge', 'hindar']] as const) $(el, `#gerak [data-g=${g}]`).classList.toggle('sorot', k.includes(n));
    });
    this.drawEdges(sim, stage);
  }

  /** Arrows at the screen edge for threats and for the open gate. */
  private drawEdges(sim: Sim, stage: Stage): void {
    const list: { x: number; y: number; z: number; pig: Pig | 0; d: number }[] = [];
    const p = sim.player;
    for (const e of sim.enemies) if (e.born <= 0 && e.kind !== 'papan') list.push({ x: e.x, y: e.y + 1, z: e.z, pig: e.pig, d: Math.hypot(e.x - p.x, e.z - p.z) });
    if (sim.boss && sim.boss.state !== 'melt') list.push({ x: sim.boss.x, y: 2, z: sim.boss.z, pig: sim.boss.locked ? 0 : sim.boss.core, d: 0 });
    const ex = sim.info().exit;
    if (ex && sim.areaDone[sim.area]) list.push({ x: ex.x, y: 1.5, z: ex.z, pig: 0, d: 0 });
    if (sim.tutorial?.marker) list.push({ ...sim.tutorial.marker, y: 1, pig: 0, d: 0 });
    list.sort((a, b) => a.d - b.d);
    let n = 0;
    const w = innerWidth, h = innerHeight, mx = 52, my = 78;
    for (const t of list) {
      if (n >= this.edges.length) break;
      const s = stage.project(t.x, t.y, t.z);
      if (!s.behind && s.x > 10 && s.x < w - 10 && s.y > 0 && s.y < h) continue;
      let dx = s.x - w / 2, dy = s.y - h / 2;
      if (s.behind) { dx = -dx; dy = Math.abs(dy) + h * 0.3; }
      const k = Math.min((w / 2 - mx) / Math.max(1, Math.abs(dx)), (h / 2 - my) / Math.max(1, Math.abs(dy)));
      const x = w / 2 + dx * k, y = h / 2 + dy * k, a = Math.atan2(dy, dx), el = this.edges[n]!;
      el.hidden = false;
      el.style.transform = `translate(${x.toFixed(0)}px,${y.toFixed(0)}px)`;
      (el.firstElementChild as HTMLElement).style.transform = `translate(${(Math.cos(a) * 32).toFixed(0)}px,${(Math.sin(a) * 27).toFixed(0)}px) rotate(${(a + Math.PI / 2).toFixed(2)}rad)`;
      this.put(`e${n}`, t.pig, () => { const g = $(el, '.tag'); g.innerHTML = t.pig ? symbols(t.pig) : ''; g.hidden = !t.pig; });
      n++;
    }
    for (; n < this.edges.length; n++) this.edges[n]!.hidden = true;
  }
}
