// Deen Audio service worker: makes the installed web app open offline.
//
// tool/web_precache.py (run by tool/build_web.sh) rewrites the two lines
// marked @@ below and stamps the same build id into index.html (as
// committed, the list is empty and the worker does nothing, which is what
// `flutter run -d chrome` wants). PRECACHE maps each file of the build (path
// relative to this script) to [content hash, eager, versioned]: eager files
// are fetched at install; the others (the two renderer variants, of which a
// browser uses one) are kept once the page reports having loaded them, or on
// first use. Versioned files are the ones the page asks for as
// `file?v=<hash>`.
//
// One rule decides what a page is given: the release of the index.html it
// was opened with.
//
// - index.html: network first, so a new release is picked up when online;
//   the cached copy offline or when the network is slow.
// - a page of this release: every precached file from the cache.
// - a page of any other release (a deploy happened and this worker is still
//   in charge until the user takes the update): nothing from this cache.
//   Its files come from that release's own cache once its worker has
//   installed, else from the network. Which page is which is remembered in
//   the cache, because a worker is stopped whenever it is idle.
// - a request that names another build (`?v=` differs from the hash here)
//   is left to the browser.
// - anything else is left alone: cross-origin requests (recitation audio,
//   APIs, sync), Range requests and non-GET requests never touch the cache.
//
// A new version installs in the background and waits; the app shows "Update
// ready" and calls skipWaiting through a message, or the new version simply
// takes over the next time the app is opened.
'use strict';

const VERSION = 'dev'; // @@BUILD_ID@@
const PRECACHE = {}; // @@PRECACHE@@

const PREFIX = 'deen-audio-';
const CACHE = PREFIX + VERSION;
const NETWORK_TIMEOUT_MS = 4000;
/// The renderer: tool/build_web.sh names its folder after the engine revision.
const PINNED_FOLDER = /^canvaskit-[0-9a-f]+\//;

const scope = new URL('./', self.location.href);

/// Path of [url] relative to the app's folder, or null if outside it.
function pathOf(url) {
  if (url.origin !== scope.origin || !url.pathname.startsWith(scope.pathname)) return null;
  const path = url.pathname.slice(scope.pathname.length);
  return path === '' ? 'index.html' : path;
}

/// Cache key: the file at one exact content hash.
const keyOf = (path) => new Request(new URL(path + '?h=' + PRECACHE[path][0], scope).href);

/// The URL to download [path] from, and how far to trust the HTTP cache.
/// A versioned file has its hash in the URL (the same URL the page uses, so
/// the copy the page just loaded is reused); any other is revalidated, which
/// costs a 304 when the page has just loaded it.
const urlOf = (path) =>
  new URL(PRECACHE[path][2] ? path + '?v=' + PRECACHE[path][0] : path, scope).href;
const modeOf = (path) => (PRECACHE[path][2] ? 'default' : 'no-cache');

async function store(cache, path) {
  const key = keyOf(path);
  if (await cache.match(key)) return;
  // Unchanged since an earlier version: reuse its copy instead of the network.
  const old = await caches.match(key);
  if (old) return cache.put(key, old);
  const response = await fetch(urlOf(path), { cache: modeOf(path) });
  if (!response.ok) throw new Error(path + ': HTTP ' + response.status);
  await cache.put(key, response);
}

self.addEventListener('install', (event) => {
  event.waitUntil(
    (async () => {
      const cache = await caches.open(CACHE);
      const eager = Object.keys(PRECACHE).filter((path) => PRECACHE[path][1]);
      await Promise.all(eager.map((path) => store(cache, path)));
      // The renderer this browser already has, if this release still uses
      // it: carried over, so an update does not download it again.
      for (const path of Object.keys(PRECACHE).filter((p) => !PRECACHE[p][1])) {
        const kept = await caches.match(keyOf(path));
        if (kept) await cache.put(keyOf(path), kept);
      }
      // First install: nothing older is running, take over straight away.
      if (!self.registration.active) await self.skipWaiting();
    })(),
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    (async () => {
      const names = await caches.keys();
      await Promise.all(
        names.filter((n) => n.startsWith(PREFIX) && n !== CACHE).map((n) => caches.delete(n)),
      );
      await self.clients.claim();
    })(),
  );
});

self.addEventListener('message', (event) => {
  const data = event.data || {};
  if (data.type === 'SKIP_WAITING') {
    self.skipWaiting();
  } else if (data.type === 'WARM' && Array.isArray(data.urls)) {
    event.waitUntil(
      (async () => {
        // Only what a page of this release loaded belongs in this cache.
        if ((await buildOf(event.source && event.source.id)) !== VERSION) return;
        const cache = await caches.open(CACHE);
        for (const href of data.urls) {
          const path = pathOf(new URL(href, scope));
          if (path && PRECACHE[path]) await store(cache, path).catch(() => {});
        }
      })(),
    );
  }
});

// ── Which release a page belongs to ─────────────────────────────────────────

const BUILD_MARK = /<meta name="deen-build" content="([^"]*)"/;
/// For a browser that does not say which page a navigation opens: the page
/// opened last speaks for all.
const ANY = '*';
/// Client id -> build id, as far as this run of the worker has learnt.
const pages = new Map();
const markOf = (clientId) => new Request(new URL('__page/' + clientId, scope).href);

/// Records that the page [clientId] runs [build]. Kept in the cache when it
/// is not this release, so the answer survives the worker being stopped.
async function remember(clientId, build) {
  const id = clientId || ANY;
  pages.set(id, build);
  const cache = await caches.open(CACHE);
  if (build === VERSION) await cache.delete(markOf(id));
  else await cache.put(markOf(id), new Response(build));
}

/// The build of the page [clientId]; this release unless recorded otherwise
/// (a page that was open before this worker took charge loaded it).
async function buildOf(clientId) {
  const ids = clientId ? [clientId, ANY] : [ANY];
  for (const id of ids) if (pages.has(id)) return pages.get(id);
  const cache = await caches.open(CACHE);
  for (const id of ids) {
    const mark = await cache.match(markOf(id));
    if (mark) {
      pages.set(id, await mark.text());
      return pages.get(id);
    }
  }
  if (clientId) pages.set(clientId, VERSION);
  return VERSION;
}

// ── Answers ─────────────────────────────────────────────────────────────────

/// index.html from the network, or the cached copy when that fails, is not
/// OK, or takes too long.
async function networkFirst(request) {
  const cache = await caches.open(CACHE);
  const cached = await cache.match(keyOf('index.html'));
  try {
    const controller = new AbortController();
    const timer = cached && setTimeout(() => controller.abort(), NETWORK_TIMEOUT_MS);
    const response = await fetch(request.url, { cache: 'no-cache', signal: controller.signal });
    clearTimeout(timer);
    if (response.ok) return response;
    return cached || response;
  } catch (e) {
    if (cached) return cached;
    throw e;
  }
}

/// Opens a page: serves index.html and notes which release it is, before
/// the page can ask for anything else.
async function openPage(event) {
  const response = await networkFirst(event.request);
  let build = '';
  if (response.ok) {
    const mark = BUILD_MARK.exec(await response.clone().text());
    if (mark) build = mark[1];
  }
  // No mark (a release this worker cannot read): not ours either.
  await remember(event.resultingClientId, build);
  return response;
}

async function cacheFirst(path) {
  const cache = await caches.open(CACHE);
  const key = keyOf(path);
  const cached = await cache.match(key);
  if (cached) return cached;
  const response = await fetch(urlOf(path), { cache: modeOf(path) });
  if (response.ok) await cache.put(key, response.clone()).catch(() => {});
  return response;
}

/// A file for a page of another release: from that release's cache (its
/// worker fills it while waiting to take over), else from the network,
/// revalidated. Never from this worker's cache and never into it.
async function fromRelease(build, request) {
  if (build && (await caches.has(PREFIX + build))) {
    const theirs = await caches.open(PREFIX + build);
    const cached = await theirs.match(request.url, { ignoreSearch: true });
    if (cached) return cached;
  }
  return fetch(request.url, { cache: 'no-cache' });
}

async function respond(event, path, pinned) {
  if (path === 'index.html') {
    return event.request.mode === 'navigate' ? openPage(event) : networkFirst(event.request);
  }
  // A file asked for by this release's hash, or from a folder named after
  // the engine revision, is the same file in any release.
  if (pinned || PINNED_FOLDER.test(path)) return cacheFirst(path);
  const build = await buildOf(event.clientId);
  return build === VERSION ? cacheFirst(path) : fromRelease(build, event.request);
}

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET' || request.headers.has('range')) return;
  const url = new URL(request.url);
  const path = pathOf(url);
  if (path === null || !PRECACHE[path]) return;
  const wanted = url.searchParams.get('v');
  if (wanted !== null && wanted !== PRECACHE[path][0]) return;
  event.respondWith(respond(event, path, wanted !== null));
});
