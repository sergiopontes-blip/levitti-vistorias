// Conferência de Caixinhas – funciona sem internet depois do primeiro acesso
const CACHE = 'caixinhas-v6';
const FILES = ['./', './index.html', './manifest.webmanifest', './icon-192.png', './icon-512.png'];
const LIB = 'https://cdn.jsdelivr.net/npm/@supabase/';
self.addEventListener('install', e => { e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES))); self.skipWaiting(); });
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE).map(k => caches.delete(k)))));
  self.clients.claim();
});
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET') return;
  // biblioteca de sincronização (versão fixa): cache primeiro
  if (e.request.url.startsWith(LIB)) {
    e.respondWith(caches.match(e.request).then(r => r || fetch(e.request).then(n => { const cp = n.clone(); caches.open(CACHE).then(c => c.put(e.request, cp)); return n; })));
    return;
  }
  if (new URL(e.request.url).origin !== location.origin) return;
  // rede primeiro (pega versão nova quando há sinal), cache quando está offline
  e.respondWith(
    fetch(e.request, { cache: 'no-cache' }).then(r => { const cp = r.clone(); caches.open(CACHE).then(c => c.put(e.request, cp)); return r; })
      .catch(() => caches.match(e.request, { ignoreSearch: true }).then(r => r || caches.match('./index.html')))
  );
});
