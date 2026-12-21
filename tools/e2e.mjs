// End-to-end test: real browser (Playwright Chromium) against the dev server.
// Usage: node tools/e2e.mjs [--url=http://localhost:8080/] [--out=qa/e2e] [--quick]
// Flow: boot → main menu → new game (play through the opening + its choice) → move → mine a node → inventory gained → sell → buy upgrade →
// save → reload → persistence → travel → cinematic skip/replay → language switch; screenshots at
// several viewports + touch emulation; zero console errors; FPS sample.
import { createRequire } from 'node:module';
import { mkdirSync, writeFileSync } from 'node:fs';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const args = Object.fromEntries(process.argv.slice(2).filter(a => a.startsWith('--')).map(a => { const i = a.indexOf('='); return i < 0 ? [a.slice(2), true] : [a.slice(2, i), a.slice(i + 1)]; }));
const URL0 = args.url || 'http://localhost:8080/';
const OUT = args.out || 'qa/e2e';
mkdirSync(OUT, { recursive: true });

const results = []; let failures = 0;
const check = (name, ok, info = '') => { results.push({ name, ok: !!ok, info: String(info) }); if (!ok) failures++; console.log((ok ? 'PASS ' : 'FAIL ') + name + (info ? ' — ' + info : '')); };

const browser = await chromium.launch();
async function session({ w = 1600, h = 720, touch = false, mobile = false, storageState } = {}) {
  const ctx = await browser.newContext({ viewport: { width: w, height: h }, hasTouch: touch, isMobile: mobile, deviceScaleFactor: 1, storageState });
  // measure real audio output: everything routed to the speakers is also fed to an AnalyserNode
  await ctx.addInitScript(() => {
    const orig = AudioNode.prototype.connect;
    AudioNode.prototype.connect = function (dst, ...r) {
      if (dst && dst === this.context?.destination) { const c = this.context; if (!c.__an) { c.__an = c.createAnalyser(); c.__an.fftSize = 2048; window.__AN = c.__an; } orig.call(this, c.__an); }
      return orig.call(this, dst, ...r);
    };
    window.__audioLevel = async (ms = 900) => { let m = 0; const a = window.__AN; if (!a) return -1; const d = new Float32Array(a.fftSize);
      for (let t = 0; t < ms; t += 100) { a.getFloatTimeDomainData(d); for (const v of d) m = Math.max(m, Math.abs(v)); await new Promise(r => setTimeout(r, 100)); } return +m.toFixed(4); };
  });
  const page = await ctx.newPage();
  const errors = [];
  page.on('console', m => { if (m.type() === 'error') errors.push(m.text()); });
  page.on('pageerror', e => errors.push('pageerror: ' + e.message));
  page.on('response', r => { if (r.status() >= 400) errors.push(r.status() + ' ' + r.url()); });
  return { ctx, page, errors };
}
const waitMode = (page, mode, timeout = 30000) => page.waitForFunction(m => window.__SM && window.__SM.mode === m, mode, { timeout });
const ev = (page, fn, arg) => page.evaluate(fn, arg);
// Play through any running cinematic like a player: request the skip, then answer each dialogue choice
// (choices are never auto-skipped on a first viewing). Resolves true once the game is back in play mode.
async function finishCinematics(page, { timeout = 25000, settleMs = 1200, touch = false } = {}) {
  // scenes are queued with short delays (arrival scenes, the opening): only return once play mode has
  // held for settleMs with no dialogue open
  const t0 = Date.now(); let calmSince = 0;
  while (Date.now() - t0 < timeout) {
    const st = await ev(page, () => ({ mode: window.__SM.mode, busy: !!window.__SM.ui?.isOpen?.('dialogue') }));
    if (st.mode === 'play' && !st.busy) { calmSince ||= Date.now(); if (Date.now() - calmSince >= settleMs) return true; await page.waitForTimeout(100); continue; }
    calmSince = 0;
    if (st.mode === 'cinematic') await ev(page, () => window.__SM.systems.story?.skip?.());
    // advance like the player's device would: a key press on a touch device hides the touch controls
    // (the game treats it as switching to a keyboard), so touch sessions tap instead
    const choice = await page.$('.dlg-choice');
    const act = el => touch ? el.tap() : el.click();
    if (choice) await act(choice).catch(() => {});
    else if (st.busy) { const panel = await page.$('.dlg-panel'); if (panel) await act(panel).catch(() => {}); else if (!touch) await page.keyboard.press('Enter'); }
    await page.waitForTimeout(150);
  }
  return false;
}

// ---------- 1. main flow at the target phone resolution ----------
{
  const { ctx, page, errors } = await session({ w: 1600, h: 720 });
  await page.goto(URL0);
  await page.waitForFunction(() => window.__SM && window.__SM.loop && window.__SM.loop.running, null, { timeout: 30000 });
  await page.waitForTimeout(800);
  check('boot: main menu visible', await ev(page, () => window.__SM.mode === 'menu' && !!document.querySelector('[data-screen="mainmenu"]')));
  await page.screenshot({ path: `${OUT}/01_menu_1600x720.png` });

  // start a new game through the real API (UI flow for character creation is tested separately)
  await ev(page, () => window.__SM.startGame(window.__SM.newGame({ slot: 2, name: 'Tester' }), { isNew: true }));
  await page.waitForFunction(() => ['play', 'cinematic'].includes(window.__SM.mode) && window.__SM.zone, null, { timeout: 30000 });
  await page.waitForTimeout(1500);
  await page.screenshot({ path: `${OUT}/02_newgame.png` });
  // the opening cinematic: skip it and answer its choice like a player would
  const hadCine = await ev(page, () => window.__SM.mode === 'cinematic');
  const inPlay = await finishCinematics(page);
  const opening = await ev(page, () => ({ intro: !!window.__SM.state.flags.intro_done, choice: window.__SM.state.story?.choices?.opening }));
  check('new game: opening cinematic completes into play mode', inPlay && opening.intro && !!opening.choice, JSON.stringify({ hadCine, ...opening }));
  // a new game then offers the tutorial (welcome screen); this flow skips it like a returning player would
  await page.waitForFunction(() => window.__SM.ui.top()?.params?.welcome, null, { timeout: 8000 }).catch(() => {});
  await page.click('[data-act=welcome-skip]').catch(() => {}); await page.waitForTimeout(400);

  // movement
  const p0 = await ev(page, () => ({ x: window.__SM.player.x, y: window.__SM.player.y }));
  await page.keyboard.down('KeyD'); await page.waitForTimeout(600); await page.keyboard.up('KeyD');
  await page.keyboard.down('KeyS'); await page.waitForTimeout(400); await page.keyboard.up('KeyS');
  const p1 = await ev(page, () => ({ x: window.__SM.player.x, y: window.__SM.player.y }));
  check('input: keyboard moves the player', Math.hypot(p1.x - p0.x, p1.y - p0.y) > 8, JSON.stringify({ p0, p1 }));

  // mining: go to the first mine floor, stand next to a node, swing until it breaks
  await ev(page, () => window.__SM.world.travel('mine:greenhaven:1', 'default'));
  await page.waitForFunction(() => window.__SM.zone && window.__SM.zone.id === 'mine:greenhaven:1' && !window.__SM.world.isTraveling(), null, { timeout: 20000 });
  await page.waitForTimeout(500);
  const mineInfo = await ev(page, async () => {
    const G = window.__SM; const P = G.player;
    const nodes = G.zone.entities.filter(e => e.kind === 'node' && e.alive);
    if (!nodes.length) return { ok: false, why: 'no nodes on floor' };
    const ore = (n) => n.ore || n.oreId || n.id;
    // isolate the check: with a monster in reach the smart 'use' button attacks it instead of mining
    for (const e of G.zone.entities) if (e.kind === 'monster') e.alive = false;
    // a node the starter pickaxe can break
    const n = nodes.find(n => (n.info?.hardness ?? 0) <= 0) || nodes[0];
    P.x = P.px = n.x; P.y = P.py = n.y + 14; P.dir = 'up';
    const before = G.inventory.count(ore(n)) + G.inventory.count('stone');
    return { ok: true, n: nodes.length, ore: ore(n), before, at: { x: n.x, y: n.y } };
  });
  check('mine floor has nodes', mineInfo.ok, JSON.stringify(mineInfo));
  if (mineInfo.ok) {
    await finishCinematics(page);   // e.g. a first-floor arrival scene
    await ev(page, n => { const G = window.__SM, P = G.player; const t = G.zone.entities.find(e => e.kind === 'node' && e.alive && Math.abs(e.x - n.x) < 1 && Math.abs(e.y - n.y) < 1) || G.zone.entities.find(e => e.kind === 'node' && e.alive); if (t) { P.x = P.px = t.x; P.y = P.py = t.y + 14; P.dir = 'up'; } }, mineInfo.at);
    for (let i = 0; i < 14; i++) { await page.keyboard.press('KeyJ'); await page.waitForTimeout(260); }
    // drops pop out, settle, then magnet into the bag: poll instead of a fixed sleep
    await page.waitForFunction(([ore, b]) => window.__SM.inventory.count(ore) + window.__SM.inventory.count('stone') > b, [mineInfo.ore, mineInfo.before], { timeout: 5000 }).catch(() => {});
    await page.screenshot({ path: `${OUT}/03_mining.png` });
    const after = await ev(page, ore => window.__SM.inventory.count(ore) + window.__SM.inventory.count('stone'), mineInfo.ore);
    check('mining: inventory gained ore', after > mineInfo.before, `before ${mineInfo.before} after ${after}`);
  }

  // selling: exactly-once credit
  const sell = await ev(page, () => {
    const G = window.__SM; const eco = G.systems.economy; if (!eco?.sellItem) return { ok: false, why: 'no economy.sellItem' };
    // isolate: the mining step may already have put copper ore in the bag
    G.inventory.remove('copper_ore', G.inventory.count('copper_ore'));
    G.inventory.add('copper_ore', 5);
    const c0 = G.state.coins; const price = eco.price('copper_ore');
    const r1 = eco.sellItem('copper_ore', 5); const r2 = eco.sellItem('copper_ore', 5);
    return { ok: true, c0, c1: G.state.coins, price, r1: !!r1, r2: !!r2, left: G.inventory.count('copper_ore') };
  });
  check('economy: sell credits exactly once', sell.ok && sell.c1 - sell.c0 === sell.price * 5 && sell.left === 0, JSON.stringify(sell));

  // upgrade: buy the first backpack upgrade with granted materials
  const up = await ev(page, () => {
    const G = window.__SM; const u = G.systems.upgrades; if (!u?.upgrade) return { ok: false, why: 'no upgrades.upgrade' };
    const nx = u.next('backpack'); if (!nx) return { ok: false, why: 'no next level' };
    G.state.coins += (nx.coins || nx.cost?.coins || 0) + 10;
    for (const [id, q] of Object.entries(nx.items || nx.cost?.items || nx.req || {})) G.inventory.add(id, q);
    const size0 = G.state.inv.slots.length; const ok = u.upgrade('backpack');
    return { ok, size0, size1: G.state.inv.slots.length, level: G.state.tools.backpack };
  });
  check('upgrade: backpack grows the bag', up.ok && up.size1 > up.size0, JSON.stringify(up));

  // a manual save while an autosave is still writing must succeed (it used to report "save failed")
  const conc = await ev(page, async () => { const m = await import('/src/save/manager.js'); const a = m.saveGame('interval'); const b = m.saveGame('manual'); return { a: await a, b: await b }; });
  check('save: manual save during an autosave succeeds', conc.a && conc.b, JSON.stringify(conc));

  // save → reload → persistence
  const marker = await ev(page, async () => { const G = window.__SM; G.state.flags.e2e_marker = 42; const m = await import('/src/save/manager.js'); const r = await m.saveGame('e2e'); return { r: !!r, coins: G.state.coins }; });
  check('save: saveGame resolves', marker.r);
  const storage = await ctx.storageState();
  await page.reload();
  await page.waitForFunction(() => window.__SM && window.__SM.loop && window.__SM.loop.running, null, { timeout: 30000 });
  const loaded = await ev(page, async () => { const m = await import('/src/save/manager.js'); const r = await m.loadSlot(2); if (!r) return null; await window.__SM.startGame(r.state); return { flag: window.__SM.state.flags.e2e_marker, coins: window.__SM.state.coins, bp: window.__SM.state.tools.backpack }; });
  check('load: progress persisted after reload', loaded && loaded.flag === 42 && loaded.coins === marker.coins && loaded.bp >= 1, JSON.stringify(loaded));
  await page.waitForTimeout(800);

  // travel to an unlocked surface zone and back
  const trav = await ev(page, async () => { const G = window.__SM; const ok = await G.world.travel('greenhaven', 'default'); return { ok, zone: G.zone.id }; });
  check('travel: greenhaven loads', trav.ok && trav.zone === 'greenhaven', JSON.stringify(trav));

  // cinematics replay from journal API
  const cine = await ev(page, async () => { const s = window.__SM.systems.story; if (!s?.scenes) return { ok: false, why: 'no story.scenes' }; const list = s.scenes(); const first = list.find(x => x.unlocked) || list[0]; if (!first) return { ok: false, why: 'no scenes' }; const p = s.play(first.id, { replay: true }); await new Promise(r => setTimeout(r, 600)); const playing = window.__SM.mode === 'cinematic'; s.skip?.(); await Promise.race([p, new Promise(r => setTimeout(r, 4000))]); return { ok: playing, id: first.id, after: window.__SM.mode }; });
  check('cinematic: skipping a journal replay (scene with a choice) returns to play', cine.ok && cine.after === 'play', JSON.stringify(cine));

  // tutorial hints: a town hint queued inside a mine waits until the player is back in town
  const hint = await ev(page, async () => {
    const G = window.__SM; const { hints } = await import('/src/cinematic/hints.js'); const M = await import('/src/systems/mining.js');
    const wait = ms => new Promise(r => setTimeout(r, ms));
    await M.enterMine('greenhaven', 1); for (let i = 0; i < 30 && (G.mode !== 'play' || G.zone?.id !== 'mine:greenhaven:1'); i++) await wait(200);
    hints.reset(); const seen = G.state.story?.hints; if (seen) { const k = seen.indexOf('smelt'); if (k >= 0) seen.splice(k, 1); }
    hints.hint('smelt', { when: () => !(G.zone?.id || '').startsWith('mine:'), defer: true });
    let inMine = null; for (let i = 0; i < 8; i++) { await wait(200); if (hints.current === 'smelt') inMine = 'smelt'; }
    await G.world.travel('greenhaven', 'default'); for (let i = 0; i < 30 && G.zone?.id !== 'greenhaven'; i++) await wait(200);
    // other hints and arrival scenes may come first: step past them, only the smelt hint matters here
    let inTown = null;
    for (let i = 0; i < 80 && inTown !== 'smelt'; i++) {
      if (G.mode !== 'play' || G.ui.isOpen('dialogue')) { G.systems.story?.skip?.(); document.querySelector('.dlg-choice')?.click(); document.querySelector('.dlg-panel')?.click(); }
      if (hints.current && hints.current !== 'smelt') hints.dismiss();
      await wait(200); inTown = hints.current;
    }
    hints.reset(); return { inMine, inTown };
  });
  check('hints: town hint waits while in a mine, then shows in town', hint.inMine === null && hint.inTown === 'smelt', JSON.stringify(hint));

  // language switch
  const lang = await ev(page, async () => { const s = await import('/src/data/settings.js'); s.setSetting('lang', 'en'); const i = await import('/src/i18n/i18n.js'); const en = i.t('game.subtitle'); s.setSetting('lang', 'id'); return { en, id: i.t('game.subtitle') }; });
  check('i18n: language switch works', lang.en !== lang.id, JSON.stringify(lang));

  // audio: sound reaches the speakers in play, survives an OS suspension (resumes on the next tap), mute silences it
  const au = {};
  await page.mouse.click(5, 5); await page.waitForTimeout(3000);       // a player's tap unlocks audio (browser autoplay rule)
  au.play = await ev(page, async () => ({ st: window.__SM.audio.stats(), lvl: await window.__audioLevel() }));
  await ev(page, () => window.__SM.audio.context.suspend()); await page.waitForTimeout(300);
  await page.mouse.click(5, 5); await page.waitForTimeout(800);
  au.resumed = await ev(page, async () => ({ state: window.__SM.audio.context.state, lvl: await window.__audioLevel() }));
  au.muted = await ev(page, async () => { const s = await import('/src/data/settings.js'); s.setSetting('muted', true); await new Promise(r => setTimeout(r, 600)); window.__SM.audio.sfx('coin'); return window.__audioLevel(); });
  au.unmuted = await ev(page, async () => { const s = await import('/src/data/settings.js'); s.setSetting('muted', false); await new Promise(r => setTimeout(r, 600)); return window.__audioLevel(); });
  check('audio: music plays in game', au.play.st.state === 'running' && !!au.play.st.music && au.play.lvl > 0.01, JSON.stringify(au.play));
  check('audio: resumes after the OS suspends it', au.resumed.state === 'running' && au.resumed.lvl > 0.01, JSON.stringify(au.resumed));
  check('audio: mute silences everything, unmute restores', au.muted < 0.002 && au.unmuted > 0.01, JSON.stringify({ muted: au.muted, unmuted: au.unmuted }));

  // credits: scrollable by hand to the very last line, Back returns
  await ev(page, async () => { window.__SM.ui.closeAll(); await new Promise(r => setTimeout(r, 200)); window.__SM.ui.open('credits'); });
  await page.waitForTimeout(500);
  const cb = await page.locator('.cred-scroll').boundingBox();
  await page.mouse.move(cb.x + cb.width / 2, cb.y + cb.height / 2);
  for (let k = 0; k < 30; k++) { await page.mouse.wheel(0, 120); await page.waitForTimeout(25); }
  await page.waitForTimeout(400);
  const cr = await ev(page, () => { const b = document.querySelector('.cred-scroll'), e = document.querySelector('.cred-end').getBoundingClientRect(), r = b.getBoundingClientRect();
    return { top: b.scrollTop, max: b.scrollHeight - b.clientHeight, endVisible: e.bottom <= r.bottom + 1, dev: document.querySelector('.cred-dev')?.textContent, owner: [...document.querySelectorAll('.cred-line')].map(x => x.textContent).find(x => x.includes('SAM')) }; });
  await page.locator('.screen-credits .sh-foot .btn.primary').click(); await page.waitForTimeout(300);
  const crBack = await ev(page, () => window.__SM.ui.isOpen('credits'));
  check('credits: scroll by hand to the end, correct developer credit, Back closes', cr.max > 0 && cr.top >= cr.max - 1 && cr.endVisible && cr.dev === 'MUHAMMAD SAMSURI AL AZIZ' && /SAM/.test(cr.owner || '') && !crBack, JSON.stringify(cr));

  // graphics: auto quality is on by default; picking a quality by hand in Settings turns it off and applies it
  const gq = await ev(page, async () => { const G = window.__SM; G.ui.closeAll(); await new Promise(r => setTimeout(r, 200)); const auto0 = G.settings.gfxAuto, g0 = G.settings.graphics;
    G.ui.open('settings', { tab: 'graphics' }); await new Promise(r => setTimeout(r, 300));
    const pick = g0 === 'high' ? 'medium' : 'high'; document.querySelector(`.screen-settings .seg-opt[data-v="${pick}"]`)?.click(); await new Promise(r => setTimeout(r, 100));
    const r = { auto0, g0, pick, auto1: G.settings.gfxAuto, g1: G.settings.graphics };
    const st = await import('/src/data/settings.js'); st.setSetting('graphics', g0); st.setSetting('gfxAuto', true); G.ui.closeAll(); return r; });
  check('graphics: auto quality on by default, a manual choice in Settings applies and turns it off', gq.auto0 === true && gq.auto1 === false && gq.g1 === gq.pick, JSON.stringify(gq));

  // FPS sample in a busy scene
  await page.waitForTimeout(2500);
  const fps = await ev(page, () => window.__SM.loop.fps.value);
  check('performance: fps sample ≥ 50 (headless, software GL)', fps >= 50, 'fps ' + fps);
  await page.screenshot({ path: `${OUT}/04_after_load.png` });

  check('console: zero errors in main flow', errors.length === 0, errors.slice(0, 10).join(' | '));
  await ctx.close();
}

// ---------- 2. viewports + touch ----------
if (!args.quick) {
  for (const vp of [{ w: 1600, h: 720, touch: true, mobile: true, name: 'phone_1600x720_touch' }, { w: 1280, h: 800, name: 'tablet_1280x800', touch: true }, { w: 1366, h: 768, name: 'laptop_1366x768' }, { w: 1920, h: 1080, name: 'desktop_1920x1080' }]) {
    const { ctx, page, errors } = await session(vp);
    await page.goto(URL0);
    await page.waitForFunction(() => window.__SM && window.__SM.loop && window.__SM.loop.running, null, { timeout: 30000 });
    await page.waitForTimeout(700);
    await page.screenshot({ path: `${OUT}/vp_${vp.name}_menu.png` });
    await ev(page, () => window.__SM.startGame(window.__SM.newGame({ slot: 3 }), { isNew: false }));
    await page.waitForFunction(() => window.__SM.mode === 'play', null, { timeout: 30000 });
    await page.waitForTimeout(700);
    await finishCinematics(page, { touch: !!vp.touch });
    await page.waitForTimeout(600);
    await page.screenshot({ path: `${OUT}/vp_${vp.name}_play.png` });
    if (vp.touch) {
      const vis = await ev(page, () => { const t = document.getElementById('touch'); return { ok: !!t && getComputedStyle(t).display !== 'none', cls: t?.className, mode: window.__SM.mode, body: document.body.className, coarse: matchMedia('(pointer: coarse)').matches }; });
      check(`touch controls visible (${vp.name})`, vis.ok, JSON.stringify(vis));
    }
    await ev(page, () => window.__SM.ui.open('inventory'));
    await page.waitForTimeout(400);
    await page.screenshot({ path: `${OUT}/vp_${vp.name}_inventory.png` });
    check(`console clean (${vp.name})`, errors.length === 0, errors.slice(0, 5).join(' | '));
    await ctx.close();
  }
}

// ---------- 3. every hub has a reachable merchant that opens its own shop ----------
{
  const { ctx, page, errors } = await session({ w: 1600, h: 720 });
  await page.goto(URL0 + (URL0.includes('?') ? '&' : '?') + 'dev=greenhaven');
  await page.waitForFunction(() => window.__SM?.mode === 'play' && window.__SM.zone, null, { timeout: 30000 });
  const HUBS = { mosslight: ['trade_stall', 'mosslight_post'], emberdeep: ['tent', 'ember_camp'], sunscar: ['dig_camp', 'sunscar_bazaar'], frostglass: ['trade_stall', 'frost_lodge'], verdant: ['trade_stall', 'verdant_grove'], starfall: ['trade_stall', 'star_post'], veinbelow: ['trade_stall', 'vein_reliquary'] };
  const bad = [];
  for (const [hub, [type, shop]] of Object.entries(HUBS)) {
    await ev(page, h => window.__SM.world.travel(h, 'cart'), hub);
    await page.waitForTimeout(300);
    // walkable route (tile BFS around walls and prop collision boxes) from the cart arrival to the counter
    const r = await ev(page, type => {
      const G = window.__SM, z = G.zone, T = 16, P = G.player;
      const prop = z.props.find(p => p.type === type); if (!prop) return { ok: false, why: 'no ' + type };
      const blocked = (tx, ty) => { if (z.solidTile(tx, ty)) return true; const X = tx * T + 3, Y = ty * T + 9; return z.queryStatic(X, Y, 10, 6).some(q => q.box && q.box.x < X + 10 && q.box.x + q.box.w > X && q.box.y < Y + 6 && q.box.y + q.box.h > Y); };
      const s0 = [Math.floor(P.x / T), Math.floor((P.y - 1) / T)], goal = (prop.tx + ',' + (prop.ty + 1));
      const seen = new Set([s0.join()]), q = [s0]; let found = false;
      while (q.length) { const [x, y] = q.shift(); if (x + ',' + y === goal) { found = true; break; } for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const nx = x + dx, ny = y + dy, k = nx + ',' + ny; if (seen.has(k) || nx < 0 || ny < 0 || nx >= z.def.w || ny >= z.def.h || blocked(nx, ny)) continue; seen.add(k); q.push([nx, ny]); } }
      P.x = P.px = prop.x; P.y = P.py = prop.y + 12; P.dir = 'up';
      return { ok: found, why: found ? '' : 'unreachable' };
    }, type);
    await page.waitForTimeout(250);
    const prompt = await ev(page, () => document.getElementById('prompt')?.textContent || '');
    await page.keyboard.press('KeyE');
    await page.waitForTimeout(600);
    const open = await ev(page, () => window.__SM.ui.stack.map(s => s.id + ':' + (s.params?.shopId || '')).join(','));
    if (!r.ok || !open.includes('shop:' + shop) || !prompt || /Wira/.test(prompt)) bad.push(`${hub}: ${r.why || ''} prompt="${prompt}" open="${open}"`);
    await ev(page, () => window.__SM.ui.closeAll()); await page.waitForTimeout(150);
  }
  check('shops: every hub merchant is reachable, labelled and opens its own shop', !bad.length, bad.join(' | '));
  // dialog choices that lead to another screen (forge "Upgrade tools", bin "Choose") must open it
  const viaDialog = async (pick, button) => {
    await ev(page, () => { window.__SM.ui.closeAll(); return window.__SM.world.travel('greenhaven', 'default'); }); await page.waitForTimeout(400);
    await ev(page, pick); await page.waitForTimeout(250);
    await page.keyboard.press('KeyE'); await page.waitForTimeout(500);
    const hadDialog = await ev(page, () => window.__SM.ui.isOpen('dialog'));
    await page.locator('.panel.dialog .btn').nth(button).click(); await page.waitForTimeout(500);
    return { hadDialog, top: await ev(page, () => { const s = window.__SM.ui.stack; return s.length ? s[s.length - 1].id : null; }) };
  };
  const forge = await viaDialog(() => { const G = window.__SM, P = G.player, p = G.zone.props.find(q => q.def.interact === 'shop' && Math.abs(q.x - 744) < 24 && Math.abs(q.y - 368) < 24); P.x = P.px = p.x; P.y = P.py = p.y + 12; P.dir = 'up'; }, 0);
  const bin = await viaDialog(async () => { const G = window.__SM, P = G.player, p = G.zone.props.find(q => q.def.interact === 'bin'); G.inventory.add('stone', 3); P.x = P.px = p.x; P.y = P.py = p.y + 12; P.dir = 'up'; }, 1);
  check('dialogs: forge "Upgrade tools" opens the upgrade screen, bin "Choose" opens the sell screen', forge.hadDialog && forge.top === 'upgrade' && bin.hadDialog && bin.top === 'shop', JSON.stringify({ forge, bin }));
  check('console clean (hub shops)', errors.length === 0, errors.slice(0, 5).join(' | '));
  await ctx.close();
}

// ---------- 4. new player experience: Help screen + guided tutorial driven by real play ----------
{
  const { ctx, page, errors } = await session({ w: 1600, h: 720 });
  await page.goto(URL0); await waitMode(page, 'menu');
  await page.waitForTimeout(600);
  // Help from the title screen, before any game: three tabs, tutorial steps readable, no game controls
  await page.click('#mm-help'); await page.waitForTimeout(400);
  const menuHelp = await ev(page, () => ({ top: window.__SM.ui.top()?.id, tabs: document.querySelectorAll('.screen-help [role=tab]').length, intro: !!document.querySelector('.screen-help .help-people') }));
  await page.click('#htab-howto'); await page.waitForTimeout(200);
  const menuHow = await ev(page, () => ({ steps: document.querySelectorAll('.help-step').length, note: !!document.querySelector('.help-note'), start: !!document.querySelector('[data-act=start]') }));
  await page.click('#htab-goals'); await page.waitForTimeout(200);
  const goals = await ev(page, () => document.querySelectorAll('.help-goals li').length);
  await ev(page, () => window.__SM.ui.back()); await page.waitForTimeout(300);
  check('help: opens from the title screen with Introduction, How to Play and Objectives', menuHelp.top === 'help' && menuHelp.tabs === 3 && menuHelp.intro && menuHow.steps === 10 && menuHow.note && !menuHow.start && goals === 9, JSON.stringify({ menuHelp, menuHow, goals }));

  // a new game: after the opening scene the welcome screen offers the tutorial
  await ev(page, () => window.__SM.startGame(window.__SM.newGame({ slot: 3, name: 'Tutor' }), { isNew: true }));
  await finishCinematics(page);
  await page.waitForFunction(() => window.__SM.ui.top()?.id === 'help', null, { timeout: 8000 }).catch(() => {});
  const wel = await ev(page, () => ({ top: window.__SM.ui.top()?.id, welcome: !!window.__SM.ui.top()?.params?.welcome, start: !!document.querySelector('[data-act=welcome-start]') }));
  check('tutorial: welcome screen appears once after the opening of a new game', wel.top === 'help' && wel.welcome && wel.start, JSON.stringify(wel));
  await page.click('[data-act=welcome-start]'); await page.waitForTimeout(500);
  const prog = () => ev(page, () => window.__SM.systems.tutorial.progress());
  const hud0 = await ev(page, () => { const e = document.querySelector('.hud-tut'); return { hidden: e?.hidden, text: e?.textContent }; });
  check('tutorial: started, HUD tracker shows step 0/10', !hud0.hidden && /0\/10/.test(hud0.text || ''), JSON.stringify(hud0));

  // 1 bag: the real HUD bag button
  await page.click('#hud .hud-tr .hud-btn'); await page.waitForTimeout(300); await ev(page, () => window.__SM.ui.closeAll()); await page.waitForTimeout(200);
  // 2 move: hold a direction key
  await page.keyboard.down('KeyD'); await page.waitForTimeout(900); await page.keyboard.up('KeyD'); await page.waitForTimeout(400);
  const p2 = await prog();
  // 3-5 into the mine, break a rock, collect what drops (same method as the main-flow mining check)
  await ev(page, async () => { const M = await import('/src/systems/mining.js'); await M.enterMine('greenhaven', 1); });
  await finishCinematics(page);
  const at = await ev(page, () => { const G = window.__SM, P = G.player; for (const e of G.zone.entities) if (e.kind === 'monster') e.alive = false;
    const n = G.zone.entities.filter(e => e.kind === 'node' && e.alive).find(n => (n.info?.hardness ?? 0) <= 0); if (!n) return null; P.x = P.px = n.x; P.y = P.py = n.y + 14; P.dir = 'up'; return { x: n.x, y: n.y }; });
  for (let i = 0; i < 16; i++) { await page.keyboard.press('KeyJ'); await page.waitForTimeout(240); }
  await page.waitForFunction(() => window.__SM.systems.tutorial.progress().done.includes('ore'), null, { timeout: 6000 }).catch(() => {});
  const p5 = await prog();
  // 6 rarity: open the Journal with its key
  await page.keyboard.press('KeyJ').catch(() => {}); await ev(page, () => window.__SM.ui.open('journal')); await page.waitForTimeout(300); await ev(page, () => window.__SM.ui.closeAll()); await page.waitForTimeout(200);
  // 7-8 sell 5 copper ore (65 coins)
  await ev(page, () => { const G = window.__SM; G.inventory.add('copper_ore', 5); G.systems.economy.sellItem('copper_ore', 5); });
  // 9 upgrade: first backpack level with its materials
  await ev(page, () => { const G = window.__SM, u = G.systems.upgrades, nx = u.next('backpack'); G.state.coins += (nx.coins || nx.cost?.coins || 0) + 10;
    for (const [id, q] of Object.entries(nx.items || nx.cost?.items || nx.req || {})) G.inventory.add(id, q); u.upgrade('backpack'); });
  // 10 a new area: down to floor 2
  await ev(page, async () => { const M = await import('/src/systems/mining.js'); await M.enterMine('greenhaven', 2); });
  await finishCinematics(page);
  const pEnd = await prog();
  check('tutorial: each step completes from the real action (bag, move, mine, ore, journal, sell, money, upgrade, floor 2)',
    p2.done.includes('bag') && p2.done.includes('move') && ['mine_go', 'mine', 'ore'].every(x => p5.done.includes(x)) && pEnd.finished && pEnd.count === 10 && !pEnd.on,
    JSON.stringify({ after2: p2.done, after5: p5.done, end: pEnd.done, sold: pEnd.sold }));
  const hudFin = await ev(page, () => { const e = document.querySelector('.hud-tut'); return { hidden: e?.hidden, text: e?.textContent }; });
  check('tutorial: HUD reports completion', !hudFin.hidden && /10\/10/.test(hudFin.text || ''), JSON.stringify(hudFin));

  // saved with the game; loading it does not show the welcome screen again
  const saved = await ev(page, async () => { const m = await import('/src/save/manager.js'); return !!(await m.saveGame('e2e')); });
  const reloaded = await ev(page, async () => { const G = window.__SM, m = await import('/src/save/manager.js'); const r = await m.loadSlot(3); await G.startGame(r.state, { isNew: false });
    await new Promise(r => setTimeout(r, 1500)); return { p: G.systems.tutorial.progress(), top: G.ui.top()?.id || null }; });
  check('tutorial: progress is saved and the welcome screen is not repeated on load', saved && reloaded.p.finished && reloaded.p.count === 10 && reloaded.top !== 'help', JSON.stringify(reloaded));

  // skipping: another new game, skip at the welcome screen, then reopen from Pause > Help and start it
  await ev(page, () => window.__SM.startGame(window.__SM.newGame({ slot: 4, name: 'Skip' }), { isNew: true }));
  await finishCinematics(page);
  await page.waitForFunction(() => window.__SM.ui.top()?.id === 'help', null, { timeout: 8000 }).catch(() => {});
  await page.click('[data-act=welcome-skip]'); await page.waitForTimeout(400);
  const sk = await ev(page, () => ({ p: window.__SM.systems.tutorial.progress(), hud: document.querySelector('.hud-tut')?.hidden }));
  await ev(page, () => window.__SM.ui.open('pause')); await page.waitForTimeout(300);
  await page.locator('.screen-pause button', { hasText: /Bantuan|Help/ }).click(); await page.waitForTimeout(400);
  await page.click('[data-act=start]'); await page.waitForTimeout(300);
  const re = await ev(page, () => ({ p: window.__SM.systems.tutorial.progress(), cur: document.querySelector('.help-step.cur')?.dataset.step }));
  check('tutorial: can be skipped, then reopened and started from Pause > Help', sk.p.skipped && !sk.p.on && sk.hud && re.p.on && re.cur === 'bag', JSON.stringify({ sk, re }));
  check('console clean (tutorial)', errors.length === 0, errors.slice(0, 5).join(' | '));
  await ctx.close();
}

await browser.close();
writeFileSync(`${OUT}/results.json`, JSON.stringify({ when: new Date().toISOString(), failures, results }, null, 2));
console.log(`\n${results.length - failures}/${results.length} checks passed`);
process.exit(failures ? 1 : 0);
