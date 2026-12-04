// Deen Audio service worker: makes the installed web app open offline.
//
// tool/build_web.sh rewrites the two lines marked @@ below (as committed, the
// list is empty and the worker does nothing, which is what `flutter run -d
// chrome` wants). PRECACHE maps each
// file of the build (path relative to this script) to [content hash, eager,
// versioned]: eager files are fetched at install; the others (the two
// renderer variants, of which a browser uses one) are kept once the page
// reports having loaded them, or on first use. Versioned files are the ones
// the page asks for as `file?v=<hash>`.
//
// - index.html, flutter_bootstrap.js, deen_web.js, manifest.json: network
//   first, so a new release is picked up when online; cached copy offline.
// - every other precached file: cache first. A request that names another
//   build (`?v=` differs from the hash here) goes to the network instead, so
//   a newer page is never given this version's code.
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
const NETWORK_FIRST = new Set(['index.html', 'flutter_bootstrap.js', 'deen_web.js', 'manifest.json']);
const NETWORK_TIMEOUT_MS = 4000;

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
        const cache = await caches.open(CACHE);
        for (const href of data.urls) {
          const path = pathOf(new URL(href, scope));
          if (path && PRECACHE[path]) await store(cache, path).catch(() => {});
        }
      })(),
    );
  }
});

async function networkFirst(request, path) {
  const cache = await caches.open(CACHE);
  const key = keyOf(path);
  const cached = await cache.match(key);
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

async function cacheFirst(request, path) {
  const cache = await caches.open(CACHE);
  const key = keyOf(path);
  const cached = await cache.match(key);
  if (cached) return cached;
  const response = await fetch(urlOf(path), { cache: modeOf(path) });
  if (response.ok) await cache.put(key, response.clone()).catch(() => {});
  return response;
}

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET' || request.headers.has('range')) return;
  const url = new URL(request.url);
  const path = pathOf(url);
  if (path === null || !PRECACHE[path]) return;
  const wanted = url.searchParams.get('v');
  if (wanted !== null && wanted !== PRECACHE[path][0]) return;
  event.respondWith(NETWORK_FIRST.has(path) ? networkFirst(request, path) : cacheFirst(request, path));
});
