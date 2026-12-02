import 'dart:convert';

import 'package:deen_audio/core/network/quran_foundation/qf_auth.dart';
import 'package:deen_audio/core/network/quran_foundation/qf_client.dart';
import 'package:deen_audio/core/network/quran_foundation/qf_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support/qf_fixtures.dart';

const _sync = '/content/api/v4/resources/sync';

void main() {
  group('QfConfig', () {
    test('is not configured without credentials or a proxy', () {
      expect(QfConfig.from().isConfigured, isFalse);
      expect(
        QfConfig.from(clientId: 'a', clientSecret: 'b').isConfigured,
        isTrue,
      );
    });

    test('a proxy needs no credentials and gets no token URL', () {
      final c = QfConfig.from(proxyUrl: 'https://proxy.example/qf');
      expect(c.isConfigured, isTrue);
      expect(c.viaProxy, isTrue);
      expect(
        c.resolve('/api/v4/resources/sync?a=1').toString(),
        'https://proxy.example/qf/api/v4/resources/sync?a=1',
      );
    });

    test('prelive uses the pre-live hosts', () {
      final c = QfConfig.from(
        environment: 'prelive',
        clientId: 'a',
        clientSecret: 'b',
      );
      expect(c.tokenUrl, QfConfig.preliveToken);
      expect(c.contentBase, QfConfig.prelive);
    });
  });

  group('QfAuth', () {
    test('requests a client-credentials token once and caches it', () async {
      final log = <http.Request>[];
      var now = DateTime.utc(2026, 12, 1);
      final auth = QfAuth(
        client: qfMockClient({'/oauth2/token': QfFixtures.token()}, log),
        config: QfConfig.from(clientId: 'id', clientSecret: 'secret'),
        now: () => now,
      );
      expect(await auth.headers(), {
        'x-auth-token': 'token-1',
        'x-client-id': 'id',
      });
      await auth.headers();
      expect(log, hasLength(1));
      final req = log.single;
      expect(req.method, 'POST');
      expect(
        req.headers['Authorization'],
        'Basic ${base64Encode(utf8.encode('id:secret'))}',
      );
      expect(req.body, 'grant_type=client_credentials&scope=content');

      now = now.add(const Duration(minutes: 59, seconds: 30));
      await auth.headers();
      expect(log, hasLength(2), reason: 'renewed shortly before expiry');
    });

    test('through a proxy sends no credentials', () async {
      final log = <http.Request>[];
      final auth = QfAuth(
        client: qfMockClient({}, log),
        config: QfConfig.from(proxyUrl: 'https://proxy.example'),
      );
      expect(await auth.headers(), isEmpty);
      expect(log, isEmpty);
    });
  });

  group('QfClient', () {
    late List<http.Request> log;
    QfClient client(Map<String, Object> routes) {
      log = [];
      final http_ = qfMockClient({
        '/oauth2/token': QfFixtures.token(),
        ...routes,
      }, log);
      return QfClient(
        client: http_,
        auth: QfAuth(
          client: http_,
          config: QfConfig.from(clientId: 'id', clientSecret: 's'),
        ),
      );
    }

    test('lists translations', () async {
      final c = client({
        '/content/api/v4/resources/translations': QfFixtures.translationsList(),
      });
      final list = await c.listResources(QfGroup.translations);
      expect(list.single.id, 131);
      expect(list.single.authorName, 'Placeholder Author');
      expect(list.single.packId, 'qf-translations-131');
      expect(log.last.headers['x-auth-token'], 'token-1');
    });

    test('bootstrap sync encodes the resource filter', () async {
      final c = client({
        '$_sync?resources=translations%3A131%3Btafsirs%3A169&per_page=100&bootstrap=true':
            QfFixtures.page([], token: 'T1'),
      });
      final page = await c.sync(resources: 'translations:131;tafsirs:169');
      expect(page.nextSyncToken, 'T1');
      expect(page.hasMore, isFalse);
    });

    test('a 401 renews the token once', () async {
      var calls = 0;
      final c = client({});
      final http_ = qfMockClient({'/oauth2/token': QfFixtures.token()}, log);
      final retrying = QfClient(
        client: _Wrap(http_, (req) {
          if (req.url.path.endsWith('/translations') && calls++ == 0) {
            return http.Response('{}', 401);
          }
          return null;
        }),
        auth: QfAuth(client: http_, config: c.config),
      );
      await expectLater(
        retrying.listResources(QfGroup.translations),
        throwsA(isA<QfApiException>().having((e) => e.status, 'status', 404)),
      );
      expect(calls, 2);
      expect(log.where((r) => r.url.path == '/oauth2/token'), hasLength(2));
    });

    test('API errors carry their type', () async {
      final c = client({
        '$_sync?resources=translations%3A131&per_page=100&sync_token=old': (
          409,
          {
            'type': 'resync_required',
            'message': 'Token too old',
            'success': false,
          },
        ),
      });
      await expectLater(
        c.sync(resources: 'translations:131', syncToken: 'old'),
        throwsA(
          isA<QfApiException>().having((e) => e.resyncRequired, 'resync', true),
        ),
      );
    });
  });
}

/// Lets a test answer some requests itself before the mock client.
class _Wrap extends http.BaseClient {
  _Wrap(this._inner, this._first);
  final http.Client _inner;
  final http.Response? Function(http.BaseRequest) _first;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final r = _first(request);
    if (r == null) return _inner.send(request);
    return http.StreamedResponse(Stream.value(r.bodyBytes), r.statusCode);
  }
}
