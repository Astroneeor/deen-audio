// Playlists, Adhkar and Hadith on a phone: the list is one page and what
// it opens is another, under its own URL (`/playlists/<id>`,
// `/adhkar/<chapter>`, `/hadith/<how deep>`), so that the top bar's back
// button, browser back and the system back gesture all return to the list.
// A desktop window shows list and content side by side at the same URLs.
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/features/adhkar/providers/adhkar_providers.dart';
import 'package:deen_audio/features/adhkar/ui/dhikr_card.dart';
import 'package:deen_audio/features/hadith/providers/hadith_providers.dart';
import 'package:deen_audio/features/library/ui/track_list_tile.dart';
import 'package:deen_audio/features/playlists/providers/playlist_providers.dart';
import 'package:deen_audio/shared/widgets/compact/compact_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/app_render_harness.dart';
import 'support/fake_hadith.dart';
import 'support/phone_harness.dart';

const _phone = Size(390, 844);

Element _app(WidgetTester tester) =>
    tester.element(find.byType(Navigator).first);

String _location(WidgetTester tester) => GoRouter.of(
  _app(tester),
).routerDelegate.currentConfiguration.uri.toString();

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(_app(tester));

Finder _barTitle(String text) =>
    find.descendant(of: find.byType(CompactTopBar), matching: find.text(text));

Future<void> _phoneAt(WidgetTester tester, String route) =>
    pumpPhone(tester, route, theme: 'night', size: _phone);

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await settle(tester);
}

void main() {
  setUpAll(loadAppFonts);

  group('playlists', () {
    final fajr = find.text('Before Fajr').hitTestable();
    final drive = find.text('Long drive').hitTestable();
    final tracks = find.byType(TrackListTile).hitTestable();

    testWidgets('phone: the list, a playlist opens its page, back returns', (
      tester,
    ) async {
      await _phoneAt(tester, AppRoutes.playlists);
      expect(_barTitle('Playlists'), findsOneWidget);
      expect(drive, findsOneWidget);
      expect(tracks, findsNothing);

      await tester.tap(drive);
      await settle(tester);
      expect(_location(tester), '/playlists/p2');
      expect(_barTitle('Long drive'), findsOneWidget);
      expect(tracks, findsNWidgets(3));
      expect(fajr, findsNothing);

      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(_location(tester), '/playlists');
      expect(fajr, findsOneWidget);
      expect(tracks, findsNothing);

      await tester.tap(fajr);
      await settle(tester);
      expect(_location(tester), '/playlists/p1');
      await _back(tester);
      expect(_location(tester), '/playlists');
      expect(drive, findsOneWidget);
    });

    testWidgets('phone: a link to a playlist opens it; back is the list', (
      tester,
    ) async {
      await _phoneAt(tester, '/playlists/p2');
      expect(_barTitle('Long drive'), findsOneWidget);
      expect(tracks, findsNWidgets(3));
      await _back(tester);
      expect(_location(tester), '/playlists');
      expect(fajr, findsOneWidget);
    });

    testWidgets('desktop: list and playlist side by side at the same link', (
      tester,
    ) async {
      await renderApp(tester, 'playlist link', '/playlists/p2', theme: 'night');
      expect(find.byType(CompactTopBar), findsNothing);
      expect(_container(tester).read(openPlaylistProvider)!.id, 'p2');
      expect(fajr, findsOneWidget);
      expect(tracks, findsNWidgets(3));
    });
  });

  group('adhkar', () {
    const sleep = 'أذكار النوم';
    final cards = find.byType(DhikrCard).hitTestable();

    testWidgets('phone: the chapters, one opens its page, back returns', (
      tester,
    ) async {
      await _phoneAt(tester, AppRoutes.adhkar);
      expect(_barTitle('Adhkar'), findsOneWidget);
      expect(cards, findsNothing);

      await tester.tap(find.text(sleep).hitTestable().first);
      await settle(tester);
      expect(_location(tester), '/adhkar/28');
      expect(_barTitle(sleep), findsOneWidget);
      expect(cards, findsWidgets);

      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(_location(tester), '/adhkar');
      expect(cards, findsNothing);

      await tester.tap(find.text(sleep).hitTestable().first);
      await settle(tester);
      await _back(tester);
      expect(_location(tester), '/adhkar');
      expect(cards, findsNothing);
    });

    testWidgets('phone: a link to a chapter opens it; back is the chapters', (
      tester,
    ) async {
      await _phoneAt(tester, '/adhkar/28');
      expect(_container(tester).read(selectedChapterIdProvider), 28);
      expect(_barTitle(sleep), findsOneWidget);
      expect(cards, findsWidgets);
      await _back(tester);
      expect(_location(tester), '/adhkar');
      expect(cards, findsNothing);
    });

    testWidgets('desktop: chapters and the linked chapter side by side', (
      tester,
    ) async {
      await renderApp(tester, 'chapter link', '/adhkar/28', theme: 'night');
      expect(find.byType(CompactTopBar), findsNothing);
      expect(_container(tester).read(selectedChapterIdProvider), 28);
      expect(find.text(sleep).hitTestable(), findsWidgets);
      expect(cards, findsWidgets);
    });
  });

  group('hadith', () {
    const category = 'Virtues and Manners';
    final collection = find.text(fixtureCollection.title).hitTestable();
    final hadith = find.text(fixtureHadith.title!).hitTestable();

    testWidgets('phone: collection, category and hadith are steps in; back '
        'steps out one at a time', (tester) async {
      await _phoneAt(tester, AppRoutes.hadith);
      expect(_barTitle('Hadith'), findsOneWidget);

      await tester.tap(collection.first);
      await settle(tester);
      expect(_location(tester), '/hadith/1');
      expect(_barTitle(fixtureCollection.title), findsOneWidget);

      await tester.tap(find.text(category).hitTestable().first);
      await settle(tester);
      expect(_location(tester), '/hadith/2');
      expect(_barTitle(category), findsOneWidget);

      await tester.tap(hadith.first);
      await settle(tester);
      expect(_location(tester), '/hadith/3');
      final c = _container(tester);
      expect(c.read(selectedHadithKeyProvider), fixtureHadith.key);
      // The whole page is the hadith: no search field above it.
      expect(find.byType(TextField).hitTestable(), findsNothing);

      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(_location(tester), '/hadith/2');
      expect(c.read(selectedHadithKeyProvider), isNull);
      expect(hadith, findsWidgets);

      await _back(tester);
      expect(_location(tester), '/hadith/1');
      expect(find.text(category).hitTestable(), findsWidgets);

      await _back(tester);
      expect(_location(tester), '/hadith');
      expect(c.read(hadithBrowserProvider).collectionId, isNull);
      expect(collection, findsWidgets);
    });

    testWidgets('a link deeper than anything open ends at the collections', (
      tester,
    ) async {
      await _phoneAt(tester, '/hadith/3');
      expect(_location(tester), '/hadith');
      expect(collection, findsWidgets);
    });

    testWidgets('desktop: browse panel and reader side by side, as before', (
      tester,
    ) async {
      await renderApp(tester, 'hadith', AppRoutes.hadith, theme: 'night');
      expect(find.byType(CompactTopBar), findsNothing);
      expect(find.text('Hadith'), findsWidgets);
      await tester.tap(collection.first);
      await settle(tester);
      expect(_location(tester), '/hadith/1');
      expect(find.text(category).hitTestable(), findsWidgets);
    });
  });
}
