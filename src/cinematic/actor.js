// Cinematic actor: a scripted character (NPC look via the shared rig) that can walk, face, animate
// and show emote bubbles. Spawned by the director for the length of a scene, then removed.
import { Entity } from '../world/entities/entity.js';
import { Animator } from '../anim/animator.js';
import { PLAYER_ANIMS, NPC_ANIMS } from '../anim/defs.js';
import { drawChar } from '../art/characters/rig.js';
import { atlas } from '../render/atlas.js';
import { dirFromVec } from '../core/math.js';
import { G } from '../G.js';

export class Actor extends Entity {
  constructor(charId, x, y, dir = 'down') {
    super(x, y);
    this.kind = 'actor'; this.charId = charId; this.dir = dir; this.shadow = 'sm';
    this.anim = new Animator(charId === 'player' ? PLAYER_ANIMS : NPC_ANIMS); this.anim.play('idle');
    this.target = null; this.speed = 58; this.hold = null;
    this.alpha = 1; this.fadeTo = null;
  }
  walkTo(x, y, speed = this.speed) {
    if (this.target?.res) this.target.res();
    return new Promise(res => { this.target = { x, y, speed, res }; });
  }
  place(x, y) { this.x = this.px = x; this.y = this.py = y; if (this.target) { const r = this.target.res; this.target = null; r && r(); } this.anim.play(this.hold || 'idle'); }
  play(name) { this.hold = name === 'idle' ? null : name; this.anim.play(name, { restart: true }); }
  update(dt) {
    const tg = this.target;
    if (tg) {
      const dx = tg.x - this.x, dy = tg.y - this.y, d = Math.hypot(dx, dy);
      const step = tg.speed * dt;
      if (d <= step || d < 0.5) {
        this.x = tg.x; this.y = tg.y; this.target = null; this.anim.play(this.hold || 'idle'); tg.res && tg.res();
      } else {
        this.x += dx / d * step; this.y += dy / d * step; this.dir = dirFromVec(dx, dy, this.dir);
        this.anim.play('walk', { speed: tg.speed / 60 });
        for (const ev of this.anim.fired) if (ev === 'step' && (G.settings?.graphics || 'medium') !== 'low') G.particles?.emit('dust', this.x, this.y, { n: 1 });
      }
    }
    this.anim.update(dt);
    if (this.fadeTo != null) { const k = Math.min(1, dt * 3); this.alpha += (this.fadeTo - this.alpha) * k; if (Math.abs(this.alpha - this.fadeTo) < 0.02) { this.alpha = this.fadeTo; this.fadeTo = null; } }
  }
  draw(ctx, x, y) {
    if (this.alpha <= 0.01) return;
    drawChar(ctx, this.charId, this.anim.name, this.dir, this.anim.frame, x, y, { alpha: this.alpha });
  }
}

// Emote bubbles over any entity (actors, the player, real NPCs). Drawn in a renderer pass.
const emotes = [];
export function emote(target, kind, seconds = 1.6) {
  for (const e of emotes) if (e.target === target) { e.kind = kind; e.t = 0; e.dur = seconds; return; }
  emotes.push({ target, kind, t: 0, dur: seconds });
  if (G.audio) G.audio.sfx('ui_hover', { pitch: kind === 'exclaim' ? 1.5 : kind === 'question' ? 1.2 : kind === 'heart' ? 1.35 : 0.9, vol: 0.5 });
}
export function clearEmotes() { emotes.length = 0; }
export function updateEmotes(dt) {
  for (let i = emotes.length - 1; i >= 0; i--) { const e = emotes[i]; e.t += dt; if (e.t >= e.dur || !e.target.alive) emotes.splice(i, 1); }
}
export function drawEmotes(ctx) {
  for (let i = 0; i < emotes.length; i++) {
    const e = emotes[i]; const tg = e.target; if (tg.hidden) continue;
    const x = Math.round(tg.ix ?? tg.x), y = Math.round(tg.iy ?? tg.y);
    const f = e.t < 0.08 ? 0 : 1;
    const bob = e.t > 0.15 && e.t < 0.35 ? -1 : 0;
    const fade = e.dur - e.t < 0.15 ? (e.dur - e.t) / 0.15 : 1;
    atlas.draw(ctx, `cine:emote:${e.kind}:${f}`, x + 4, y - 30 + bob, fade < 1 ? { alpha: fade } : undefined);
  }
}
