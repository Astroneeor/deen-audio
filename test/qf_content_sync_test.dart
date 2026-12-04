import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/network/quran_foundation/qf_auth.dart';
import 'package:deen_audio/core/network/quran_foundation/qf_client.dart';
import 'package:deen_audio/core/network/quran_foundation/qf_config.dart';
import 'package:deen_audio/features/downloads/data/content_pack_store.dart';
import 'package:deen_audio/features/quran/data/qf/qf_content_store.dart';
import 'package:deen_audio/features/quran/data/qf/qf_content_sync.dart';
import 'package:deen_audio/features/quran/data/qf/qf_records.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support/qf_fixtures.dart';
import 'support/test_database.dart';

const _sync = '/content/api/v4/resources/sync';
const _boot = '$_sync?resources=translations%3A131&per_page=100&bootstrap=true';
const _snap = '/api/v4/resources/snapshots/translations/131';

const _resource = QfResource(
  group: QfGroup.translations,
  id: 131,
  name: 'Placeholder Translation',
  authorName: 'Placeholder Author',
);

void main() {
  late AppDatabase db;
  late QfContentStore content;
  late ContentPackStore packs;
  late DateTime now;
  late List<http.Request> log;

  setUp(() {
    db = testDatabase();
    content = QfContentStore(db);
    now = DateTime.utc(2026, 12, 1);
    packs = ContentPackStore(db, now: () => now);
    log = [];
  });
  tearDown(() => db.close());

  QfContentSync sync(Map<String, Object> routes) {
    final client = qfMockClient({
      '/oauth2/token': QfFixtures.token(),
      ...routes,
    }, log);
    return QfContentSync(
      client: QfClient(
        client: client,
        auth: QfAuth(
          client: client,
          config: QfConfig.from(clientId: 'id', clientSecret: 's'),
        ),
      ),
      content: content,
      packs: packs,
      runner: <R>(task) async => await task(),
      now: () => now,
    );
  }

  Map<String, Object> bootstrapRoutes() => {
    _boot: QfFixtures.page([
      QfFixtures.mutation('RESOURCE_CREATE', snapshot: _snap),
    ], token: 'T1'),
    '/content$_snap': QfFixtures.snapshot('translations', 131, [
      QfFixtures.translation(1, '1:1', 'Placeholder one'),
      QfFixtures.translation(2, '1:2', 'Placeholder two'),
    ]),
  };

  test('install bootstraps from the snapshot and records the pack', () async {
    await sync(bootstrapRoutes()).install(_resource);

    expect(await content.translation(131, 1), {
      1: 'Placeholder one',
      2: 'Placeholder two',
    });
    final pack = (await packs.get('qf-translations-131'))!;
    expect(pack.kind, 'quranTranslation');
    expect(pack.syncToken, 'T1');
    expect(pack.attribution, contains(QfContentSync.credit));
    expect(pack.attribution, contains('Placeholder Author'));
  });

  test('a resource that is not offered fails the install', () async {
    final s = sync({_boot: QfFixtures.page([], token: 'T0')});
    await expectLater(s.install(_resource), throwsStateError);
    expect(await packs.get('qf-translations-131'), isNull);
  });

  test('an install that fails after the snapshot was stored leaves no rows '
      'without a pack record', () async {
    final s = sync({
      ...bootstrapRoutes(),
      _boot: QfFixtures.page([
        QfFixtures.mutation('RESOURCE_CREATE', snapshot: _snap),
      ], next: '/api/v4/resources/sync?page=2'),
      // Page 2 is not served: the bootstrap fails after the snapshot.
    });
    await expectLater(s.install(_resource), throwsA(anything));
    expect(await packs.get('qf-translations-131'), isNull);
    expect(await content.translation(131, 1), isEmpty);
  });

  test('the snapshot rows and the pack record are stored together: a quit '
      'before the install finished leaves both, never rows alone', () async {
    // The app dies while page 2 is fetched: no cleanup runs after that.
    content = _DiesOnCleanup(db, () => log.any((r) => '${r.url}'.contains('page=2')));
    final s = sync({
      ...bootstrapRoutes(),
      _boot: QfFixtures.page([
        QfFixtures.mutation('RESOURCE_CREATE', snapshot: _snap),
      ], next: '/api/v4/resources/sync?page=2'),
    });
    await expectLater(s.install(_resource), throwsA(anything));
    expect(await content.translation(131, 1), hasLength(2));
    final pack = (await packs.get('qf-translations-131'))!;
    expect(pack.syncToken, isNull, reason: 'the next sync bootstraps again');
    // The user can delete it.
    content = QfContentStore(db);
    await sync({}).remove(pack.id);
    expect(await content.translation(131, 1), isEmpty);
  });

  test(
    'a failed re-install keeps what an installed pack already has',
    () async {
      await sync(bootstrapRoutes()).install(_resource);
      final s = sync({_boot: QfFixtures.page([], token: 'T0')});
      await expectLater(s.install(_resource), throwsStateError);
      expect(await content.translation(131, 1), hasLength(2));
      expect(await packs.get('qf-translations-131'), isNotNull);
    },
  );

  test('weekly sync applies row changes across pages, in order', () async {
    await sync(bootstrapRoutes()).install(_resource);
    final routes = {
      '$_sync?resources=translations%3A131&per_page=100&sync_token=T1':
          QfFixtures.page([
            QfFixtures.mutation(
              'ROW_UPDATE',
              seq: 2,
              key: 1,
              data: QfFixtures.translation(1, '1:1', 'Edited one'),
            ),
          ], next: '/api/v4/resources/sync?page=2'),
      '/content/api/v4/resources/sync?page=2': QfFixtures.page([
        QfFixtures.mutation('ROW_DELETE', seq: 3, key: 2),
      ], token: 'T2'),
    };

    final s = sync(routes);
    expect(await s.syncDue(), 0, reason: 'not due yet');
    now = now.add(const Duration(days: 7));
    expect(await s.syncDue(), 1);

    expect(await content.translation(131, 1), {1: 'Edited one'});
    expect((await packs.get('qf-translations-131'))!.syncToken, 'T2');
    expect(await s.duePacks(), isEmpty);
  });

  test('resync_required re-bootstraps the resource', () async {
    await sync(bootstrapRoutes()).install(_resource);
    final s = sync({
      ...bootstrapRoutes(),
      '$_sync?resources=translations%3A131&per_page=100&sync_token=T1': (
        409,
        {'type': 'resync_required', 'message': '', 'success': false},
      ),
    });
    expect(await s.syncDue(force: true), 1);
    expect(await content.translation(131, 1), hasLength(2));
  });

  test('RESOURCE_DELETE removes the rows and the pack', () async {
    await sync(bootstrapRoutes()).install(_resource);
    await sync({
      '$_sync?resources=translations%3A131&per_page=100&sync_token=T1':
          QfFixtures.page([
            QfFixtures.mutation('RESOURCE_DELETE', seq: 4),
          ], token: 'T3'),
    }).syncDue(force: true);
    expect(await content.translation(131, 1), isEmpty);
    expect(await packs.get('qf-translations-131'), isNull);
  });

  test('remove deletes the stored resource', () async {
    final s = sync(bootstrapRoutes());
    await s.install(_resource);
    await s.remove('qf-translations-131');
    expect(await content.translation(131, 1), isEmpty);
    expect(await packs.all(), isEmpty);
  });

  test('tafsir lookups find the group covering an ayah', () async {
    await content.replaceResource(QfGroup.tafsirs, 169, [
      QfRow.parse(
        QfGroup.tafsirs,
        QfFixtures.tafsir(1, '2:1', '2:1', '2:3', 'Group text'),
      )!,
      QfRow.parse(
        QfGroup.tafsirs,
        QfFixtures.tafsir(2, '2:2', '2:1', '2:3', ''),
      )!,
    ]);
    expect(await content.tafsir(169, 2, 2), ['Group text']);
    expect(await content.tafsir(169, 2, 4), isEmpty);
  });

  test('word-by-word joins word positions in reading order', () async {
    await content.replaceResource(QfGroup.quranCore, 1, [
      for (final (id, pos) in [(2, 2), (1, 1)])
        QfRow.parse(QfGroup.quranCore, {
          'record_type': 'word',
          'id': id,
          'position': pos,
          'location': '1:1:$pos',
          'char_type_name': 'word',
        })!,
    ]);
    expect(
      QfRow.parse(QfGroup.quranCore, {
        'record_type': 'word',
        'id': 3,
        'position': 3,
        'location': '1:1:3',
        'char_type_name': 'end',
      }),
      isNull,
      reason: 'ayah-end markers are not words',
    );
    await content.replaceResource(QfGroup.wordByWord, 20, [
      QfRow.parse(QfGroup.wordByWord, {'id': 9, 'word_id': 1, 'text': 'w1'})!,
      QfRow.parse(QfGroup.wordByWord, {'id': 8, 'word_id': 2, 'text': 'w2'})!,
    ]);
    expect(await content.words(20, 1), {
      1: ['w1', 'w2'],
    });
  });
}

/// A content store whose clean-up fails once [dead] says the app has quit.
class _DiesOnCleanup extends QfContentStore {
  _DiesOnCleanup(super.db, this.dead);
  final bool Function() dead;

  @override
  Future<void> removeResource(QfGroup group, int id) => dead()
      ? Future.error(StateError('the app has quit'))
      : super.removeResource(group, id);
}
