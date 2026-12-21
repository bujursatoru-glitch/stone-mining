// Automatic graphics quality for low-end devices (owner: SYS performance).
// 1) First run only (no saved settings): devices that report little memory (navigator.deviceMemory <= 2, i.e.
//    most 2-3 GB phones) or few cores on a touch screen start on 'low'. Better devices keep 'medium'.
//    Applied in data/settings.js loadSettings() via firstRunGraphics() (defined there).
// 2) While playing: if the frame rate stays under 70 % of the target for 8 s, step graphics down one level
//    (high -> medium -> low) and tell the player once. Only while settings.gfxAuto is true; choosing a quality
//    in Settings turns it off for good. Never steps up on its own.
import { G } from '../G.js';
import { t } from '../i18n/i18n.js';
import { setSetting } from '../data/settings.js';   // firstRunGraphics() lives there too

const WINDOW = 8, DOWN = { high: 'medium', medium: 'low' };
let slow = 0, settle = 0;

export default {
  id: 'autoQuality',
  start() { slow = 0; settle = 4; },                     // ignore the first seconds of a zone (atlas baking)
  update(dt) {
    const S = G.settings; if (!S || !S.gfxAuto || !DOWN[S.graphics]) { slow = 0; return; }
    if (settle > 0) { settle -= dt; return; }
    if (G.mode !== 'play' || G.paused || (typeof document !== 'undefined' && document.hidden)) { slow = 0; return; }
    const target = S.fpsCap === 30 ? 30 : 60, fps = G.loop?.fps?.value || target;
    slow = fps < target * 0.7 ? slow + dt : Math.max(0, slow - dt * 2);
    if (slow < WINDOW) return;
    slow = 0; settle = 6;
    const to = DOWN[S.graphics];
    setSetting('graphics', to);
    G.ui?.toast?.(t('set.auto_lowered', { q: t('set.q_' + to) }), { ms: 4500 });
  },
};
