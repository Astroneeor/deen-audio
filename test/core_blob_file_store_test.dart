// The web app's file store (BlobFileStore) on its in-memory backend: what the
// shared FileStore tests in core_file_store_test.dart do not cover.
import 'dart:typed_data';

import 'package:deen_audio/core/storage/blob_backend.dart';
import 'package:deen_audio/core/storage/blob_file_store.dart';
import 'package:deen_audio/core/storage/file_store.dart';
import 'package:flutter_test/flutter_test.dart';

class _CountingBackend extends MemoryBlobBackend {
  int appends = 0;

  @override
  Future<void> append(String key, Uint8List data) {
    appends++;
    return super.append(key, data);
  }
}

Future<void> _write(FileStore s, String rel, List<int> bytes) async {
  final sink = await s.openAppend(rel);
  sink.add(bytes);
  await sink.close();
}

Future<List<int>> _read(FileStore s, String rel) =>
    s.openRead(rel).fold<List<int>>([], (all, c) => all..addAll(c));

void main() {
  test('files are still there when the store is opened again', () async {
    final backend = MemoryBlobBackend();
    final first = await BlobFileStore.open(backend);
    await _write(first, 'content/hadith/bukhari.json', [1, 2, 3]);
    await _write(first, 'timings/7/001.json', [4]);

    // A reload: a new store over what the browser kept.
    final second = await BlobFileStore.open(backend);
    expect(await second.exists('content/hadith/bukhari.json'), isTrue);
    expect(await second.size('content/hadith/bukhari.json'), 3);
    expect(await _read(second, 'timings/7/001.json'), [4]);
    expect(await second.usedBytes('content'), 3);
    expect(await second.usedBytes(''), 4);
  });

  test('a download in chunks: add, flush, add, close, then rename', () async {
    final backend = MemoryBlobBackend();
    final s = await BlobFileStore.open(backend, writeBuffer: 0);
    final sink = await s.openAppend('content/p/pack.csv.part');
    expect(await s.exists('content/p/pack.csv.part'), isTrue);
    sink.add([1, 2]);
    // Buffered until flushed, like a real sink.
    expect(await s.size('content/p/pack.csv.part'), 0);
    await sink.flush();
    expect(await s.size('content/p/pack.csv.part'), 2);
    sink.add([3]);
    sink.add([4, 5]);
    await sink.close();
    expect(await s.size('content/p/pack.csv.part'), 5);

    // Resume: appending to what is already there.
    await _write(s, 'content/p/pack.csv.part', [6]);
    await s.rename('content/p/pack.csv.part', 'content/p/pack.csv');
    expect(backend.blobs.keys, ['content/p/pack.csv']);
    expect(await _read(s, 'content/p/pack.csv'), [1, 2, 3, 4, 5, 6]);
  });

  test('rename replaces the target; a missing source throws', () async {
    final s = await BlobFileStore.open(MemoryBlobBackend());
    await _write(s, 'a/old.json', [9, 9, 9]);
    await _write(s, 'a/new.json.part', [1]);
    await s.rename('a/new.json.part', 'a/old.json');
    expect(await _read(s, 'a/old.json'), [1]);
    expect(await s.usedBytes('a'), 1);
    await expectLater(s.rename('a/gone', 'a/x'), throwsStateError);
    expect(await s.exists('a/x'), isFalse);
  });

  test('reading a missing file throws, like a real file', () async {
    final s = await BlobFileStore.open(MemoryBlobBackend());
    await expectLater(_read(s, 'nope.json'), throwsStateError);
  });

  test(
    'a full quota surfaces from flush/close, and the size stays honest',
    () async {
      final backend = MemoryBlobBackend();
      final s = await BlobFileStore.open(backend, writeBuffer: 0);
      await _write(s, 'content/p/a.part', [1, 2]);

      // Even creating a file fails when the quota is exhausted.
      backend.appendError = StateError('QuotaExceededError');
      await expectLater(s.openAppend('content/p/b.part'), throwsStateError);
      expect(await s.exists('content/p/b.part'), isFalse);
      backend.appendError = null;

      final sink = await s.openAppend('content/p/a.part');
      backend.appendError = StateError('QuotaExceededError');
      sink.add([3, 4, 5]); // does not throw
      await expectLater(sink.flush(), throwsStateError);
      expect(await s.size('content/p/a.part'), 2);

      // The store keeps working once there is room again.
      backend.appendError = null;
      await _write(s, 'content/p/a.part', [6]);
      expect(await s.size('content/p/a.part'), 3);
    },
  );

  test(
    'writes land in the order they were made, without awaiting each',
    () async {
      final s = await BlobFileStore.open(MemoryBlobBackend(), writeBuffer: 0);
      final sink = await s.openAppend('t/x.bin');
      sink.add([1]);
      final a = sink.flush();
      sink.add([2]);
      final b = sink.flush();
      final gone = s.delete('t/other.bin');
      await Future.wait([a, b, gone]);
      expect(await _read(s, 't/x.bin'), [1, 2]);
    },
  );

  test('a download that flushes every chunk writes once per buffer, not once '
      'per chunk; close writes the rest', () async {
    final backend = _CountingBackend();
    final s = await BlobFileStore.open(backend, writeBuffer: 10);
    final sink = await s.openAppend('content/p/big.part');
    final created = backend.appends;
    for (var i = 0; i < 9; i++) {
      sink.add([i, i, i]); // 3 bytes a chunk
      await sink.flush();
    }
    // 27 bytes in: written at 12 and 24, the last 3 still buffered.
    expect(backend.appends - created, 2);
    expect(await s.size('content/p/big.part'), 24);
    await sink.close();
    expect(backend.appends - created, 3);
    expect(await s.size('content/p/big.part'), 27);
    expect((await _read(s, 'content/p/big.part')).take(4), [0, 0, 0, 1]);
  });

  test('a quota error still surfaces when the write was buffered', () async {
    final backend = MemoryBlobBackend();
    final s = await BlobFileStore.open(backend, writeBuffer: 4);
    final sink = await s.openAppend('content/p/a.part');
    backend.appendError = StateError('QuotaExceededError');
    sink.add([1, 2]);
    await sink.flush(); // below the buffer: nothing written, nothing thrown
    sink.add([3, 4]);
    await expectLater(sink.flush(), throwsStateError);
    expect(await s.size('content/p/a.part'), 0);
  });

  test('the store reports which browser storage is behind it', () async {
    final s = await BlobFileStore.open(MemoryBlobBackend());
    expect(s.kind, 'memory');
  });

  test('MemoryBlobBackend appends rather than replaces', () async {
    final b = MemoryBlobBackend();
    await b.append('k', Uint8List.fromList([1]));
    await b.append('k', Uint8List.fromList([2, 3]));
    expect(await b.read('k'), [1, 2, 3]);
    expect(await b.list(), {'k': 3});
    await b.remove('k');
    expect(await b.read('k'), isNull);
  });
}
