import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'hadith_import.dart';

/// Fetches HadeethEnc's category tree and which hadith each category holds
/// (the CSV has no categories). Only run as part of a download the user
/// asked for.
///
/// API (https://hadeethenc.com/api/v1/):
/// * `categories/list/?language=en` → `[{id, title, hadeeths_count,
///   parent_id}]` (ids and counts as strings);
/// * `hadeeths/list/?language=en&category_id=X&page=P&per_page=N` →
///   `{data: [{id, title, …}], meta: {current_page, last_page, …}}`; a
///   category lists its subcategories' hadith too.
class HadeethEncCategoryFetcher {
  HadeethEncCategoryFetcher({
    required http.Client client,
    Uri? base,
    this.language = 'en',
    this.concurrency = 4,
    this.perPage = 1000,
    this.timeout = const Duration(seconds: 30),
  }) : _client = client,
       _base = base ?? Uri.parse('https://hadeethenc.com/api/v1/');

  final http.Client _client;
  final Uri _base;
  final String language;
  final int concurrency;
  final int perPage;
  final Duration timeout;

  /// The categories and (category id, hadith key) links for the collection
  /// [collectionId]; links to hadith not in [knownIds] are dropped.
  /// [onProgress] receives (categories done, categories total).
  Future<(List<CategoryImport>, List<(int, String)>)> fetch({
    required String collectionId,
    required Set<String> knownIds,
    void Function(int done, int total)? onProgress,
  }) async {
    final list = await _get('categories/list/', {'language': language});
    if (list is! List) {
      throw const FormatException('HadeethEnc categories: expected a list');
    }
    final categories = <CategoryImport>[
      for (final (i, c) in list.indexed)
        if (c is Map<String, dynamic>)
          CategoryImport(
            id: _int(c['id']) ?? (throw const FormatException('category id')),
            parentId: _int(c['parent_id']),
            title: '${c['title']}',
            hadithCount: _int(c['hadeeths_count']) ?? 0,
            sortOrder: i,
          ),
    ];
    final links = <(int, String)>[];
    var next = 0;
    var done = 0;
    Future<void> worker() async {
      while (next < categories.length) {
        final category = categories[next++];
        for (final id in await _hadithIds(category.id)) {
          if (knownIds.contains(id))
            links.add((category.id, '$collectionId:$id'));
        }
        onProgress?.call(++done, categories.length);
      }
    }

    await Future.wait([for (var i = 0; i < concurrency; i++) worker()]);
    return (categories, links);
  }

  Future<List<String>> _hadithIds(int categoryId) async {
    final ids = <String>[];
    for (var page = 1; ; page++) {
      final body = await _get('hadeeths/list/', {
        'language': language,
        'category_id': '$categoryId',
        'page': '$page',
        'per_page': '$perPage',
      });
      if (body is! Map<String, dynamic> || body['data'] is! List) {
        throw FormatException('HadeethEnc category $categoryId: bad list');
      }
      for (final h in body['data'] as List) {
        if (h is Map && h['id'] != null) ids.add('${h['id']}');
      }
      final meta = body['meta'];
      final last = meta is Map ? _int(meta['last_page']) ?? 1 : 1;
      if (page >= last) return ids;
    }
  }

  Future<Object?> _get(String path, Map<String, String> query) async {
    final uri = _base.resolve(path).replace(queryParameters: query);
    final res = await _client.get(uri).timeout(timeout);
    if (res.statusCode != 200) {
      throw http.ClientException('HTTP ${res.statusCode}', uri);
    }
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  static int? _int(Object? v) =>
      v is int ? v : (v is String ? int.tryParse(v) : null);
}
