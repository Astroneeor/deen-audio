// The browser's history in the web app, where the system back gesture of a
// phone is the browser's back button: a step into a page is one entry, and
// stepping out with the app's own back button takes that entry away again,
// so that browser back never reopens the page just left and always ends
// outside the app.
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/features/adhkar/ui/dhikr_card.dart';
import 'package:deen_audio/features/hadith/providers/hadith_providers.dart';
import 'package:deen_audio/features/library/ui/track_list_tile.dart';
import 'package:deen_audio/features/quran/providers/quran_providers.dart';
import 'package:deen_audio/features/quran/ui/ayah_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/app_render_harness.dart';
import 'support/fake_browser.dart';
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

Future<FakeBrowser> _phoneAt(
  WidgetTester tester,
  String route, {
  List<Override> extra = const [],
}) async {
  final browser = FakeBrowser(tester);
  await pumpPhone(
    tester,
    route,
    theme: 'night',
    size: _phone,
    extra: [...browser.overrides, ...extra],
  );
  await settle(tester);
  return browser;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder.hitTestable().first);
  await settle(tester);
}

void main() {
  setUpAll(loadAppFonts);

  // (tab, the text of a row in its list, the page it opens, its content)
  final listPages = [
    (AppRoutes.quran, 'Al-Baqarah · 7 ayahs', '/quran/2', AyahTile),
    (AppRoutes.playlists, 'Long drive', '/playlists/p2', TrackListTile),
    (AppRoutes.adhkar, 'أذكار النوم', '/adhkar/28', DhikrCard),
  ];

  for (final (tab, row, page, content) in listPages) {
    final shown = find.byType(content).hitTestable();

    testWidgets('$tab: the top bar\'s back takes the page out of history; '
        'browser back then leaves the app', (tester) async {
      final browser = await _phoneAt(tester, tab);
      await _tap(tester, find.text(row));
      expect(browser.history, [tab, page]);
      expect(shown, findsWidgets);

      await _tap(tester, find.byTooltip('Back'));
      expect(_location(tester), tab);
      expect(browser.history, [tab]);
      expect(shown, findsNothing);

      await browser.back();
      expect(browser.left, isTrue);
      expect(_location(tester), tab);
      expect(shown, findsNothing);
    });

    testWidgets('$tab: browser back closes the page; forward opens it again', (
      tester,
    ) async {
      final browser = await _phoneAt(tester, tab);
      await _tap(tester, find.text(row));
      await browser.back();
      expect(_location(tester), tab);
      expect(browser.history, [tab]);
      expect(shown, findsNothing);

      await browser.goForward();
      expect(_location(tester), page);
      expect(browser.history, [tab, page]);
      expect(shown, findsWidgets);

      // What lies under an entry reached with forward is not known, so
      // the top bar's back puts the list in its place: browser back then
      // meets the list twice, and never the page.
      await _tap(tester, find.byTooltip('Back'));
      expect(browser.history, [tab, tab]);
      expect(shown, findsNothing);
      await browser.back();
      expect(shown, findsNothing);
      await browser.back();
      expect(browser.left, isTrue);
    });

    testWidgets('$tab: opened by a link, the top bar\'s back puts the list '
        'in its place', (tester) async {
      final browser = await _phoneAt(tester, page);
      expect(browser.history, [page]);
      await _tap(tester, find.byTooltip('Back'));
      expect(_location(tester), tab);
      expect(browser.history, [tab]);
      expect(shown, findsNothing);
      await browser.back();
      expect(browser.left, isTrue);
    });
  }

  testWidgets('a tab left with a page open shows it again as one entry; '
      'browser back is the tab before', (tester) async {
    final browser = await _phoneAt(tester, '/quran/2');
    await _tap(tester, find.text('HOME'));
    await _tap(tester, find.text('QURAN'));
    expect(_location(tester), '/quran/2');
    expect(browser.history, ['/quran/2', '/home', '/quran/2']);

    await browser.back();
    expect(_location(tester), '/home');
    expect(browser.left, isFalse);
  });

  testWidgets('"Continue reading" on Home opens the reader as one entry; '
      'the top bar\'s back does not go back to Home', (tester) async {
    // Something has been read (at 1:1 the card says "Start reading").
    final browser = await _phoneAt(
      tester,
      AppRoutes.home,
      extra: [
        lastReadProvider.overrideWith((ref) async => (surah: 2, ayah: 3)),
      ],
    );
    await _tap(tester, find.text('Open the reader'));
    expect(_location(tester), startsWith('/quran/'));
    expect(browser.history, ['/home', _location(tester)]);

    await _tap(tester, find.byTooltip('Back'));
    expect(_location(tester), '/quran');
    expect(browser.history, ['/home', '/quran']);
    await browser.back();
    expect(_location(tester), '/home');
  });

  group('hadith', () {
    const category = 'Virtues and Manners';

    Future<void> stepIn(WidgetTester tester) async {
      await _tap(tester, find.text(fixtureCollection.title));
      await _tap(tester, find.text(category));
      await _tap(tester, find.text(fixtureHadith.title!));
    }

    testWidgets('phone: after the top bar\'s back, browser back goes on out '
        'one level at a time', (tester) async {
      final browser = await _phoneAt(tester, AppRoutes.hadith);
      await stepIn(tester);
      expect(browser.history, [
        '/hadith',
        '/hadith/1',
        '/hadith/2',
        '/hadith/3',
      ]);

      await _tap(tester, find.byTooltip('Back'));
      expect(_location(tester), '/hadith/2');
      expect(browser.history, ['/hadith', '/hadith/1', '/hadith/2']);

      await browser.back();
      expect(_location(tester), '/hadith/1');
      expect(_container(tester).read(hadithDepthProvider), 1);
      await browser.back();
      expect(_location(tester), '/hadith');
      expect(_container(tester).read(hadithDepthProvider), 0);
      await browser.back();
      expect(browser.left, isTrue);
    });

    testWidgets('phone: forward to a level the state has left corrects the '
        'entry instead of adding one', (tester) async {
      final browser = await _phoneAt(tester, AppRoutes.hadith);
      await stepIn(tester);
      await browser.back();
      await browser.back();
      expect(_location(tester), '/hadith/1');
      // Forward: the URL cannot say which category was open.
      await browser.goForward();
      expect(_location(tester), '/hadith/1');
      expect(browser.history, ['/hadith', '/hadith/1', '/hadith/1']);
      await browser.back();
      await browser.back();
      expect(_location(tester), '/hadith');
      await browser.back();
      expect(browser.left, isTrue);
    });

    testWidgets('desktop: after the panel\'s back, browser back still '
        'leaves', (tester) async {
      final browser = FakeBrowser(tester);
      await renderApp(
        tester,
        'hadith history',
        AppRoutes.hadith,
        theme: 'night',
        extra: browser.overrides,
      );
      await settle(tester);
      await stepIn(tester);
      expect(browser.history.last, '/hadith/3');

      _container(tester).read(hadithBrowserProvider.notifier).back();
      await settle(tester);
      final at = _location(tester);
      expect(browser.history.last, at);
      // Each entry is one level; none is met twice on the way out.
      final seen = <String>[at];
      for (var i = 0; i < 4 && !browser.left; i++) {
        await browser.back();
        if (!browser.left) seen.add(_location(tester));
      }
      expect(browser.left, isTrue);
      expect(seen.toSet().length, seen.length, reason: '$seen');
    });
  });
}
