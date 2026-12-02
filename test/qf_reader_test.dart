import 'package:deen_audio/core/models/ayah.dart';
import 'package:deen_audio/core/models/content_pack.dart';
import 'package:deen_audio/features/downloads/providers/content_providers.dart';
import 'package:deen_audio/features/quran/data/qf/qf_html.dart';
import 'package:deen_audio/features/quran/providers/qf_providers.dart';
import 'package:deen_audio/features/quran/ui/qf/ayah_qf_text.dart';
import 'package:deen_audio/features/quran/ui/qf/tafsir_panel.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/qf_reader_fakes.dart';

Ayah _ayah() => Ayah()
  ..surahNumber = 1
  ..ayahNumber = 1
  ..arabicText = 'بِسْمِ ٱللَّهِ ۖ ٱلرَّحْمَـٰنِ'
  ..translation = 'Bundled text';

InstalledPack _pack(String group, int id, String kind) => InstalledPack(
  id: 'qf-$group-$id',
  kind: kind,
  title: 'Placeholder $kind',
  version: 'Quran.com',
  attribution: 'Quran data provided by Quran Foundation',
  sourceUrl: 'https://quran.com',
  installedAt: DateTime.utc(2026, 12, 1),
);

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  List<InstalledPack> packs = const [],
  Map<String, Object?> settings = const {},
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        installedPacksProvider.overrideWith((_) => Stream.value(packs)),
        qfContentStoreProvider.overrideWithValue(FakeQfContentStore()),
        settingsRepositoryProvider.overrideWithValue(
          MapSettingsRepository(settings),
        ),
      ],
      child: MaterialApp(home: Scaffold(body: child)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('plain text drops footnotes and tags, decodes entities', () {
    expect(
      qfPlainText(
        '<p>In the name<sup foot_note="1">1</sup> &amp; more</p><p>Next</p>',
      ),
      'In the name & more\n\nNext',
    );
  });

  test('tokens keep the text exactly and skip pause marks', () {
    final text = _ayah().arabicText;
    final parts = AyahArabicText.tokens(text);
    expect(parts.map((p) => p.$1).join(), text);
    expect(parts.where((p) => p.$2), hasLength(3));
  });

  testWidgets('bundled translation shows without downloads', (tester) async {
    await _pump(tester, AyahTranslationText(ayah: _ayah()));
    expect(find.text('Bundled text'), findsOneWidget);
  });

  testWidgets('a chosen download replaces the bundled translation', (
    tester,
  ) async {
    await _pump(
      tester,
      AyahTranslationText(ayah: _ayah()),
      packs: [_pack('translations', 131, 'quranTranslation')],
      settings: {'quran.translation': 131},
    );
    expect(find.text('Downloaded text'), findsOneWidget);
    expect(find.text('Bundled text'), findsNothing);
  });

  testWidgets('word-by-word glosses show on hover, text unchanged', (
    tester,
  ) async {
    await _pump(
      tester,
      AyahArabicText(ayah: _ayah(), fontSize: 26),
      packs: [_pack('word_by_word_translations', 20, 'wordByWord')],
      settings: {'quran.wordByWord': 20},
    );
    expect(find.byType(Tooltip), findsNWidgets(3));
    expect(find.byTooltip('(In) the name'), findsOneWidget);
  });

  testWidgets('tafsir button opens the panel with the credit', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(
      tester,
      const AyahTafsirButton(surah: 1, ayah: 1),
      packs: [_pack('tafsirs', 169, 'tafsir')],
    );
    await tester.tap(find.byTooltip('Tafsir'));
    await tester.pumpAndSettle();
    expect(find.text('Tafsir · 1:1'), findsOneWidget);
    expect(find.text('Placeholder tafsir body'), findsOneWidget);
    expect(
      find.textContaining('Quran data provided by Quran Foundation'),
      findsOneWidget,
    );
  });

  testWidgets('no tafsir button until one is downloaded', (tester) async {
    await _pump(tester, const AyahTafsirButton(surah: 1, ayah: 1));
    expect(find.byTooltip('Tafsir'), findsNothing);
  });
}
