// The Quran tab's routes: `/quran` (the surah list on a phone), the reader
// at `/quran/<surah>` with an optional `?ayah=`, `/quran/bookmarks` and
// `/quran/progress`; back returns to the list. A desktop window shows its
// two panes at every one of them.
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/features/quran/providers/quran_pane.dart';
import 'package:deen_audio/features/quran/providers/quran_providers.dart';
import 'package:deen_audio/features/quran/providers/quran_search_providers.dart';
import 'package:deen_audio/features/quran/ui/ayah_tile.dart';
import 'package:deen_audio/features/quran/ui/quran_screen.dart';
import 'package:deen_audio/shared/widgets/compact/compact_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/app_render_harness.dart';
import 'support/phone_harness.dart';

const _phone = Size(390, 844);

Element _screen(WidgetTester tester) =>
    tester.element(find.byType(QuranScreen, skipOffstage: false));

String _location(WidgetTester tester) => GoRouter.of(
  _screen(tester),
).routerDelegate.currentConfiguration.uri.toString();

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(_screen(tester));

/// The surah list's row for Al-Baqarah, where it can be tapped.
final _baqarah = find.text('Al-Baqarah · 7 ayahs').hitTestable();
final _ayahs = find.byType(AyahTile).hitTestable();

Finder _barTitle(String text) =>
    find.descendant(of: find.byType(CompactTopBar), matching: find.text(text));

Future<void> _phoneAt(WidgetTester tester, String route) =>
    pumpPhone(tester, route, theme: 'night', size: _phone);

void main() {
  setUpAll(loadAppFonts);

  testWidgets('phone: the list, a surah opens the reader, back returns', (
    tester,
  ) async {
    await _phoneAt(tester, AppRoutes.quran);
    expect(_baqarah, findsOneWidget);
    expect(_ayahs, findsNothing);
    expect(_barTitle('Quran'), findsOneWidget);

    await tester.tap(_baqarah);
    await settle(tester);
    expect(_location(tester), '/quran/2');
    expect(_container(tester).read(selectedSurahNumberProvider), 2);
    expect(_barTitle('Al-Baqarah'), findsOneWidget);
    expect(_ayahs, findsWidgets);
    expect(_baqarah, findsNothing);

    // The top bar's back button.
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(_location(tester), '/quran');
    expect(_baqarah, findsOneWidget);
    expect(_ayahs, findsNothing);

    // The system back gesture pops the reader's route.
    await tester.tap(_baqarah);
    await settle(tester);
    expect(_location(tester), '/quran/2');
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(_location(tester), '/quran');
    expect(_baqarah, findsOneWidget);
    expect(_ayahs, findsNothing);
  });

  testWidgets('phone: a deep link opens the reader at that ayah', (
    tester,
  ) async {
    await _phoneAt(tester, AppRoutes.surah(2, ayah: 255));
    final c = _container(tester);
    expect(c.read(quranPaneProvider), QuranPane.reader);
    expect(c.read(selectedSurahNumberProvider), 2);
    final focus = c.read(ayahFocusRequestProvider)!;
    expect(
      (focus.surahNumber, focus.ayahNumber, focus.highlight),
      (2, 255, true),
    );
    expect(_barTitle('Al-Baqarah'), findsOneWidget);
    expect(_ayahs, findsWidgets);
    expect(_baqarah, findsNothing);

    // Back from a deep link is the list, not out of the app.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(_location(tester), '/quran');
    expect(_baqarah, findsOneWidget);
  });

  for (final size in [_phone, const Size(1200, 760)]) {
    testWidgets('a link to Al-Faatiha opens it, wherever the reader was '
        'last (${size.width.round()} wide)', (tester) async {
      await renderApp(
        tester,
        'link to surah 1',
        AppRoutes.surah(1),
        theme: 'night',
        size: size,
        lastRead: (surah: 2, ayah: 3),
      );
      await settle(tester);
      expect(_location(tester), '/quran/1');
      expect(_container(tester).read(selectedSurahNumberProvider), 1);
      expect(_container(tester).read(ayahFocusRequestProvider), isNull);
    });
  }

  testWidgets('the tab itself opens where the reader was last', (tester) async {
    await renderApp(
      tester,
      'last read',
      AppRoutes.quran,
      theme: 'night',
      lastRead: (surah: 2, ayah: 3),
    );
    await settle(tester);
    final c = _container(tester);
    expect(c.read(selectedSurahNumberProvider), 2);
    expect(c.read(ayahFocusRequestProvider)!.ayahNumber, 3);
  });

  testWidgets('desktop: a deep link opens that ayah beside the list', (
    tester,
  ) async {
    await renderApp(
      tester,
      'deep link',
      AppRoutes.surah(2, ayah: 255),
      theme: 'night',
    );
    final c = _container(tester);
    expect(c.read(selectedSurahNumberProvider), 2);
    final focus = c.read(ayahFocusRequestProvider)!;
    expect((focus.surahNumber, focus.ayahNumber), (2, 255));
    // Both panes: the list and the reader.
    expect(_baqarah, findsOneWidget);
    expect(_ayahs, findsWidgets);
    expect(find.byType(CompactTopBar), findsNothing);
  });

  testWidgets('desktop: choosing a surah keeps both panes and names it in '
      'the URL; /quran itself changes nothing', (tester) async {
    await renderApp(tester, 'two panes', AppRoutes.quran, theme: 'night');
    expect(_baqarah, findsOneWidget);
    expect(_ayahs, findsWidgets);

    await tester.tap(_baqarah);
    await settle(tester);
    expect(_location(tester), '/quran/2');
    expect(_baqarah, findsOneWidget);
    expect(_ayahs, findsWidgets);

    GoRouter.of(_screen(tester)).go(AppRoutes.quran);
    await settle(tester);
    expect(_location(tester), '/quran');
    expect(_container(tester).read(selectedSurahNumberProvider), 2);
    expect(_ayahs, findsWidgets);
  });

  testWidgets('phone: bookmarks and reading progress are pages with back', (
    tester,
  ) async {
    await _phoneAt(tester, AppRoutes.quran);
    await tester.tap(find.text('Bookmarks'));
    await settle(tester);
    expect(_location(tester), '/quran/bookmarks');
    expect(_barTitle('Bookmarks'), findsOneWidget);
    expect(_baqarah, findsNothing);

    // A bookmark opens the reader at its ayah.
    await tester.tap(find.text('Ayah 5').hitTestable());
    await settle(tester);
    expect(_location(tester), '/quran/1');
    expect(_container(tester).read(ayahFocusRequestProvider)!.ayahNumber, 5);
    expect(_ayahs, findsWidgets);

    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await tester.tap(find.text('Your reading'));
    await settle(tester);
    expect(_location(tester), '/quran/progress');
    expect(_barTitle('Your reading'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(_location(tester), '/quran');
    expect(_baqarah, findsOneWidget);
  });

  testWidgets('phone: the reader is still open after a visit to another tab; '
      'the Quran tab again is the list', (tester) async {
    await _phoneAt(tester, AppRoutes.surah(2));
    await tester.tap(find.text('HOME'));
    await settle(tester);
    expect(_location(tester), '/home');
    await tester.tap(find.text('QURAN'));
    await settle(tester);
    expect(_location(tester), '/quran/2');
    expect(_ayahs, findsWidgets);

    await tester.tap(find.text('QURAN'));
    await settle(tester);
    expect(_location(tester), '/quran');
    expect(_baqarah, findsOneWidget);
  });

  testWidgets('a page that does not exist ends at the list', (tester) async {
    await _phoneAt(tester, '/quran/999');
    expect(_location(tester), '/quran');
    expect(_baqarah, findsOneWidget);
  });
}
