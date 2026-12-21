// Display: full-window canvas with an exact device-pixel backing store, integer pixel scaling
// chosen in DEVICE pixels, low-res render target with a 1-px margin for the smooth sub-pixel
// camera, letterbox bars (zone void colour) on extreme aspect ratios, resize/orientation,
// fullscreen. Never a non-integer (blurry) stretch.
import { makeCanvas } from '../art/pixel.js';
import { G } from '../G.js';

const H_LO = 232, H_HI = 270, H_IDEAL = 250;   // target visible height (short side) in game px
const MIN_SHORT = 160;                          // never zoom in past this (pixelZoom +1)
const MAX_W = 800, MAX_H = 640;                 // beyond this the view is letterboxed (ultra-wide / tall)
const MARGIN = 1;                               // render-target margin (game px) on every side

// Integer scale (device px per game px) whose short-side view height is closest to 232–270.
export function pickScale(bw, bh, zoom = 0) {
  const short = Math.max(1, Math.min(bw, bh));
  let best = 1, bestScore = Infinity;
  const sMax = Math.max(1, Math.ceil(short / 180));
  for (let s = 1; s <= sMax; s++) {
    const h = short / s;
    const sc = h < H_LO ? (H_LO - h) * 1.25 : h > H_HI ? h - H_HI : Math.abs(h - H_IDEAL) * 0.01;
    if (sc < bestScore - 1e-9) { bestScore = sc; best = s; }
  }
  let s = best;
  if (zoom > 0) { for (let i = 0; i < zoom; i++) if (short / (s + 1) >= MIN_SHORT) s++; }
  else if (zoom < 0) s = Math.max(1, s + zoom);
  return s;
}

// Bar colour: the zone void colour darkened to sit under the post-fx vignette at the view edge
// (a bar brighter than the vignetted edge reads as a seam / picture frame).
const barCache = new Map();
function barColor(col) {
  let c = barCache.get(col); if (c) return c;
  const m = /^#([0-9a-f]{3}|[0-9a-f]{6})$/i.exec(col);
  if (!m) c = col;
  else {
    let h = m[1]; if (h.length === 3) h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2];
    const k = 0.5, ch = i => Math.round(parseInt(h.slice(i, i + 2), 16) * k).toString(16).padStart(2, '0');
    c = '#' + ch(0) + ch(2) + ch(4);
  }
  barCache.set(col, c);
  return c;
}

export function createDisplay(canvas) {
  const screen = canvas.getContext('2d', { alpha: false });
  const view = makeCanvas(320, 240);
  const vctx = view.getContext('2d');
  const listeners = [];
  let devW = 0, devH = 0;            // exact device-pixel content box (ResizeObserver), 0 = unknown
  let barsKey = '';
  const d = {
    canvas, screen, view, vctx,
    scale: 3,                // device pixels per game pixel (integer)
    w: 320, h: 240,          // render-target (view canvas) size incl. margins, game px
    vw: 320, vh: 240,        // visible area in game px (fractional when the screen isn't a multiple of scale)
    margin: MARGIN,
    bw: 0, bh: 0,            // backing store (device px)
    offX: 0, offY: 0, visW: 0, visH: 0, bars: false,   // visible rect on the screen canvas (device px)
    dpr: 1, kx: 1, ky: 1,    // device px per CSS px (exact, from the backing store)
    cssW: 0, cssH: 0, portrait: false,
    onResize(fn) { listeners.push(fn); },
    resize() {
      const dpr = window.devicePixelRatio || 1;
      const cssW = Math.max(1, window.innerWidth), cssH = Math.max(1, window.innerHeight);
      // exact device-pixel size when the browser reports it (avoids a sub-pixel resample on DPR 2.625 etc.)
      let bw = Math.max(1, Math.round(cssW * dpr)), bh = Math.max(1, Math.round(cssH * dpr));
      if (devW && Math.abs(devW - cssW * dpr) < 1.5 && Math.abs(devH - cssH * dpr) < 1.5) { bw = devW; bh = devH; }
      const zoom = (G.settings && G.settings.pixelZoom) | 0;
      let s = pickScale(bw, bh, zoom);
      while (s > 1 && bw / s < 256) s--;   // keep at least 16 tiles across
      if (canvas.width !== bw) canvas.width = bw;
      if (canvas.height !== bh) canvas.height = bh;
      canvas.style.width = cssW + 'px'; canvas.style.height = cssH + 'px';
      const visW = Math.min(bw, MAX_W * s), visH = Math.min(bh, MAX_H * s);
      d.dpr = dpr; d.cssW = cssW; d.cssH = cssH; d.bw = bw; d.bh = bh; d.kx = bw / cssW; d.ky = bh / cssH;
      d.scale = s; d.visW = visW; d.visH = visH;
      d.offX = Math.floor((bw - visW) / 2); d.offY = Math.floor((bh - visH) / 2);
      d.bars = visW < bw || visH < bh; barsKey = '';
      d.vw = visW / s; d.vh = visH / s;
      d.w = Math.ceil(d.vw) + 2 * MARGIN; d.h = Math.ceil(d.vh) + 2 * MARGIN;
      if (view.width !== d.w) view.width = d.w;
      if (view.height !== d.h) view.height = d.h;
      vctx.imageSmoothingEnabled = false; screen.imageSmoothingEnabled = false;
      d.portrait = cssH > cssW * 1.05;
      document.documentElement.style.setProperty('--px', (s / d.kx) + 'px');   // one game pixel in CSS px
      for (const fn of listeners) fn(d);
    },
    // Upscale the render target to the screen. cam (optional) supplies the device-pixel shift
    // (qx, qy) of the sub-pixel camera; the canvas is drawn at an integer device offset, so every
    // game pixel is exactly `scale` device pixels wide (crisp) while scrolling stays smooth.
    present(cam) {
      const s = d.scale;
      const qx = cam && cam.qx !== undefined ? cam.qx : MARGIN * s, qy = cam && cam.qy !== undefined ? cam.qy : MARGIN * s;
      screen.imageSmoothingEnabled = false;
      if (d.bars) {
        const col = (G.zone && G.zone.def && G.zone.def.voidColor) || '#0d0a12';
        if (col !== barsKey) {
          barsKey = col; screen.fillStyle = barColor(col);
          const { bw, bh, offX, offY, visW, visH } = d;
          if (offY > 0) screen.fillRect(0, 0, bw, offY);
          if (offY + visH < bh) screen.fillRect(0, offY + visH, bw, bh - offY - visH);
          if (offX > 0) screen.fillRect(0, offY, offX, visH);
          if (offX + visW < bw) screen.fillRect(offX + visW, offY, bw - offX - visW, visH);
        }
        screen.save(); screen.beginPath(); screen.rect(d.offX, d.offY, d.visW, d.visH); screen.clip();
        screen.drawImage(view, d.offX - qx, d.offY - qy, view.width * s, view.height * s);
        screen.restore();
      } else screen.drawImage(view, -qx, -qy, view.width * s, view.height * s);
    },
    // client (CSS px) -> visible-area game pixel (fractional)
    toView(cx, cy) { return { x: (cx * d.kx - d.offX) / d.scale, y: (cy * d.ky - d.offY) / d.scale }; },
    // client (CSS px) -> world px (exact, includes the camera's sub-pixel offset)
    toWorld(cx, cy) {
      const c = G.camera, v = d.toView(cx, cy);
      return { x: v.x + (c ? (c.sx !== undefined ? c.sx : c.ox) : 0), y: v.y + (c ? (c.sy !== undefined ? c.sy : c.oy) : 0) };
    },
    // world -> CSS px (for DOM prompts positioned over the canvas)
    worldToCSS(wx, wy) {
      const c = G.camera, sx = c ? (c.sx !== undefined ? c.sx : c.ox) : 0, sy = c ? (c.sy !== undefined ? c.sy : c.oy) : 0;
      return { x: ((wx - sx) * d.scale + d.offX) / d.kx, y: ((wy - sy) * d.scale + d.offY) / d.ky };
    },
    async fullscreen(on = !document.fullscreenElement) {
      try {
        if (on) { await document.documentElement.requestFullscreen({ navigationUI: 'hide' }); try { await window.screen.orientation?.lock?.("landscape"); } catch (_) { } }
        else await document.exitFullscreen();
        return true;
      } catch (_) { return false; }
    },
  };
  // a lost/restored 2D context (mobile memory pressure, GPU reset) comes back cleared: repaint the bars
  canvas.addEventListener('contextrestored', () => { barsKey = ''; });
  let t = 0;
  const onR = () => { clearTimeout(t); t = setTimeout(() => d.resize(), 60); };
  window.addEventListener('resize', onR);
  window.addEventListener('orientationchange', onR);
  try { window.screen.orientation?.addEventListener?.('change', onR); } catch (_) { }
  // DPR changes (browser zoom, moving the window to another monitor)
  const watchDpr = () => {
    try {
      const mq = matchMedia(`(resolution: ${window.devicePixelRatio || 1}dppx)`);
      mq.addEventListener('change', () => { onR(); watchDpr(); }, { once: true });
    } catch (_) { }
  };
  watchDpr();
  // exact device-pixel size of the canvas box
  if (typeof ResizeObserver !== 'undefined') {
    const ro = new ResizeObserver(entries => {
      const e = entries[entries.length - 1], b = e.devicePixelContentBoxSize && e.devicePixelContentBoxSize[0];
      if (!b) return;
      if (b.inlineSize !== devW || b.blockSize !== devH) {
        devW = b.inlineSize; devH = b.blockSize;
        if (devW !== d.bw || devH !== d.bh) onR();
      }
    });
    try { ro.observe(canvas, { box: 'device-pixel-content-box' }); } catch (_) { try { ro.observe(canvas); } catch (_) { } }
  }
  d.resize();
  return d;
}
