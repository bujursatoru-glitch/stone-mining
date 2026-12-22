import * as THREE from 'three';
import { PIG_HEX, shapesOf, recipe, type Pig, type Shape } from '../sim/colors.ts';

function shapePath(c: CanvasRenderingContext2D, s: Shape, x: number, y: number, r: number): void {
  c.beginPath();
  if (s === 'segitiga') { c.moveTo(x, y - r * 1.02); c.lineTo(x + r * 1.08, y + r * 0.82); c.lineTo(x - r * 1.08, y + r * 0.82); c.closePath(); }
  else if (s === 'lingkaran') c.arc(x, y, r * 0.96, 0, Math.PI * 2);
  else c.rect(x - r * 0.86, y - r * 0.86, r * 1.72, r * 1.72);
}

const plates = new Map<Pig, THREE.CanvasTexture>();
/** Recipe sign above an enemy. Shapes carry the meaning; colour only repeats it. */
export function plateTexture(pig: Pig): THREE.CanvasTexture {
  let t = plates.get(pig);
  if (t) return t;
  const cv = document.createElement('canvas');
  cv.width = 256; cv.height = 144;
  const c = cv.getContext('2d')!;
  const shapes = shapesOf(pig), bases = recipe(pig), w = shapes.length === 2 ? 236 : 136;
  c.fillStyle = '#11131a'; c.strokeStyle = '#ffffff'; c.lineWidth = 9; c.lineJoin = 'round';
  c.beginPath(); c.roundRect(128 - w / 2, 8, w, 126, 34); c.fill(); c.stroke();
  shapes.forEach((s, i) => {
    const x = shapes.length === 2 ? 74 + i * 108 : 128;
    shapePath(c, s, x, 72, 38);
    c.fillStyle = PIG_HEX[bases[i]!]; c.fill();
    c.lineWidth = 9; c.strokeStyle = '#ffffff'; c.stroke();
  });
  t = new THREE.CanvasTexture(cv);
  t.colorSpace = THREE.SRGBColorSpace; t.generateMipmaps = true; t.minFilter = THREE.LinearMipmapLinearFilter;
  plates.set(pig, t);
  return t;
}

const locks: THREE.CanvasTexture[] = [];
/** Countdown ring shown while an enemy is immune. step 0..12 = time left. */
export function lockTexture(step: number): THREE.CanvasTexture {
  if (locks[step]) return locks[step]!;
  const cv = document.createElement('canvas');
  cv.width = 256; cv.height = 144;
  const c = cv.getContext('2d')!;
  c.fillStyle = '#11131a'; c.beginPath(); c.arc(128, 72, 64, 0, Math.PI * 2); c.fill();
  c.lineWidth = 13; c.strokeStyle = '#4a4e5a'; c.beginPath(); c.arc(128, 72, 54, 0, Math.PI * 2); c.stroke();
  c.strokeStyle = '#ffffff'; c.beginPath(); c.arc(128, 72, 54, -Math.PI / 2, -Math.PI / 2 + (step / 12) * Math.PI * 2); c.stroke();
  c.lineCap = 'round'; c.lineWidth = 12;
  c.beginPath(); c.moveTo(106, 50); c.lineTo(150, 94); c.moveTo(150, 50); c.lineTo(106, 94); c.stroke();
  const t = new THREE.CanvasTexture(cv);
  t.colorSpace = THREE.SRGBColorSpace;
  locks[step] = t;
  return t;
}

const AT = new THREE.Vector3();
export class Plate {
  readonly sprite: THREE.Sprite;
  private readonly mat: THREE.SpriteMaterial;
  constructor(onTop = false) {
    this.mat = new THREE.SpriteMaterial({ transparent: true, depthWrite: false, depthTest: !onTop, toneMapped: false, fog: false });
    this.sprite = new THREE.Sprite(this.mat);
    this.sprite.renderOrder = 5;
  }
  /** `next` with `warn` in 0..1 blinks toward the coming recipe. */
  set(pig: Pig, rage: number, cam: THREE.Vector3, big: boolean, next: Pig = pig, warn = 0, time = 0, dim = false): void {
    const show = warn > 0 && Math.sin(time * 22) > 0 ? next : pig;
    const tex = rage > 0 ? lockTexture(Math.max(0, Math.min(12, Math.ceil((rage / 3) * 12)))) : plateTexture(show);
    if (this.mat.map !== tex) { this.mat.map = tex; this.mat.needsUpdate = true; }
    this.mat.opacity = dim ? 0.35 : 1;
    const d = this.sprite.getWorldPosition(AT).distanceTo(cam);
    const s = (big ? 1.35 : 1.05) * Math.max(0.8, Math.min(3.2, d / 8.5));
    this.sprite.scale.set(s * 1.25, s * 0.7, 1);
  }
  dispose(): void { this.mat.dispose(); }
}
