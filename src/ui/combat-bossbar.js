// Boss health bar + defeat banner (owner: SYS combat). Small DOM widget over the canvas, top centre.
// showBossBar({id, name:{id,en}, title:{id,en}, phases:[.66,.33]}) · setBossHP(ratio, phase) · hideBossBar(ms)
// flashPhase(phase) · banner(name) — nothing touches the DOM until first use.
import { G } from '../G.js';
import { t, tr, onLang } from '../i18n/i18n.js';

let root = null, nameEl, titleEl, fill, trail, ticks, phaseEl, cur = null, hideT = null, bannerEl = null, shownRatio = 1, trailRatio = 1, raf = 0;

const CSS = `
#boss-bar{position:fixed;left:50%;top:calc(10px + env(safe-area-inset-top,0px));transform:translate(-50%,-14px);width:min(560px,64vw);
  pointer-events:none!important;opacity:0;transition:opacity .35s ease,transform .35s ease;z-index:30;font-family:var(--font,monospace);text-align:center;
  filter:drop-shadow(0 3px 0 rgba(0,0,0,.45))}
#boss-bar.on{opacity:1;transform:translate(-50%,0)}
#boss-bar .bb-title{font-size:calc(11px * var(--text-scale,1));letter-spacing:.18em;text-transform:uppercase;color:var(--amber-hi,#ffd877);
  text-shadow:0 1px 0 #1a1420,0 0 6px rgba(255,140,60,.35);margin-bottom:1px}
#boss-bar .bb-name{font-size:calc(19px * var(--text-scale,1));font-weight:700;color:#fff4e6;text-shadow:0 2px 0 #1a1420,2px 0 0 #1a1420,-2px 0 0 #1a1420,0 -2px 0 #1a1420;line-height:1.1}
#boss-bar .bb-frame{position:relative;margin-top:5px;height:14px;background:#1a1420;border:2px solid #1a1420;
  box-shadow:0 0 0 2px var(--bb-edge,#8a5a1a),0 0 0 4px #1a1420,inset 0 3px 0 rgba(0,0,0,.45)}
#boss-bar .bb-frame::before,#boss-bar .bb-frame::after{content:'';position:absolute;top:50%;width:10px;height:10px;margin-top:-5px;background:var(--bb-edge,#8a5a1a);
  border:2px solid #1a1420;transform:rotate(45deg)}
#boss-bar .bb-frame::before{left:-12px}#boss-bar .bb-frame::after{right:-12px}
#boss-bar .bb-trail,#boss-bar .bb-fill{position:absolute;left:0;top:0;bottom:0;transform-origin:0 50%;will-change:transform}
#boss-bar .bb-trail{right:0;background:#f4e2c8}
#boss-bar .bb-fill{right:0;background:linear-gradient(180deg,var(--bb-hi,#ffb050) 0 25%,var(--bb-mid,#e0602a) 25% 72%,var(--bb-lo,#8a2418) 72%)}
#boss-bar .bb-tick{position:absolute;top:-2px;bottom:-2px;width:2px;background:#1a1420;box-shadow:1px 0 0 rgba(255,255,255,.25)}
#boss-bar .bb-phase{margin-top:6px;font-size:calc(11px * var(--text-scale,1));color:#e8d8f0;letter-spacing:.08em;text-shadow:0 1px 0 #1a1420;min-height:1em}
#boss-bar.hit .bb-frame{box-shadow:0 0 0 2px #fff4e6,0 0 0 4px #1a1420}
#boss-bar.pulse .bb-name{animation:bb-pulse .6s ease 2}
@keyframes bb-pulse{50%{color:var(--bb-hi,#ffb050);transform:scale(1.06)}}
#boss-banner{position:fixed;left:50%;top:30%;transform:translate(-50%,-50%) scale(.9);pointer-events:none!important;opacity:0;z-index:31;text-align:center;
  font-family:var(--font,monospace);transition:opacity .5s ease,transform .5s ease;padding:14px 38px;background:linear-gradient(90deg,transparent,rgba(26,20,36,.85) 18%,rgba(26,20,36,.85) 82%,transparent)}
#boss-banner.on{opacity:1;transform:translate(-50%,-50%) scale(1)}
#boss-banner .k{font-size:calc(12px * var(--text-scale,1));letter-spacing:.3em;color:var(--amber-hi,#ffd877);text-transform:uppercase}
#boss-banner .n{font-size:calc(28px * var(--text-scale,1));font-weight:700;color:#fff4e6;text-shadow:0 3px 0 #1a1420,0 0 14px rgba(255,200,120,.45)}
#boss-banner .s{font-size:calc(13px * var(--text-scale,1));color:#e8d8f0;margin-top:2px}
html.reduce-motion #boss-bar,html.reduce-motion #boss-banner{transition:opacity .2s linear}
html.reduce-motion #boss-bar.pulse .bb-name{animation:none}
@media (max-width:700px){#boss-bar{width:76vw;top:calc(58px + env(safe-area-inset-top,0px))}#boss-bar .bb-name{font-size:calc(15px * var(--text-scale,1))}}
`;
const THEME = {
  ember_golem: { hi: '#ffd070', mid: '#e0602a', lo: '#7a2418', edge: '#c2702a' },
  deep_warden: { hi: '#ffc8f0', mid: '#9a4ae0', lo: '#3a0a5a', edge: '#8a4ab8' },
};
function mount() {
  if (root) return;
  if (!document.getElementById('boss-bar-css')) { const s = document.createElement('style'); s.id = 'boss-bar-css'; s.textContent = CSS; document.head.append(s); }
  root = document.createElement('div'); root.id = 'boss-bar'; root.setAttribute('role', 'status'); root.setAttribute('aria-live', 'polite');
  titleEl = div('bb-title'); nameEl = div('bb-name');
  const frame = div('bb-frame'); trail = div('bb-trail'); fill = div('bb-fill'); ticks = div('bb-ticks');
  frame.append(trail, fill, ticks); phaseEl = div('bb-phase');
  root.append(titleEl, nameEl, frame, phaseEl);
  host().append(root);
  onLang(() => { if (cur) labels(); });
}
const div = c => { const d = document.createElement('div'); d.className = c; return d; };
const host = () => G.ui?.root || document.getElementById('ui') || document.body;
function labels() {
  titleEl.textContent = tr(cur.title); nameEl.textContent = tr(cur.name);
  phaseEl.textContent = cur.phase > 0 ? t(cur.phase >= 2 ? 'cb.phase_final' : 'cb.phase_rage') : '';
  root.setAttribute('aria-label', tr(cur.name));
}
export function showBossBar({ id, name, title, phases = [] }) {
  mount();
  if (hideT) { clearTimeout(hideT); hideT = null; }
  cur = { id, name, title, phase: 0 };
  const th = THEME[id] || THEME.ember_golem;
  root.style.setProperty('--bb-hi', th.hi); root.style.setProperty('--bb-mid', th.mid); root.style.setProperty('--bb-lo', th.lo); root.style.setProperty('--bb-edge', th.edge);
  ticks.textContent = '';
  for (const k of phases) { const tk = div('bb-tick'); tk.style.left = (k * 100) + '%'; ticks.append(tk); }
  shownRatio = trailRatio = 1; apply();
  labels();
  root.classList.add('on');
}
function apply() { fill.style.transform = `scaleX(${shownRatio})`; trail.style.transform = `scaleX(${trailRatio})`; }
function tick() {
  raf = 0;
  if (!root) return;
  if (trailRatio > shownRatio + 0.001) { trailRatio = Math.max(shownRatio, trailRatio - 0.012); apply(); raf = requestAnimationFrame(tick); }
}
export function setBossHP(ratio, phase = 0) {
  if (!root || !cur) return;
  ratio = Math.max(0, Math.min(1, ratio));
  if (ratio < shownRatio) { root.classList.add('hit'); setTimeout(() => root && root.classList.remove('hit'), 90); }
  shownRatio = ratio; if (trailRatio < ratio) trailRatio = ratio;
  apply();
  if (!raf) raf = setTimeout(() => { raf = requestAnimationFrame(tick); }, 260);
  if (phase !== cur.phase) { cur.phase = phase; labels(); }
}
export function flashPhase(phase) {
  if (!root || !cur) return;
  cur.phase = phase; labels();
  root.classList.remove('pulse'); void root.offsetWidth; root.classList.add('pulse');
}
export function hideBossBar(ms = 0) {
  if (!root) return;
  if (hideT) clearTimeout(hideT);
  const go = () => { hideT = null; root.classList.remove('on'); cur = null; };
  if (ms > 0) hideT = setTimeout(go, ms); else go();
}
export function banner(name) {
  if (!bannerEl) {
    mount();
    bannerEl = document.createElement('div'); bannerEl.id = 'boss-banner'; bannerEl.setAttribute('role', 'status');
    bannerEl.append(div('k'), div('n'), div('s')); host().append(bannerEl);
  }
  bannerEl.children[0].textContent = t('cb.defeated'); bannerEl.children[1].textContent = tr(name); bannerEl.children[2].textContent = t('cb.defeated_sub');
  bannerEl.classList.add('on');
  setTimeout(() => bannerEl.classList.remove('on'), 3400);
}
export function isBossBarShown() { return !!(root && cur); }
