// Keeps your lists and tawaf mode usable with weak or no signal.
// Pages: try the network first, fall back to the last saved copy.
// Assets (CSS/JS): use the saved copy, they're fingerprinted.
const CACHE = "dua-list-v1"

self.addEventListener("install", (event) => {
  self.skipWaiting()
  // Save the duas guide up front so it opens in the Haram without signal
  event.waitUntil(caches.open(CACHE).then(c => c.addAll(["/guide", "/counter"])).catch(() => {}))
})

self.addEventListener("activate", (event) => {
  event.waitUntil(
    caches.keys()
      .then(keys => Promise.all(keys.filter(k => k !== CACHE).map(k => caches.delete(k))))
      .then(() => self.clients.claim())
  )
})

self.addEventListener("fetch", (event) => {
  const req = event.request
  if (req.method !== "GET") return
  const url = new URL(req.url)
  if (url.origin !== location.origin) return

  if (url.pathname.startsWith("/assets/")) {
    event.respondWith(
      caches.match(req).then(hit => hit || fetch(req).then(res => {
        const copy = res.clone()
        caches.open(CACHE).then(c => c.put(req, copy))
        return res
      }))
    )
    return
  }

  // Only cache the pilgrim pages that matter offline: lists, tawaf mode, the duas guide
  if (req.mode === "navigate" && (url.pathname.startsWith("/lists") || url.pathname === "/guide" || url.pathname === "/counter")) {
    event.respondWith(
      fetch(req).then(res => {
        if (res.ok) {
          const copy = res.clone()
          caches.open(CACHE).then(c => c.put(req, copy))
        }
        return res
      }).catch(() => caches.match(req).then(hit => hit || new Response(
        "<h1 style='font-family:sans-serif;padding:2rem'>You're offline</h1><p style='font-family:sans-serif;padding:0 2rem'>Open tawaf mode once while you have signal and it will work offline after that.</p>",
        { headers: { "Content-Type": "text/html" } }
      )))
    )
  }
})
