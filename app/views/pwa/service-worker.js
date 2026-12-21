// Keeps the last synced Shopping List on the phone, read-only, for the market,
// where there may be no signal or the server at home may be off (ADR 0001).
// Every other screen shows the offline page instead.
//
// It also shows the weekly Market Reminder that the server pushes, and opens
// the Shopping List when the notification is tapped.
//
// The cache holds the two pages and the files they use (styles, scripts and
// product pictures). The list is refreshed whenever it is opened online and
// after every change made online, since a Restock or a Consumption can change
// its Suggested Items too.

const CACHE = "despensa"
const LIST = "/shopping_list"
const OFFLINE = "/offline"
const PAGES = [ LIST, OFFLINE ]

// Tailscale answers with these when it reaches the PC but the app is down.
const GATEWAY_ERRORS = [ 502, 503, 504 ]

self.addEventListener("install", (event) => {
  event.waitUntil(Promise.all(PAGES.map(refresh)).then(() => self.skipWaiting()))
})

self.addEventListener("activate", (event) => {
  event.waitUntil(self.clients.claim())
})

self.addEventListener("fetch", (event) => {
  const { request } = event
  const url = new URL(request.url)
  if (url.origin !== self.location.origin) return

  if (request.method !== "GET") {
    const response = fetch(request)
    event.respondWith(response)
    event.waitUntil(response.then(() => refresh(LIST), () => {}))
  } else if (isPage(request)) {
    event.respondWith(page(request, url))
  } else if (url.pathname.startsWith("/assets/")) {
    event.respondWith(caches.match(request).then((cached) => cached || fetch(request)))
  } else {
    event.respondWith(fetch(request).catch(() => caches.match(request).then((cached) => cached || Response.error())))
  }
})

self.addEventListener("push", (event) => {
  const { title, body, url } = event.data.json()
  event.waitUntil(self.registration.showNotification(title, {
    body,
    icon: "/icon-192.png",
    lang: "pt-BR",
    tag: "market-reminder",
    data: { url }
  }))
})

self.addEventListener("notificationclick", (event) => {
  event.notification.close()
  event.waitUntil(openPage(event.notification.data.url))
})

// Reuses an open window of the app when there is one.
async function openPage(path) {
  const url = new URL(path, self.location.origin).href
  const windows = await self.clients.matchAll({ type: "window", includeUncontrolled: true })
  const open = windows.find((client) => new URL(client.url).origin === self.location.origin)
  if (!open) return self.clients.openWindow(url)

  await open.focus()
  return open.navigate(url)
}

// Turbo fetches pages instead of navigating, so a page is anything that asks
// for HTML.
function isPage(request) {
  return request.mode === "navigate" || (request.headers.get("Accept") || "").includes("text/html")
}

async function page(request, url) {
  try {
    const response = await fetch(request)
    if (GATEWAY_ERRORS.includes(response.status)) throw new Error(`Gateway error ${response.status}`)
    if (url.pathname === LIST && url.search === "" && response.ok) await store(LIST, response.clone())
    return response
  } catch {
    const cached = (url.pathname === LIST && await cachedPage(LIST)) || await cachedPage(OFFLINE)
    return cached || Response.error()
  }
}

async function refresh(path) {
  try {
    const response = await fetch(path, { headers: { Accept: "text/html" } })
    if (response.ok) await store(path, response)
  } catch {
    // Offline: keep the copy we have.
  }
}

// Saves a page with the files it uses, and forgets files no saved page uses
// anymore, such as the styles of an older version of the app.
async function store(path, response) {
  const cache = await caches.open(CACHE)
  const html = await response.text()
  await cache.put(path, new Response(html, { headers: { "Content-Type": "text/html; charset=utf-8" } }))

  const used = new Set(PAGES)
  for (const pagePath of PAGES) {
    const saved = pagePath === path ? html : await (await cache.match(pagePath))?.text()
    for (const file of filesUsedBy(saved || "")) used.add(file)
  }

  const saved = new Set((await cache.keys()).map((request) => new URL(request.url).pathname + new URL(request.url).search))
  await Promise.all([ ...used ].filter((file) => !saved.has(file)).map((file) => cache.add(file).catch(() => {})))
  await Promise.all([ ...saved ].filter((file) => !used.has(file)).map((file) => cache.delete(file)))
}

// Styles, scripts (also those listed in the import map) and product pictures.
function filesUsedBy(html) {
  const files = html.matchAll(/["'](\/(?:assets|rails\/active_storage)\/[^"']+)["']/g)
  return [ ...files ].map(([ , file ]) => file.replaceAll("&amp;", "&"))
}

// A saved page, marked so it shows as read-only with its offline notice.
async function cachedPage(path) {
  const cached = await caches.match(path)
  if (!cached) return null

  const html = (await cached.text()).replace("<body", "<body data-offline")
  return new Response(html, { headers: cached.headers })
}
