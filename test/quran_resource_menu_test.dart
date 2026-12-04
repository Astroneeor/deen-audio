// The reader's translation menu only offers "get more" where this build
// can actually fetch more from Quran.com.
import 'package:deen_audio/core/network/quran_foundation/qf_config.dart';
import 'package:deen_audio/features/quran/providers/qf_providers.dart';
import 'package:deen_audio/features/quran/providers/qf_reader_providers.dart';
import 'package:deen_audio/features/quran/ui/qf/quran_resource_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _open(WidgetTester tester, QfConfig config) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        qfConfigProvider.overrideWithValue(config),
        qfInstalledProvider.overrideWith((ref, kind) => const []),
        activeTranslationProvider.overrideWithValue(null),
        activeWordByWordProvider.overrideWithValue(null),
      ],
      child: const MaterialApp(
        home: Scaffold(body: Center(child: QuranResourceMenu())),
      ),
    ),
  );
  await tester.tap(find.byType(QuranResourceMenu));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('without Quran Foundation access there is no dead end', (
    tester,
  ) async {
    await _open(tester, QfConfig.from());
    expect(find.text('TRANSLATION'), findsOneWidget); // the menu is open
    expect(find.text('Get translations and tafsir…'), findsNothing);
  });

  testWidgets('with access, it offers more', (tester) async {
    await _open(tester, QfConfig.from(proxyUrl: 'https://qf.example.org'));
    expect(find.text('Get translations and tafsir…'), findsOneWidget);
  });
}
