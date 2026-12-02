// Ayah timings in the catalog and the download service: parsed from the
// catalog, fetched after the audio, kept beside it, deleted with it.
import 'dart:convert';
import 'dart:io';

import 'package:deen_audio/core/models/ayah_timings.dart';
import 'package:deen_audio/features/downloads/data/catalog.dart';
import 'package:deen_audio/features/downloads/data/download_models.dart';
import 'package:deen_audio/features/downloads/data/download_service.dart';
import 'package:deen_audio/features/downloads/data/timings_fetcher.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/download_harness.dart';
import 'support/qdc_fixture.dart';

const _timingsPath = '$fatihaFinal.timings.json';

/// The fixture catalog with timings offered for Al-Faatiha, describing the
/// fixture's own Al-Faatiha URL.
Catalog _timedCatalog({String? timingsUrl}) {
  final json =
      jsonDecode(File('test/fixtures/catalog_fixture.json').readAsStringSync())
          as Map<String, dynamic>;
  final file =
      ((json['packs'] as List).first['files'] as List).first
          as Map<String, dynamic>;
  file['timingsUrl'] = timingsUrl ?? 'https://example.com/timings/001.json';
  return Catalog.parse(jsonEncode(json));
}

String _fatihaTimings() => qdcBody(audio: 'https://example.com/audio/001.mp3');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('catalog', () {
    test('a reciter file may offer timings', () {
      final f = _timedCatalog().file(fatiha)!;
      expect(f.timingsUrl, Uri.parse('https://example.com/timings/001.json'));
      expect(_timedCatalog().file(ikhlaas)!.timingsUrl, isNull);
    });

    test('a non-http timings URL is rejected', () {
      expect(
        () => _timedCatalog(timingsUrl: 'file:///etc/passwd'),
        throwsFormatException,
      );
    });

    test('a scans file may not offer timings', () {
      final json =
          jsonDecode(
                File('test/fixtures/catalog_fixture.json').readAsStringSync(),
              )
              as Map<String, dynamic>;
      ((json['packs'] as List).last['files'] as List).first['timingsUrl'] =
          'https://example.com/t.json';
      expect(() => Catalog.parse(jsonEncode(json)), throwsFormatException);
    });

    test('every bundled reciter file has timings for its own recording', () {
      final c = Catalog.parse(
        File('assets/catalog/catalog.json').readAsStringSync(),
      );
      for (final pack in c.packs.where(
        (p) => p.kind == PackKind.quranReciter,
      )) {
        expect(pack.timingsNote, contains('quran.com'), reason: pack.id);
        for (final f in pack.files) {
          final t = f.timingsUrl!;
          expect(t.host, 'api.qurancdn.com', reason: f.id);
          expect(t.queryParameters['chapter'], '${f.surahNumber}');
          expect(t.queryParameters['segments'], 'true');
          expect(f.url.path, startsWith('/qdc/'), reason: f.id);
          expect(f.sizeBytes, isPositive, reason: f.id);
        }
      }
    });
  });

  group('TimingsFetcher', () {
    final h = DownloadHarness();
    late TimingsFetcher fetcher;
    late CatalogFile file;
    setUp(() {
      h.setUp();
      h.server.bodies['/timings/001.json'] = utf8.encode(_fatihaTimings());
      fetcher = TimingsFetcher(client: h.server.client, files: h.files);
      file = _timedCatalog().file(fatiha)!;
    });
    tearDown(h.tearDown);

    Future<void> putAudio([List<int> body = fatihaBody]) async {
      final sink = await h.files.openAppend(fatihaFinal);
      sink.add(body);
      await sink.close();
    }

    test('saves the timings beside the audio in the app format', () async {
      await putAudio();
      expect(await fetcher.fetch(file, fatihaFinal), TimingsResult.saved);
      final saved = AyahTimings.decode(
        utf8.decode(h.files.bytesOf(_timingsPath)!),
      );
      expect(saved.surahNumber, 1);
      expect(saved.spans.length, 3);
      expect(h.files.bytesOf('$_timingsPath.part'), isNull);
    });

    test('does not ask again when the timings are already there', () async {
      await putAudio();
      await fetcher.fetch(file, fatihaFinal);
      h.server.requests.clear();
      expect(await fetcher.fetch(file, fatihaFinal), TimingsResult.present);
      expect(h.server.requests, isEmpty);
    });

    test('is not offered for a file without a timings URL', () async {
      final plain = _timedCatalog().file(ikhlaas)!;
      expect(await fetcher.fetch(plain, 'x.mp3'), TimingsResult.notOffered);
      expect(h.server.requests, isEmpty);
    });

    test('refuses audio that is not the catalog recording', () async {
      await putAudio([1, 2, 3]); // older download, different size
      expect(
        await fetcher.fetch(file, fatihaFinal),
        TimingsResult.audioMismatch,
      );
      expect(h.server.requests, isEmpty);
      expect(h.files.bytesOf(_timingsPath), isNull);
    });

    test('a failed request or bad answer leaves nothing behind', () async {
      await putAudio();
      h.server.statusFor['/timings/001.json'] = 404;
      expect(await fetcher.fetch(file, fatihaFinal), TimingsResult.failed);
      h.server.statusFor.clear();
      h.server.bodies['/timings/001.json'] = utf8.encode(
        qdcBody(audio: 'https://example.com/elsewhere.mp3'),
      );
      expect(await fetcher.fetch(file, fatihaFinal), TimingsResult.failed);
      expect(h.files.files.keys.where((k) => k.contains('timings')), isEmpty);
    });
  });

  group('DownloadService with timings', () {
    final h = DownloadHarness();
    late List<bool> timingsAtDone;
    setUp(() {
      h.setUp();
      h.server.bodies['/timings/001.json'] = utf8.encode(_fatihaTimings());
      timingsAtDone = [];
    });
    tearDown(h.tearDown);

    DownloadService timed() => DownloadService(
      client: h.server.client,
      files: h.files,
      repo: h.repo,
      catalog: _timedCatalog(),
      timings: TimingsFetcher(client: h.server.client, files: h.files),
      onFileDone: (_, __, ___) =>
          timingsAtDone.add(h.files.bytesOf(_timingsPath) != null),
    );

    test('fetches timings after the audio, before the file is done', () async {
      await h.replaceService(timed);
      await h.service.enqueueFile(fatiha);
      await h.service.whenIdle();
      expect((await h.row(fatiha)).status, DownloadStatus.done);
      expect(timingsAtDone, [true]);
      expect(h.server.requests.map((r) => r.url.path), [
        fatihaUrl,
        '/timings/001.json',
      ]);
    });

    test('a timings failure still finishes the audio', () async {
      h.server.statusFor['/timings/001.json'] = 500;
      await h.replaceService(timed);
      await h.service.enqueueFile(fatiha);
      await h.service.whenIdle();
      expect((await h.row(fatiha)).status, DownloadStatus.done);
      expect(timingsAtDone, [false]);
    });

    test('enqueueing a finished file fetches its missing timings', () async {
      h.server.statusFor['/timings/001.json'] = 500;
      await h.replaceService(timed);
      await h.service.enqueueFile(fatiha);
      await h.service.whenIdle();
      h.server.statusFor.clear();
      await h.service.enqueueFile(fatiha);
      await h.service.whenIdle();
      expect(h.files.bytesOf(_timingsPath), isNotNull);
      expect(
        h.server.requests.where((r) => r.url.path == fatihaUrl).length,
        1,
        reason: 'the audio is not downloaded again',
      );
    });

    test('deleting the file deletes its timings', () async {
      await h.replaceService(timed);
      await h.service.enqueueFile(fatiha);
      await h.service.whenIdle();
      await h.service.deleteFile(fatiha);
      expect(h.files.bytesOf(_timingsPath), isNull);
      expect(h.files.bytesOf(fatihaFinal), isNull);
    });
  });
}
