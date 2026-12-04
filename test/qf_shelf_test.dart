import 'package:deen_audio/core/models/content_pack.dart';
import 'package:deen_audio/core/network/quran_foundation/qf_config.dart';
import 'package:deen_audio/core/network/quran_foundation/qf_models.dart';
import 'package:deen_audio/core/platform/platform_capabilities.dart';
import 'package:deen_audio/features/downloads/providers/content_providers.dart';
import 'package:deen_audio/features/downloads/ui/qf_shelf.dart';
import 'package:deen_audio/features/quran/data/qf/qf_content_sync.dart';
import 'package:deen_audio/features/quran/providers/qf_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSync implements QfContentSync {
  final installed = <String>[];
  var synced = 0;

  @override
  Future<void> install(QfResource r) async => installed.add(r.packId);

  @override
  Future<int> syncDue({bool force = false}) async => ++synced;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _translation = QfResource(
  group: QfGroup.translations,
  id: 131,
  name: 'Placeholder Translation',
  authorName: 'Placeholder Author',
);

Future<_FakeSync> _pump(
  WidgetTester tester, {
  required QfConfig config,
  List<InstalledPack> packs = const [],
  PlatformCapabilities caps = PlatformCapabilities.desktop,
}) async {
  tester.view.physicalSize = const Size(1000, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final sync = _FakeSync();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        qfConfigProvider.overrideWithValue(config),
        platformCapabilitiesProvider.overrideWithValue(caps),
        qfContentSyncProvider.overrideWithValue(sync),
        installedPacksProvider.overrideWith((_) => Stream.value(packs)),
        qfResourcesProvider.overrideWith(
          (ref, group) async =>
              group == QfGroup.translations ? [_translation] : const [],
        ),
      ],
      child: const MaterialApp(home: Scaffold(body: QfShelf())),
    ),
  );
  await tester.pumpAndSettle();
  return sync;
}

void main() {
  testWidgets('without API access it says so plainly, with no developer '
      'instructions', (tester) async {
    await _pump(tester, config: QfConfig.from());
    expect(find.textContaining('not part of this version yet'), findsOneWidget);
    expect(find.textContaining('QF_CLIENT_ID'), findsNothing);
    expect(find.textContaining('dart-define'), findsNothing);
    expect(find.text('Browse Quran.com'), findsNothing);
  });

  testWidgets('web: direct credentials are not enough, a proxy is needed', (
    tester,
  ) async {
    const web = PlatformCapabilities.web(keyboard: false);
    await _pump(
      tester,
      config: QfConfig.from(clientId: 'id', clientSecret: 'secret'),
      caps: web,
    );
    expect(find.text('Browse Quran.com'), findsNothing);
    expect(find.textContaining('QF_CLIENT_ID'), findsNothing);
    expect(find.textContaining('not part of this version yet'), findsOneWidget);

    await _pump(
      tester,
      config: QfConfig.from(proxyUrl: 'https://proxy.example'),
      caps: web,
    );
    expect(find.text('Browse Quran.com'), findsOneWidget);
  });

  testWidgets('lists resources only after Browse, then downloads one', (
    tester,
  ) async {
    final sync = await _pump(
      tester,
      config: QfConfig.from(proxyUrl: 'https://proxy.example'),
    );
    expect(find.textContaining('at least once a week'), findsOneWidget);
    expect(find.text('Placeholder Translation'), findsNothing);
    await tester.tap(find.text('Browse Quran.com'));
    await tester.pumpAndSettle();
    expect(find.text('Placeholder Translation'), findsOneWidget);
    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();
    expect(sync.installed, ['qf-translations-131']);
  });

  testWidgets('kept resources show the last sync and Sync now', (tester) async {
    final sync = await _pump(
      tester,
      config: QfConfig.from(proxyUrl: 'https://proxy.example'),
      packs: [
        InstalledPack(
          id: 'qf-translations-131',
          kind: 'quranTranslation',
          title: 'Placeholder Translation',
          version: 'Quran.com',
          attribution: QfContentSync.credit,
          sourceUrl: 'https://quran.com',
          installedAt: DateTime.utc(2026, 12, 1),
          checkedAt: DateTime.utc(2026, 12, 1, 12),
        ),
      ],
    );
    expect(find.textContaining('Last synced 2026-12-01'), findsOneWidget);
    expect(find.text('Remove'), findsOneWidget);
    await tester.tap(find.text('Sync now'));
    await tester.pumpAndSettle();
    expect(sync.synced, 1);
  });
}
