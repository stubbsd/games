const CACHE = "dead-zero-v2";
const ART = "https://media.githubusercontent.com/media/stubbsd/dead-zero/main/assets/";
const ICONS = "https://raw.githubusercontent.com/stubbsd/dead-zero/main/icons/";
const ASSETS = [
  "./",
  "./index.html",
  "./manifest.webmanifest",
  "https://raw.githubusercontent.com/stubbsd/dead-zero/main/game.js",
  ART + "street.jpg",
  ART + "shambler.png",
  ART + "runner.png",
  ART + "brute.png",
  ART + "blood.png",
  ICONS + "icon-192.png",
  ICONS + "icon-512.png",
  ICONS + "icon-maskable-512.png",
  ICONS + "apple-touch-icon.png",
];

self.addEventListener("install", (event) => {
  event.waitUntil(caches.open(CACHE).then((cache) => cache.addAll(ASSETS)).then(() => self.skipWaiting()));
});

self.addEventListener("activate", (event) => {
  event.waitUntil(
    caches.keys().then((keys) => Promise.all(keys.filter((key) => key !== CACHE).map((key) => caches.delete(key)))).then(() => self.clients.claim()),
  );
});

self.addEventListener("fetch", (event) => {
  const request = event.request;
  if (request.method !== "GET") return;
  event.respondWith(
    caches.match(request).then((cached) => {
      const fetched = fetch(request)
        .then((response) => {
          if (response && response.ok) {
            const copy = response.clone();
            caches.open(CACHE).then((cache) => cache.put(request, copy));
          }
          return response;
        })
        .catch(() => cached);
      return cached || fetched;
    }),
  );
});
