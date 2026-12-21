// Fixed-step simulation (60 Hz) with interpolated rendering.
// update(dt) runs at a fixed rate; render(alpha) runs once per displayed frame.
import { G } from '../G.js';
import { log } from './log.js';

export const STEP = 1 / 60;
const MAX_FRAME = 0.25;           // clamp long stalls (tab switch) to avoid spiral of death

export function createLoop({ update, render, ui }) {
  let acc = 0, last = 0, running = false, raf = 0;
  let lastRender = 0;
  const fps = { value: 60, frames: 0, t: 0, frameMs: 16.7, worst: 0 };

  function frame(nowMs) {
    raf = requestAnimationFrame(frame);
    const now = nowMs / 1000;
    let dt = now - last; last = now;
    if (dt > MAX_FRAME) dt = MAX_FRAME;
    if (dt < 0) dt = 0;

    // Optional 30 FPS cap: skip display frames, simulation still catches up via acc.
    const cap = G.settings?.fpsCap === 30 ? 1 / 30 : 0;
    acc += dt;
    if (cap && now - lastRender < cap - 0.002) return;
    const frameDt = now - lastRender; lastRender = now;

    try {
      let steps = 0;
      while (acc >= STEP && steps < 8) {
        if (G.hitstop > 0) { G.hitstop--; }
        else { update(STEP); G.frame++; G.time += STEP; }
        acc -= STEP; steps++;
      }
      if (steps >= 8) acc = 0;
      render(acc / STEP);
      ui && ui(frameDt);
    } catch (e) {
      log.error('loop', e);
    }

    fps.frames++; fps.t += frameDt;
    fps.worst = Math.max(fps.worst, frameDt * 1000);
    if (fps.t >= 0.5) {
      fps.value = Math.round(fps.frames / fps.t);
      fps.frameMs = (fps.t / fps.frames) * 1000;
      fps.frames = 0; fps.t = 0;
      fps.worstLast = fps.worst; fps.worst = 0;
    }
  }
  return {
    fps,
    start() { if (running) return; running = true; last = performance.now() / 1000; lastRender = 0; raf = requestAnimationFrame(frame); },
    stop() { running = false; cancelAnimationFrame(raf); },
    get running() { return running; },
  };
}
