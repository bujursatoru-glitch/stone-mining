// Player controller: movement with acceleration, context actions driven by
// animation frame events, dodge with i-frames, hurt/defeat, scripted control.
import { Entity } from './entity.js';
import { Animator } from '../../anim/animator.js';
import { PLAYER_ANIMS } from '../../anim/defs.js';
import { moveBody } from '../collision.js';
import { findAction } from '../../systems/actions.js';
import { approach, dirFromVec, DIR_VEC, TILE, clamp } from '../../core/math.js';
import { drawChar } from '../../art/characters/rig.js';
import { G } from '../../G.js';
import { events } from '../../core/events.js';
import { BALANCE } from '../../data/balance.js';

export class Player extends Entity {
  constructor(x, y) {
    super(x, y);
    this.kind = 'player'; this.body = { w: 10, h: 6 }; this.shadow = 'sm';
    this.dir = 'down'; this.state = 'move'; this.anim = new Animator(PLAYER_ANIMS); this.anim.play('idle');
    this.act = null; this.buffer = null; this.iframes = 0; this.dodgeV = [0, 0]; this.aimT = 0;
    this.tool = null; this.interactTarget = null; this.scriptTarget = null; this.exhaustedWarned = false;
    this.regenDelay = 0;
  }
  get stats() { return G.state.player; }
  speedMul() { return 1 + (G.systems.upgrades?.bonus?.('moveSpeed') || 0); }
  // Aim point: in front of the feet, or the mouse pointer when it was used recently.
  aim() {
    const [dx, dy] = DIR_VEC[this.dir]; const inp = G.input;
    let x = this.x + dx * 13, y = this.y - 4 + dy * 12;
    if (inp && inp.pointerAimActive()) {
      const p = inp.pointerWorld(); const ddx = p.x - this.x, ddy = p.y - (this.y - 6);
      if (Math.hypot(ddx, ddy) < BALANCE.reach * 1.6) { x = p.x; y = p.y; }
    }
    return { x, y, tx: Math.floor(x / TILE), ty: Math.floor(y / TILE) };
  }
  faceToward(x, y) { this.dir = dirFromVec(x - this.x, y - (this.y - 6), this.dir); }
  canAct() { return this.state === 'move' && !G.paused && G.mode === 'play'; }
  tryUse() {
    const aim = this.aim(); const found = findAction(this, aim);
    if (!found) { events.emit('player:use-nothing', aim); return false; }
    this.startAction(found.action, found.target, aim); return true;
  }
  startAction(action, target, aim) {
    if (aim && G.input?.pointerAimActive()) this.faceToward(aim.x, aim.y);
    if (target && target.x != null && !G.input?.pointerAimActive()) this.faceToward(target.x, target.y - 4);
    const st = this.stats; const tired = st.st <= 0;
    const anim = typeof action.anim === 'function' ? action.anim(this, target) : action.anim;
    const speed = (action.speed ? action.speed(this, target) : 1) * (tired ? 0.6 : 1);
    this.state = 'action'; this.act = { action, target, anim }; this.tool = action.tool ? (typeof action.tool === 'function' ? action.tool(this, target) : action.tool) : null;
    this.vx *= 0.3; this.vy *= 0.3;
    this.anim.play(anim, { restart: true, speed });
    action.start && action.start(this, target);
    if (tired && !this.exhaustedWarned) { this.exhaustedWarned = true; events.emit('player:exhausted'); }
  }
  tryInteract() {
    const t = this.interactTarget; if (!t) return false;
    this.faceToward(t.x, t.y - 4);
    if (t.kind === 'prop') G.systems.interact?.prop(this, t); else t.interact(this);
    return true;
  }
  startDodge() {
    const st = this.stats; if (st.st < BALANCE.dodgeStamina * 0.5) return;
    const mv = G.input.move; let dx = mv.x, dy = mv.y; if (!dx && !dy) [dx, dy] = DIR_VEC[this.dir];
    const l = Math.hypot(dx, dy) || 1; this.dodgeV = [dx / l * 170, dy / l * 170];
    this.dir = dirFromVec(dx, dy, this.dir);
    st.st = Math.max(0, st.st - BALANCE.dodgeStamina); this.regenDelay = 0.8;
    this.state = 'dodge'; this.iframes = 0.32; this.anim.play('dodge', { restart: true });
    G.audio?.sfx('dodge', { x: this.x, y: this.y }); G.particles?.emit('dust', this.x, this.y, { n: 5 });
    this.act = null; this.tool = null;
  }
  damage(amount, fromX, fromY, opts = {}) {
    if (this.iframes > 0 || this.state === 'dead' || G.mode !== 'play') return false;
    const st = this.stats; const def = G.systems.combat?.defense?.() || 0;
    const dmg = Math.max(1, Math.round(amount - def));
    st.hp = Math.max(0, st.hp - dmg);
    const dx = this.x - fromX, dy = this.y - fromY, l = Math.hypot(dx, dy) || 1;
    this.vx = dx / l * 140; this.vy = dy / l * 140; this.iframes = 0.9; this.flash = 0.15;
    G.camera.shake(0.35); G.hitstop = 3; G.audio?.sfx('hurt', { x: this.x, y: this.y });
    if (G.settings?.vibration !== false) try { navigator.vibrate && navigator.vibrate(40); } catch (_) { }
    events.emit('player:hurt', { dmg, source: opts.source });
    this.act = null; this.tool = null;
    if (st.hp <= 0) { this.state = 'dead'; this.anim.play('defeat', { restart: true }); events.emit('player:dying'); }
    else { this.state = 'hurt'; this.anim.play('hurt', { restart: true }); }
    return true;
  }
  // Cinematics: walk to a world point; resolves when reached.
  walkTo(x, y) { return new Promise(res => { this.scriptTarget = { x, y, res }; }); }
  update(dt) {
    const st = this.stats, inp = G.input;
    if (this.iframes > 0) this.iframes -= dt;
    if (this.flash > 0) this.flash -= dt;
    this.regenDelay -= dt;
    const evs = this.anim.update(dt);
    const playing = G.mode === 'play' && !G.paused;
    switch (this.state) {
      case 'move': this.updateMove(dt, playing); break;
      case 'action': {
        this.friction(dt);
        for (const ev of evs) {
          if (ev === 'impact' && this.act) {
            const a = this.act.action; const cost = typeof a.stamina === 'function' ? a.stamina(this, this.act.target) : a.stamina;
            if (cost) { st.st = Math.max(0, st.st - cost); this.regenDelay = 1.0; }
            try { a.impact && a.impact(this, this.act.target); } catch (e) { console.error(e); }
          } else if (ev === 'whoosh') G.audio?.sfx('whoosh', { x: this.x, y: this.y });
          else if (ev === 'end') { const a = this.act; this.act = null; this.state = 'move'; this.tool = null; a?.action.end && a.action.end(this, a.target); this.anim.play('idle'); }
        }
        if (playing) {
          if (inp.pressed('use')) this.buffer = 'use';
          if (inp.pressed('attack')) this.buffer = 'attack';
          // dodge can cancel the recovery after impact
          if (inp.pressed('dodge') && this.anim.frame >= (this.anim.def.frames - 2)) { this.act = null; this.startDodge(); }
        }
        break;
      }
      case 'dodge': {
        this.vx = this.dodgeV[0]; this.vy = this.dodgeV[1]; this.dodgeV[0] *= 0.9; this.dodgeV[1] *= 0.9;
        this.moveBy(dt);
        if (evs.includes('end')) { this.state = 'move'; this.anim.play('idle'); }
        break;
      }
      case 'hurt': this.friction(dt, 600); this.moveBy(dt); if (evs.includes('end')) { this.state = 'move'; this.anim.play('idle'); } break;
      case 'dead': this.friction(dt, 800); this.moveBy(dt); if (evs.includes('end') && !this._deadSent) { this._deadSent = true; events.emit('player:defeated'); } break;
      case 'scripted': this.updateScripted(dt); break;
    }
    // stamina regen when resting
    if (this.regenDelay <= 0 && this.state === 'move' && st.st < st.stMax) {
      const moving = Math.abs(this.vx) + Math.abs(this.vy) > 4;
      st.st = Math.min(st.stMax, st.st + dt * (moving ? BALANCE.staminaRegenMove : BALANCE.staminaRegen));
      if (st.st > st.stMax * 0.3) this.exhaustedWarned = false;
    }
    // interaction candidate (prompt)
    this.interactTarget = (this.state === 'move' && playing) ? this.findInteract() : null;
  }
  updateMove(dt, playing) {
    const inp = G.input; const st = this.stats;
    let mx = 0, my = 0, run = false;
    if (playing) { mx = inp.move.x; my = inp.move.y; run = inp.down('run') || (inp.move.mag > 0.92 && G.settings?.autoRun !== false && inp.lastDevice === 'touch'); }
    if (this.scriptTarget) return this.updateScripted(dt);
    const base = (run ? BALANCE.runSpeed : BALANCE.walkSpeed) * this.speedMul() * (st.st <= 0 ? 0.8 : 1);
    const tx = mx * base, ty = my * base;
    const acc = BALANCE.accel * dt, fr = BALANCE.friction * dt;
    this.vx = approach(this.vx, tx, tx ? acc : fr); this.vy = approach(this.vy, ty, ty ? acc : fr);
    this.moveBy(dt);
    if (mx || my) this.dir = dirFromVec(mx, my, this.dir);
    else if (inp?.pointerAimActive() && playing) { const p = inp.pointerWorld(); if (Math.hypot(p.x - this.x, p.y - this.y) < 60) this.faceToward(p.x, p.y); }
    const sp = Math.hypot(this.vx, this.vy);
    if (sp > 6) this.anim.play(run && sp > BALANCE.walkSpeed * 1.05 ? 'run' : 'walk', { speed: clamp(sp / (run ? BALANCE.runSpeed : BALANCE.walkSpeed), 0.5, 1.3) });
    else this.anim.play('idle');
    for (const ev of this.anim.fired) if (ev === 'step') this.footstep(run);
    if (!playing) return;
    if (this.buffer) { const b = this.buffer; this.buffer = null; if (b === 'use') this.tryUse(); else if (b === 'attack') G.systems.combat?.attack(this); return; }
    if (inp.pressed('dodge')) return this.startDodge();
    if (inp.pressed('interact') && this.tryInteract()) return;
    if (inp.pressed('use')) { if (!this.tryUse() && this.interactTarget) this.tryInteract(); return; }
    if (inp.pressed('attack')) { G.systems.combat?.attack(this, inp.held?.('attack')); return; }
  }
  updateScripted(dt) {
    const t = this.scriptTarget; if (!t) { this.friction(dt); this.anim.play('idle'); return; }
    const dx = t.x - this.x, dy = t.y - this.y, d = Math.hypot(dx, dy);
    if (d < 1.5) { this.vx = this.vy = 0; this.scriptTarget = null; this.anim.play('idle'); t.res && t.res(); return; }
    const sp = BALANCE.walkSpeed * 0.9; this.vx = dx / d * sp; this.vy = dy / d * sp;
    this.x += this.vx * dt; this.y += this.vy * dt; this.dir = dirFromVec(dx, dy, this.dir); this.anim.play('walk');
    for (const ev of this.anim.fired) if (ev === 'step') this.footstep(false);
  }
  friction(dt, f = BALANCE.friction) { this.vx = approach(this.vx, 0, f * dt); this.vy = approach(this.vy, 0, f * dt); this.moveBy(dt); }
  moveBy(dt) {
    if (!this.vx && !this.vy) return;
    const r = moveBody(this.zone, this, this.vx * dt, this.vy * dt);
    if (r.hitX) this.vx = 0; if (r.hitY) this.vy = 0;
  }
  footstep(run) {
    const d = this.zone.tDef(Math.floor(this.x / TILE), Math.floor((this.y - 2) / TILE));
    G.audio?.sfx('step_' + (d.step || 'dirt'), { x: this.x, y: this.y, vol: run ? 0.5 : 0.35 });
    if (run && (G.settings?.graphics || 'medium') !== 'low') G.particles?.emit('dust', this.x, this.y, { n: 1, color: d.dust });
  }
  findInteract() {
    const aim = this.aim(); let best = null, bd = 22 * 22;
    for (const e of this.zone.entities) {
      if (!e.alive || !e.interact || e === this) continue;
      const d = Math.min((e.x - aim.x) ** 2 + (e.y - 4 - aim.y) ** 2, (e.x - this.x) ** 2 + (e.y - this.y) ** 2 * 1.4);
      if (d < bd) { bd = d; best = e; }
    }
    if (!best) for (const p of this.zone.queryStatic(aim.x - 20, aim.y - 20, 40, 40)) {
      if (!p.def.interact) continue;
      const ir = p.def.interactRect;
      const inside = ir ? (aim.x > p.x + ir[0] && aim.x < p.x + ir[0] + ir[2] && aim.y > p.y + ir[1] && aim.y < p.y + ir[1] + ir[3]) : ((p.x - aim.x) ** 2 + (p.y - 6 - aim.y) ** 2 < 18 * 18);
      if (inside) { best = p; break; }
    }
    return best;
  }
  draw(ctx, x, y) {
    const blink = this.iframes > 0 && this.state !== 'dodge' && Math.floor(this.iframes * 20) % 2 === 0;
    drawChar(ctx, 'player', this.anim.name, this.dir, this.anim.frame, x, y, { tool: this.toolSprite(), flash: this.flash > 0, alpha: blink ? 0.35 : 1 });
  }
  toolSprite() {
    if (!this.tool) return null;
    const tiers = G.state.tools; const t = this.tool;
    if (t === 'pickaxe') return 'pickaxe_' + (tiers.pickaxe ?? 0);
    if (t === 'sword') return 'sword_' + (tiers.sword ?? 0);
    if (t === 'hoe') return 'hoe_' + (tiers.hoe ?? 0);
    if (t === 'can') return 'can_' + (tiers.can ?? 0);
    return t;
  }
}
