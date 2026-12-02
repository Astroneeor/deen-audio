import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'qf_auth.dart';
import 'qf_config.dart';
import 'qf_models.dart';

export 'qf_models.dart';

/// Quran Foundation Content API client. Only the app's user-initiated flows
/// call it (listing what can be downloaded, downloading it, and the weekly
/// Content Sync the terms require for downloaded resources).
///
/// Offline copies come only from Content Sync (`/resources/sync` and the
/// snapshots it points to), never from regular API responses, as the
/// developer terms require.
class QfClient {
  QfClient({
    required http.Client client,
    required QfAuth auth,
    this.timeout = const Duration(seconds: 60),
  }) : _client = client,
       _auth = auth;

  final http.Client _client;
  final QfAuth _auth;
  final Duration timeout;

  QfConfig get config => _auth.config;

  /// The resources of [group] that can be downloaded.
  Future<List<QfResource>> listResources(QfGroup group) async {
    final path = group.listPath;
    if (path == null) return const [];
    final body = jsonDecode(utf8.decode(await _get(path)));
    final list = body is Map<String, dynamic> ? body[group.listKey] : null;
    if (list is! List) throw const FormatException('Unexpected resource list');
    return [
      for (final r in list)
        if (r is Map<String, dynamic>) QfResource.fromJson(group, r),
    ];
  }

  /// The first sync page: everything matching [resources] (bootstrap), or
  /// the changes since [syncToken].
  Future<QfSyncPage> sync({
    required String resources,
    String? syncToken,
    int perPage = 100,
  }) async {
    // Encoded by hand: `;` between groups must be sent as %3B (a raw `;`
    // ends the parameter), and Uri leaves `;` alone in queries.
    String e(String v) => Uri.encodeQueryComponent(v);
    final query = [
      'resources=${e(resources)}',
      'per_page=$perPage',
      if (syncToken == null) 'bootstrap=true' else 'sync_token=${e(syncToken)}',
    ].join('&');
    return _page('/api/v4/resources/sync?$query');
  }

  /// The page at [nextPageUrl] (a relative path, used unchanged).
  Future<QfSyncPage> nextPage(String nextPageUrl) => _page(nextPageUrl);

  Future<QfSyncPage> _page(String path) async => QfSyncPage.fromJson(
    jsonDecode(utf8.decode(await _get(path))) as Map<String, dynamic>,
  );

  /// The raw bytes of a snapshot (`snapshot_url`); large ones are decoded
  /// off the UI isolate by the caller.
  Future<Uint8List> snapshot(String snapshotUrl) => _get(snapshotUrl);

  Future<Uint8List> _get(String pathAndQuery, {bool retried = false}) async {
    final url = config.resolve(pathAndQuery);
    final res = await _client
        .get(url, headers: await _auth.headers())
        .timeout(timeout);
    if (res.statusCode == 401 && !retried && !config.viaProxy) {
      _auth.invalidate();
      return _get(pathAndQuery, retried: true);
    }
    if (res.statusCode != 200) throw _error(res);
    return res.bodyBytes;
  }

  static QfApiException _error(http.Response res) {
    String? type;
    var message = '';
    try {
      final body = jsonDecode(res.body);
      if (body is Map) {
        type = (body['type'] ?? body['error'] ?? body['code'])?.toString();
        message = '${body['message'] ?? ''}';
      }
    } catch (_) {}
    return QfApiException(res.statusCode, type, message);
  }
}
