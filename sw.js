// Destiny Helper offline support. Change VERSION whenever you upload a new index.html.
const VERSION = "dh-sb22-delete-notif";
const CORE = ["./", "./index.html", "./manifest.webmanifest", "./icon-192.png", "./icon-512.png"];

self.addEventListener("install", (e) => {
  e.waitUntil(caches.open(VERSION).then((c) => c.addAll(CORE)).then(() => self.skipWaiting()));
});

self.addEventListener("activate", (e) => {
  e.waitUntil(
    caches.keys().then((keys) => Promise.all(keys.filter((k) => k !== VERSION).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

function timeout(ms) { return new Promise((_, rej) => setTimeout(() => rej(new Error("timeout")), ms)); }

async function networkFirst(req) {
  const cache = await caches.open(VERSION);
  const cached = await cache.match(req, { ignoreSearch: true });
  // Return the already cached app immediately; refresh it in the background.
  if (cached) {
    fetch(req).then(res => { if (res && res.ok) cache.put(req, res.clone()); }).catch(() => {});
    return cached;
  }
  try {
    const res = await Promise.race([fetch(req), timeout(3500)]);
    if (res && res.ok) cache.put(req, res.clone());
    return res;
  } catch {
    return (await cache.match("./index.html")) || Response.error();
  }
}

async function cacheFirst(req) {
  const cache = await caches.open(VERSION);
  const hit = await cache.match(req);
  if (hit) return hit;
  const res = await fetch(req);
  if (res && (res.ok || res.type === "opaque")) cache.put(req, res.clone());
  return res;
}

self.addEventListener("fetch", (e) => {
  const req = e.request;
  if (req.method !== "GET") return;
  const url = new URL(req.url);
  // Supabase client code (esm.sh): store on first online visit so the app can start offline
  if (url.hostname === "esm.sh") { e.respondWith(cacheFirst(req)); return; }
  // Live database traffic: never touch
  if (url.origin !== location.origin) return;
  // The app itself
  e.respondWith(networkFirst(req));
});


// Display server-originated Web Push notifications when the app is in the background.
self.addEventListener("push", (event) => {
  let data = {};
  try { data = event.data ? event.data.json() : {}; } catch { data = { body: event.data?.text() || "" }; }
  const title = data.title || "Destiny Helper";
  const options = {
    body: data.body || data.text || "You have a new notification.",
    icon: "./icon-192.png",
    badge: "./icon-192.png",
    data: data.data || data.target || {},
    tag: data.tag || "destiny-helper"
  };
  event.waitUntil(self.registration.showNotification(title, options));
});

self.addEventListener("notificationclick", (event) => {
  event.notification.close();
  const target = event.notification.data || {};
  event.waitUntil((async () => {
    const windows = await self.clients.matchAll({ type: "window", includeUncontrolled: true });
    for (const client of windows) {
      if ("focus" in client) {
        await client.focus();
        if (target.view) client.postMessage({ type: "DH_NOTIFICATION_CLICK", target });
        return;
      }
    }
    const url = new URL("./", self.location.origin);
    if (target.view) url.hash = target.view;
    url.searchParams.set("dhNotification", JSON.stringify(target));
    await self.clients.openWindow(url.toString());
  })());
});
