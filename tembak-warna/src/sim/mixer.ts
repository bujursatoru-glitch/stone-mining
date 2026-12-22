import type { Base, Pig } from './colors.ts';

/** Seconds during which a second, different button still mixes with the first. */
export const MIX_WINDOW = 0.9;

/**
 * One press picks a base paint; a different press right after (or while the first is held) mixes the two.
 * Only the last two presses matter, so every colour is at most two presses away from any state.
 */
export class Mixer {
  color: Pig = 1;
  last: Base | 0 = 0;
  lastAt = -99;
  held = 0;

  press(base: Base, now: number): Pig {
    const mixes = this.last !== 0 && this.last !== base && (now - this.lastAt <= MIX_WINDOW || (this.held & this.last) !== 0);
    this.color = (mixes ? base | this.last : base) as Pig;
    this.last = base;
    this.lastAt = now;
    this.held |= base;
    return this.color;
  }

  release(base: Base): void { this.held &= ~base; }
  /** Pausing or losing the window swallows the key-up; without this the paint would count as held forever. */
  releaseAll(): void { this.held = 0; }

  /** 1 → 0 while a second press would still mix. */
  openness(now: number): number {
    if (this.last === 0 || this.color !== this.last) return 0;
    if (this.held & this.last) return 1;
    return Math.max(0, 1 - (now - this.lastAt) / MIX_WINDOW);
  }

  /** Force a colour (level start, retry) with the mixing window closed. */
  set(color: Pig): void { this.color = color; this.last = 0; this.lastAt = -99; this.held = 0; }
}
