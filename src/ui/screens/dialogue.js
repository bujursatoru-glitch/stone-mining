// Dialogue screen (owner: SYS story). Portrait + name plate + typewriter text + choices, voice blips,
// expression changes per line. With params {cine:true} it is also the cinematic layer: letterbox bars,
// black fade layer, chapter/title cards and the skip control (src/cinematic/director.js drives it).
//
// Controller (import { dialogue } from this module):
//   await dialogue.ensure({cine})                 open the screen (idempotent)
//   await dialogue.play(lines) -> choice value    lines: [{who, name, role, expr, text, choices:[{label, value}], accent, portrait}]
//   dialogue.idle()                               hide the box (cinematic beats between lines)
//   dialogue.bars(on) / black(alpha, ms) / card({kicker, title, sub}|null) / skipUI(state)
//   dialogue.close()
import { registerScreen, h } from '../ui.js';
import { G } from '../../G.js';
import { t } from '../../i18n/i18n.js';

const CSS = `
.screen-dialogue{pointer-events:auto;z-index:2}
.screen-dialogue.in{opacity:1}
.dlg-catch{position:absolute;inset:0}
.dlg-box{position:absolute;left:50%;bottom:calc(14px + var(--safe-b));width:min(880px,calc(100vw - 20px - var(--safe-l) - var(--safe-r)));transform:translate(-50%,0);
  display:flex;gap:14px;align-items:flex-end;padding:0;transition:opacity .18s ease,transform .18s ease;pointer-events:auto}
.dlg-box.hide{opacity:0;transform:translate(-50%,10px);pointer-events:none}
.dlg-port{flex:0 0 auto;width:calc(144px*var(--ui-scale));height:calc(144px*var(--ui-scale));position:relative;margin-bottom:6px;
  background:linear-gradient(#3a2f4a,#1f1a28);border:3px solid var(--ink);box-shadow:inset 0 0 0 3px var(--accent,#7d4a2b),inset 0 0 0 5px rgba(255,248,238,.12),0 4px 0 rgba(0,0,0,.4)}
.dlg-port img{position:absolute;inset:3px;width:calc(100% - 6px);height:calc(100% - 6px);image-rendering:pixelated;object-fit:contain}
.dlg-port.pop img{animation:dlgpop .22s steps(3)}
@keyframes dlgpop{0%{transform:translateY(4px)}50%{transform:translateY(-3px)}100%{transform:none}}
.dlg-panel{flex:1 1 auto;position:relative;min-height:calc(118px*var(--text-scale));padding:22px 22px 16px;
  background:linear-gradient(180deg,rgba(42,32,48,.97),rgba(26,20,32,.97));border:3px solid var(--ink);border-radius:3px;
  box-shadow:inset 0 0 0 2px var(--wood2),inset 0 0 0 4px rgba(26,20,32,.9),inset 0 3px 0 4px rgba(255,248,238,.06),0 6px 0 rgba(0,0,0,.35)}
.dlg-panel:before,.dlg-panel:after{content:'';position:absolute;width:6px;height:6px;background:var(--gold);box-shadow:0 0 0 2px var(--ink);top:-4px}
.dlg-panel:before{left:-4px}.dlg-panel:after{right:-4px}
.dlg-name{position:absolute;left:14px;top:-17px;display:flex;align-items:baseline;gap:8px;padding:3px 12px 4px;background:var(--accent,#7d4a2b);
  border:3px solid var(--ink);box-shadow:inset 0 2px 0 rgba(255,248,238,.28),inset 0 -2px 0 rgba(0,0,0,.25);font-weight:700;font-size:1.02rem;letter-spacing:.03em;text-shadow:0 2px 0 rgba(26,20,32,.6)}
.dlg-name .role{font-weight:400;font-size:.78rem;opacity:.85}
.dlg-name:empty{display:none}
.dlg-text{font-size:calc(1.08rem);line-height:1.5;color:var(--text);min-height:3em;white-space:pre-wrap;word-break:break-word;text-shadow:0 1px 0 rgba(0,0,0,.45)}
.dlg-text span{opacity:0}.dlg-text span.v{opacity:1}
.dlg-text .em{color:var(--gold)}.dlg-text .em2{color:#9ad8ff}
.dlg-next{position:absolute;right:14px;bottom:8px;width:12px;height:8px;background:var(--gold);clip-path:polygon(0 0,100% 0,50% 100%);opacity:0;animation:dlgnext .8s steps(2) infinite}
.dlg-box.ready .dlg-next{opacity:1}
@keyframes dlgnext{50%{transform:translateY(3px)}}
.dlg-choices{display:flex;flex-direction:column;gap:6px;margin-top:10px}
.dlg-choices:empty{display:none}
.dlg-choice{min-height:44px;text-align:left;padding:8px 14px 8px 34px;position:relative;border:2px solid var(--ink);background:rgba(61,34,23,.85);color:var(--text);
  box-shadow:inset 0 2px 0 rgba(255,248,238,.12);cursor:pointer;font:inherit;font-size:1rem;border-radius:2px}
.dlg-choice:before{content:attr(data-n);position:absolute;left:10px;top:50%;transform:translateY(-50%);font-size:.78rem;opacity:.7}
.dlg-choice.sel,.dlg-choice:hover,.dlg-choice:focus-visible{background:#a0663a;outline:2px solid var(--gold);outline-offset:0}
.dlg-choice.sel:after{content:'';position:absolute;right:12px;top:50%;width:6px;height:10px;margin-top:-5px;background:var(--gold);clip-path:polygon(0 0,100% 50%,0 100%)}
/* speaker styles */
.dlg-box.noport .dlg-port{display:none}
.dlg-box.narrator .dlg-panel{background:linear-gradient(180deg,rgba(18,14,24,.92),rgba(13,10,18,.92));box-shadow:inset 0 0 0 2px #3a3648,0 6px 0 rgba(0,0,0,.3)}
.dlg-box.narrator .dlg-text{font-style:italic;color:#e6dccd;text-align:center}
.dlg-box.journal .dlg-panel{background:linear-gradient(180deg,#f4e6c4,#e3cc9c);border-color:#5c4630;box-shadow:inset 0 0 0 2px #b8966a,inset 0 0 18px rgba(92,70,48,.35),0 6px 0 rgba(0,0,0,.35)}
.dlg-box.journal .dlg-text{color:#3d2217;text-shadow:none;font-style:italic}
.dlg-box.journal .dlg-name{background:#8a6c48}
.dlg-box.journal .dlg-text .em{color:#962436}
.dlg-box.journal .dlg-next{background:#8a6c48}
.dlg-box.warden .dlg-panel{background:linear-gradient(180deg,rgba(30,16,48,.96),rgba(13,10,30,.96));box-shadow:inset 0 0 0 2px #8044b0,inset 0 0 22px rgba(234,63,126,.25),0 6px 0 rgba(0,0,0,.4)}
.dlg-box.warden .dlg-text{color:#f6dcff;letter-spacing:.04em}
/* cinematic layer */
.cine-bar{position:absolute;left:0;right:0;height:11vh;background:#0d0a12;transition:transform .55s cubic-bezier(.2,.7,.2,1);pointer-events:none}
.cine-bar.top{top:0;transform:translateY(-101%)}.cine-bar.bot{bottom:0;transform:translateY(101%)}
.screen-dialogue.bars .cine-bar{transform:none}
.cine-black{position:absolute;inset:0;background:#0d0a12;opacity:0;pointer-events:none;transition-property:opacity;transition-timing-function:ease-in-out}
.cine-card{position:absolute;left:50%;top:44%;transform:translate(-50%,-50%);text-align:center;pointer-events:none;opacity:0;transition:opacity .7s ease;min-width:60vw}
.cine-card.on{opacity:1}
.cine-card .k{font-size:.95rem;letter-spacing:.32em;text-transform:uppercase;color:#c8bca8}
.cine-card .tt{font-size:clamp(28px,5.4vw,54px);font-weight:700;color:var(--gold);letter-spacing:.04em;margin:6px 0;text-shadow:0 3px 0 #8f4524,0 6px 0 #1a1420}
.cine-card .s{font-size:1.02rem;color:#e6dccd;font-style:italic}
.cine-card .orn{display:block;margin:10px auto;width:min(360px,60vw);height:3px;background:linear-gradient(90deg,transparent,var(--copper),var(--gold),var(--copper),transparent)}
.cine-card img.orn-img{display:block;margin:8px auto;image-rendering:pixelated}
.cine-skip{position:absolute;right:calc(14px + var(--safe-r));top:max(calc(6px + var(--safe-t, 0px)),calc(5.5vh - 22px));min-width:44px;min-height:44px;display:flex;align-items:center;gap:8px;padding:6px 12px;
  background:rgba(26,20,32,.72);border:2px solid rgba(255,248,238,.25);border-radius:3px;color:var(--text);font:inherit;font-size:.85rem;cursor:pointer;opacity:.55;transition:opacity .2s}
.cine-skip:hover,.cine-skip.arm{opacity:1;border-color:var(--gold)}
.cine-skip .ring{width:18px;height:18px;border-radius:50%;background:conic-gradient(var(--gold) calc(var(--p,0)*1turn),rgba(255,248,238,.18) 0)}
.screen-dialogue:not(.cine) .cine-skip,.screen-dialogue:not(.cine) .cine-bar{display:none}
.screen-dialogue.cine .dlg-box{bottom:calc(11vh - 30px + var(--safe-b));width:min(820px,calc(100vw - 24px))}
@media (max-width:640px),(max-height:480px){.dlg-port{width:calc(88px*var(--ui-scale));height:calc(88px*var(--ui-scale))}.dlg-panel{padding:18px 14px 12px;min-height:96px}.dlg-text{font-size:1rem}.dlg-box{gap:8px}}
html.reduce-motion .dlg-port.pop img,html.reduce-motion .dlg-next{animation:none}html.reduce-motion .cine-bar{transition:none}
`;
function installCss() { if (document.getElementById('dlg-css')) return; const s = document.createElement('style'); s.id = 'dlg-css'; s.textContent = CSS; document.head.append(s); }

// Voice blip pitch per speaker (G.audio.sfx('ui_click', {pitch}))
const VOICE = { edda: 0.78, bram: 0.66, niko: 1.38, sera: 1.16, wira: 0.98, ilse: 1.08, mara: 1.02, player: 1.0, warden: 0.48 };

let el = null, box, port, portImg, nameEl, textEl, choicesEl, black, card, skipBtn;
let cur = null;           // current line state
let queue = [];           // pending {lines, res}
let opening = null;
let blipN = 0;

function build(params) {
  installCss();
  el = h('div', { class: 'dlg' + (params.cine ? ' cine' : '') });
  const catcher = h('div', { class: 'dlg-catch', onpointerdown: e => { e.preventDefault(); tap(); } });
  black = h('div', { class: 'cine-black' });
  card = h('div', { class: 'cine-card', 'aria-live': 'polite' });
  const top = h('div', { class: 'cine-bar top' }), bot = h('div', { class: 'cine-bar bot' });
  portImg = h('img', { alt: '' });
  port = h('div', { class: 'dlg-port' }, portImg);
  nameEl = h('div', { class: 'dlg-name' });
  textEl = h('div', { class: 'dlg-text', 'aria-live': 'polite' });
  choicesEl = h('div', { class: 'dlg-choices', role: 'listbox' });
  const panel = h('div', { class: 'dlg-panel', onpointerdown: e => { if (e.target.closest('.dlg-choice')) return; e.preventDefault(); tap(); } }, nameEl, textEl, choicesEl, h('div', { class: 'dlg-next' }));
  box = h('div', { class: 'dlg-box hide' }, port, panel);
  skipBtn = h('button', { class: 'cine-skip', type: 'button', 'aria-label': t('cine.skip') }, h('span', { class: 'ring' }), h('span', { class: 'lbl', text: t('cine.skip') }));
  skipBtn.addEventListener('pointerdown', e => { e.preventDefault(); e.stopPropagation(); dialogue.onSkipDown?.(); });
  skipBtn.addEventListener('pointerup', e => { e.stopPropagation(); dialogue.onSkipUp?.(); });
  skipBtn.addEventListener('pointerleave', () => dialogue.onSkipUp?.());
  skipBtn.addEventListener('click', e => { e.stopPropagation(); if (e.detail === 0) dialogue.onSkipKey?.(); });
  el.append(catcher, top, bot, black, card, box, skipBtn);
  // Rebuilt in place (language change): restore the cinematic layer and the line being shown.
  if (barsOn) el.classList.add('bars');
  if (cur) { const line = cur.line; queueMicrotask(() => { if (cur && cur.line === line) { showLine(line); finishTyping(); } }); }
  return el;
}
let barsOn = false;

function speakerClass(line) { return line.who === 'narrator' ? 'narrator' : line.who === 'journal' ? 'journal' : line.who === 'warden' ? 'warden' : ''; }
// Split text with *emphasis* / _cool emphasis_ into per-character spans (typewriter reveals them).
function fillText(text) {
  textEl.textContent = '';
  const frag = document.createDocumentFragment(); const spans = [];
  let cls = '';
  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    if (ch === '*') { cls = cls === 'em' ? '' : 'em'; continue; }
    if (ch === '_' && (cls === 'em2' || /\S/.test(text[i + 1] || ''))) { cls = cls === 'em2' ? '' : 'em2'; continue; }
    const s = document.createElement('span'); s.textContent = ch; if (cls) s.className = cls; frag.append(s); spans.push(s);
  }
  textEl.append(frag);
  return spans;
}
function showLine(line) {
  box.className = 'dlg-box ' + speakerClass(line);
  el.style.setProperty('--accent', line.accent || '#7d4a2b');
  const src = line.portrait && G.atlas?.has?.(line.portrait) ? G.atlas.dataURL(line.portrait, 3) : '';
  if (src) { if (portImg.src !== src) { portImg.src = src; port.classList.remove('pop'); void port.offsetWidth; port.classList.add('pop'); } }
  else box.classList.add('noport');
  nameEl.textContent = '';
  if (line.name) { nameEl.append(h('span', { class: 'n', text: line.name })); if (line.role) nameEl.append(h('span', { class: 'role', text: line.role })); }
  choicesEl.textContent = '';
  const spans = fillText(line.text || '');
  const speed = (line.speed || 1) * (G.settings?.reduceMotion ? 2.2 : 1);
  cur = { line, spans, shown: 0, t: 0, speed, done: !spans.length, choiceSel: 0, wait: 0 };
  if (line.who === 'journal') G.audio?.sfx('ui_tab', { pitch: 0.8, vol: 0.5 });
  if (cur.done) finishTyping();
}
function finishTyping() {
  if (!cur) return;
  for (const s of cur.spans) s.classList.add('v');
  cur.shown = cur.spans.length; cur.done = true;
  const ch = cur.line.choices;
  if (ch && ch.length) {
    choicesEl.textContent = '';
    ch.forEach((c, i) => {
      const b = h('button', { class: 'dlg-choice' + (i === 0 ? ' sel' : ''), type: 'button', role: 'option', 'data-n': String(i + 1), text: c.label });
      b.addEventListener('click', e => { e.stopPropagation(); choose(i); });
      b.addEventListener('pointerenter', () => select(i));
      choicesEl.append(b);
    });
    if (G.input?.lastDevice !== 'touch') choicesEl.firstChild?.focus({ preventScroll: true });
    box.classList.remove('ready');
  } else box.classList.add('ready');
}
function select(i) {
  if (!cur || !cur.line.choices) return;
  const n = cur.line.choices.length; cur.choiceSel = (i + n) % n;
  [...choicesEl.children].forEach((b, k) => b.classList.toggle('sel', k === cur.choiceSel));
  G.audio?.sfx('ui_hover', { vol: 0.5 });
}
function choose(i) {
  if (!cur || !cur.done || !cur.line.choices) return;
  const c = cur.line.choices[i]; if (!c) return;
  G.audio?.sfx('ui_click', { pitch: 1.1 });
  next(c.value);
}
function tap() {
  if (!cur) { dialogue.onIdleTap?.(); return; }
  if (!cur.done) { finishTyping(); return; }
  if (cur.line.choices && cur.line.choices.length) return;
  G.audio?.sfx('ui_click', { pitch: 1.25, vol: 0.45 });
  next(undefined);
}
function next(value) {
  const q = queue[0]; if (!q) { cur = null; return; }
  if (value !== undefined) q.result = value;
  q.i++;
  if (q.i < q.lines.length) { showLine(q.lines[q.i]); return; }
  queue.shift(); cur = null;
  if (queue.length) { queue[0].i = 0; showLine(queue[0].lines[0]); } else if (!dialogue.keepOpen) box.classList.add('hide');
  q.res(q.result);
}

registerScreen({
  id: 'dialogue', pause: false, modal: true,
  build,
  onOpen() { },
  onClose(closing) {
    if (closing && el && closing !== el) return;      // an in-place rebuild replaced the old element
    // closing externally resolves pending lines so awaiting code never hangs
    const pending = queue; queue = []; cur = null; el = null; barsOn = false;
    for (const q of pending) q.res(q.result);
  },
  update(dt) {
    if (!cur || cur.done) return;
    cur.t += dt * cur.speed;
    const cps = 42;
    while (cur.t > 0 && cur.shown < cur.spans.length) {
      const s = cur.spans[cur.shown++]; s.classList.add('v');
      const ch = s.textContent;
      let cost = 1 / cps;
      if (ch === '.' || ch === '!' || ch === '?' || ch === '…') cost = 0.2; else if (ch === ',' || ch === ';' || ch === '—') cost = 0.09;
      cur.t -= cost;
      if (ch.trim() && (blipN++ % 3 === 0)) {
        const base = VOICE[cur.line.who]; if (base) G.audio?.sfx('ui_click', { pitch: base * (0.94 + Math.random() * 0.12), vol: 0.28 });
      }
    }
    if (cur.shown >= cur.spans.length) finishTyping();
  },
  onKey(e) {
    const c = e.code;
    if (c === 'Enter' || c === 'NumpadEnter' || c === 'Space' || c === 'KeyE' || c === 'KeyJ' || c === 'KeyZ') {
      if (cur && cur.done && cur.line.choices?.length) { if (!e.repeat) choose(cur.choiceSel); }
      else if (!e.repeat || (cur && !cur.done)) tap();
      return true;
    }
    if (cur && cur.done && cur.line.choices?.length) {
      if (c === 'ArrowUp' || c === 'KeyW') { select(cur.choiceSel - 1); return true; }
      if (c === 'ArrowDown' || c === 'KeyS' || c === 'Tab') { select(cur.choiceSel + 1); return true; }
      const m = /^(?:Digit|Numpad)([1-9])$/.exec(c); if (m) { choose(+m[1] - 1); return true; }
    }
    if (dialogue.cine && (c === 'Backspace')) { dialogue.onSkipKey?.(); return true; }
    return false;   // let other keys through (browser shortcuts, held movement)
  },
  onBack() {
    if (dialogue.cine) { dialogue.onSkipKey?.(); return true; }
    if (cur && !cur.done) finishTyping();
    else if (cur && cur.line.choices?.length) { const i = cur.line.choices.findIndex(c => c.cancel); if (i >= 0) choose(i); }
    else if (cur) tap();
    return true;
  },
});

const wait = ms => new Promise(r => setTimeout(r, ms));
export const dialogue = {
  keepOpen: false, cine: false,
  onSkipKey: null, onSkipDown: null, onSkipUp: null, onIdleTap: null,
  isOpen: () => !!(el && G.ui?.isOpen('dialogue')),
  // Open (or switch mode of) the screen. Retries past the router's 120 ms double-open guard.
  async ensure({ cine = false } = {}) {
    dialogue.cine = cine; dialogue.keepOpen = cine;
    if (dialogue.isOpen()) { el.classList.toggle('cine', cine); return true; }
    if (opening) return opening;
    opening = (async () => {
      for (let k = 0; k < 12; k++) {
        const r = G.ui.open('dialogue', { cine });
        if (r) { el = r; el.classList.toggle('cine', cine); return true; }
        if (G.ui.isOpen('dialogue')) { el = G.ui.stack.find(s => s.id === 'dialogue')?.el || el; return true; }
        await wait(60);
      }
      return false;
    })();
    try { return await opening; } finally { opening = null; }
  },
  play(lines) {
    return new Promise(res => {
      if (!el || !lines || !lines.length) { res(undefined); return; }
      queue.push({ lines, i: 0, res, result: undefined });
      if (queue.length === 1) showLine(lines[0]);
    });
  },
  idle() { if (box && !cur) box.classList.add('hide'); },
  bars(on) { barsOn = !!on; el?.classList.toggle('bars', barsOn); },
  black(alpha, ms = 400) { if (!black) return wait(0); black.style.transitionDuration = ms + 'ms'; black.style.opacity = alpha; return wait(ms); },
  card(c) {
    if (!card) return;
    if (!c) { card.classList.remove('on'); return; }
    card.textContent = '';
    if (c.kicker) card.append(h('div', { class: 'k', text: c.kicker }));
    card.append(h('div', { class: 'tt', text: c.title || '' }));
    const orn = G.atlas?.has?.('cine:ornament') ? h('img', { class: 'orn-img', src: G.atlas.dataURL('cine:ornament', 3), alt: '' }) : h('span', { class: 'orn' });
    card.append(orn);
    if (c.sub) card.append(h('div', { class: 's', text: c.sub }));
    requestAnimationFrame(() => card.classList.add('on'));
  },
  skipUI(state) {   // {p: 0..1, arm: bool, visible: bool}
    if (!skipBtn) return;
    skipBtn.style.setProperty('--p', state.p || 0);
    skipBtn.classList.toggle('arm', !!state.arm);
    skipBtn.style.display = state.visible === false ? 'none' : '';
    const lbl = skipBtn.querySelector('.lbl'); const txt = state.arm ? t('cine.skip_confirm') : t('cine.skip');
    if (lbl.textContent !== txt) lbl.textContent = txt;
  },
  // Finish any line instantly (skipping a cinematic resolves pending lines).
  flush() { while (queue.length) { const q = queue.shift(); q.res(q.result); } cur = null; box?.classList.add('hide'); },
  close() { dialogue.keepOpen = false; dialogue.cine = false; if (G.ui?.isOpen('dialogue')) G.ui.close('dialogue'); },
  get busy() { return !!cur || queue.length > 0; },
};
