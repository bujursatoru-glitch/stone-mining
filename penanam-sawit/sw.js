// Menyimpan berkas permainan supaya bisa dimainkan tanpa internet setelah kunjungan pertama.
const VERSI = 'sawit-a05763cc44';
const BERKAS = ['./', 'index.html', 'index.js', 'index.pck', 'index.wasm.gz', 'index.icon.png', 'index.apple-touch-icon.png', 'index.audio.worklet.js', 'index.audio.position.worklet.js', 'manifest.json'];

self.addEventListener('install', (e) => {
	e.waitUntil(caches.open(VERSI).then((c) => c.addAll(BERKAS)).then(() => self.skipWaiting()));
});
self.addEventListener('activate', (e) => {
	e.waitUntil(caches.keys().then((k) => Promise.all(k.filter((n) => n.startsWith('sawit-') && n !== VERSI).map((n) => caches.delete(n)))).then(() => self.clients.claim()));
});
self.addEventListener('fetch', (e) => {
	if (e.request.method !== 'GET' || !e.request.url.startsWith(self.registration.scope)) return;
	e.respondWith(caches.open(VERSI).then((c) => c.match(e.request, { ignoreSearch: true }).then((r) => r || fetch(e.request))));
});
