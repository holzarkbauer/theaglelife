// Service worker: instalar la app y usarla sin internet (app, Biblia y libros descargados).
const V = "eagle-v63";                 // la app (se renueva en cada versión)
const BIBLIA = "eagle-biblia";         // Biblia: se conserva entre versiones
const LIBROS = "eagle-libros";         // libros guardados para leer sin internet: se conservan
const MEDIOS = "eagle-medios";         // sonidos y videos que el usuario eligió guardar: se conservan
const isMedia = u => /\/(sonidos|fondos)\//.test(u.pathname) || /\.(mp3|m4a|ogg|wav|aac|mp4|webm)$/i.test(u.pathname);
async function fromMedia(req) {               // si está guardado, sale del celular (con soporte de rangos para audio/video)
  let r = null;
  try { r = await (await caches.open(MEDIOS)).match(req.url, { ignoreSearch: true, ignoreVary: true }); } catch (e) {}
  if (!r) return fetch(req);
  const range = req.headers.get("range");
  if (!range || r.type === "opaque") return r;
  const buf = await r.arrayBuffer(), L = buf.byteLength, m = /bytes=(\d*)-(\d*)/.exec(range) || [];
  let s = m[1] ? +m[1] : 0, en = m[2] ? Math.min(+m[2], L - 1) : L - 1;
  if (!m[1] && m[2]) { s = Math.max(0, L - +m[2]); en = L - 1; }
  return new Response(buf.slice(s, en + 1), { status: 206, headers: { "Content-Type": r.headers.get("Content-Type") || "application/octet-stream", "Content-Range": "bytes " + s + "-" + en + "/" + L, "Content-Length": String(en - s + 1), "Accept-Ranges": "bytes" } });
}
self.addEventListener("install", e => e.waitUntil(
  caches.open(V).then(c => Promise.allSettled(["./", "index.html", "config.js", "supabase.js", "manifest.webmanifest", "fonts/poppins-400.woff2", "fonts/poppins-500.woff2", "fonts/poppins-600.woff2", "fonts/poppins-700.woff2", "fonts/bebas-neue-400.woff2"].map(u => c.add(new Request(u, { cache: "reload" })))).then(r => { const bad = r.filter(x => x.status === "rejected").length; if (bad) console.warn("[sw] no se guardaron " + bad + " archivos para usar sin internet"); })).then(() => self.skipWaiting())));
self.addEventListener("activate", e => e.waitUntil(
  caches.keys().then(ks => Promise.all(ks.filter(k => k.startsWith("eagle-v") && k !== V || k.startsWith("semillas")).map(k => caches.delete(k)))).then(() => self.clients.claim())));
self.addEventListener("fetch", e => {
  const u = new URL(e.request.url);
  if (e.request.method !== "GET") return;
  if (isMedia(u)) { e.respondWith(fromMedia(e.request)); return; }   // audio y video: guardado o en streaming
  if (u.origin !== location.origin) return;
  if (u.pathname.includes("/biblia/")) {            // la Biblia: primero caché (y queda guardada)
    e.respondWith(caches.open(BIBLIA).then(c => c.match(e.request).then(r => r || fetch(e.request).then(res => { if (res.ok) c.put(e.request, res.clone()); return res; }))));
    return;
  }
  e.respondWith(fetch(e.request).then(res => {      // la app: primero red (siempre la versión nueva); sin internet, la guardada
    if (res.ok) { const cl = res.clone(); caches.open(V).then(c => c.put(e.request, cl)); }
    return res;
  }).catch(() => caches.match(e.request, { ignoreSearch: true }).then(r => r || (e.request.mode === "navigate" ? caches.match("index.html") : undefined))));
});
