// Pumps every real screen inside the compact shell at the three phone sizes,
// in every theme, and expects no layout error (an overflow, mostly).
//
// The shell itself is covered by phone_shell_test.dart. Every screen is
// here, with and without content, and so are the pages under the lists (a
// surah, a playlist, an adhkar chapter, a hadith): none is skipped.
import 'package:deen_audio/app/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_render_harness.dart';
import 'support/fake_hadith.dart';
import 'support/phone_harness.dart';
import 'support/product_render.dart';

typedef _Case = ({
  String name,
  String route,
  bool empty,
  RenderRec rec,
  RenderNp np,
  List<Override> extra,
  Future<void> Function(WidgetTester tester)? open,
});

_Case _case(
  String name,
  String route, {
  bool empty = false,
  RenderRec rec = RenderRec.ready,
  RenderNp np = RenderNp.none,
  List<Override> extra = const [],
  Future<void> Function(WidgetTester tester)? open,
}) => (
  name: name,
  route: route,
  empty: empty,
  rec: rec,
  np: np,
  extra: extra,
  open: open,
);

/// Collection, category, hadith: the first [steps] of them.
Future<void> _openHadith(WidgetTester tester, {int steps = 3}) async {
  for (final label in [
    fixtureCollection.title,
    'Virtues and Manners',
    fixtureHadith.title!,
  ].take(steps)) {
    await tester.tap(find.text(label).first);
    await settle(tester);
  }
}

final _cases = <_Case>[
  _case('home', AppRoutes.home),
  _case('home empty', AppRoutes.home, empty: true),
  _case('library', AppRoutes.library, np: RenderNp.nasheed),
  _case('library empty', AppRoutes.library, empty: true),
  _case('playlists', AppRoutes.playlists),
  _case(
    'playlist open',
    AppRoutes.playlists,
    open: (tester) => tester.tap(find.text('Before Fajr').first),
  ),
  _case('playlists empty', AppRoutes.playlists, empty: true),
  // The surah list; the reader is a page under it.
  _case('quran', AppRoutes.quran),
  _case('quran reader', AppRoutes.surah(1)),
  _case(
    'quran reciting',
    AppRoutes.surah(1),
    rec: RenderRec.reciting,
    np: RenderNp.quran,
    extra: renderPlayerExtras,
  ),
  _case(
    'quran not downloaded',
    AppRoutes.surah(1),
    rec: RenderRec.notDownloaded,
  ),
  _case(
    'quran progress',
    AppRoutes.quran,
    open: (tester) => tester.tap(find.text('Your reading')),
  ),
  _case(
    'quran bookmarks',
    AppRoutes.quran,
    open: (tester) => tester.tap(find.text('Bookmarks')),
  ),
  _case('hadith', AppRoutes.hadith),
  _case(
    'hadith category',
    AppRoutes.hadith,
    open: (tester) => _openHadith(tester, steps: 2),
  ),
  _case('hadith open', AppRoutes.hadith, open: _openHadith),
  _case('hadith empty', AppRoutes.hadith, empty: true),
  _case('adhkar', AppRoutes.adhkar),
  _case('adhkar chapter', AppRoutes.pageOf(AppRoutes.adhkar, 27)),
  _case(
    'adhkar tasbih',
    AppRoutes.adhkar,
    open: (tester) => tester.tap(find.byTooltip('Open Tasbih Counter').first),
  ),
  _case('prayer', AppRoutes.prayer),
  _case('downloads', AppRoutes.downloads),
  _case('settings', AppRoutes.settings),
  _case('settings empty', AppRoutes.settings, empty: true),
  _case('more', AppRoutes.more),
  _case('account', AppRoutes.account),
  // The product round's pages and states.
  _case(
    'home first run: no city, a newer version',
    AppRoutes.home,
    empty: true,
    extra: [...renderNoCity, ...renderUpdate()],
  ),
  _case(
    'home first run offline',
    AppRoutes.home,
    empty: true,
    extra: renderStreamTrouble,
  ),
  _case(
    'home change reciter',
    AppRoutes.home,
    empty: true,
    open: (tester) => tapInView(tester, find.text('Change reciter')),
  ),
  _case('prayer no city', AppRoutes.prayer, extra: renderNoCity),
  _case(
    'prayer city search in the web app',
    AppRoutes.prayer,
    extra: [...renderNoCity, ...renderWebPhone],
    open: (tester) => searchCity(tester, 'port'),
  ),
  _case(
    'prayer change city',
    AppRoutes.prayer,
    extra: renderCities,
    open: (tester) => tapInView(tester, find.text('Change')),
  ),
  _case(
    'settings city search',
    AppRoutes.settings,
    extra: [...renderNoCity, ...renderWebPhone],
    open: (tester) => searchCity(tester, 'port'),
  ),
  _case(
    'settings coordinates',
    AppRoutes.settings,
    extra: renderCities,
    open: (tester) =>
        tapInView(tester, find.text('Enter coordinates manually')),
  ),
  _case('settings update notice', AppRoutes.settings, extra: renderUpdate()),
  _case('settings sources', AppRoutes.settings, open: openSources),
  _case('account signed out', AppRoutes.account, extra: renderSignedOut),
  _case(
    'account advanced server',
    AppRoutes.account,
    extra: renderSignedOut,
    open: openAdvancedServer,
  ),
];

void main() {
  setUpAll(loadAppFonts);

  for (final c in _cases) {
    for (final size in phoneSizes) {
      final id = '${c.name} @ ${sizeName(size)}';
      group(id, () {
        testWidgets('fits', (tester) async {
          final failures = <String>[];
          for (final theme in renderThemes.keys) {
            final errors = await layoutErrorsOf((e) async {
              await pumpPhone(
                tester,
                c.route,
                theme: theme,
                size: size,
                empty: c.empty,
                rec: c.rec,
                np: c.np,
                extra: c.extra,
                queued: !c.empty,
              );
              if (c.open != null) {
                e.step = 'open';
                try {
                  await c.open!(tester);
                  await settle(tester);
                } catch (error) {
                  e.lines.add(
                    '[open] cannot be reached: '
                    '${'$error'.split('\n').first}',
                  );
                }
              }
            });
            failures.addAll({for (final line in errors) '$theme $line'});
            // A fresh app for the next theme.
            await tester.pumpWidget(const SizedBox.shrink());
          }
          // Printed too: the next team reads these from a full run.
          if (failures.isNotEmpty) {
            debugPrint('PHONE $id\n${failures.join('\n')}');
          }
          expect(failures, isEmpty, reason: failures.join('\n'));
        });
      });
    }
  }
}
