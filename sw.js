// Online kommt immer die neueste Version von GitHub, offline die zuletzt gespeicherte.
const CACHE = 'dur-moll-trainer';
const FILES = ['./', 'manifest.webmanifest', 'icons/192.png', 'icons/512.png'];
self.addEventListener('install', e => e.waitUntil(
  caches.open(CACHE).then(c => c.addAll(FILES.map(f => new Request(f, { cache: 'reload' })))).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(self.clients.claim()));
self.addEventListener('fetch', e => {
  const r = e.request, u = new URL(r.url);
  const own = u.href.startsWith(self.registration.scope), font = /^fonts\.(googleapis|gstatic)\.com$/.test(u.hostname);
  if (r.method !== 'GET' || !(own || font)) return;
  e.respondWith((async () => {
    const c = await caches.open(CACHE), old = await c.match(r, { ignoreSearch: own });
    if (font && old) return old;
    const net = fetch(own ? new Request(r.url, { cache: 'no-cache' }) : r).then(async a => {
      if (a.ok || a.type === 'opaque') await c.put(r, a.clone());
      return a.ok || !old ? a : old;
    });
    if (!old) return net;
    e.waitUntil(net.catch(() => {}));
    // Bei langsamem Netz nach 3 Sekunden die gespeicherte Version zeigen
    return Promise.race([net.catch(() => old), new Promise(f => setTimeout(() => f(old), 3000))]);
  })());
});
