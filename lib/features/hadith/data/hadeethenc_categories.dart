import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'hadeethenc_checkpoint.dart';
import 'hadith_import.dart';

/// The category fetch gave up. [toString] is the reason shown to the user.
class CategoryFetchFailure implements Exception {
  CategoryFetchFailure(this.done, this.total, this.cause);

  /// Categories finished (and checkpointed) out of [total].
  final int done;
  final int total;
  final Object cause;

  @override
  String toString() =>
      'Could not fetch the hadith categories from HadeethEnc '
      '($done of $total done): $cause. '
      'Import again to continue from where it stopped.';
}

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
///
/// That is one request per category (about 450). Each request is tried up to
/// [attempts] times with a growing pause, and finished categories are kept
/// in a [CategoryCheckpoint] so the next run only asks for the rest.
class HadeethEncCategoryFetcher {
  HadeethEncCategoryFetcher({
    required http.Client client,
    Uri? base,
    this.language = 'en',
    this.concurrency = 4,
    this.perPage = 1000,
    this.timeout = const Duration(seconds: 30),
    this.attempts = 4,
    this.backoff = const Duration(seconds: 1),
    Future<void> Function(Duration)? wait,
  }) : _client = client,
       _base = base ?? Uri.parse('https://hadeethenc.com/api/v1/'),
       _wait = wait ?? Future<void>.delayed;

  final http.Client _client;
  final Uri _base;
  final String language;
  final int concurrency;
  final int perPage;
  final Duration timeout;

  /// How often one request is tried before the fetch fails.
  final int attempts;

  /// The pause before the second try; it doubles for each further one.
  final Duration backoff;
  final Future<void> Function(Duration) _wait;

  /// The longest a server's `Retry-After` is honoured.
  static const maxRetryAfter = Duration(minutes: 1);

  var _failed = false;

  /// The categories and (category id, hadith key) links for the collection
  /// [collectionId]; links to hadith not in [knownIds] are dropped.
  /// [onProgress] receives (categories done, categories total). Categories
  /// already in [checkpoint] are not requested again. Throws
  /// [CategoryFetchFailure] when a request keeps failing.
  Future<(List<CategoryImport>, List<(int, String)>)> fetch({
    required String collectionId,
    required Set<String> knownIds,
    void Function(int done, int total)? onProgress,
    CategoryCheckpoint? checkpoint,
  }) async {
    _failed = false;
    final earlier = await checkpoint?.load() ?? const <int, List<String>>{};
    final List<CategoryImport> categories;
    try {
      categories = await _categories();
    } catch (e) {
      throw CategoryFetchFailure(0, 0, e);
    }
    final ids = <int, List<String>>{
      for (final c in categories)
        if (earlier[c.id] != null) c.id: earlier[c.id]!,
    };
    final todo = [
      for (final c in categories)
        if (!ids.containsKey(c.id)) c,
    ];
    if (ids.isNotEmpty) onProgress?.call(ids.length, categories.length);
    var next = 0;
    Object? failure;
    Future<void> worker() async {
      while (next < todo.length && !_failed) {
        final category = todo[next++];
        try {
          final fetched = await _hadithIds(category.id);
          ids[category.id] = fetched;
          unawaited(checkpoint?.save(category.id, fetched));
          onProgress?.call(ids.length, categories.length);
        } catch (e) {
          // The first failure stops the other workers too.
          failure ??= e;
          _failed = true;
        }
      }
    }

    await Future.wait([for (var i = 0; i < concurrency; i++) worker()]);
    if (failure != null) {
      throw CategoryFetchFailure(ids.length, categories.length, failure!);
    }
    final links = <(int, String)>[
      for (final c in categories)
        for (final id in ids[c.id]!)
          if (knownIds.contains(id)) (c.id, '$collectionId:$id'),
    ];
    return (categories, links);
  }

  Future<List<CategoryImport>> _categories() async {
    final list = await _get('categories/list/', {'language': language});
    if (list is! List) {
      throw const FormatException('HadeethEnc categories: expected a list');
    }
    return [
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

  /// GETs and decodes [path]. No answer in [timeout] (the request is then
  /// cancelled, not left running), a connection or TLS error, a 408, 425,
  /// 429 or 5xx is tried again (up to [attempts] in all) after a pause;
  /// other statuses and an answer that is not JSON fail at once.
  Future<Object?> _get(String path, Map<String, String> query) async {
    final uri = _base.resolve(path).replace(queryParameters: query);
    for (var attempt = 1; ; attempt++) {
      http.Response? res;
      Object error;
      final abort = Completer<void>();
      try {
        res = await _client
            .send(http.AbortableRequest('GET', uri, abortTrigger: abort.future))
            .then(http.Response.fromStream)
            .timeout(timeout);
        if (res.statusCode == 200) {
          return jsonDecode(utf8.decode(res.bodyBytes));
        }
        error = http.ClientException('HTTP ${res.statusCode}', uri);
        if (!_transient(res.statusCode)) throw error;
      } on TimeoutException {
        abort.complete();
        error = http.ClientException(
          'No answer in ${timeout.inSeconds} s',
          uri,
        );
      } on FormatException {
        rethrow;
      } on Exception catch (e) {
        // Also what dart:io throws below HTTP (TLS handshake, socket).
        if (res != null && !_transient(res.statusCode)) rethrow;
        error = e;
      }
      if (attempt >= attempts || _failed) throw error;
      await _wait(retryPause(attempt, res?.headers['retry-after']));
    }
  }

  static bool _transient(int status) =>
      status == 408 || status == 425 || status == 429 || status >= 500;

  /// The pause after failed try number [attempt] (1-based): [backoff]
  /// doubling each time, or the server's `Retry-After` seconds when longer
  /// (at most [maxRetryAfter]).
  Duration retryPause(int attempt, String? retryAfter) {
    final own = backoff * (1 << (attempt - 1));
    final asked = Duration(
      seconds: int.tryParse(retryAfter?.trim() ?? '') ?? 0,
    );
    final capped = asked > maxRetryAfter ? maxRetryAfter : asked;
    return capped > own ? capped : own;
  }

  static int? _int(Object? v) =>
      v is int ? v : (v is String ? int.tryParse(v) : null);
}
