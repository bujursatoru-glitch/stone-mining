// SAM — Built from imagination. Titik masuk: memuat, menyusun gerak, dan menghubungkan scroll dengan panggung 3D.
import { $, $$, fillContent, fitWidth, cursor, magnetic, shutter, menu, detail } from './assets/js/ui.js';
import { SAM, ICONS, SKILLS, STEPS, parse, svg } from './assets/js/shapes.js';

const { gsap, ScrollTrigger, SplitText, Lenis } = window;
gsap.registerPlugin(ScrollTrigger, SplitText);
ScrollTrigger.config({ ignoreMobileResize: true });
gsap.config({ nullTargetWarn: false });

const root = document.documentElement, query = new URLSearchParams(location.search);
const still = matchMedia('(prefers-reduced-motion: reduce)').matches;
const fine = matchMedia('(hover: hover) and (pointer: fine)').matches;
const STACK = '(max-width: 900px) and (min-height: 521px), (orientation: portrait)', stacked = matchMedia(STACK); // sama dengan kueri di style.css
const store = { get: (k) => { try { return localStorage.getItem(k); } catch { return null; } }, set: (k, v) => { try { localStorage.setItem(k, v); } catch { /* mode privat */ } } };
const wait = (ms) => new Promise((ok) => setTimeout(ok, ms));
if (still) root.classList.add('still');

/* ---------- kualitas grafis ---------- */
const QUALITY = { auto: 'Otomatis', high: 'Tinggi', low: 'Hemat' };
let choice = query.get('q') || store.get('sam-quality') || 'auto';
if (!['auto', 'high', 'mid', 'low'].includes(choice)) choice = 'auto';
function tier() {
  if (choice !== 'auto') return choice;
  const mem = navigator.deviceMemory || (fine ? 8 : 6), cores = navigator.hardwareConcurrency || 4;
  if (navigator.connection?.saveData || mem <= 4 || cores <= 4) return 'low';
  return fine && mem >= 8 && cores >= 8 ? 'high' : 'mid';
}

let stage = null, StageClass = null, photo = null, scene = 'intro', sceneForm, ready = false;
const hasGL = () => { try { const c = document.createElement('canvas'), g = c.getContext('webgl2'); g?.getExtension('WEBGL_lose_context')?.loseContext(); return !!g; } catch { return false; } };

function makeStage() {
  const old = $('#stage'), p = stage?.p || 0; let cv = old;
  if (stage) { stage.dispose(); cv = old.cloneNode(false); old.replaceWith(cv); }
  stage = new StageClass(cv, { tier: tier(), still, onSlow: () => { if (choice === 'auto') { choice = 'low'; makeStage(); choice = 'auto'; } } });
  stage.badge.draw(photo); stage.p = p;
  cv.addEventListener('webglcontextlost', () => { if (stage?.canvas !== cv) return; root.classList.add('no-gl'); root.classList.remove('has-gl'); });
  cv.addEventListener('webglcontextrestored', () => { if (stage?.canvas !== cv) return; root.classList.remove('no-gl'); root.classList.add('has-gl'); makeStage(); });
  if (scene !== 'intro') stage.go(scene, { form: sceneForm, instant: true });
  root.classList.add('has-gl');
}
function go(name, form) { scene = name; sceneForm = form; stage?.go(name, { form }); glow(name); }

/* cahaya latar tiap adegan: [kekuatan, geser x, geser y, skala] */
const GLOW = { intro: [0, 0, 0, 0.6], closed: [0.8, 8, -2, 0.72], hero: [1, 8, -2, 1], who: [0.62, 24, 8, 0.8], about: [0.3, 30, 20, 0.9], skills: [0.55, 26, 0, 0.72], works: [0, 0, 0, 1], process: [0, 0, 0, 1], contact: [0, 0, 0, 1] };
const bg = $('.bg__glow'), gx = gsap.quickTo(bg, 'x', { duration: 1.2, ease: 'power3' }), gy = gsap.quickTo(bg, 'y', { duration: 1.2, ease: 'power3' });
const glowAt = { x: 0, y: 0, mx: 0, my: 0 };
function glow(name) {
  const [o, x, y, s] = GLOW[name]; bg.style.opacity = o; gsap.to(bg, { scale: s, duration: 1.6, ease: 'power3.out' });
  glowAt.x = stacked.matches ? 0 : x; glowAt.y = y; moveGlow();
}
function moveGlow() { gx((glowAt.x / 100) * innerWidth - glowAt.mx * 40); gy((glowAt.y / 100) * innerHeight - glowAt.my * 28); }

/* ---------- loading ---------- */
const loader = (() => {
  const el = $('#loader'), num = $('#loader-num'), box = $('#loader-cells'), cells = parse(SAM).cells.map(({ i, j }) => {
    const r = document.createElementNS('http://www.w3.org/2000/svg', 'rect'); for (const [k, v] of Object.entries({ x: i, y: j, width: 1, height: 1 })) r.setAttribute(k, v);
    r.style.opacity = 0; box.append(r); return r;
  }).sort(() => Math.random() - 0.5);
  const s = { v: 0 }; let tween;
  const paint = () => { const n = Math.round(s.v); num.textContent = n; cells.forEach((c, i) => { c.style.opacity = i < cells.length * s.v / 100 ? 1 : 0; }); };
  return {
    el, to: (v, d = 0.5) => { tween?.kill(); tween = gsap.to(s, { v, duration: still ? 0 : d, ease: 'power2.out', onUpdate: paint, onComplete: paint }); return tween; },
    hide: () => gsap.to(el, { autoAlpha: 0, duration: still ? 0 : 0.35, ease: 'none', onComplete: () => el.remove() }),
  };
})();

/* ---------- scroll ---------- */
let lenis = null;
if (!still && fine && choice !== 'low') {
  lenis = new Lenis({ lerp: 0.105, wheelMultiplier: 1, anchors: false });
  lenis.on('scroll', ScrollTrigger.update);
  gsap.ticker.add((t) => lenis.raf(t * 1000));
}
gsap.ticker.lagSmoothing(500, 33);
const lock = (on) => { if (lenis) on ? lenis.stop() : lenis.start(); root.style.overflow = on ? 'hidden' : ''; };
const jump = (y) => { if (lenis) lenis.scrollTo(y, { immediate: true, force: true }); else scrollTo({ top: y, behavior: 'instant' }); ScrollTrigger.update(); };

let lastY = scrollY;
const live = $('#live');

/* ---------- bagian-bagian ---------- */
function split() {
  if (still) return;
  $$('[data-split]').forEach((el) => {
    const s = SplitText.create(el, { type: 'words,chars', charsClass: 'ch', aria: 'auto' });
    gsap.set(s.words, { overflow: 'clip', overflowClipMargin: '.12em', verticalAlign: 'top' });
    gsap.from(s.chars, { yPercent: 112, duration: 0.95, ease: 'expo.out', stagger: { amount: 0.42 }, scrollTrigger: { trigger: el, start: 'top 82%', toggleActions: 'play none none reverse' } });
  });
  $$('[data-words]').forEach((el) => {
    const s = SplitText.create(el, { type: 'words', aria: 'auto' });
    gsap.fromTo(s.words, { opacity: 0.16 }, { opacity: 1, ease: 'none', stagger: 0.08, scrollTrigger: { trigger: el, start: 'top 82%', end: 'bottom 48%', scrub: true } });
  });
  $$('[data-reveal]').forEach((el) => {
    gsap.fromTo(el, { clipPath: 'inset(100% 0 0 0)' }, { clipPath: 'inset(0% 0 0 0)', duration: 1.1, ease: 'steps(14)', scrollTrigger: { trigger: el, start: 'top 88%', toggleActions: 'play none none reverse' } });
    gsap.fromTo($('img', el), { scale: 1.18 }, { scale: 1, ease: 'none', scrollTrigger: { trigger: el, start: 'top bottom', end: 'bottom top', scrub: true } });
  });
  gsap.from('.facts div', { y: 24, opacity: 0, duration: 0.6, stagger: 0.06, ease: 'power3.out', scrollTrigger: { trigger: '.facts', start: 'top 90%', toggleActions: 'play none none reverse' } });
  gsap.from('.contact__list li', { y: 40, opacity: 0, duration: 0.7, stagger: 0.06, ease: 'power3.out', scrollTrigger: { trigger: '.contact__list', start: 'top 90%', toggleActions: 'play none none reverse' } });
  // huruf hero merapat saat ditinggalkan
  if (fine) gsap.to('.hero__title', { fontStretch: '64%', ease: 'none', scrollTrigger: { trigger: '.hero', start: 'top top', end: 'bottom top', scrub: true } });
}

// daftar yang langkahnya digerakkan scroll, kursor, atau papan ketik
function stepper({ section, items, onStep, onMove }) {
  let now = -1, hold = false, aim = -1, aimEnd = 0; // aim: tujuan klik; langkah di antaranya dilewati selama scroll berjalan
  const set = (i) => { if (i === now) return; now = i; items.forEach((li, k) => { li.classList.toggle('is-on', k === i); $('button', li).setAttribute('aria-pressed', k === i); }); onStep(i); };
  const follow = (p) => {
    onMove?.(p); const i = Math.min(items.length - 1, Math.floor(p * items.length * 0.9999));
    if (aim >= 0 && (i === aim || performance.now() > aimEnd)) aim = -1;
    if (!hold && aim < 0) set(i);
  };
  const st = ScrollTrigger.create({ trigger: section, start: 'top top', end: 'bottom bottom', onUpdate: (s) => follow(s.progress), onRefresh: (s) => follow(s.progress) });
  const goTo = (i) => { const y = st.start + (st.end - st.start) * (i + 0.5) / items.length; if (lenis) lenis.scrollTo(y, { duration: 0.9, force: true }); else scrollTo({ top: y, behavior: still ? 'instant' : 'smooth' }); };
  items.forEach((li, i) => {
    $('button', li).addEventListener('click', () => { hold = false; aim = i; aimEnd = performance.now() + 1500; goTo(i); set(i); });
    if (fine) { li.addEventListener('pointermove', (e) => { if ((aim < 0 || performance.now() > aimEnd) && (e.movementX || e.movementY)) { aim = -1; hold = true; set(i); } }, { passive: true }); li.addEventListener('pointerleave', () => { hold = false; }); }
  });
  set(0);
  return { set, get now() { return now; } };
}

function sections() {
  // onToggle tidak dipanggil saat ScrollTrigger menghitung ulang posisi, jadi statusnya disamakan lagi sesudahnya
  const watched = [], watch = (vars, fn) => { const st = ScrollTrigger.create({ ...vars, onToggle: (s) => fn(s.isActive) }); watched.push(() => fn(st.isActive)); };
  ScrollTrigger.addEventListener('refresh', () => watched.forEach((f) => f()));

  // adegan aktif mengikuti bagian yang melewati tengah layar
  const forms = {}; const marks = $$('[data-scene]');
  const skillItems = $$('.skills__list li'), stepItems = $$('.process__steps li'), poster = (id, name) => { $(id).innerHTML = svg(ICONS[name]); };
  let where = null;
  const prog = {}, progress = (name, v) => { prog[name] = v; if (stage && where === name) stage.p = v; };
  const enter = (name) => { where = name; if (stage) stage.p = prog[name] || 0; if (ready) go(name, forms[name]); };

  const word = $('#step-word');
  const fitWord = () => { const b = $('.process__under'), port = innerWidth < innerHeight; fitWidth(word, b.clientWidth * (port ? 0.95 : 0.955), { max: b.clientHeight * (port ? 0.2 : 0.52) }); };

  stepper({ section: '.skills', items: skillItems, onStep: (i) => { forms.skills = SKILLS[i]; poster('#skill-poster', SKILLS[i]); if (where === 'skills' && ready) go('skills', SKILLS[i]); } });
  stepper({
    section: '.process', items: stepItems,
    onStep: (i) => {
      forms.process = STEPS[i]; poster('#step-poster', STEPS[i]); word.textContent = STEPS[i].toUpperCase(); fitWord();
      if (!still && where === 'process') gsap.fromTo(word, { yPercent: 26, clipPath: 'inset(0 0 100% 0)' }, { yPercent: 0, clipPath: 'inset(0 0 -10% 0)', duration: 0.6, ease: 'expo.out', overwrite: true });
      if (where === 'process' && ready) go('process', STEPS[i]);
    },
    onMove: (p) => { const v = Math.max(0.02, p); $('.process__rail').style.setProperty('--p', v); progress('process', v); },
  });

  marks.forEach((el) => watch({ trigger: el, start: 'top 55%', end: 'bottom 55%' }, (on) => { if (on && where !== el.dataset.scene) enter(el.dataset.scene); }));
  where ??= 'hero';

  // galeri: scroll turun menjadi perjalanan ke samping
  const track = $('#track'), works = $('.works');
  gsap.matchMedia().add('(min-width: 901px) and (orientation: landscape), (max-height: 520px) and (orientation: landscape)', () => {
    const dist = () => track.scrollWidth - innerWidth;
    const size = () => { works.style.height = dist() + innerHeight + 'px'; }; size();
    ScrollTrigger.addEventListener('refreshInit', size);
    const move = gsap.to(track, { x: () => -dist(), ease: 'none', scrollTrigger: { trigger: works, start: 'top top', end: 'bottom bottom', scrub: still ? true : 0.35, invalidateOnRefresh: true, onUpdate: (s) => progress('works', s.progress) } });
    if (!still) $$('.work').forEach((w) => {
      gsap.fromTo($('.work__title', w), { x: () => innerWidth * 0.16 }, { x: () => -innerWidth * 0.05, ease: 'none', scrollTrigger: { trigger: w, containerAnimation: move, start: 'left right', end: 'right left', scrub: true } });
      gsap.fromTo($('.work__media', w), { clipPath: 'inset(0 0 0 42%)' }, { clipPath: 'inset(0 0 0 0%)', ease: 'none', scrollTrigger: { trigger: w, containerAnimation: move, start: 'left 96%', end: 'left 34%', scrub: true } });
    });
    // fokus papan ketik membawa panelnya ke layar
    const onFocus = (e) => { const w = e.target.closest('.work'); if (!w || !e.target.matches(':focus-visible')) return; const r = w.getBoundingClientRect(); if (r.left > -20 && r.right < innerWidth + 20) return; $('.works__pin').scrollLeft = 0; jump(move.scrollTrigger.start + Math.min(dist(), w.offsetLeft - innerWidth * 0.05)); };
    track.addEventListener('focusin', onFocus);
    return () => { works.style.height = ''; ScrollTrigger.removeEventListener('refreshInit', size); track.removeEventListener('focusin', onFocus); };
  });
  gsap.matchMedia().add(STACK, () => {
    ScrollTrigger.create({ trigger: works, start: 'top bottom', end: 'bottom top', onUpdate: (s) => progress('works', s.progress) });
    if (!still) $$('.work').forEach((w) => gsap.from($('.work__title', w), { x: '18vw', ease: 'none', scrollTrigger: { trigger: w, start: 'top bottom', end: 'top 20%', scrub: true } }));
  });

  // warna navigasi menyesuaikan slab terang
  watch({ trigger: '.process', start: 'top 36px', end: 'bottom 36px' }, (on) => root.classList.toggle('tone-light', on));
  const links = $$('.top__nav a');
  ['about', 'skills', 'works', 'process', 'contact'].forEach((id) => watch({ trigger: '#' + id, start: 'top 50%', end: 'bottom 50%' }, (on) => links.forEach((a) => { if (a.hash === '#' + id) on ? a.setAttribute('aria-current', 'true') : a.removeAttribute('aria-current'); })));

  const fitFoot = () => $$('[data-fit]').forEach((el) => fitWidth(el.firstElementChild, el.clientWidth, { max: Math.min(innerHeight * 0.34, 260) }));
  fitFoot(); fitWord();
  let w0 = innerWidth, h0 = innerHeight, id;
  addEventListener('resize', () => {
    if (innerWidth === w0 && Math.abs(innerHeight - h0) < 130) return; // bilah alamat HP
    clearTimeout(id); id = setTimeout(() => { w0 = innerWidth; h0 = innerHeight; fitFoot(); fitWord(); stage?.resize(); ScrollTrigger.refresh(); }, 160);
  });
  return { start: () => { ready = true; go(where, forms[where]); } };
}

/* ---------- masukan untuk panggung ---------- */
function input() {
  addEventListener('pointermove', (e) => {
    if (e.pointerType === 'touch') return;
    stage?.pointer(e.clientX, e.clientY, 1); glowAt.mx = e.clientX / innerWidth - 0.5; glowAt.my = e.clientY / innerHeight - 0.5; if (!still) moveGlow();
  }, { passive: true });
  document.addEventListener('pointerleave', () => stage?.release());
  addEventListener('touchstart', (e) => { const t = e.touches[0]; stage?.pointer(t.clientX, t.clientY, 0.8); }, { passive: true });
  addEventListener('touchmove', (e) => { const t = e.touches[0]; stage?.pointer(t.clientX, t.clientY, 0.8); }, { passive: true });
  for (const ev of ['touchend', 'touchcancel']) addEventListener(ev, () => stage?.release(), { passive: true });
  addEventListener('click', (e) => { if (!e.target.closest('a,button,dialog') && stage?.overObject(e.clientX, e.clientY)) stage.burst(); });
  $('#burst').addEventListener('click', () => stage?.burst());

  const b = $('#badge'); let held = false;
  b.addEventListener('pointerdown', (e) => { if (!stage) return; held = true; b.setPointerCapture(e.pointerId); stage.grab(e.clientX, e.clientY); });
  b.addEventListener('pointermove', (e) => held && stage.grab(e.clientX, e.clientY));
  for (const ev of ['pointerup', 'pointercancel', 'lostpointercapture']) b.addEventListener(ev, () => { if (held) { held = false; stage?.grab(null); } });

  addEventListener('scroll', () => {
    const d = scrollY - lastY; lastY = scrollY; stage?.scrolled(d);
    if (Math.abs(d) > 4) $('#top-bar').classList.toggle('is-away', d > 0 && scrollY > innerHeight * 0.5 && !root.classList.contains('menu-open'));
  }, { passive: true });
  document.addEventListener('visibilitychange', () => { if (stage) stage.paused = document.hidden; });
}

function interface_() {
  let covered = false;
  const m = menu({ lock, gsap, still }), wipe = shutter(gsap, still);
  const d = detail({ gsap, still, lock, pause: (on) => { covered = on; if (stage) stage.paused = on || document.hidden; } });
  document.addEventListener('click', (e) => {
    const a = e.target.closest('[data-nav]'); if (!a) return;
    e.preventDefault(); m.close();
    const el = $(a.hash); wipe(() => { jump(el.getBoundingClientRect().top + scrollY); history.replaceState(null, '', a.hash === '#home' ? location.pathname + location.search : a.hash); $('#top-bar').classList.remove('is-away'); });
  });
  const qs = $$('[data-quality]'), label = () => qs.forEach((q) => { $('b', q).textContent = QUALITY[choice] || 'Otomatis'; });
  label();
  qs.forEach((q) => q.addEventListener('click', () => {
    const k = Object.keys(QUALITY); choice = k[(k.indexOf(choice) + 1) % k.length]; store.set('sam-quality', choice); label(); if (stage) makeStage();
    live.textContent = `Grafis 3D: ${QUALITY[choice]}`;
  }));
  if (fine && !still) { cursor(gsap, () => stage); magnetic(gsap); if (tier() !== 'low') import('./assets/js/distort.js').then((x) => x.distort(gsap.ticker)); }
  return d;
}

/* ---------- intro ---------- */
async function intro() {
  const a = $('.hero__a'), b = $('.hero__b'), sa = SplitText.create(a, { type: 'chars', aria: 'none' }), sb = SplitText.create(b, { type: 'chars', aria: 'none' });
  for (const el of [a, b]) gsap.set(el, { overflow: 'clip', overflowClipMargin: '.1em' });
  const roles = $$('.hero__role span'), rest = ['.hero__cta', '.hero__hint', '#top-bar'];
  gsap.set([sa.chars, sb.chars], { yPercent: 118 }); gsap.set(roles, { clipPath: 'inset(0 100% 0 0)' }); gsap.set(rest, { opacity: 0 });
  const quick = store.get('sam-seen') === '1' || !stage;
  const tl = gsap.timeline({ paused: true });
  tl.call(() => go('closed'), null, quick ? 0.1 : 0.75)
    .to(sa.chars, { yPercent: 0, duration: 1.1, ease: 'expo.out', stagger: 0.055 }, quick ? 0.45 : 1.75)
    .to(sb.chars, { yPercent: 0, duration: 1.1, ease: 'expo.out', stagger: 0.05 }, '<0.28')
    .call(() => go('hero'), null, '<0.35')
    .to(roles, { clipPath: 'inset(0 0% 0 0)', duration: 0.7, ease: 'steps(12)', stagger: 0.16 }, '<0.2')
    .to(rest, { opacity: 1, duration: 0.6, stagger: 0.08, clearProps: 'opacity' }, '<0.35');
  // siapa pun boleh mempercepat
  const skip = () => tl.timeScale(5), evs = ['pointerdown', 'wheel', 'keydown', 'touchmove'];
  evs.forEach((e) => addEventListener(e, skip, { passive: true, once: true }));
  loader.hide(); tl.play(); store.set('sam-seen', '1');
  await tl; evs.forEach((e) => removeEventListener(e, skip));
}

if (query.has('debug')) window.__sam = { get stage() { return stage; } };

/* ---------- mulai ---------- */
async function start() {
  history.scrollRestoration = 'manual';
  fillContent(); loader.to(12);
  const fonts = Promise.race([Promise.all([document.fonts.load('900 40px Anybody', 'SAM'), document.fonts.load('400 17px "Instrument Sans"', 'SAM')]), wait(3500)]);
  let gl = query.get('gl') !== 'off' && hasGL();
  await fonts; loader.to(34);
  if (gl) {
    try {
      const mod = import('./assets/js/stage.js'); const img = new Image(); img.src = 'assets/img/sam-badge.webp';
      [{ Stage: StageClass }] = await Promise.all([mod, img.decode().then(() => { photo = img; }, () => {})]);
      loader.to(70); makeStage(); await Promise.race([stage.warm(), wait(4000)]);
      gsap.ticker.add((t, dt) => stage?.frame(t, dt / 1000));
      loader.to(92);
    } catch (e) { console.warn('Panggung 3D tidak dimuat, memakai tampilan pengganti.', e); stage = null; gl = false; }
  }
  if (!gl) { root.classList.add('no-gl'); $$('.poster').forEach((i) => { if (i.loading) i.loading = 'eager'; }); }

  input(); const d = interface_(), sec = sections(); split();
  await loader.to(100, 0.45); await wait(still ? 0 : 160);

  const deep = location.hash && !location.hash.startsWith('#proyek-') && location.hash !== '#home' && document.getElementById(location.hash.slice(1));
  ScrollTrigger.refresh();
  if (deep || still || location.hash.startsWith('#proyek-')) {
    if (deep) jump(deep.getBoundingClientRect().top + scrollY);
    sec.start(); loader.hide(); d.fromHash();
  } else {
    lock(true); scrollTo(0, 0); await intro(); lock(false); sec.start();
  }
  root.classList.add('is-ready');
}
start().catch((e) => { console.error(e); $('#loader')?.remove(); lock(false); });
