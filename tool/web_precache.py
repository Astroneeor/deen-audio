#!/usr/bin/env python3
"""Writes the service worker's precache list into <build dir>/sw.js.

Run by tool/build_web.sh after `flutter build web`:

    python3 tool/web_precache.py build/web

Every file of the build gets an entry `path: [hash, eager, versioned]`, where
hash is the first 16 hex digits of its sha256. Eager files are downloaded
when the worker installs; the renderer (a folder with two variants, of which
a browser loads one) is kept only once the page has used it. Versioned files
are those the page requests as `file?v=<hash>` (see tool/build_web.sh and
web_connection.dart). The build id is a hash of the whole list (taken before
the id is written anywhere), so it changes exactly when some file does.

The same id is stamped into index.html (`<meta name="deen-build">`): the
worker reads it from the page it serves and gives a page of another build
none of its own files (see web/sw.js).

Also prints the gzip size of the largest files and the precached total.
"""
import gzip
import hashlib
import json
import pathlib
import sys

# Not part of the app shell: the worker itself.
SKIP = {"sw.js"}


# Requested by the page with their content hash in the URL.
VERSIONED = {"main.dart.js", "sqlite3.wasm", "drift_worker.js"}


def lazy(path: str) -> bool:
    return path.startswith("canvaskit")


def entries(root: pathlib.Path) -> dict:
    out = {}
    for file in sorted(root.rglob("*")):
        if not file.is_file():
            continue
        path = file.relative_to(root).as_posix()
        if path in SKIP:
            continue
        out[path] = [digest_of(file), 0 if lazy(path) else 1, 1 if path in VERSIONED else 0]
    return out


def build_id(precache: dict) -> str:
    blob = json.dumps(precache, sort_keys=True).encode()
    return hashlib.sha256(blob).hexdigest()[:12]


def digest_of(file: pathlib.Path) -> str:
    return hashlib.sha256(file.read_bytes()).hexdigest()[:16]


BUILD_MARK = '<meta name="deen-build" content="dev">'


def stamp(page: str, version: str) -> str:
    """Writes the build id into index.html's deen-build tag."""
    if page.count(BUILD_MARK) != 1:
        raise SystemExit(f"error: index.html must hold exactly one {BUILD_MARK}")
    return page.replace(BUILD_MARK, BUILD_MARK.replace("dev", version))


def fill(worker: str, version: str, precache: dict) -> str:
    """Replaces the two lines of web/sw.js marked @@BUILD_ID@@ / @@PRECACHE@@."""
    lines = []
    seen = set()
    for line in worker.splitlines():
        if line.rstrip().endswith("// @@BUILD_ID@@"):
            line = f"const VERSION = {json.dumps(version)};"
            seen.add("id")
        elif line.rstrip().endswith("// @@PRECACHE@@"):
            body = json.dumps(precache, sort_keys=True, separators=(",", ":"))
            line = f"const PRECACHE = {body};"
            seen.add("list")
        lines.append(line)
    if seen != {"id", "list"}:
        raise SystemExit("error: sw.js has lost its @@BUILD_ID@@ / @@PRECACHE@@ lines")
    return "\n".join(lines) + "\n"


def gz(file: pathlib.Path) -> int:
    return len(gzip.compress(file.read_bytes(), 9))


def report(root: pathlib.Path, precache: dict) -> None:
    rows = [(gz(root / p), (root / p).stat().st_size, p, v[1]) for p, v in precache.items()]
    rows.append((gz(root / "sw.js"), (root / "sw.js").stat().st_size, "sw.js", 1))
    eager = sum(g for g, _, _, e in rows if e)
    print(f"{'gzip':>10} {'raw':>10}  file")
    for g, raw, path, e in sorted(rows, reverse=True)[:25]:
        print(f"{g:>10,} {raw:>10,}  {path}{'' if e else '  (renderer: one variant is loaded)'}")
    print(f"{eager:>10,}             precached at install (gzip), {sum(1 for r in rows if r[3])} files")


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    root = pathlib.Path(sys.argv[1])
    precache = entries(root)
    if "index.html" not in precache or "main.dart.js" not in precache:
        raise SystemExit(f"error: {root} is not a web build")
    version = build_id(precache)
    page = root / "index.html"
    page.write_text(stamp(page.read_text(), version))
    precache["index.html"][0] = digest_of(page)
    worker = root / "sw.js"
    worker.write_text(fill(worker.read_text(), version, precache))
    print(f"sw.js: build {version}, {len(precache)} files")
    report(root, precache)


if __name__ == "__main__":
    main()
