import 'dart:convert';

import 'package:http/http.dart' as http;

import 'qf_config.dart';

/// Gets and caches Quran Foundation access tokens (OAuth2 client
/// credentials: HTTP Basic auth with the client id and secret, form body
/// `grant_type=client_credentials&scope=…`; tokens last 3600 s and there is
/// no refresh token, so a new one is requested shortly before expiry).
/// Through a proxy no token is needed and [headers] is empty.
class QfAuth {
  QfAuth({
    required http.Client client,
    required this.config,
    DateTime Function()? now,
    this.timeout = const Duration(seconds: 30),
  }) : _client = client,
       _now = now ?? DateTime.now;

  final http.Client _client;
  final QfConfig config;
  final DateTime Function() _now;
  final Duration timeout;

  /// Renew this long before the token expires.
  static const margin = Duration(seconds: 60);

  String? _token;
  DateTime? _expires;
  Future<String>? _pending;

  /// Headers every Content API request needs (`x-auth-token`, `x-client-id`).
  Future<Map<String, String>> headers() async {
    if (config.viaProxy) return const {};
    return {
      'x-auth-token': await _accessToken(),
      'x-client-id': config.clientId!,
    };
  }

  /// Drops the cached token (after a 401), so the next request gets a new one.
  void invalidate() {
    _token = null;
    _expires = null;
  }

  Future<String> _accessToken() {
    final token = _token, expires = _expires;
    if (token != null && expires != null && _now().isBefore(expires)) {
      return Future.value(token);
    }
    return _pending ??= _request().whenComplete(() => _pending = null);
  }

  Future<String> _request() async {
    if (!config.isConfigured) {
      throw StateError('Quran Foundation API credentials are not configured');
    }
    final basic = base64Encode(
      utf8.encode('${config.clientId}:${config.clientSecret}'),
    );
    final res = await _client
        .post(
          config.tokenUrl!,
          headers: {
            'Authorization': 'Basic $basic',
            'Content-Type': 'application/x-www-form-urlencoded',
          },
          body:
              'grant_type=client_credentials'
              '&scope=${Uri.encodeQueryComponent(config.scope)}',
        )
        .timeout(timeout);
    if (res.statusCode != 200) {
      throw http.ClientException(
        'Token request failed (HTTP ${res.statusCode})',
        config.tokenUrl,
      );
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final token = body['access_token'] as String?;
    if (token == null) throw const FormatException('No access_token');
    final seconds = (body['expires_in'] as num?)?.toInt() ?? 3600;
    _token = token;
    _expires = _now().add(Duration(seconds: seconds) - margin);
    return token;
  }
}
