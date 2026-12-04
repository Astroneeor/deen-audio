// Downloads from a server that gzip-encodes its answers (jsDelivr does for
// every hadith JSON). These tests use a real loopback HTTP server and the
// real dart:io client, because the transparent decompression that caused the
// bug lives in dart:io and a fake client cannot show it.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/features/downloads/data/catalog.dart';
import 'package:deen_audio/features/downloads/data/download_models.dart';
import 'package:deen_audio/features/downloads/data/download_repository.dart';
import 'package:deen_audio/features/downloads/data/download_transfer.dart';
import 'package:deen_audio/features/downloads/data/transfer_support.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import 'support/memory_file_store.dart';
import 'support/test_database.dart';

/// Highly compressible, so the gzip length is far from the real length.
final List<int> _body = utf8.encode('{"hadiths":[${'"نص الحديث",' * 400}""]}');
final List<int> _gzipped = gzip.encode(_body);

/// A loopback server that behaves like a CDN: gzip when the client accepts
/// it (or always, with [alwaysGzip]), ranges over the bytes it sends.
class _GzipServer {
  late HttpServer _server;
  bool alwaysGzip = false;
  final acceptEncodings = <String?>[];

  Uri get url => Uri.parse('http://127.0.0.1:${_server.port}/ara.min.json');

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen((req) async {
      final accept = req.headers.value(HttpHeaders.acceptEncodingHeader);
      acceptEncodings.add(accept);
      final useGzip = alwaysGzip || (accept ?? '').contains('gzip');
      final bytes = useGzip ? _gzipped : _body;
      final res = req.response;
      if (useGzip) res.headers.set(HttpHeaders.contentEncodingHeader, 'gzip');
      final range = RegExp(
        r'^bytes=(\d+)-$',
      ).firstMatch(req.headers.value(HttpHeaders.rangeHeader) ?? '');
      var start = 0;
      if (range != null) {
        start = int.parse(range.group(1)!);
        res.statusCode = HttpStatus.partialContent;
        res.headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes $start-${bytes.length - 1}/${bytes.length}',
        );
      }
      res.contentLength = bytes.length - start;
      res.add(bytes.sublist(start));
      await res.close();
    });
  }

  Future<void> stop() => _server.close(force: true);
}

void main() {
  late _GzipServer server;
  late AppDatabase db;
  late DownloadRepository repo;
  late MemoryFileStore files;
  late http.Client client;

  setUp(() async {
    // flutter_test replaces HttpClient with one that answers 400.
    HttpOverrides.global = null;
    server = _GzipServer();
    await server.start();
    db = testDatabase();
    repo = DownloadRepository(db);
    files = MemoryFileStore(base: '/store');
    client = IOClient(HttpClient());
  });

  tearDown(() async {
    client.close();
    await server.stop();
    await db.close();
  });

  CatalogFile file() => CatalogFile(
    id: 'ara-json',
    title: 'Arabic edition',
    url: server.url,
    fileName: 'ara.min.json',
    sizeBytes: _body.length,
    checksum: sha256.convert(_body).toString(),
    checksumAlgo: 'sha256',
  );

  Future<TransferOutcome> run() async {
    await repo.record(
      'ara',
      file(),
      'hadith/ara.min.json',
      DownloadStatus.queued,
      0,
    );
    return DownloadTransfer(
      client: client,
      files: files,
      repo: repo,
      file: file(),
      relativePath: 'hadith/ara.min.json',
    ).run();
  }

  test('the server would gzip: the transfer asks for identity and the catalog '
      'size and checksum match', () async {
    expect(_gzipped.length, lessThan(_body.length ~/ 4));
    expect(await run(), TransferOutcome.done);
    expect(server.acceptEncodings, ['identity']);
    expect(files.bytesOf('hadith/ara.min.json'), _body);
    final row = (await repo.get('ara-json'))!;
    expect(row.status, DownloadStatus.done);
    expect(row.error, isNull);
    expect(row.bytesDone, _body.length);
  });

  test('a server that gzips anyway: the compressed Content-Length is not '
      'compared with the catalog, the decoded file is verified', () async {
    server.alwaysGzip = true;
    expect(await run(), TransferOutcome.done);
    expect(files.bytesOf('hadith/ara.min.json'), _body);
    expect((await repo.get('ara-json'))!.status, DownloadStatus.done);
  });

  test('resume asks for identity bytes, so the range lines up with the '
      'part on disk', () async {
    files.files['hadith/ara.min.json.part'] = List.of(_body.sublist(0, 1000));
    final outcome = await run();
    expect((await repo.get('ara-json'))!.error, isNull);
    expect(outcome, TransferOutcome.done);
    expect(server.acceptEncodings, ['identity']);
    expect(files.bytesOf('hadith/ara.min.json'), _body);
  });

  test('a 206 over gzip bytes is refused: the part is discarded and the '
      'next attempt starts clean', () async {
    server.alwaysGzip = true;
    files.files['hadith/ara.min.json.part'] = List.of(_body.sublist(0, 100));
    expect(await run(), TransferOutcome.failed);
    final row = (await repo.get('ara-json'))!;
    expect(row.error, contains('wrong position'));
    expect(await files.exists('hadith/ara.min.json.part'), isFalse);

    expect(await run(), TransferOutcome.done);
    expect(files.bytesOf('hadith/ara.min.json'), _body);
  });

  group('serverTotal', () {
    http.Response res(int code, Map<String, String> headers) =>
        http.Response.bytes(List.filled(10, 0), code, headers: headers);

    test('is unknown for a content-encoded 200 or 206', () {
      expect(
        serverTotal(
          res(200, {'content-encoding': 'gzip', 'content-length': '10'}),
          0,
        ),
        isNull,
      );
      expect(
        serverTotal(
          res(206, {
            'content-encoding': 'br',
            'content-range': 'bytes 5-14/15',
          }),
          5,
        ),
        isNull,
      );
    });

    test('still reads an identity answer', () {
      expect(serverTotal(res(200, {'content-encoding': 'identity'}), 0), 10);
      expect(serverTotal(res(206, {'content-range': 'bytes 5-14/15'}), 5), 15);
    });

    test('contentRangeStart is unknown for a content-encoded 206', () {
      final encoded = res(206, {
        'content-encoding': 'gzip',
        'content-range': 'bytes 5-14/15',
      });
      expect(contentRangeStart(encoded), isNull);
    });
  });
}
