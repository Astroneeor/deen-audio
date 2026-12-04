import 'dart:async';
import 'dart:typed_data';

import 'blob_backend.dart';
import 'file_store.dart';

/// [FileStore] for the browser, on top of a [BlobBackend] (OPFS, IndexedDB or
/// memory). Sized for small content: hadith packs, ayah timings, the chime.
/// A file is read and moved whole, in memory; large recitation audio is not
/// stored through it (the web app streams that).
///
/// Sizes are kept in an index read once by [open], so [exists], [size] and
/// [usedBytes] never touch the browser. A second tab writing at the same
/// time is not seen until the next launch.
///
/// Appending is the expensive operation here: a browser rewrites the whole
/// file each time. A download flushes after every network chunk, so a sink
/// gathers [writeBuffer] bytes before it really writes; `flush` below that
/// returns at once and `close` always writes what is left. If the tab dies
/// mid-download, at most that much is fetched again on resume ([size] only
/// ever counts what was stored).
class BlobFileStore implements FileStore {
  BlobFileStore._(this._backend, this._sizes, this.writeBuffer);

  /// Reads the backend's listing and returns the store.
  static Future<BlobFileStore> open(
    BlobBackend backend, {
    int writeBuffer = defaultWriteBuffer,
  }) async => BlobFileStore._(backend, await backend.list(), writeBuffer);

  static const defaultWriteBuffer = 1024 * 1024;

  /// Bytes a sink gathers before a `flush` writes them (0: every flush).
  final int writeBuffer;

  /// Paths are not real: they only have to be stable and recognisable by
  /// [existsAt]. Nothing outside this class should open one.
  static const root = '/deen-audio-files';

  final BlobBackend _backend;
  final Map<String, int> _sizes;

  /// Writes run one after another, in the order they were asked for.
  Future<void> _tail = Future.value();

  /// `opfs`, `indexedDb` or `memory`.
  String get kind => _backend.kind;

  Future<T> _queued<T>(Future<T> Function() action) {
    final done = _tail.then((_) => action());
    _tail = done.then<void>((_) {}, onError: (_) {});
    return done;
  }

  bool _under(String path, String dir) =>
      dir.isEmpty || path == dir || path.startsWith('$dir/');

  @override
  Future<String> basePath() async => root;

  @override
  Future<String> absolute(String rel) async {
    final path = normaliseStorePath(rel);
    return path.isEmpty ? root : '$root/$path';
  }

  @override
  Future<bool> exists(String rel) async =>
      _sizes.containsKey(normaliseStorePath(rel));

  @override
  Future<bool> existsAt(String location) async {
    if (isRemoteLocation(location)) return true;
    if (!location.startsWith('$root/')) return false;
    return exists(location.substring(root.length + 1));
  }

  @override
  Future<int> size(String rel) async => _sizes[normaliseStorePath(rel)] ?? 0;

  @override
  Stream<List<int>> openRead(String rel) async* {
    final key = normaliseStorePath(rel);
    final data = await _queued(() => _backend.read(key));
    if (data == null) throw StateError('No such file: $rel');
    yield data;
  }

  @override
  Future<IOSinkLike> openAppend(String rel) async {
    final key = normaliseMutablePath(rel);
    // Like a real file: it exists (empty) as soon as it is opened.
    await _append(key, Uint8List(0));
    return _BlobSink(this, key);
  }

  Future<void> _append(String key, Uint8List data) => _queued(() async {
    await _backend.append(key, data);
    _sizes[key] = (_sizes[key] ?? 0) + data.length;
  });

  @override
  Future<void> rename(String from, String to) async {
    final source = normaliseMutablePath(from);
    final target = normaliseMutablePath(to);
    await _queued(() async {
      final data = await _backend.read(source);
      if (data == null) throw StateError('No such file: $from');
      if (source == target) return;
      await _backend.remove(target);
      _sizes.remove(target);
      await _backend.append(target, data);
      _sizes[target] = data.length;
      await _backend.remove(source);
      _sizes.remove(source);
    });
  }

  @override
  Future<void> delete(String rel) async {
    final key = normaliseMutablePath(rel);
    await _queued(() async {
      await _backend.remove(key);
      _sizes.remove(key);
    });
  }

  @override
  Future<void> deleteDir(String rel) async {
    final dir = normaliseMutablePath(rel);
    await _queued(() async {
      for (final key in _sizes.keys.where((k) => _under(k, dir)).toList()) {
        await _backend.remove(key);
        _sizes.remove(key);
      }
    });
  }

  @override
  Future<int> usedBytes(String relDir) async {
    final dir = normaliseStorePath(relDir);
    var total = 0;
    _sizes.forEach((key, size) {
      if (_under(key, dir)) total += size;
    });
    return total;
  }
}

/// Buffers [add]s and hands them to the backend on [close], and on a [flush]
/// once [BlobFileStore.writeBuffer] bytes have gathered. Like an `IOSink`,
/// [add] never throws: a failed write (a full quota) is reported by the
/// flush or close that carried it.
class _BlobSink implements IOSinkLike {
  _BlobSink(this._store, this._key);

  final BlobFileStore _store;
  final String _key;
  final _pending = BytesBuilder(copy: true);

  @override
  void add(List<int> data) => _pending.add(data);

  @override
  Future<void> flush() async {
    if (_pending.length >= _store.writeBuffer) await _write();
  }

  @override
  Future<void> close() => _write();

  Future<void> _write() async {
    if (_pending.isEmpty) return;
    await _store._append(_key, _pending.takeBytes());
  }
}
