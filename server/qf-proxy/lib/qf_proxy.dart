import 'dart:collection';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';

/// A response, independent of dart:io so the proxy is testable.
class ProxyResponse {
  ProxyResponse(this.status, this.body, [Map<String, String>? headers])
      : headers = headers ?? {};
  final int status;
  final List<int> body;
  final Map<String, String> headers;

  factory ProxyResponse.json(int status, Object body) => ProxyResponse(
      status, utf8.encode(jsonEncode(body)), {'content-type': 'application/json'});
}

class _Cached {
  _Cached(this.response, this.expires);
  final ProxyResponse response;
  final DateTime expires;
}

/// Forwards allow-listed GET requests under `/content/api/v4/` to the Quran
/// Foundation API with an OAuth2 client-credentials token, caching
/// successful responses. The client secret and the token never leave the
/// server.
class QfProxy {
  QfProxy(this.config, {http.Client? client, DateTime Function()? now})
      : _client = client ?? http.Client(),
        _now = now ?? DateTime.now;

  final ProxyConfig config;
  final http.Client _client;
  final DateTime Function() _now;

  String? _token;
  DateTime _tokenExpires = DateTime.fromMillisecondsSinceEpoch(0);
  Future<String>? _tokenRequest;
  final _cache = LinkedHashMap<String, _Cached>();
  final _hits = <String, List<DateTime>>{};

  static const _cors = {
    'access-control-allow-origin': '*',
    'access-control-allow-methods': 'GET, OPTIONS',
  };

  /// [client] is the caller's address, for the rate limit.
  Future<ProxyResponse> handle(String method, Uri uri, {String? client}) async {
    if (uri.path == '/healthz') return ProxyResponse.json(200, {'ok': true});
    if (method == 'OPTIONS') return ProxyResponse(204, const [], {..._cors});
    if (method != 'GET' && method != 'HEAD') {
      return ProxyResponse.json(405, {'error': 'method not allowed'});
    }
    if (!_allowed(uri.path)) return ProxyResponse.json(404, {'error': 'not found'});
    if (client != null && _limited(client)) {
      return ProxyResponse.json(429, {'error': 'too many requests'})
        ..headers['retry-after'] = '60';
    }

    final key = uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path;
    final cached = _cache.remove(key);
    if (cached != null && cached.expires.isAfter(_now())) {
      _cache[key] = cached; // most recently used last
      return _withHeaders(cached.response, 'HIT');
    }

    try {
      var res = await _forward(key, await _accessToken());
      if (res.statusCode == 401) {
        _token = null; // revoked or expired early: one fresh try
        res = await _forward(key, await _accessToken());
      }
      final out = ProxyResponse(res.statusCode, res.bodyBytes, {
        'content-type': res.headers['content-type'] ?? 'application/json',
      });
      if (res.statusCode == 200) _store(key, out);
      return _withHeaders(out, 'MISS');
    } catch (_) {
      return ProxyResponse.json(502, {'error': 'upstream unavailable'});
    }
  }

  bool _allowed(String path) {
    if (!path.startsWith(ProxyConfig.pathPrefix)) return false;
    final lower = path.toLowerCase();
    if (lower.contains('..') || lower.contains('%2e') || lower.contains('%2f')) {
      return false;
    }
    final rest = path.substring(ProxyConfig.pathPrefix.length);
    return config.allowedPrefixes
        .any((p) => rest == p || rest.startsWith(p.endsWith('/') ? p : '$p/'));
  }

  bool _limited(String client) {
    final limit = config.rateLimitPerMinute;
    if (limit <= 0) return false;
    final since = _now().subtract(const Duration(minutes: 1));
    final hits = (_hits[client] ?? [])..removeWhere((t) => !t.isAfter(since));
    _hits[client] = hits;
    if (hits.length >= limit) return true;
    hits.add(_now());
    return false;
  }

  Future<http.Response> _forward(String pathAndQuery, String token) =>
      _client.get(Uri.parse('${config.apiUrl}$pathAndQuery'), headers: {
        'x-auth-token': token,
        'x-client-id': config.clientId,
        'accept': 'application/json',
      });

  Future<String> _accessToken() {
    final t = _token;
    if (t != null && _now().isBefore(_tokenExpires)) return Future.value(t);
    return _tokenRequest ??= _fetchToken().whenComplete(() => _tokenRequest = null);
  }

  Future<String> _fetchToken() async {
    final basic = base64Encode(
        utf8.encode('${config.clientId}:${config.clientSecret}'));
    final res = await _client.post(
      Uri.parse('${config.authUrl}/oauth2/token'),
      headers: {
        'authorization': 'Basic $basic',
        'content-type': 'application/x-www-form-urlencoded',
      },
      body: 'grant_type=client_credentials&scope=content',
    );
    if (res.statusCode != 200) {
      throw StateError('token request failed: ${res.statusCode}');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final expiresIn = (json['expires_in'] as num?)?.toInt() ?? 3600;
    _token = json['access_token'] as String;
    // Renew a minute early so a request never carries an expiring token.
    _tokenExpires = _now().add(Duration(seconds: expiresIn - 60));
    return _token!;
  }

  void _store(String key, ProxyResponse res) {
    _cache[key] = _Cached(res, _now().add(config.cacheTtl));
    while (_cache.length > config.cacheMaxEntries) {
      _cache.remove(_cache.keys.first);
    }
  }

  ProxyResponse _withHeaders(ProxyResponse r, String cache) =>
      ProxyResponse(r.status, r.body, {
        ...r.headers,
        ..._cors,
        'x-cache': cache,
        if (r.status == 200)
          'cache-control': 'public, max-age=${config.cacheTtl.inSeconds}',
      });

  void close() => _client.close();
}
