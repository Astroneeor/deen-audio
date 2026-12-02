import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qf_proxy/config.dart';
import 'package:qf_proxy/qf_proxy.dart';
import 'package:test/test.dart';

void main() {
  late List<http.Request> upstream;
  late int tokensIssued;
  late DateTime now;
  late bool rejectNextApiCall;

  QfProxy proxy({int rateLimit = 0}) => QfProxy(
        ProxyConfig(
          clientId: 'client-1',
          clientSecret: 'very-secret',
          authUrl: 'https://auth.test',
          apiUrl: 'https://api.test',
          cacheTtl: const Duration(minutes: 10),
          cacheMaxEntries: 3,
          rateLimitPerMinute: rateLimit,
        ),
        client: MockClient((req) async {
          upstream.add(req);
          if (req.url.host == 'auth.test') {
            tokensIssued++;
            return http.Response(
                jsonEncode({'access_token': 'tok$tokensIssued', 'expires_in': 3600}),
                200);
          }
          if (rejectNextApiCall) {
            rejectNextApiCall = false;
            return http.Response('{"message":"expired"}', 401);
          }
          return http.Response(
              jsonEncode({'path': req.url.path, 'q': req.url.query}), 200,
              headers: {'content-type': 'application/json'});
        }),
        now: () => now,
      );

  setUp(() {
    upstream = [];
    tokensIssued = 0;
    now = DateTime.utc(2026, 12, 1);
    rejectNextApiCall = false;
  });

  Uri u(String path) => Uri.parse('http://proxy$path');

  test('forwards an allowed GET with the token and client id', () async {
    final p = proxy();
    final res = await p.handle('GET', u('/content/api/v4/chapters?language=en'));
    expect(res.status, 200);
    expect(jsonDecode(utf8.decode(res.body)),
        {'path': '/content/api/v4/chapters', 'q': 'language=en'});
    final token = upstream.first;
    expect(token.url.toString(), 'https://auth.test/oauth2/token');
    expect(token.body, contains('grant_type=client_credentials'));
    expect(token.headers['authorization'],
        'Basic ${base64Encode(utf8.encode('client-1:very-secret'))}');
    final api = upstream.last;
    expect(api.headers['x-auth-token'], 'tok1');
    expect(api.headers['x-client-id'], 'client-1');
    expect(res.headers['x-cache'], 'MISS');
  });

  test('caches responses and reuses the token', () async {
    final p = proxy();
    await p.handle('GET', u('/content/api/v4/verses/by_chapter/1?page=1'));
    final again =
        await p.handle('GET', u('/content/api/v4/verses/by_chapter/1?page=1'));
    expect(again.headers['x-cache'], 'HIT');
    await p.handle('GET', u('/content/api/v4/verses/by_chapter/2'));
    expect(tokensIssued, 1);
    expect(upstream.where((r) => r.url.host == 'api.test').length, 2);
  });

  test('cache entries expire, and the oldest are evicted', () async {
    final p = proxy();
    await p.handle('GET', u('/content/api/v4/chapters'));
    now = now.add(const Duration(minutes: 11));
    final stale = await p.handle('GET', u('/content/api/v4/chapters'));
    expect(stale.headers['x-cache'], 'MISS');
    for (final n in [1, 2, 3]) {
      await p.handle('GET', u('/content/api/v4/juzs/$n'));
    }
    final evicted = await p.handle('GET', u('/content/api/v4/chapters'));
    expect(evicted.headers['x-cache'], 'MISS');
  });

  test('a token is renewed before it expires and after a 401', () async {
    final p = proxy();
    await p.handle('GET', u('/content/api/v4/chapters/1'));
    now = now.add(const Duration(minutes: 59, seconds: 30));
    await p.handle('GET', u('/content/api/v4/chapters/2'));
    expect(tokensIssued, 2, reason: 'renewed a minute early');
    rejectNextApiCall = true;
    final res = await p.handle('GET', u('/content/api/v4/chapters/3'));
    expect(res.status, 200);
    expect(tokensIssued, 3);
  });

  test('anything outside the allow-list is refused without calling out',
      () async {
    final p = proxy();
    for (final path in [
      '/content/api/v4/users/me',
      '/auth/v1/user',
      '/content/api/v4/chapters/../users',
      '/content/api/v4/%2e%2e/users',
      '/oauth2/token',
    ]) {
      expect((await p.handle('GET', u(path))).status, 404, reason: path);
    }
    expect((await p.handle('POST', u('/content/api/v4/chapters'))).status, 405);
    expect(upstream, isEmpty);
  });

  test('health check, and the secret never appears in a response', () async {
    final p = proxy();
    final health = await p.handle('GET', u('/healthz'));
    expect(health.status, 200);
    final res = await p.handle('GET', u('/content/api/v4/chapters'));
    expect(utf8.decode(res.body), isNot(contains('very-secret')));
    expect(res.headers.values.join(), isNot(contains('tok1')));
  });

  test('rate limit per client address', () async {
    final p = proxy(rateLimit: 2);
    Future<int> hit() async =>
        (await p.handle('GET', u('/content/api/v4/chapters'), client: '1.2.3.4'))
            .status;
    expect([await hit(), await hit(), await hit()], [200, 200, 429]);
    expect((await p.handle('GET', u('/content/api/v4/chapters'),
            client: '5.6.7.8'))
        .status, 200);
    now = now.add(const Duration(minutes: 1));
    expect(await hit(), 200);
  });

  test('upstream failures are passed on as 502 and not cached', () async {
    final p = QfProxy(
      ProxyConfig(clientId: 'c', clientSecret: 's',
          authUrl: 'https://auth.test', apiUrl: 'https://api.test'),
      client: MockClient((req) async => req.url.host == 'auth.test'
          ? http.Response('{"access_token":"t","expires_in":60}', 200)
          : throw http.ClientException('down')),
    );
    final res = await p.handle('GET', u('/content/api/v4/chapters'));
    expect(res.status, 502);
  });
}
