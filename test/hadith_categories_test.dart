import 'dart:convert';

import 'package:deen_audio/features/hadith/data/hadeethenc_categories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Recorded HadeethEnc API answers (shapes as served on 2026-12-01).
http.Response _answer(http.Request req) {
  final q = req.url.queryParameters;
  if (req.url.path.endsWith('/categories/list/')) {
    return http.Response(
      jsonEncode([
        {'id': '3', 'title': 'The Creed', 'hadeeths_count': '2', 'parent_id': null},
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

  test('a failed request fails the fetch', () async {
    final fetcher = HadeethEncCategoryFetcher(
      client: MockClient((_) async => http.Response('nope', 503)),
    );
    expect(
      fetcher.fetch(collectionId: 'c', knownIds: const {}),
      throwsA(isA<http.ClientException>()),
    );
  });
}
