// The line under an imported pack's card, for HadeethEnc's two-step import:
// its hadith are installed first, its categories fetched afterwards.
import 'package:deen_audio/core/models/content_pack.dart';
import 'package:deen_audio/features/downloads/data/catalog.dart';
import 'package:deen_audio/features/downloads/data/content_pack_installer.dart';
import 'package:deen_audio/features/downloads/providers/content_providers.dart';
import 'package:deen_audio/features/downloads/providers/download_providers.dart';
import 'package:deen_audio/features/downloads/ui/content_pack_status.dart';
import 'package:deen_audio/features/hadith/providers/hadith_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _pack = CatalogPack(
  id: 'hadeethenc-en',
  kind: PackKind.hadithCollection,
  title: 'HadeethEnc',
  sourceName: 'HadeethEnc.com',
  sourceUrl: 'https://hadeethenc.com/en',
  version: '1.25.0',
  format: PackFormat.hadeethencCsv,
  files: const [],
);

final _installed = InstalledPack(
  id: 'hadeethenc-en',
  kind: 'hadithCollection',
  title: 'HadeethEnc',
  version: '1.25.0',
  attribution: 'HadeethEnc.com',
  sourceUrl: 'https://hadeethenc.com/en',
  installedAt: DateTime.utc(2026, 12, 1),
);

Future<void> _pump(
  WidgetTester tester, {
  required bool hasCategories,
  InstallProgress? progress,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        installedPackProvider(_pack.id).overrideWithValue(_installed),
        packInstallProgressProvider(_pack.id).overrideWithValue(progress),
        packProgressProvider(_pack.id).overrideWithValue((
          done: 1,
          total: 1,
          anyRunning: false,
          anyPaused: false,
          anyFailed: false,
        )),
        hadithHasCategoriesProvider(
          _pack.id,
        ).overrideWith((ref) => Stream.value(hasCategories)),
      ],
      child: MaterialApp(
        home: Scaffold(body: ContentPackStatus(pack: _pack)),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('installed with its categories: no action', (tester) async {
    await _pump(tester, hasCategories: true);
    expect(find.textContaining('Installed · '), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('installed, categories still missing (also after a restart): '
      'says so and offers to fetch them', (tester) async {
    await _pump(tester, hasCategories: false);
    expect(find.textContaining('Installed without categories'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Fetch categories'), findsOneWidget);
  });

  testWidgets('a category fetch that just failed is not called a failed '
      'import', (tester) async {
    await _pump(
      tester,
      hasCategories: false,
      progress: const InstallProgress(
        InstallPhase.failed,
        error: 'Could not fetch the hadith categories (1 of 3 done)',
        partial: true,
      ),
    );
    expect(find.textContaining('Import failed'), findsNothing);
    expect(find.textContaining('Installed without categories'), findsOneWidget);
    expect(find.textContaining('1 of 3 done'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Fetch categories'), findsOneWidget);
  });
}
