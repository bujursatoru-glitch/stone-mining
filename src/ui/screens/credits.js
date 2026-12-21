// Credits: original studio credits by role, tools, font licence. Parchment roll that scrolls
// slowly on its own (pauses on touch/hover/focus; static with reduced motion).
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { t } from '../../i18n/i18n.js';
import { h, chrome } from '../shell-kit.js';

const ROLES = [
  ['cred.r_direction', 'cred.team_core'], ['cred.r_design', 'cred.team_core'], ['cred.r_code', 'cred.team_eng'],
  ['cred.r_pixel', 'cred.team_art'], ['cred.r_anim', 'cred.team_art'], ['cred.r_env', 'cred.team_art'],
  ['cred.r_ui', 'cred.team_ui'], ['cred.r_vfx', 'cred.team_fx'], ['cred.r_audio', 'cred.team_audio'],
  ['cred.r_story', 'cred.team_story'], ['cred.r_qa', 'cred.team_qa'], ['cred.r_loc', 'cred.team_loc'],
];
function build() {
  const back = h('button', { class: 'btn primary', type: 'button', onclick: () => { G.audio?.sfx?.('ui_click'); G.ui.back(); } }, h('span', { text: t('btn.back') }));
  const c = chrome({ title: t('cred.title'), icon: 'scroll', cls: 'parch', foot: back });
  const roll = h('div', { class: 'cred-roll' },
    h('h3', { class: 'cred-title', text: 'STONE MINING' }), h('p', { class: 'cred-sub', text: t('game.subtitle') }),
    h('p', { class: 'cred-line', text: t('cred.made_by') }),
    h('div', { class: 'cred-sec', text: t('cred.sec_team') }),
    ...ROLES.map(([r, n]) => h('p', { class: 'cred-line' }, h('span', { text: t(r) }), h('small', { text: t(n) }))),
    h('div', { class: 'cred-sec', text: t('cred.sec_tools') }),
    h('p', { class: 'cred-line', text: t('cred.tools_1') }), h('p', { class: 'cred-line', text: t('cred.tools_2') }), h('p', { class: 'cred-line', text: t('cred.tools_3') }), h('p', { class: 'cred-line', text: t('cred.tools_ai') }),
    h('div', { class: 'cred-sec', text: t('cred.sec_font') }),
    h('p', { class: 'cred-line' }, h('span', { text: 'Pixelify Sans' }), h('small', { text: t('cred.font') })),
    h('div', { class: 'cred-sec', text: t('cred.sec_thanks') }),
    h('p', { class: 'cred-line', text: t('cred.thanks') }),
    h('p', { class: 'cred-end', text: t('cred.end') }));
  const box = h('div', { class: 'cred-scroll scroll', tabindex: '0', 'aria-label': t('cred.title') }, roll);
  c.body.classList.remove('scroll'); c.body.style.cssText = 'padding:0;display:flex;flex-direction:column;flex:1;min-height:0';
  c.body.append(box);
  const st = { hold: 1.2, y: 0 };
  const stop = () => { st.hold = 4; };
  for (const ev of ['pointerdown', 'wheel', 'touchstart', 'focusin', 'keydown']) box.addEventListener(ev, stop, { passive: true });
  box.addEventListener('pointerenter', e => { if (e.pointerType === 'mouse') st.hold = 1e9; });
  box.addEventListener('pointerleave', () => { st.hold = 1.5; });
  c.root._roll = { box, st };
  return c.root;
}
registerScreen({
  id: 'credits', pause: true, modal: true,
  build,
  update(dt, el) {
    const r = el._roll; if (!r || G.settings.reduceMotion) return;
    if (r.st.hold > 0) { r.st.hold -= dt; r.st.y = r.box.scrollTop; return; }
    const max = r.box.scrollHeight - r.box.clientHeight; if (max <= 0) return;
    r.st.y = Math.min(max, r.st.y + dt * 22); r.box.scrollTop = Math.round(r.st.y);
    if (r.st.y >= max) r.st.hold = 1e9;
  },
  onKey(e, el) { const b = el._roll?.box; if (!b) return false; if (e.code === 'ArrowDown') { b.scrollTop += 40; return true; } if (e.code === 'ArrowUp') { b.scrollTop -= 40; return true; } return false; },
});
