// Tests for web/sw.js: which release's files a page is given, in a fake
// browser (no dependencies, a few milliseconds).
//
//   node tool/sw_test.mjs
//
// The rule under test: the release of the index.html a page was opened with
// decides where everything else it asks for comes from. A page of this
// worker's release is served from this worker's cache; a page of any other
// release never is.
import fs from 'node:fs';
import vm from 'node:vm';
import assert from 'node:assert/strict';

const SOURCE = fs.readFileSync(new URL('../web/sw.js', import.meta.url), 'utf8');
const SCOPE = 'https://app.example/deen-audio/';
const FILES = [
  'index.html',
  'flutter_bootstrap.js',
  'deen_web.js',
  'manifest.json',
  'main.dart.js',
  'assets/FontManifest.json',
  'assets/quran/quran.json',
];
const RENDERER = 'canvaskit-0123456789ab/canvaskit.wasm';
FILES.push(RENDERER);
const VERSIONED = new Set(['main.dart.js']);

/// The files of release [id]: every one differs from another release's.
function release(id) {
  const files = {};
  for (const path of FILES) files[path] = `${path} of ${id}`;
  files['index.html'] = `<html><meta name="deen-build" content="${id}"></html>`;
  return { id, files };
}
const hashOf = (rel, path) => `${rel.id}-${path.length}`;

/// sw.js as tool/web_precache.py would write it for [rel].
function workerSource(rel) {
  const list = {};
  for (const path of FILES) list[path] = [hashOf(rel, path), 1, VERSIONED.has(path) ? 1 : 0];
  const out = SOURCE.split('\n').map((line) => {
    if (line.trimEnd().endsWith('// @@BUILD_ID@@')) return `const VERSION = ${JSON.stringify(rel.id)};`;
    if (line.trimEnd().endsWith('// @@PRECACHE@@')) return `const PRECACHE = ${JSON.stringify(list)};`;
    return line;
  });
  return out.join('\n');
}

/// Cache Storage, kept across worker restarts.
class FakeCaches {
  stores = new Map();
  async open(name) {
    if (!this.stores.has(name)) this.stores.set(name, new FakeCache());
    return this.stores.get(name);
  }
  async has(name) {
    return this.stores.has(name);
  }
  async keys() {
    return [...this.stores.keys()];
  }
  async delete(name) {
    return this.stores.delete(name);
  }
  async match(request, options) {
    for (const cache of this.stores.values()) {
      const hit = await cache.match(request, options);
      if (hit) return hit;
    }
    return undefined;
  }
}
class FakeCache {
  entries = new Map();
  static key(request, options) {
    const url = new URL(typeof request === 'string' ? request : request.url);
    if (options && options.ignoreSearch) url.search = '';
    return url.href;
  }
  async match(request, options) {
    const wanted = FakeCache.key(request, options);
    for (const [url, body] of this.entries) {
      if (FakeCache.key(url, options) === wanted) return new Response(body);
    }
    return undefined;
  }
  async put(request, response) {
    this.entries.set(FakeCache.key(request), await response.text());
  }
  async delete(request) {
    return this.entries.delete(FakeCache.key(request));
  }
}

/// A site, its visitors' cache storage and any number of worker instances.
class World {
  caches = new FakeCaches();
  online = true;
  requests = [];
  constructor(rel) {
    this.site = rel;
  }

  /// Evaluates the worker of [rel] (a start, or a restart after idling).
  start(rel) {
    const listeners = {};
    const world = this;
    const self = {
      location: { href: SCOPE + 'sw.js' },
      registration: { active: null },
      clients: { claim: async () => {} },
      skipWaiting: async () => {},
      addEventListener: (type, fn) => (listeners[type] = fn),
    };
    const fetch = async (url) => {
      const path = new URL(url).pathname.slice(new URL(SCOPE).pathname.length) || 'index.html';
      world.requests.push(path);
      if (!world.online) throw new TypeError('offline');
      const body = world.site.files[path];
      return body === undefined ? new Response('', { status: 404 }) : new Response(body);
    };
    const context = vm.createContext({
      self, fetch, caches: this.caches, URL, Request, Response, AbortController, Map,
      setTimeout, clearTimeout, console,
    });
    vm.runInContext(workerSource(rel), context);
    const extendable = async (type, event) => {
      const pending = [];
      listeners[type]({ ...event, waitUntil: (p) => pending.push(p) });
      await Promise.all(pending);
    };
    return {
      install: () => extendable('install', {}),
      activate: () => extendable('activate', {}),
      message: (data, source) => extendable('message', { data, source }),
      /// The body the worker answers with; null when it leaves the request
      /// to the browser.
      async get(path, { client = '', opens = null } = {}) {
        let answer = null;
        listeners.fetch({
          request: {
            url: SCOPE + path.replace(/^index\.html$/, ''),
            method: 'GET',
            mode: opens === null ? 'cors' : 'navigate',
            headers: new Headers(),
          },
          clientId: client,
          resultingClientId: opens || '',
          respondWith: (p) => (answer = p),
        });
        if (answer === null) return null;
        const response = await answer;
        return response.text();
      },
    };
  }
}

const A = release('aaaa');
const B = release('bbbb');
const tests = [];
const test = (name, body) => tests.push([name, body]);

/// A visitor with release A installed and controlling.
async function installed() {
  const world = new World(A);
  const worker = world.start(A);
  await worker.install();
  await worker.activate();
  world.requests.length = 0;
  return { world, worker };
}

test('a page of this release is served from the cache, also offline', async () => {
  const { world, worker } = await installed();
  assert.equal(await worker.get('index.html', { opens: 'p1' }), A.files['index.html']);
  world.requests.length = 0;
  for (const path of ['flutter_bootstrap.js', 'deen_web.js', 'assets/FontManifest.json']) {
    assert.equal(await worker.get(path, { client: 'p1' }), A.files[path]);
  }
  assert.deepEqual(world.requests, [], 'nothing but index.html goes to the network');
  world.online = false;
  assert.equal(await worker.get('index.html', { opens: 'p2' }), A.files['index.html']);
  assert.equal(await worker.get('assets/quran/quran.json', { client: 'p2' }), A.files['assets/quran/quran.json']);
});

test('a page of a newer release gets none of the old files', async () => {
  const { world, worker } = await installed();
  world.site = B;
  assert.equal(await worker.get('index.html', { opens: 'p1' }), B.files['index.html']);
  for (const path of ['flutter_bootstrap.js', 'deen_web.js', 'manifest.json', 'assets/FontManifest.json', 'assets/quran/quran.json']) {
    assert.equal(await worker.get(path, { client: 'p1' }), B.files[path], path);
  }
  // Its main script names another hash: left to the browser, as before.
  assert.equal(await worker.get('main.dart.js?v=' + hashOf(B, 'main.dart.js'), { client: 'p1' }), null);
  // Same engine, same renderer: no reason to download it again.
  world.requests.length = 0;
  assert.equal(await worker.get(RENDERER, { client: 'p1' }), A.files[RENDERER]);
  assert.deepEqual(world.requests, []);
});

test('a page opened from the cache gets the old files, whatever is deployed', async () => {
  const { world, worker } = await installed();
  world.site = B;
  world.online = false;
  assert.equal(await worker.get('index.html', { opens: 'p1' }), A.files['index.html']);
  world.online = true;
  for (const path of ['flutter_bootstrap.js', 'deen_web.js', 'assets/FontManifest.json']) {
    assert.equal(await worker.get(path, { client: 'p1' }), A.files[path], path);
  }
});

test('an older tab keeps its release while a newer page is open', async () => {
  const { world, worker } = await installed();
  await worker.get('index.html', { opens: 'old' });
  world.site = B;
  await worker.get('index.html', { opens: 'new' });
  assert.equal(await worker.get('assets/FontManifest.json', { client: 'old' }), A.files['assets/FontManifest.json']);
  assert.equal(await worker.get('assets/FontManifest.json', { client: 'new' }), B.files['assets/FontManifest.json']);
});

test('the worker remembers a newer page after being stopped', async () => {
  const { world, worker } = await installed();
  world.site = B;
  await worker.get('index.html', { opens: 'p1' });
  const restarted = world.start(A);
  assert.equal(await restarted.get('assets/quran/quran.json', { client: 'p1' }), B.files['assets/quran/quran.json']);
});

test('a newer page works offline once its own worker has installed', async () => {
  const { world, worker } = await installed();
  world.site = B;
  await worker.get('index.html', { opens: 'p1' });
  await world.start(B).install(); // waits; A still controls the page
  world.online = false;
  world.requests.length = 0;
  assert.equal(await worker.get('assets/quran/quran.json', { client: 'p1' }), B.files['assets/quran/quran.json']);
  assert.deepEqual(world.requests, []);
});

test('a newer page cannot put its files into the old cache', async () => {
  const { world, worker } = await installed();
  const cache = await world.caches.open('deen-audio-aaaa');
  await cache.delete(SCOPE + 'assets/quran/quran.json?h=' + hashOf(A, 'assets/quran/quran.json'));
  world.site = B;
  await worker.get('index.html', { opens: 'p1' });
  await worker.message({ type: 'WARM', urls: [SCOPE + 'assets/quran/quran.json'] }, { id: 'p1' });
  await worker.get('assets/quran/quran.json', { client: 'p1' });
  const kept = [...cache.entries.values()];
  assert.ok(!kept.includes(B.files['assets/quran/quran.json']), 'a file of bbbb is in the cache of aaaa');
});

test('a browser that does not name the page it opens: the last one opened decides', async () => {
  const { world, worker } = await installed();
  world.site = B;
  await worker.get('index.html', { opens: '' });
  assert.equal(await worker.get('assets/FontManifest.json', { client: 'p1' }), B.files['assets/FontManifest.json']);
  world.site = A;
  const next = world.start(A);
  await next.get('index.html', { opens: '' });
  assert.equal(await next.get('assets/FontManifest.json', { client: 'p2' }), A.files['assets/FontManifest.json']);
  world.online = false;
  assert.equal(await next.get('assets/FontManifest.json', { client: 'p2' }), A.files['assets/FontManifest.json']);
});

test('a page without a build mark is not treated as this release', async () => {
  const { world, worker } = await installed();
  const C = release('cccc');
  C.files['index.html'] = '<html></html>';
  world.site = C;
  await worker.get('index.html', { opens: 'p1' });
  assert.equal(await worker.get('assets/FontManifest.json', { client: 'p1' }), C.files['assets/FontManifest.json']);
});

test('updating: the new worker deletes the old cache and serves its own', async () => {
  const { world } = await installed();
  world.site = B;
  const next = world.start(B);
  await next.install();
  await next.activate();
  assert.deepEqual(await world.caches.keys(), ['deen-audio-bbbb']);
  world.online = false;
  assert.equal(await next.get('index.html', { opens: 'p1' }), B.files['index.html']);
  assert.equal(await next.get('flutter_bootstrap.js', { client: 'p1' }), B.files['flutter_bootstrap.js']);
});

let failed = 0;
for (const [name, body] of tests) {
  try {
    await body();
    console.log('ok  ', name);
  } catch (e) {
    failed++;
    console.log('FAIL', name);
    console.log('     ' + String(e.message).split('\n').join('\n     '));
  }
}
console.log(failed ? `${failed} of ${tests.length} failed` : `all ${tests.length} passed`);
process.exit(failed ? 1 : 0);
