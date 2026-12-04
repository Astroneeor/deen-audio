import 'dart:async';
import 'dart:convert';

import 'package:deen_audio/features/hadith/data/hadeethenc_categories.dart';
import 'package:deen_audio/features/hadith/data/hadeethenc_checkpoint.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/memory_file_store.dart';

/// Recorded HadeethEnc API answers (shapes as served on 2026-12-01).
http.Response _answer(http.Request req) {
  final q = req.url.queryParameters;
  if (req.url.path.endsWith('/categories/list/')) {
    return http.Response(
      jsonEncode([
        {
          'id': '3',
          'title': 'The Creed',
          'hadeeths_count': '2',
          'parent_id': null,
        },
        {'id': '30', 'title': 'Faith', 'hadeeths_count': '1', 'parent_id': '3'},
      ]),
      200,
    );
  }
  final pages = {
    '3': [
      ['1751', '2750'],
      ['2751'],
    ],
    '30': [
      ['2750', '404404'],
    ],
  }[q['category_id']]!;
  final page = int.parse(q['page']!);
  return http.Response(
    jsonEncode({
      'data': [
        for (final id in pages[page - 1]) {'id': id, 'title': 't'},
      ],
      'meta': {'current_page': '$page', 'last_page': pages.length},
    }),
    200,
  );
}

void main() {
  test('fetches the tree and every category\'s hadith, page by page', () async {
    final requests = <Uri>[];
    final fetcher = HadeethEncCategoryFetcher(
      client: MockClient((req) async {
        requests.add(req.url);
        return _answer(req);
      }),
    );
    final progress = <int>[];
    final (categories, links) = await fetcher.fetch(
      collectionId: 'hadeethenc-en',
      knownIds: {'1751', '2750', '2751'},
      onProgress: (done, _) => progress.add(done),
    );
    expect(categories.map((c) => (c.id, c.parentId, c.hadithCount)), [
      (3, null, 2),
      (30, 3, 1),
    ]);
    expect(links.toSet(), {
      (3, 'hadeethenc-en:1751'),
      (3, 'hadeethenc-en:2750'),
      (3, 'hadeethenc-en:2751'),
      (30, 'hadeethenc-en:2750'),
    });
    expect(progress.last, 2);
    expect(requests.every((u) => u.queryParameters['language'] == 'en'), true);
  });

  HadeethEncCategoryFetcher fetcherFor(
    Future<http.Response> Function(http.Request) handler, {
    List<Duration>? waits,
    int concurrency = 1,
  }) => HadeethEncCategoryFetcher(
    client: MockClient(handler),
    concurrency: concurrency,
    wait: (d) async => waits?.add(d),
  );

  test('a request that fails for a while is retried with a growing pause; '
      'a 429 waits as long as Retry-After asks', () async {
    final waits = <Duration>[];
    final tries = <String, int>{};
    final fetcher = fetcherFor((req) async {
      final key = req.url.queryParameters['category_id'] ?? 'list';
      final n = tries.update(key, (n) => n + 1, ifAbsent: () => 1);
      if (key == '3' && n <= 2) return http.Response('busy', 503);
      if (key == '30' && n == 1) {
        return http.Response('slow down', 429, headers: {'retry-after': '7'});
      }
      if (key == 'list' && n == 1) throw http.ClientException('reset');
      return _answer(req);
    }, waits: waits);
    final (categories, links) = await fetcher.fetch(
      collectionId: 'c',
      knownIds: {'1751', '2750', '2751'},
    );
    expect(categories, hasLength(2));
    expect(links, hasLength(4));
    expect(waits, const [
      Duration(seconds: 1), // the list, after a connection error
      Duration(seconds: 1), // category 3, first 503
      Duration(seconds: 2), // category 3, second 503
      Duration(seconds: 7), // category 30, Retry-After
    ]);
  });

  test('Retry-After is capped and never shortens the pause', () {
    final f = HadeethEncCategoryFetcher(
      client: MockClient((_) async => fail('')),
    );
    expect(f.retryPause(1, '86400'), HadeethEncCategoryFetcher.maxRetryAfter);
    expect(f.retryPause(3, '1'), const Duration(seconds: 4));
    expect(
      f.retryPause(2, 'Wed, 21 Oct 2026 07:28:00 GMT'),
      const Duration(seconds: 2),
    );
  });

  test('a request that keeps failing fails the fetch after the last try, '
      'with a reason that says how to continue', () async {
    var calls = 0;
    final fetcher = fetcherFor((req) async {
      if (req.url.path.endsWith('/categories/list/')) return _answer(req);
      calls++;
      return http.Response('nope', 503);
    });
    final failure = await fetcher
        .fetch(collectionId: 'c', knownIds: const {})
        .then<Object?>((_) => null, onError: (Object e) => e);
    expect(failure, isA<CategoryFetchFailure>());
    expect('$failure', contains('0 of 2 done'));
    expect('$failure', contains('HTTP 503'));
    expect('$failure', contains('Import again to continue'));
    expect(calls, 4, reason: 'one category, four tries; the other not started');
  });

  test('a request that got no answer in time is cancelled before the next '
      'try, not left running', () async {
    final client = _SlowOnce();
    final fetcher = HadeethEncCategoryFetcher(
      client: client,
      concurrency: 1,
      timeout: const Duration(milliseconds: 30),
      wait: (_) async {},
    );
    final (categories, _) = await fetcher.fetch(
      collectionId: 'c',
      knownIds: const {},
    );
    expect(categories, hasLength(2));
    expect(client.cancelled, 1);
  });

  test('a failure below HTTP (TLS handshake, bad connection) is retried too',
      () async {
    var calls = 0;
    final fetcher = fetcherFor((req) async {
      // dart:io's HandshakeException is not a ClientException.
      if (++calls <= 2) throw const _Handshake();
      return _answer(req);
    });
    final (categories, _) = await fetcher.fetch(
      collectionId: 'c',
      knownIds: const {},
    );
    expect(categories, hasLength(2));
  });

  test('a 404 is not retried', () async {
    var calls = 0;
    final fetcher = fetcherFor((_) async {
      calls++;
      return http.Response('gone', 404);
    });
    await expectLater(
      fetcher.fetch(collectionId: 'c', knownIds: const {}),
      throwsA(isA<CategoryFetchFailure>()),
    );
    expect(calls, 1);
  });

  test('the first failure stops the other workers', () async {
    final asked = <String>[];
    final fetcher = fetcherFor((req) async {
      if (req.url.path.endsWith('/categories/list/')) {
        return http.Response(
          jsonEncode([
            for (var i = 1; i <= 40; i++)
              {'id': '$i', 'title': 'c$i', 'hadeeths_count': '0'},
          ]),
          200,
        );
      }
      asked.add(req.url.queryParameters['category_id']!);
      return http.Response('gone', 404);
    }, concurrency: 4);
    await expectLater(
      fetcher.fetch(collectionId: 'c', knownIds: const {}),
      throwsA(isA<CategoryFetchFailure>()),
    );
    expect(asked.length, lessThanOrEqualTo(4));
  });

  group('checkpoint', () {
    late MemoryFileStore files;
    FileCategoryCheckpoint checkpoint([String tag = 'en v1']) =>
        FileCategoryCheckpoint(files, 'content/p/x.csv.categories', tag: tag);
    setUp(() => files = MemoryFileStore());

    test('a fetch that failed part-way continues: finished categories are '
        'not requested again', () async {
      var failThirty = true;
      final asked = <String>[];
      Future<http.Response> handler(http.Request req) async {
        final id = req.url.queryParameters['category_id'];
        if (id != null) asked.add(id);
        if (id == '30' && failThirty) return http.Response('down', 500);
        return _answer(req);
      }

      final first = checkpoint();
      final progress = <(int, int)>[];
      await expectLater(
        fetcherFor(handler).fetch(
          collectionId: 'c',
          knownIds: {'1751', '2750', '2751'},
          checkpoint: first,
        ),
        throwsA(
          isA<CategoryFetchFailure>()
              .having((f) => f.done, 'done', 1)
              .having((f) => f.total, 'total', 2),
        ),
      );
      await first.close();
      expect(asked.where((id) => id == '3'), hasLength(2), reason: '2 pages');

      // A new run (e.g. after restarting the app) with a new checkpoint
      // object on the same file.
      failThirty = false;
      asked.clear();
      final second = checkpoint();
      final (categories, links) = await fetcherFor(handler).fetch(
        collectionId: 'c',
        knownIds: {'1751', '2750', '2751'},
        checkpoint: second,
        onProgress: (done, total) => progress.add((done, total)),
      );
      expect(asked, ['30']);
      expect(progress, [(1, 2), (2, 2)]);
      expect(categories, hasLength(2));
      expect(links.toSet(), {
        (3, 'c:1751'),
        (3, 'c:2750'),
        (3, 'c:2751'),
        (30, 'c:2750'),
      });
      await second.clear();
      expect(await files.exists('content/p/x.csv.categories'), isFalse);
    });

    test('another version\'s checkpoint is discarded', () async {
      final old = checkpoint('en v1');
      await old.save(3, ['1']);
      await old.close();
      expect(await checkpoint('en v2').load(), isEmpty);
      expect(await files.exists('content/p/x.csv.categories'), isFalse);
    });

    test('a line cut short by a crash is skipped and later lines still '
        'count', () async {
      final a = checkpoint();
      await a.save(3, ['1', '2']);
      await a.close();
      files.files['content/p/x.csv.categories']!.addAll(
        utf8.encode('{"c":4,"h":["9"'),
      );
      final b = checkpoint();
      expect(await b.load(), {
        3: ['1', '2'],
      });
      await b.save(5, ['7']);
      await b.close();
      expect(await checkpoint().load(), {
        3: ['1', '2'],
        5: ['7'],
      });
    });
  });
}

class _Handshake implements Exception {
  const _Handshake();
}

/// Never answers the first request (until it is aborted); then answers like
/// the recorded API.
class _SlowOnce extends http.BaseClient {
  var _first = true;
  var cancelled = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (_first) {
      _first = false;
      await (request as http.Abortable).abortTrigger;
      cancelled++;
      throw http.RequestAbortedException(request.url);
    }
    final r = _answer(http.Request('GET', request.url));
    return http.StreamedResponse(Stream.value(r.bodyBytes), r.statusCode);
  }
}
