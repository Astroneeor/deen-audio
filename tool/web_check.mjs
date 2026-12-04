// Smoke test for the built web app (build/web, from tool/build_web.sh) in
// headless Chromium: boots it, waits for the Quran to be seeded and shown,
// reloads (the database must still be there), then goes offline and reloads
// again (the service worker must serve the whole app). In between it
// pretends a new release was published and follows the update through.
//
//   npm install --prefix build/web_tools/node playwright-core
//   CHROME=/path/to/chrome NODE_PATH=build/web_tools/node/node_modules \
//     node tool/web_check.mjs [--base /deen-audio/] [--out build/web_check]
//
// Serves build/web itself on a free localhost port (under the base path, as
// GitHub Pages would) and stops the server before exiting. Exits non-zero on
// the first failed expectation. Writes screenshots and report.json to --out.
import { createRequire } from 'node:module';
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import crypto from 'node:crypto';

const require = createRequire(import.meta.url);
const { chromium } = require('playwright-core');

const arg = (name, fallback) => {
  const i = process.argv.indexOf(name);
  return i < 0 ? fallback : process.argv[i + 1];
};
const BASE = arg('--base', '/deen-audio/');
const OUT = path.resolve(arg('--out', 'build/web_check'));
const ROOT = path.resolve('build/web');
const TYPES = {
  '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json',
  '.wasm': 'application/wasm', '.png': 'image/png', '.ttf': 'font/ttf',
  '.otf': 'font/otf', '.woff2': 'font/woff2', '.wav': 'audio/wav',
};

// ── Static server under BASE, logging what is asked for ─────────────────────
// Like GitHub Pages it sends an ETag and answers 304 to a matching
// If-None-Match, so the service worker's revalidating fetches are counted as
// what they cost there. Sizes are what gzip would put on the wire.
const served = [];
const missing = new Set();
// Files of a pretend newer release, served instead of the built ones once
// filled in (see the update step).
const nextRelease = {};
function publishNextRelease() {
  const version = Buffer.from(fs.readFileSync(path.join(ROOT, 'version.json')).toString().trim() + '\n\n');
  const hash = crypto.createHash('sha256').update(version).digest('hex').slice(0, 16);
  // index.html says which build it is (see web/sw.js).
  const page = Buffer.from(fs.readFileSync(path.join(ROOT, 'index.html')).toString()
    .replace(/(<meta name="deen-build" content=")[^"]*/, '$1next-release'));
  const pageHash = crypto.createHash('sha256').update(page).digest('hex').slice(0, 16);
  nextRelease['index.html'] = page;
  const worker = fs.readFileSync(path.join(ROOT, 'sw.js')).toString().split('\n').map((line) => {
    if (line.startsWith('const VERSION = ')) return "const VERSION = 'next-release';";
    if (line.startsWith('const PRECACHE = ')) {
      const list = JSON.parse(line.slice('const PRECACHE = '.length, -1));
      list['version.json'][0] = hash;
      list['index.html'][0] = pageHash;
      return 'const PRECACHE = ' + JSON.stringify(list) + ';';
    }
    return line;
  }).join('\n');
  nextRelease['version.json'] = version;
  nextRelease['sw.js'] = Buffer.from(worker);
}
const server = http.createServer((req, res) => {
  const url = new URL(req.url, 'http://x');
  let rel = decodeURIComponent(url.pathname);
  if (!rel.startsWith(BASE)) { res.writeHead(404).end(); return; }
  rel = rel.slice(BASE.length) || 'index.html';
  const file = path.join(ROOT, rel);
  if (!file.startsWith(ROOT) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) {
    missing.add(rel);
    res.writeHead(404).end();
    return;
  }
  const body = nextRelease[rel] ?? fs.readFileSync(file);
  const etag = '"' + crypto.createHash('sha256').update(body).digest('hex').slice(0, 16) + '"';
  if (req.headers['if-none-match'] === etag) {
    served.push({ path: rel, status: 304, raw: 0, gzip: 0 });
    res.writeHead(304, { etag }).end();
    return;
  }
  served.push({ path: rel, status: 200, raw: body.length, gzip: zlib.gzipSync(body, { level: 9 }).length });
  res.writeHead(200, {
    'content-type': TYPES[path.extname(file)] || 'application/octet-stream',
    'cache-control': 'max-age=600',
    etag,
  }).end(body);
});
await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
const origin = `http://127.0.0.1:${server.address().port}`;
const appUrl = origin + BASE;

const report = { base: BASE, steps: [] };
const step = (name, detail) => { report.steps.push({ name, ...detail }); console.log('ok  ', name, detail ? JSON.stringify(detail) : ''); };
let browser;
const fail = async (message) => {
  console.error('FAIL', message);
  report.failed = message;
  fs.writeFileSync(path.join(OUT, 'report.json'), JSON.stringify(report, null, 2));
  await browser?.close();
  server.close();
  process.exit(1);
};

fs.mkdirSync(OUT, { recursive: true });
browser = await chromium.launch({ executablePath: process.env.CHROME || undefined, headless: true });
const context = await browser.newContext({ viewport: { width: 1280, height: 800 } });
const page = await context.newPage();
const outside = [];
const errors = [];
page.on('request', (r) => { if (!r.url().startsWith(origin) && !r.url().startsWith('data:') && !r.url().startsWith('blob:')) outside.push(r.url()); });
page.on('pageerror', (e) => errors.push(String(e)));
page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()); });

// Flutter draws on a canvas; its accessibility tree (turned on by a hidden
// button) is how the text on screen can be read.
async function boot(url) {
  await page.goto(url, { waitUntil: 'load' });
  await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 60000 });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
}
const screenText = () => page.evaluate(() =>
  [...document.querySelectorAll('flt-semantics')].map((e) => e.getAttribute('aria-label') || e.textContent || '').join('\n'));
async function waitForText(text, timeout = 90000) {
  const end = Date.now() + timeout;
  while (Date.now() < end) {
    if ((await screenText()).includes(text)) return true;
    await page.waitForTimeout(250);
  }
  return false;
}
// On the Quran screen once the database is seeded: a row of the surah list.
const SURAH = 'Al-Baqara · 286 ayahs';
const go = (route) => page.evaluate((r) => { location.hash = r; }, route);

try {
  // 1. First visit: boots, seeds the Quran, shows the surah list.
  const t0 = Date.now();
  await boot(appUrl);
  await go('#/quran');
  if (!(await waitForText(SURAH))) {
    await page.screenshot({ path: path.join(OUT, 'failed-first-load.png') });
    await fail('The Quran screen never listed the surahs. On screen:\n' + (await screenText()).slice(0, 2000));
  }
  await page.waitForTimeout(1500);
  const firstLoad = served.filter((s) => s.status === 200);
  report.firstLoad = { files: firstLoad.sort((a, b) => b.gzip - a.gzip), gzip: firstLoad.reduce((n, s) => n + s.gzip, 0), raw: firstLoad.reduce((n, s) => n + s.raw, 0) };
  report.firstLoad.revalidated = served.filter((s) => s.status === 304).length;
  await page.screenshot({ path: path.join(OUT, '1-first-load-quran.png') });
  step('boots, seeds the Quran, renders the Quran screen', { ms: Date.now() - t0 });

  // Every screen once, and the shortcuts sheet: a character that no bundled
  // font has makes Flutter ask the fallback-font folder for one, which shows
  // up below as a 404 (report.notFound).
  for (const route of ['home', 'library', 'playlists', 'adhkar', 'hadith', 'prayer', 'downloads']) {
    await go('#/' + route);
    await page.waitForTimeout(700);
  }
  await page.keyboard.press('Shift+Slash');
  await page.waitForTimeout(700);
  await page.keyboard.press('Escape');

  // The browser storage the database chose, as Settings → About shows it.
  await go('#/settings');
  if (!(await waitForText('Storage', 20000))) await fail('Settings shows no Storage line');
  const about = await screenText();
  report.databaseStorage = (about.match(/Browser (database|file storage) \([A-Za-z]+\)|Memory only[^\n]*/) || [null])[0];
  if (!report.databaseStorage || report.databaseStorage.startsWith('Memory')) await fail('Database storage is not persistent: ' + report.databaseStorage);
  step('database storage', { mode: report.databaseStorage });

  // The file store behind content packs and timings: write now, read later.
  report.fileStore = await page.evaluate(async () => {
    const files = await window.deenWeb.openFiles();
    await files.remove('check/a.json');
    await files.append('check/a.json', new Uint8Array([1, 2, 3]));
    await files.append('check/a.json', new Uint8Array([4]));
    return { kind: files.kind, list: JSON.parse(await files.list())['check/a.json'] };
  });
  if (report.fileStore.list !== 4) await fail('File store append/list: ' + JSON.stringify(report.fileStore));

  // The same through the IndexedDB fallback, which is what a browser that
  // cannot write to OPFS from the page gets (Safari before 26).
  report.fileStoreFallback = await page.evaluate(async () => {
    const saved = FileSystemFileHandle.prototype.createWritable;
    delete FileSystemFileHandle.prototype.createWritable;
    try {
      const files = await window.deenWeb.openFiles();
      await files.remove('check/b.json');
      await files.append('check/b.json', new Uint8Array([1, 2]));
      await files.append('check/b.json', new Uint8Array([3]));
      const read = Array.from(await files.read('check/b.json'));
      const size = JSON.parse(await files.list())['check/b.json'];
      const none = await files.read('check/none.json');
      await files.remove('check/b.json');
      const gone = !('check/b.json' in JSON.parse(await files.list()));
      return { kind: files.kind, read: read.join(), size, none, gone };
    } finally {
      FileSystemFileHandle.prototype.createWritable = saved;
    }
  });
  const fb = report.fileStoreFallback;
  if (fb.kind !== 'indexedDb' || fb.read !== '1,2,3' || fb.size !== 3 || fb.none !== null || !fb.gone) {
    await fail('IndexedDB file store: ' + JSON.stringify(fb));
  }
  step('file store: OPFS, and the IndexedDB fallback', { primary: report.fileStore.kind, fallback: fb.kind });

  const usage = () => page.evaluate(async () => (await navigator.storage.estimate()).usage);
  const usedBefore = await usage();

  // 2. Reload: the database and the files are still there, nothing is seeded again.
  served.length = 0;
  const t1 = Date.now();
  await boot(appUrl);
  await go('#/quran');
  if (!(await waitForText(SURAH, 30000))) await fail('After a reload the Quran screen is empty');
  const kept = await page.evaluate(async () => {
    const files = await window.deenWeb.openFiles();
    return Array.from(await files.read('check/a.json'));
  });
  if (kept.join() !== '1,2,3,4') await fail('File store lost its file across a reload: ' + kept);
  const usedAfter = await usage();
  if (usedAfter < usedBefore * 0.8) await fail(`Storage shrank across the reload: ${usedBefore} -> ${usedAfter}`);
  step('survives a reload with the database and files intact', { ms: Date.now() - t1, storageBytes: usedAfter, fileStore: report.fileStore.kind });

  // 3. A new release appears while the app is open: the new worker installs
  // and waits, the app shows its one line, a tap switches over and only the
  // new cache is left.
  await page.waitForFunction(() => navigator.serviceWorker.controller !== null, null, { timeout: 30000 });
  const before = await page.evaluate(() => caches.keys());
  publishNextRelease();
  await page.evaluate(async () => (await navigator.serviceWorker.getRegistration()).update());
  await page.waitForFunction(() => window.deenWeb.updateReady === true, null, { timeout: 30000 });
  if (!(await waitForText('Update ready', 10000))) await fail('The app did not show the "Update ready" line');
  const during = await page.evaluate(() => caches.keys());
  await page.screenshot({ path: path.join(OUT, '3-update-ready.png') });
  // Until the update is taken the old worker stays in charge. The page
  // still open is given the old files; reloaded, it is the new release's
  // page and must be given none of them.
  const newVersion = nextRelease['version.json'].toString();
  const versionSeen = () => page.evaluate(async () => (await fetch('version.json')).text());
  if ((await versionSeen()) === newVersion) await fail('The old page was given a file of the new release');
  await boot(appUrl);
  if ((await page.evaluate(() => document.querySelector('meta[name="deen-build"]').content)) !== 'next-release') {
    await fail('Reloading did not bring the new index.html');
  }
  if ((await versionSeen()) !== newVersion) await fail('The new page was given a file of the old release by the old worker');
  await page.waitForFunction(() => window.deenWeb.updateReady === true, null, { timeout: 30000 });
  if (!(await waitForText('Update ready', 10000))) await fail('The reloaded page did not offer the update');
  step('update: before it is taken, each page gets the files of its own release');
  const reloaded = page.waitForEvent('load', { timeout: 30000 });
  await page.evaluate(() => window.deenWeb.applyUpdate());
  await reloaded;
  await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 60000 });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
  await page.waitForTimeout(1500);
  const after = await page.evaluate(() => caches.keys());
  if (after.length !== 1 || after[0] !== 'deen-audio-next-release') await fail('Old caches were not removed after the update: ' + after);
  if ((await screenText()).includes('Update ready')) await fail('The update line is still shown after reloading');
  step('update: new worker waits, the app offers a reload, old cache is deleted', { before, during, after });

  // 4. Offline: wait for the worker to control the page and to have kept the
  // renderer, then cut the network (browser offline AND server stopped).
  await page.waitForFunction(() => navigator.serviceWorker.controller !== null, null, { timeout: 30000 });
  const cached = async () => page.evaluate(async () => {
    const out = [];
    for (const name of await caches.keys()) for (const r of await (await caches.open(name)).keys()) out.push(new URL(r.url).pathname);
    return out;
  });
  let inCache = [];
  for (let i = 0; i < 80; i++) {
    inCache = await cached();
    if (inCache.some((p) => p.endsWith('canvaskit.wasm')) && inCache.some((p) => p.endsWith('main.dart.js'))) break;
    await page.waitForTimeout(250);
  }
  if (!inCache.some((p) => p.endsWith('canvaskit.wasm'))) await fail('The service worker did not keep the renderer');
  report.cacheNames = await page.evaluate(() => caches.keys());
  report.cachedFiles = inCache.length;
  await context.setOffline(true);
  await new Promise((ok) => server.close(ok));
  server.closeAllConnections?.();
  const t2 = Date.now();
  await boot(appUrl);
  await go('#/quran');
  if (!(await waitForText(SURAH, 30000))) {
    await page.screenshot({ path: path.join(OUT, 'failed-offline.png') });
    await fail('Offline, the app did not come up');
  }
  await page.waitForTimeout(1000);
  await page.screenshot({ path: path.join(OUT, '2-offline-reload-quran.png') });
  step('loads offline from the service worker (server stopped)', { ms: Date.now() - t2, cachedFiles: inCache.length });

  report.notFound = [...missing];
  report.requestsOutsideOrigin = outside;
  report.errors = errors;
  if (outside.length) await fail('Requests left the origin: ' + outside.join(', '));
  fs.writeFileSync(path.join(OUT, 'report.json'), JSON.stringify(report, null, 2));
  console.log('\nFirst load (gzip, by file):');
  for (const f of report.firstLoad.files) console.log(String(f.gzip).padStart(10), f.path);
  console.log(String(report.firstLoad.gzip).padStart(10), 'TOTAL gzip;', report.firstLoad.raw, 'raw;', report.firstLoad.revalidated, 'answered 304');
  if (report.notFound.length) console.log('404:', report.notFound.join(', '));
  if (errors.length) console.log('console errors:', errors.slice(0, 10));
} finally {
  await browser.close();
  if (server.listening) server.close();
}
