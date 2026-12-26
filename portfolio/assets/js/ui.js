// Antarmuka: kursor, tombol magnetik, tirai piksel, menu, detail proyek, kontak.
import { ICONS, svg } from './shapes.js';
import { CONTACT, PROJECTS, SKILL_LEVEL } from '../../config.js';

const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
export { $, $$ };

export function fillContent() {
  $$('[data-icon]').forEach((el) => { el.innerHTML = svg(ICONS[el.dataset.icon]); });
  $('#year').textContent = new Date().getFullYear();

  const show = {
    email: (v) => ['mailto:' + v, v],
    whatsapp: (v) => ['https://wa.me/' + v.replace(/\D/g, ''), '+' + v.replace(/\D/g, '')],
  };
  $$('[data-contact]').forEach((a) => {
    const v = (CONTACT[a.dataset.contact] || '').trim(), out = $('span', a);
    if (!v) { out.textContent = 'Segera ditambahkan'; a.closest('[data-optional]')?.remove(); return; }
    const [href, text] = (show[a.dataset.contact] || ((u) => [u, u.replace(/^https?:\/\/(www\.)?/, '').replace(/\/$/, '')]))(v);
    a.href = href; out.textContent = text;
    if (href.startsWith('http')) { a.target = '_blank'; a.rel = 'noopener'; }
  });

  $$('[data-skill]').forEach((li) => {
    const v = SKILL_LEVEL[li.dataset.skill];
    if (typeof v !== 'number') return;
    const bar = document.createElement('span'); bar.className = 'level'; bar.style.setProperty('--v', Math.max(0, Math.min(100, v)) + '%'); bar.innerHTML = '<i></i>';
    bar.setAttribute('role', 'img'); bar.setAttribute('aria-label', `${v} dari 100`); $('p', li).append(bar);
  });
}

/* ---------- lebar huruf mengisi lebar wadah lewat sumbu wdth ---------- */
export function fitWidth(el, box, { max = 1e4, min = 50, wide = 150 } = {}) {
  const probe = 100; el.style.fontSize = probe + 'px';
  el.style.fontStretch = wide + '%'; const w1 = el.getBoundingClientRect().width;
  el.style.fontStretch = min + '%'; const w0 = el.getBoundingClientRect().width;
  let size = max, need = box / size * probe, st;
  if (need < w0) { size = box / w0 * probe; st = min; } else st = Math.min(wide, min + (need - w0) / (w1 - w0) * (wide - min));
  el.style.fontStretch = st + '%'; el.style.fontSize = size + 'px';
  const k = box / el.getBoundingClientRect().width; if (k < 1) el.style.fontSize = size * k + 'px';
}

/* ---------- kursor ---------- */
export function cursor(gsap, stage) {
  const el = $('#cursor'), label = $('b', el), x = gsap.quickTo(el, 'x', { duration: 0.22, ease: 'power3' }), y = gsap.quickTo(el, 'y', { duration: 0.22, ease: 'power3' });
  let shown = false;
  const set = (t, px, py) => {
    const tag = t.closest?.('[data-cursor]'), link = t.closest?.('a[href],button');
    const text = tag?.dataset.cursor || (!link && stage()?.overObject(px, py) ? 'Tekan' : '');
    el.classList.toggle('is-label', !!text); el.classList.toggle('is-link', !text && !!link); if (text) label.textContent = text;
  };
  addEventListener('pointermove', (e) => {
    if (e.pointerType !== 'mouse') return;
    if (!shown) { shown = true; document.documentElement.classList.add('has-cursor'); gsap.set(el, { x: e.clientX, y: e.clientY }); }
    x(e.clientX); y(e.clientY); set(e.target, e.clientX, e.clientY);
  }, { passive: true });
}

export function magnetic(gsap) {
  $$('[data-magnetic]').forEach((el) => {
    const inner = $('span', el), x = gsap.quickTo(el, 'x', { duration: 0.5, ease: 'power3' }), y = gsap.quickTo(el, 'y', { duration: 0.5, ease: 'power3' });
    const ix = inner && gsap.quickTo(inner, 'x', { duration: 0.6, ease: 'power3' }), iy = inner && gsap.quickTo(inner, 'y', { duration: 0.6, ease: 'power3' });
    let b;
    el.addEventListener('pointerenter', () => { b = el.getBoundingClientRect(); });
    el.addEventListener('pointermove', (e) => { if (e.pointerType !== 'mouse' || !b) return; const dx = e.clientX - b.left - b.width / 2, dy = e.clientY - b.top - b.height / 2; x(dx * 0.28); y(dy * 0.42); ix?.(dx * 0.12); iy?.(dy * 0.16); });
    el.addEventListener('pointerleave', () => { x(0); y(0); ix?.(0); iy?.(0); });
  });
}

/* ---------- tirai piksel untuk pindah bagian ---------- */
export function shutter(gsap, still) {
  const el = $('#shutter'); let busy = false;
  return async (work) => {
    if (busy) return; if (still) { work(); return; }
    busy = true;
    const c = innerWidth > innerHeight ? 10 : 5, r = Math.round(c * innerHeight / innerWidth);
    el.style.setProperty('--c', c); el.style.setProperty('--r', r);
    if (el.childElementCount !== c * r) el.replaceChildren(...Array.from({ length: c * r }, () => document.createElement('i')));
    el.style.display = 'grid';
    const stagger = (from) => ({ grid: [r, c], from, amount: 0.34 });
    try {
      await gsap.fromTo(el.children, { scale: 0 }, { scale: 1.02, duration: 0.26, ease: 'steps(5)', stagger: stagger('start') });
      await work();
      await new Promise((ok) => requestAnimationFrame(() => requestAnimationFrame(ok)));
      await gsap.to(el.children, { scale: 0, duration: 0.3, ease: 'steps(5)', stagger: stagger('end') });
    } finally { el.style.display = 'none'; busy = false; }
  };
}

/* ---------- menu HP ---------- */
export function menu({ lock, gsap, still }) {
  const m = $('#menu'), b = $('#menu-open'), root = document.documentElement, rest = [$('#main')];
  const set = (open) => {
    if (open === !m.hidden) return;
    b.setAttribute('aria-expanded', open); $('span', b).textContent = open ? 'Tutup' : 'Menu'; root.classList.toggle('menu-open', open); lock(open); rest.forEach((x) => { x.inert = open; });
    if (open) {
      m.hidden = false;
      if (!still) { gsap.fromTo(m, { clipPath: 'inset(0 0 100% 0)' }, { clipPath: 'inset(0 0 0% 0)', duration: 0.5, ease: 'steps(9)' }); gsap.from($$('nav a', m), { yPercent: 60, opacity: 0, duration: 0.55, stagger: 0.05, delay: 0.16, ease: 'power3.out' }); }
      $('a', m).focus({ preventScroll: true });
    } else if (still) m.hidden = true;
    else gsap.to(m, { clipPath: 'inset(0 0 100% 0)', duration: 0.34, ease: 'steps(7)', onComplete: () => { m.hidden = true; } });
  };
  b.addEventListener('click', () => set(m.hidden));
  addEventListener('keydown', (e) => { if (e.key === 'Escape' && !m.hidden) { set(false); b.focus(); } });
  return { close: () => set(false) };
}

/* ---------- detail proyek ---------- */
export function detail({ gsap, still, lock, pause }) {
  const d = $('#detail'), arts = $$('.work'), ids = arts.map((a) => a.dataset.project), prefix = '#proyek-';
  let current = null, pushed = false;
  const fill = (id) => {
    const a = arts[ids.indexOf(id)], img = $('.work__media img', a), out = $('#detail-img');
    out.src = img.currentSrc || img.src; out.alt = img.alt;
    $('#detail-title').textContent = $('.work__title', a).textContent.replace(/\s+/g, ' ').replace('- ', '-').trim();
    $('#detail-desc').textContent = $('.work__desc', a).textContent; $('#detail-tech').textContent = $('.work__tech span', a).textContent;
    $('#detail-more').replaceChildren($('template', a).content.cloneNode(true));
    const url = PROJECTS[id], slot = $('#detail-link'); slot.replaceChildren();
    if (url) { const l = document.createElement('a'); l.className = 'btn'; l.href = url; l.target = '_blank'; l.rel = 'noopener'; l.innerHTML = '<span>Mainkan game</span>'; slot.append(l); }
    else { const s = document.createElement('span'); s.className = 'soon'; s.textContent = 'Tautan game segera ditambahkan'; slot.append(s); }
    const next = arts[(ids.indexOf(id) + 1) % arts.length]; $('#detail-next b').textContent = $('.work__title', next).textContent.replace(/\s+/g, ' ').replace('- ', '-').trim();
    current = id; d.scrollTop = 0;
  };
  const enter = () => { if (still) return; gsap.fromTo('.detail__body > *, .detail__next', { y: 60, opacity: 0 }, { y: 0, opacity: 1, duration: 0.8, stagger: 0.07, ease: 'power3.out', clearProps: 'transform,opacity' }); };
  const show = () => { if (!d.open) d.showModal(); lock(true); pause(true); $('#detail-close').focus({ preventScroll: true }); };

  const open = async (id, from) => {
    if (!ids.includes(id) || (d.open && current === id)) return;
    const media = from && $('.work__media', arts[ids.indexOf(id)]), b = media?.getBoundingClientRect();
    fill(id);
    if (still || !b || b.width === 0 || d.open) { show(); enter(); return; }
    // gambar terbang dari galeri ke sampul detail
    lock(true);
    const fly = document.createElement('div'); fly.className = 'fly'; fly.append($('img', media).cloneNode()); document.body.append(fly);
    const h = Math.min(innerHeight * 0.74, innerWidth * 0.625);
    gsap.set(fly, { left: b.left, top: b.top, width: b.width, height: b.height });
    await gsap.to(fly, { left: 0, top: 0, width: innerWidth, height: h, duration: 0.72, ease: 'expo.inOut' });
    show(); fly.remove(); enter();
  };
  const close = () => { if (!d.open) return; d.close(); };
  d.addEventListener('close', () => {
    const last = current; current = null; lock(false); pause(false);
    if (location.hash.startsWith(prefix)) { if (pushed) history.back(); else history.replaceState(null, '', location.pathname + location.search); }
    pushed = false; $(`.btn[data-open="${last}"]`)?.focus({ preventScroll: true });
  });
  $('#detail-close').addEventListener('click', close);
  $('#detail-next').addEventListener('click', () => { const id = ids[(ids.indexOf(current) + 1) % ids.length]; history.replaceState(null, '', prefix + id); fill(id); enter(); });
  document.addEventListener('click', (e) => {
    const a = e.target.closest('[data-open]'); if (!a || e.metaKey || e.ctrlKey || e.shiftKey) return;
    e.preventDefault(); history.replaceState(null, '', location.pathname + location.search); // tanpa jangkar, supaya tombol kembali tidak menggeser halaman
    history.pushState(null, '', prefix + a.dataset.open); pushed = true; open(a.dataset.open, a);
  });
  addEventListener('popstate', () => { if (location.hash.startsWith(prefix)) open(location.hash.slice(prefix.length)); else if (d.open) { pushed = false; close(); } });
  return { fromHash: () => location.hash.startsWith(prefix) && open(location.hash.slice(prefix.length)) };
}
