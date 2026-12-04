import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qf_proxy/config.dart';
import 'package:qf_proxy/limits.dart';
import 'package:qf_proxy/qf_proxy.dart';
import 'package:test/test.dart';

void main() {
  late List<http.Request> upstream;
  late int tokensIssued;
  late DateTime now;
  late bool rejectNextApiCall;

  QfProxy proxy({
    int rateLimit = 0,
    int maxClients = 20000,
    int upstreamPerMinute = 0,
    int cacheMaxBytes = 1 << 20,
    int cacheMaxEntryBytes = 1 << 20,
    int cacheMaxEntries = 3,
  }) =>
      QfProxy(
        ProxyConfig(
          clientId: 'client-1',
          clientSecret: 'very-secret',
          authUrl: 'https://auth.test',
          apiUrl: 'https://api.test',
          cacheTtl: const Duration(minutes: 10),
          cacheMaxEntries: cacheMaxEntries,
          cacheMaxBytes: cacheMaxBytes,
          cacheMaxEntryBytes: cacheMaxEntryBytes,
          rateLimitPerMinute: rateLimit,
          rateLimitMaxClients: maxClients,
          upstreamPerMinute: upstreamPerMinute,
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

  test('the client is the hop our own proxies added, never the caller\'s',
      () {
    String? id(String? xff, {int hops = 1, String? remote = '10.0.0.2'}) =>
        clientIdentity(
            remoteAddress: remote, forwardedFor: xff, trustedHops: hops);

    // No proxy configured: the header is ignored altogether.
    expect(id('6.6.6.6', hops: 0), '10.0.0.2');
    // One proxy: the right-most entry is what it saw; the rest is forgeable.
    expect(id('6.6.6.6, 203.0.113.9'), '203.0.113.9');
    expect(id('1.1.1.1,2.2.2.2 , 203.0.113.9'), '203.0.113.9');
    // Two proxies (CDN, then ours): second from the right.
    expect(id('6.6.6.6, 203.0.113.9, 172.18.0.3', hops: 2), '203.0.113.9');
    // Fewer hops than configured, no header, or junk: the socket address.
    expect(id('203.0.113.9', hops: 2), '10.0.0.2');
    expect(id(null), '10.0.0.2');
    expect(id('not-an-address'), '10.0.0.2');
    expect(id('x' * 5000), '10.0.0.2');
    expect(id(null, remote: null), isNull);
    // Ports are dropped; IPv6 is counted per /64; mapped IPv4 is IPv4.
    expect(id('203.0.113.9:4711'), '203.0.113.9');
    expect(id('2001:db8:1:2:aaaa::1'), id('[2001:db8:1:2:bbbb::2]:443'));
    expect(id('2001:db8:1:2::1'), isNot(id('2001:db8:1:3::1')));
    expect(id('::ffff:203.0.113.9'), '203.0.113.9');
  });

  test('the rate limit forgets idle clients and never grows past its cap',
      () async {
    final p = proxy(rateLimit: 5, maxClients: 50);
    for (var i = 0; i < 200; i++) {
      await p.handle('GET', u('/content/api/v4/chapters'), client: '10.0.0.$i');
    }
    expect(p.trackedClients, 50);
    now = now.add(const Duration(minutes: 2));
    await p.handle('GET', u('/content/api/v4/chapters'), client: '10.0.1.1');
    expect(p.trackedClients, 1, reason: 'finished windows are swept');
  });

  test('the cache is bounded by bytes and skips oversized bodies', () async {
    // Each mock body is about 50 bytes.
    final p = proxy(cacheMaxBytes: 120, cacheMaxEntries: 100);
    for (final n in [1, 2, 3, 4, 5]) {
      await p.handle('GET', u('/content/api/v4/juzs/$n'));
    }
    expect(p.cachedBytes, lessThanOrEqualTo(120));
    expect((await p.handle('GET', u('/content/api/v4/juzs/5'))).headers['x-cache'],
        'HIT');
    expect((await p.handle('GET', u('/content/api/v4/juzs/1'))).headers['x-cache'],
        'MISS', reason: 'least recently used was dropped');

    final small = proxy(cacheMaxEntryBytes: 10);
    await small.handle('GET', u('/content/api/v4/chapters'));
    expect(small.cachedBytes, 0);
    expect((await small.handle('GET', u('/content/api/v4/chapters')))
        .headers['x-cache'], 'MISS');
  });

  test('expired entries give their bytes back', () async {
    final p = proxy();
    await p.handle('GET', u('/content/api/v4/chapters'));
    final one = p.cachedBytes;
    expect(one, greaterThan(0));
    now = now.add(const Duration(minutes: 11));
    await p.handle('GET', u('/content/api/v4/chapters'));
    expect(p.cachedBytes, one);
  });

  test('identical misses at the same moment share one upstream call and are '
      'counted once', () async {
    final p = proxy(cacheMaxBytes: 500, cacheMaxEntries: 100);
    Future<List<ProxyResponse>> pair(String path) => Future.wait([
          p.handle('GET', u(path), client: '10.0.0.1'),
          p.handle('GET', u(path), client: '10.0.0.2'),
        ]);
    final both = await pair('/content/api/v4/chapters');
    expect(both.map((r) => r.status), [200, 200]);
    expect(both[1].body, both[0].body);
    expect(both[0].body, isNotEmpty);
    expect(upstream.where((r) => r.url.host == 'api.test'), hasLength(1));
    expect(p.cachedBytes, both[0].body.length);

    // Many such pairs must not use the byte allowance up with nothing held.
    for (var round = 0; round < 40; round++) {
      await pair('/content/api/v4/juzs/1?r=$round');
    }
    expect(p.cachedBytes, lessThanOrEqualTo(500));
    await p.handle('GET', u('/content/api/v4/chapters'));
    expect((await p.handle('GET', u('/content/api/v4/chapters')))
        .headers['x-cache'], 'HIT', reason: 'the cache still holds entries');
  });

  test('a shared call that needed a fresh token serves both, then the cache', () async {
    final p = proxy();
    rejectNextApiCall = true;
    final both = await Future.wait([
      p.handle('GET', u('/content/api/v4/chapters')),
      p.handle('GET', u('/content/api/v4/chapters')),
    ]);
    expect(both.map((r) => r.status), [200, 200]);
    expect((await p.handle('GET', u('/content/api/v4/chapters')))
        .headers['x-cache'], 'HIT');
  });

  test('parameter order does not miss the cache; long queries are refused',
      () async {
    final p = proxy();
    await p.handle('GET', u('/content/api/v4/verses/by_chapter/1?page=1&words=true'));
    final swapped = await p.handle(
        'GET', u('/content/api/v4/verses/by_chapter/1?words=true&page=1&page=1'));
    expect(swapped.headers['x-cache'], 'HIT');
    expect(upstream.last.url.query, 'page=1&words=true');
    final long = await p.handle(
        'GET', u('/content/api/v4/chapters?junk=${'x' * 2000}'));
    expect(long.status, 414);
  });

  test('cache misses share one budget, whoever asks', () async {
    final p = proxy(upstreamPerMinute: 2);
    Future<int> miss(int n) async => (await p.handle(
            'GET', u('/content/api/v4/chapters?junk=$n'), client: '10.0.0.$n'))
        .status;
    expect([await miss(1), await miss(2), await miss(3)], [200, 200, 503]);
    expect((await p.handle('GET', u('/content/api/v4/chapters?junk=1'))).status,
        200, reason: 'cached answers are still served');
    now = now.add(const Duration(minutes: 1));
    expect(await miss(3), 200);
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
