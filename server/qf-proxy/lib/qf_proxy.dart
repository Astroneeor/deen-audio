import 'dart:collection';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';
import 'limits.dart';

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
        _now = now ?? DateTime.now {
    _clients = ClientRateLimiter(
      perMinute: config.rateLimitPerMinute,
      maxClients: config.rateLimitMaxClients,
      now: _now,
    );
    _upstream = MinuteBudget(config.upstreamPerMinute, _now);
  }

  final ProxyConfig config;
  final http.Client _client;
  final DateTime Function() _now;

  String? _token;
  DateTime _tokenExpires = DateTime.fromMillisecondsSinceEpoch(0);
  Future<String>? _tokenRequest;
  final _cache = LinkedHashMap<String, _Cached>();
  int _cacheBytes = 0;
  final _inFlight = <String, Future<ProxyResponse>>{};
  late final ClientRateLimiter _clients;
  late final MinuteBudget _upstream;

  /// Longest query string forwarded; longer ones are refused.
  static const maxQueryLength = 1024;

  /// Response bytes held by the cache, and clients the rate limit remembers.
  int get cachedBytes => _cacheBytes;
  int get trackedClients => _clients.trackedClients;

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
    if (uri.query.length > maxQueryLength) {
      return ProxyResponse.json(414, {'error': 'query too long'});
    }
    if (client != null && _clients.limited(client)) {
      return ProxyResponse.json(429, {'error': 'too many requests'})
        ..headers['retry-after'] = '60';
    }

    final key = _canonical(uri);
    final cached = _cache.remove(key);
    if (cached != null) {
      if (cached.expires.isAfter(_now())) {
        _cache[key] = cached; // most recently used last
        return _withHeaders(cached.response, 'HIT');
      }
      _cacheBytes -= cached.response.body.length;
    }
    final running = _inFlight[key];
    if (running == null && !_upstream.take()) {
      return ProxyResponse.json(503, {'error': 'busy, try again shortly'})
        ..headers['retry-after'] = '60';
    }

    // Identical misses that arrive together share one upstream call (and
    // one unit of the budget above).
    final out = await (_inFlight[key] ??=
        _fetch(key).whenComplete(() {
      _inFlight.remove(key); // a block: returning the future would wait on it
    }));
    return out.status == 502 ? out : _withHeaders(out, 'MISS');
  }

  Future<ProxyResponse> _fetch(String key) async {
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
      return out;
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

  /// Path plus the query with its parameters sorted and exact repeats
  /// dropped, so the same request in another order shares one cache entry.
  static String _canonical(Uri uri) {
    if (!uri.hasQuery || uri.query.isEmpty) return uri.path;
    final parts = uri.query.split('&').where((p) => p.isNotEmpty).toSet()
        .toList()
      ..sort();
    return parts.isEmpty ? uri.path : '${uri.path}?${parts.join('&')}';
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
    final size = res.body.length;
    if (size > config.cacheMaxEntryBytes || size > config.cacheMaxBytes) return;
    // Never count a key twice: give back what it held before.
    final old = _cache.remove(key);
    if (old != null) _cacheBytes -= old.response.body.length;
    _cache[key] = _Cached(res, _now().add(config.cacheTtl));
    _cacheBytes += size;
    while (_cache.length > config.cacheMaxEntries ||
        _cacheBytes > config.cacheMaxBytes) {
      final oldest = _cache.remove(_cache.keys.first)!;
      _cacheBytes -= oldest.response.body.length;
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
