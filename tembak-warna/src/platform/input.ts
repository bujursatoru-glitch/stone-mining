import type { Base } from '../sim/colors.ts';
import type { SimInput } from '../sim/game.ts';
import type { Settings } from './store.ts';

const PAINT_KEYS: Record<string, Base> = { Digit1: 1, Digit2: 2, Digit3: 4, Numpad1: 1, Numpad2: 2, Numpad3: 4, Digit8: 1, Digit9: 2, Digit0: 4 };
export interface InputHooks { press(b: Base): void; release(b: Base): void; weapon(d: number): void; pause(): void; mode(touch: boolean): void }

/** Keyboard + mouse on a laptop, two thumbs on a phone. Switches by itself when the other kind is used. */
export class Input {
  yaw = 0;
  pitch = -0.12;
  touch: boolean;
  active = false;
  /** Pointer lock was refused (embedded page): steer with the free cursor instead. */
  free = false;
  private locked = false;
  looked = 0;
  private keys = new Set<string>();
  private fireMouse = false;
  private fireTouch = false;
  private stick = { x: 0, y: 0 };
  private cx = 0;
  private cy = 0;
  private edge = false;
  private readonly el: HTMLElement;
  private readonly set: () => Settings;
  private readonly on: InputHooks;

  constructor(el: HTMLElement, set: () => Settings, on: InputHooks) {
    this.el = el; this.set = set; this.on = on;
    this.touch = matchMedia('(pointer: coarse)').matches;
    addEventListener('keydown', e => {
      if (e.code === 'Escape' || e.code === 'KeyP') { if (this.active && !e.repeat) { e.preventDefault(); this.on.pause(); } return; }
      if (!this.active || e.ctrlKey || e.metaKey || e.altKey) return;
      const b = PAINT_KEYS[e.code];
      if (b || e.code.startsWith('Arrow') || e.code === 'Space') e.preventDefault();
      if (e.repeat) return;
      this.keys.add(e.code);
      this.useTouch(false);
      if (b) this.on.press(b);
      else if (e.code === 'KeyQ') this.on.weapon(-1);
      else if (e.code === 'KeyE') this.on.weapon(1);
    });
    addEventListener('keyup', e => { this.keys.delete(e.code); const b = PAINT_KEYS[e.code]; if (b && this.active) this.on.release(b); });
    addEventListener('blur', () => this.clear());
    addEventListener('mousemove', e => {
      if (!this.active || this.touch) return;
      if (document.pointerLockElement === this.el) this.look(e.movementX, e.movementY, 0.0023);
      else if (this.free) {
        if (this.edge) this.look(e.clientX - this.cx, e.clientY - this.cy, 0.0042);
        this.cx = e.clientX; this.cy = e.clientY; this.edge = true;
      }
    });
    el.addEventListener('mousedown', e => {
      if (!this.active || this.touch || e.button !== 0) return;
      if (!this.free && document.pointerLockElement !== this.el) { this.lock(); return; }
      this.fireMouse = true;
    });
    addEventListener('mouseup', e => { if (e.button === 0) this.fireMouse = false; });
    addEventListener('wheel', e => { if (this.active && !this.touch && Math.abs(e.deltaY) > 4) this.on.weapon(e.deltaY > 0 ? 1 : -1); }, { passive: true });
    addEventListener('contextmenu', e => { if (this.active) e.preventDefault(); });
    addEventListener('pointerdown', e => { if (e.pointerType === 'touch') this.useTouch(true); }, true);
    document.addEventListener('pointerlockchange', () => { if (document.pointerLockElement === this.el) this.locked = true; if (document.pointerLockElement !== this.el && this.active && !this.touch && !this.free) this.on.pause(); });
    // browsers also refuse for a moment after Esc; only a page that never got the lock needs the free cursor
    document.addEventListener('pointerlockerror', () => { if (!this.locked) this.free = true; });
  }

  private useTouch(t: boolean): void { if (t !== this.touch) { this.touch = t; this.on.mode(t); } }

  lock(): void {
    if (this.touch || this.free) return;
    try {
      const r = this.el.requestPointerLock() as unknown as Promise<void> | undefined;
      r?.catch?.(() => { if (!this.locked) this.free = true; });
    } catch { this.free = true; }
  }
  /** Waiting for a click that captures the mouse again. */
  get needsClick(): boolean { return this.active && !this.touch && !this.free && document.pointerLockElement !== this.el; }
  unlock(): void { if (document.pointerLockElement) document.exitPointerLock(); }

  look(dx: number, dy: number, k: number): void {
    const s = this.set().sens;
    this.yaw -= dx * k * s;
    this.pitch = Math.max(-1.2, Math.min(0.85, this.pitch - dy * k * s * (this.set().invertY ? -1 : 1)));
    this.looked = performance.now();
  }
  setStick(x: number, y: number): void { this.stick.x = x; this.stick.y = y; }
  setFire(on: boolean): void { this.fireTouch = on; }
  clear(): void { this.keys.clear(); this.fireMouse = this.fireTouch = false; this.stick.x = this.stick.y = 0; this.edge = false; }

  read(dt: number): SimInput {
    const k = (...c: string[]): number => (c.some(q => this.keys.has(q)) ? 1 : 0);
    let mx = k('KeyD', 'ArrowRight') - k('KeyA', 'ArrowLeft'), mz = k('KeyW', 'ArrowUp') - k('KeyS', 'ArrowDown');
    if (this.touch) { mx += this.stick.x; mz -= this.stick.y; }
    if (this.free && !this.touch && this.edge) {
      // keep turning while the free cursor rests near the left or right edge
      const w = innerWidth * 0.14, d = this.cx < w ? this.cx / w - 1 : this.cx > innerWidth - w ? 1 - (innerWidth - this.cx) / w : 0;
      this.yaw -= d * 2.6 * dt;
    }
    return { mx, mz, yaw: this.yaw, pitch: this.pitch, fire: this.fireMouse || this.fireTouch || this.keys.has('Space') };
  }
}
