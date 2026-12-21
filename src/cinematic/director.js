// Cinematic director: runs scene scripts (src/data/cinematics.js) as async timelines over the live
// world — camera pans, actors walking/facing/emoting, dialogue lines, fades, letterbox bars, title cards,
// SFX/music/stingers and shake. Every step is skippable (press Esc/Backspace twice or hold the skip
// button); a skip fast-forwards the remaining steps instantly so end states (flags, items, positions)
// are still applied, while choices are always asked (except on skipped journal replays). G.mode = 'cinematic' while playing.
import { G } from '../G.js';
import { events } from '../core/events.js';
import { log } from '../core/log.js';
import { TILE } from '../core/math.js';
import { t, tr } from '../i18n/i18n.js';
import { dialogue } from '../ui/screens/dialogue.js';
import { Actor, emote, clearEmotes, updateEmotes } from './actor.js';
import { makeLines } from './lines.js';

const SKIP_HOLD = 0.6, SKIP_ARM = 2.6;
const state = { run: null, queue: [], timers: [], skip: { arm: 0, hold: 0, holding: false } };

// Find a real NPC entity in the current zone (owned by the life system) by npc id.
export function findNpc(id) {
  const z = G.zone; if (!z) return null;
  for (const e of z.entities) if (e.alive && e.kind !== 'actor' && (e.npcId === id || e.npc === id || e.npc?.id === id || (e.kind === 'npc' && (e.charId === id || e.def?.id === id)))) return e;
  return null;
}
// First prop of a type in the current zone (scene staging anchors), e.g. 'lift', 'bridge_broken'.
export function findProp(...types) {
  const z = G.zone; if (!z) return null;
  for (const ty of types) for (const p of z.props) if (p.type === ty) return p;
  return null;
}
export function findEntity(fn) { const z = G.zone; if (!z) return null; for (const e of z.entities) if (e.alive && fn(e)) return e; return null; }

function makeContext(run) {
  const P = () => G.player;
  // Make an awaited step skippable: onSkip applies the step's end state.
  const track = (promise, onSkip) => {
    if (run.skipping) { try { onSkip && onSkip(); } catch (e) { log.error('cine skip', e); } return Promise.resolve(); }
    return new Promise(res => {
      const entry = { res, onSkip, done: false };
      run.pending.add(entry);
      promise.then(v => { if (entry.done) return; entry.done = true; run.pending.delete(entry); res(v); }, e => { log.error('cine step', e); entry.done = true; run.pending.delete(entry); res(); });
    });
  };
  const c = {
    get skipping() { return run.skipping; }, get replay() { return run.replay; }, get id() { return run.id; },
    t, tr, TILE,
    get player() { return P(); },
    tile: (tx, ty) => ({ x: tx * TILE + 8, y: ty * TILE + 14 }),
    wait(sec) { return track(new Promise(res => state.timers.push({ t: sec, res })), null); },
    bars(on) { dialogue.bars(on); return c.wait(on ? 0.45 : 0.3); },
    black(alpha, sec = 0.6) { return track(dialogue.black(alpha, run.skipping ? 0 : sec * 1000), () => dialogue.black(alpha, 0)); },
    async card(card, hold = 2.4) {
      if (run.skipping) return;
      dialogue.card(card); await c.wait(hold); dialogue.card(null); await c.wait(0.5);
    },
    // Camera
    cam(x, y, sec = 1.2) {
      const cam = G.camera;
      if (run.skipping || sec <= 0) { cam.panTo(x, y, 0.0001); return Promise.resolve(); }
      return track(cam.panTo(x, y, sec), () => { if (cam.pan) cam.pan.t = cam.pan.dur; });
    },
    camOn(target, sec = 1.2, dy = -14) { if (!target) return Promise.resolve(); return c.cam(target.x, target.y + dy, sec); },
    camFollow() { G.camera.release(); G.camera.follow(P(), false); },
    shake(a = 0.4) { if (!run.skipping) G.camera.shake(a); },
    flash(color = '#fff8ee', sec = 0.25) { if (!run.skipping) G.fx?.flash?.(color, sec); },
    fx(type, x, y, opts) { if (!run.skipping && G.particles) G.particles.emit(type, x, y, opts || {}); },
    popup(text, x, y, color) { if (!run.skipping) G.particles?.popup?.(text, x, y, color); },
    // Audio
    sfx(name, opts) { if (!run.skipping) G.audio?.sfx(name, opts); },
    music(track) { G.audio?.music(track); },
    ambience(name) { G.audio?.ambience(name); },
    stinger(name) { if (!run.skipping) G.audio?.stinger?.(name); },
    // Actors
    actor(charId, x, y, dir = 'down') {
      const a = new Actor(charId, x, y, dir);
      G.zone.add(a); run.actors.push(a);
      return a;
    },
    // An NPC actor: starts where the real NPC stands (hiding it for the scene) or at a fallback point.
    npc(id, fallback, dir = 'down') {
      let real = findNpc(id);
      // a far-away NPC (other end of the village) would walk on for ages: use the staging point instead
      if (real && fallback && typeof fallback === 'object' && Math.hypot(real.x - P().x, real.y - P().y) > 170) real = null;
      if (real && (real.hidden || real.inside)) real = null;          // indoors: the actor walks in from the staging point
      let x, y;
      if (real) { x = real.x; y = real.y; real.hidden = true; run.hidden.push(real); dir = real.dir || dir; }
      else { const f = typeof fallback === 'function' ? fallback() : fallback || { x: P().x + 48, y: P().y }; x = f.x; y = f.y; }
      const a = c.actor(id, x, y, dir); a.real = real;
      return a;
    },
    walk(who, x, y, speed) {
      if (who === P() || who === 'player') {
        const p = P();
        return track(p.walkTo(x, y), () => { p.x = p.px = x; p.y = p.py = y; const st = p.scriptTarget; p.scriptTarget = null; st?.res?.(); p.anim.play('idle'); });
      }
      return track(who.walkTo(x, y, speed), () => who.place(x, y));
    },
    walkRel(who, dx, dy, speed) { const e = who === 'player' ? P() : who; return c.walk(who, e.x + dx, e.y + dy, speed); },
    face(who, dir) {
      const e = who === 'player' ? P() : who; if (!e) return;
      if (typeof dir === 'object' && dir) { const dx = dir.x - e.x, dy = dir.y - e.y; e.dir = Math.abs(dx) > Math.abs(dy) ? (dx < 0 ? 'left' : 'right') : (dy < 0 ? 'up' : 'down'); }
      else e.dir = dir;
    },
    anim(who, name) {
      const e = who === 'player' ? P() : who; if (!e) return;
      if (e === P()) { e.state = 'action'; e.act = null; e.tool = null; e.anim.play(name, { restart: true }); }
      else e.play(name);
    },
    emote(who, kind, sec = 1.6) { if (run.skipping) return; const e = who === 'player' ? P() : who; if (e) emote(e, kind, sec); },
    fade(actor, to) { if (run.skipping) actor.alpha = to; else actor.fadeTo = to; },
    remove(actor) { actor.alive = false; },
    // Dialogue: say(who, key|[keys], {expr, vars})  lines(list)  choice(who, key, [{key, value}])
    say(who, key, o = {}) {
      if (run.skipping) return Promise.resolve();
      const keys = Array.isArray(key) ? key : [key];
      return c.lines(keys.map(k => ({ who, expr: o.expr, key: k, vars: o.vars })));
    },
    async lines(list) {
      if (run.skipping || !list.length) return;
      const r = await dialogue.play(makeLines(list));
      dialogue.idle();
      return r;
    },
    // Choices are never skipped on a first viewing (the story must record a decision). Journal replays
    // never write to the save, so skipping a replay resolves its choices without asking (o.replayValue
    // or the first option) — otherwise "skip" could not leave a replay.
    async choice(who, key, choices, o = {}) {
      if (run.replay && run.skipping) return o.replayValue ?? choices[0]?.value;
      const was = run.skipping; run.skipping = false;
      const r = await dialogue.play(makeLines([{ who, expr: o.expr, key, vars: o.vars, choices }]));
      dialogue.idle();
      run.skipping = was || run.skipRequested;
      return r;
    },
    // World state (ignored on journal replays so save data stays intact)
    flag(name, v = true) { if (!run.replay) G.systems.quests?.setFlag?.(name, v); },
    give(id, q = 1) { if (!run.replay) G.systems.quests?.giveItem?.(id, q); },
    coins(n) { if (!run.replay) G.systems.quests?.grant?.({ coins: n }, 'scene'); },
    hearts(npc, pts) { if (!run.replay) G.systems.quests?.grant?.({ hearts: { [npc]: pts } }, 'scene'); },
    // Story decisions (state.story.choices) — kept on replays: a replay never rewrites the player's history.
    remember(key, value) { if (run.replay || !G.state) return; const s = (G.state.story ??= {}); (s.choices ??= {})[key] = value; events.emit('story:choice', { id: key, value }); },
    choiceOf(key) { return G.state?.story?.choices?.[key]; },
    async travel(id, at) {
      if (run.replay) return;
      // actors and emotes belong to the zone being left
      for (const a of run.actors) a.alive = false; run.actors.length = 0;
      for (const r of run.hidden) r.hidden = false; run.hidden.length = 0;
      clearEmotes();
      await G.world.travel(id, at);
    },
    near(...types) { return findProp(...types); },
    npcEntity: findNpc, entity: findEntity,
    zoneId: () => G.zone?.id || '',
  };
  return c;
}

async function runScene(item) {
  const { id, scene, replay } = item;
  const p = G.player; if (!G.zone || !p) return;
  const run = { id, replay, skipping: false, skipRequested: false, pending: new Set(), actors: [], hidden: [] };
  state.run = run;
  const prevMode = G.mode;
  G.mode = 'cinematic';
  document.body.classList.add('cinematic');
  G.hud?.show?.(false);
  p.state = 'move'; p.act = null; p.tool = null; p.vx = p.vy = 0; p.buffer = null; p.scriptTarget = null;
  state.skip.arm = 0; state.skip.hold = 0; state.skip.holding = false;
  events.emit('cinematic:start', { id, replay });
  let ok = true;
  try {
    await dialogue.ensure({ cine: true });
    dialogue.onSkipKey = skipPress; dialogue.onSkipDown = () => { state.skip.holding = true; }; dialogue.onSkipUp = skipRelease;
    dialogue.skipUI({ p: 0, arm: false, visible: true });
    const c = makeContext(run);
    await scene.run(c);
  } catch (e) { ok = false; log.error('cinematic ' + id, e); }
  // cleanup — always restore control
  for (const e of run.pending) { e.done = true; e.res(); }
  run.pending.clear();
  for (const a of run.actors) a.alive = false;
  for (const r of run.hidden) r.hidden = false;
  clearEmotes(); state.timers.length = 0;
  dialogue.flush(); dialogue.card(null);
  dialogue.bars(false);
  await dialogue.black(0, run.skipping ? 150 : 350);
  dialogue.onSkipKey = dialogue.onSkipDown = dialogue.onSkipUp = null;
  dialogue.close();
  if (G.player === p) { if (p.state === 'action' || p.state === 'scripted') { p.state = 'move'; p.act = null; } p.scriptTarget = null; p.anim.play('idle'); }
  G.camera.release(); if (G.player) G.camera.follow(G.player, false);
  document.body.classList.remove('cinematic');
  if (G.mode === 'cinematic') G.mode = G.state ? 'play' : prevMode;
  if (G.mode === 'play') G.hud?.show?.(true);
  state.run = null;
  events.emit('cinematic:end', { id, replay, skipped: run.skipRequested, ok });
}

function skipPress() {
  const r = state.run; if (!r || r.skipRequested) return;
  if (state.skip.arm > 0) doSkip();
  else { state.skip.arm = SKIP_ARM; G.audio?.sfx('ui_tab'); }
}
function skipRelease() {
  if (!state.skip.holding) return;
  state.skip.holding = false;
  if (state.skip.hold < SKIP_HOLD) skipPress();
  state.skip.hold = 0;
}
function doSkip() {
  const r = state.run; if (!r || r.skipRequested) return;
  r.skipRequested = true; r.skipping = true;
  G.audio?.sfx('ui_close');
  for (const e of [...r.pending]) { if (e.done) continue; e.done = true; try { e.onSkip && e.onSkip(); } catch (err) { log.error('cine skip', err); } e.res(); }
  r.pending.clear();
  for (const tm of state.timers) tm.res(); state.timers.length = 0;
  dialogue.flush(); dialogue.card(null);
  dialogue.skipUI({ p: 1, arm: false, visible: false });
}

export const director = {
  get playing() { return state.run ? state.run.id : null; },
  get busy() { return !!state.run || state.queue.length > 0; },
  // play(id, scene, {replay}) -> Promise resolved when the scene ends (queued if another is playing).
  play(id, scene, { replay = false } = {}) {
    return new Promise(res => {
      state.queue.push({ id, scene, replay, res });
      pump();
    });
  },
  update(dt) {
    // sim-time waits
    for (let i = state.timers.length - 1; i >= 0; i--) { const tm = state.timers[i]; tm.t -= dt; if (tm.t <= 0) { state.timers.splice(i, 1); tm.res(); } }
    updateEmotes(dt);
    const r = state.run; if (!r || r.skipRequested) return;
    const s = state.skip;
    if (s.holding) { s.hold += dt; if (s.hold >= SKIP_HOLD) { s.holding = false; doSkip(); return; } }
    if (s.arm > 0) s.arm = Math.max(0, s.arm - dt);
    const p = s.holding ? s.hold / SKIP_HOLD : 0;
    if (p !== s._p || (s.arm > 0) !== s._a) { s._p = p; s._a = s.arm > 0; dialogue.skipUI({ p, arm: s.arm > 0 }); }
  },
  skip: doSkip,
};
let pumping = false;
async function pump() {
  if (pumping) return; pumping = true;
  try {
    while (state.queue.length) {
      // wait for a calm moment: no travel, no other pausing screen, in play/cinematic
      // (a pausing screen such as the shop or a level-up may stay open for a while: keep waiting; drop the
      // queue when the player quits to the menu)
      while (G.state && G.mode !== 'menu' && (G.world?.isTraveling?.() || G.paused || G.mode !== 'play' || G.ui?.isOpen('dialogue'))) await new Promise(r => setTimeout(r, 60));
      const item = state.queue.shift();
      if (!G.state || !G.zone || G.mode === 'menu') { item.res(false); continue; }
      await runScene(item);
      item.res(true);
    }
  } finally { pumping = false; }
}
