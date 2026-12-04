// Browser-side helpers for the Deen Audio web app, kept small and free of
// dependencies. The Dart side talks to `window.deenWeb` through
// lib/core/platform/web/web_bridge.dart:
//
//   openFiles()      -> Promise of a file backend (OPFS, else IndexedDB), or
//                       null when the browser offers neither
//   safeArea()       -> [top, right, bottom, left] in CSS pixels
//   onSafeArea       -> callback, called when those change
//   updateReady      -> true once a new version is downloaded and waiting
//   onUpdateReady    -> callback, called when that becomes true
//   applyUpdate()    -> switch to the waiting version and reload
(function () {
  'use strict';

  const web = (window.deenWeb = {
    updateReady: false,
    onUpdateReady: null,
    onSafeArea: null,
  });

  // ── Files: small content packs and timings ────────────────────────────────

  const FILES = 'deen-audio-files';

  async function openOpfs() {
    if (!navigator.storage || !navigator.storage.getDirectory) return null;
    // Safari before 26 has OPFS but can only write from a worker.
    if (
      typeof FileSystemFileHandle === 'undefined' ||
      !FileSystemFileHandle.prototype.createWritable
    ) {
      return null;
    }
    const root = await navigator.storage.getDirectory();
    const dir = await root.getDirectoryHandle(FILES, { create: true });
    // One flat folder; the store path is the (escaped) file name.
    const name = (key) => encodeURIComponent(key);
    const missing = (e) => e && e.name === 'NotFoundError';
    return {
      kind: 'opfs',
      async list() {
        const out = {};
        for await (const [entry, handle] of dir.entries()) {
          if (handle.kind !== 'file') continue;
          out[decodeURIComponent(entry)] = (await handle.getFile()).size;
        }
        return JSON.stringify(out);
      },
      async read(key) {
        try {
          const handle = await dir.getFileHandle(name(key));
          const file = await handle.getFile();
          return new Uint8Array(await file.arrayBuffer());
        } catch (e) {
          if (missing(e)) return null;
          throw e;
        }
      },
      async append(key, data) {
        const handle = await dir.getFileHandle(name(key), { create: true });
        const size = (await handle.getFile()).size;
        const out = await handle.createWritable({ keepExistingData: true });
        try {
          await out.write({ type: 'write', position: size, data });
          await out.close();
        } catch (e) {
          // Nothing of a failed write is kept (a full quota, usually).
          await out.abort().catch(() => {});
          throw e;
        }
      },
      async remove(key) {
        try {
          await dir.removeEntry(name(key));
        } catch (e) {
          if (!missing(e)) throw e;
        }
      },
    };
  }

  function openIdb() {
    return new Promise((resolve, reject) => {
      if (!window.indexedDB) return resolve(null);
      const req = indexedDB.open(FILES, 1);
      req.onupgradeneeded = () => {
        req.result.createObjectStore('files');
        req.result.createObjectStore('sizes');
      };
      req.onerror = () => reject(req.error);
      req.onsuccess = () => resolve(idbBackend(req.result));
    });
  }

  function idbBackend(db) {
    // Runs `work(files, sizes, done)` in one transaction; resolves with the
    // value passed to `done` once the transaction has committed.
    const tx = (mode, work) =>
      new Promise((resolve, reject) => {
        const t = db.transaction(['files', 'sizes'], mode);
        let result;
        t.oncomplete = () => resolve(result);
        t.onerror = t.onabort = () => reject(t.error);
        work(t.objectStore('files'), t.objectStore('sizes'), (v) => {
          result = v;
        });
      });
    return {
      kind: 'indexedDb',
      list: () =>
        tx('readonly', (files, sizes, done) => {
          const keys = sizes.getAllKeys();
          const values = sizes.getAll();
          values.onsuccess = () => {
            const out = {};
            keys.result.forEach((k, i) => (out[k] = values.result[i]));
            done(JSON.stringify(out));
          };
        }),
      read: (key) =>
        tx('readonly', (files, sizes, done) => {
          const got = files.get(key);
          got.onsuccess = () =>
            done(got.result ? new Uint8Array(got.result) : null);
        }),
      append: (key, data) =>
        tx('readwrite', (files, sizes) => {
          const got = files.get(key);
          got.onsuccess = () => {
            const before = got.result ? new Uint8Array(got.result) : null;
            const all = new Uint8Array((before ? before.length : 0) + data.length);
            if (before) all.set(before, 0);
            all.set(data, before ? before.length : 0);
            files.put(all, key);
            sizes.put(all.length, key);
          };
        }),
      remove: (key) =>
        tx('readwrite', (files, sizes) => {
          files.delete(key);
          sizes.delete(key);
        }),
    };
  }

  web.openFiles = async () => {
    for (const open of [openOpfs, openIdb]) {
      try {
        const backend = await open();
        if (backend) return backend;
      } catch (e) {
        console.warn('Deen Audio: file storage unavailable', e);
      }
    }
    return null;
  };

  // Once installed to the home screen, ask the browser not to evict the
  // database and files under storage pressure. Not asked in a plain tab,
  // where some browsers answer with a permission prompt.
  const installed =
    (window.matchMedia && window.matchMedia('(display-mode: standalone)').matches) ||
    navigator.standalone === true;
  if (installed && navigator.storage && navigator.storage.persist) {
    navigator.storage.persist().catch(() => {});
  }

  // ── Safe areas (notch, home indicator) ────────────────────────────────────

  // Flutter replaces the viewport meta tag at startup and leaves out
  // viewport-fit, without which iOS reports every safe-area inset as zero.
  function coverViewport() {
    for (const meta of document.querySelectorAll('meta[name="viewport"]')) {
      const content = meta.getAttribute('content') || '';
      if (!/viewport-fit/.test(content)) {
        meta.setAttribute('content', content ? content + ', viewport-fit=cover' : 'viewport-fit=cover');
      }
    }
  }
  coverViewport();
  new MutationObserver(coverViewport).observe(document.head, {
    childList: true,
    subtree: true,
    attributes: true,
    attributeFilter: ['content'],
  });

  const probe = document.createElement('div');
  probe.setAttribute('aria-hidden', 'true');
  probe.style.cssText =
    'position:fixed;top:0;left:0;width:0;height:0;visibility:hidden;pointer-events:none;' +
    'padding:env(safe-area-inset-top,0px) env(safe-area-inset-right,0px) ' +
    'env(safe-area-inset-bottom,0px) env(safe-area-inset-left,0px)';
  let insets = [0, 0, 0, 0];

  function readInsets() {
    if (!probe.isConnected) {
      if (!document.body) return;
      document.body.appendChild(probe);
    }
    const css = getComputedStyle(probe);
    const now = [css.paddingTop, css.paddingRight, css.paddingBottom, css.paddingLeft].map(
      (v) => parseFloat(v) || 0,
    );
    if (now.every((v, i) => v === insets[i])) return;
    insets = now;
    if (web.onSafeArea) web.onSafeArea();
  }
  web.safeArea = () => {
    readInsets();
    return insets;
  };
  for (const event of ['resize', 'orientationchange', 'pageshow']) {
    // iOS reports the new insets a little after the rotation itself.
    window.addEventListener(event, () => {
      readInsets();
      setTimeout(readInsets, 300);
    });
  }
  document.addEventListener('DOMContentLoaded', readInsets);

  // ── Offline (service worker) and updates ──────────────────────────────────

  let waiting = null;

  web.applyUpdate = () => {
    if (!waiting) return location.reload();
    navigator.serviceWorker.addEventListener('controllerchange', () => location.reload(), {
      once: true,
    });
    waiting.postMessage({ type: 'SKIP_WAITING' });
  };

  function updateIsReady(worker) {
    waiting = worker;
    web.updateReady = true;
    if (web.onUpdateReady) web.onUpdateReady();
  }

  // Tells the worker which files this browser really loaded (the renderer
  // comes in two variants and only one is used), so it keeps exactly those.
  async function warmCache() {
    const reg = await navigator.serviceWorker.ready;
    const urls = performance.getEntriesByType('resource').map((e) => e.name);
    if (reg.active) reg.active.postMessage({ type: 'WARM', urls });
  }

  // Registered a moment after the first frame (or after 30 s if that never
  // comes): by then the page has fetched what it needs, so the worker's own
  // downloads neither compete with the first load nor repeat it (they come
  // back from the HTTP cache, or as a 304).
  let registered = false;
  async function register() {
    if (registered) return;
    registered = true;
    try {
      const reg = await navigator.serviceWorker.register('sw.js');
      // A worker that is waiting while another one controls the page is an
      // update; on the very first visit the worker takes over by itself.
      if (reg.waiting && navigator.serviceWorker.controller) updateIsReady(reg.waiting);
      reg.addEventListener('updatefound', () => {
        const worker = reg.installing;
        if (!worker) return;
        worker.addEventListener('statechange', () => {
          if (worker.state === 'installed' && navigator.serviceWorker.controller) {
            updateIsReady(worker);
          }
        });
      });
      document.addEventListener('visibilitychange', () => {
        if (document.visibilityState === 'visible') reg.update().catch(() => {});
      });
      await warmCache();
    } catch (e) {
      console.warn('Deen Audio: offline support unavailable', e);
    }
  }

  if ('serviceWorker' in navigator) {
    window.addEventListener('flutter-first-frame', () => setTimeout(register, 3000), {
      once: true,
    });
    window.addEventListener('load', () => setTimeout(register, 30000));
  }
})();
