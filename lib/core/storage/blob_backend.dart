import 'dart:typed_data';

/// The little a browser has to offer for [BlobFileStore] to keep files: named
/// blobs that can be listed, read whole, appended to and removed. Keys are
/// normalised store paths (`timings/7/001.json`).
///
/// Implementations: OPFS and IndexedDB in the browser (see
/// lib/core/platform/web/), [MemoryBlobBackend] as the last resort and in
/// tests.
abstract class BlobBackend {
  /// Short name of the storage in use: `opfs`, `indexedDb` or `memory`.
  String get kind;

  /// Every stored key with its size in bytes.
  Future<Map<String, int>> list();

  /// The whole blob, or null if there is none under [key].
  Future<Uint8List?> read(String key);

  /// Adds [data] to the end of [key], creating it if needed.
  Future<void> append(String key, Uint8List data);

  /// Removes [key]; no-op if it does not exist.
  Future<void> remove(String key);
}

/// [BlobBackend] that keeps everything in memory: used in tests, and in a
/// browser that offers neither OPFS nor IndexedDB (files then last until the
/// tab is closed).
class MemoryBlobBackend implements BlobBackend {
  final Map<String, Uint8List> blobs = {};

  /// When set, [append] fails with it (a full quota, in tests).
  Object? appendError;

  @override
  String get kind => 'memory';

  @override
  Future<Map<String, int>> list() async => {
    for (final e in blobs.entries) e.key: e.value.length,
  };

  @override
  Future<Uint8List?> read(String key) async => blobs[key];

  @override
  Future<void> append(String key, Uint8List data) async {
    final error = appendError;
    if (error != null) throw error;
    final before = blobs[key];
    blobs[key] = before == null
        ? Uint8List.fromList(data)
        : (Uint8List(before.length + data.length)
            ..setAll(0, before)
            ..setAll(before.length, data));
  }

  @override
  Future<void> remove(String key) async => blobs.remove(key);
}
