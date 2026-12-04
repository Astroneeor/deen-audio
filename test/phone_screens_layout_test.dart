// Pumps every real screen inside the compact shell at the three phone sizes,
// in every theme, and expects no layout error (an overflow, mostly).
//
// The shell itself is covered by phone_shell_test.dart. The screens were
// laid out for a desktop window and are being fitted to a phone one by one:
// those that still overflow are listed in [_stillOverflows] and skipped
// with the reason. To see what a skipped one reports, run
//
//   PHONE_SCREENS_ALL=1 flutter test test/phone_screens_layout_test.dart
//
// When a screen is fixed, delete its entries from the list.
import 'dart:io';

import 'package:deen_audio/app/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_render_harness.dart';
import 'support/fake_hadith.dart';
import 'support/phone_harness.dart';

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

Future<void> _openHadith(WidgetTester tester) async {
  for (final label in [
    fixtureCollection.title,
    'Virtues and Manners',
    fixtureHadith.title!,
  ]) {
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
  _case('playlists empty', AppRoutes.playlists, empty: true),
  _case('quran', AppRoutes.quran),
  _case(
    'quran reciting',
    AppRoutes.quran,
    rec: RenderRec.reciting,
    np: RenderNp.quran,
    extra: renderPlayerExtras,
  ),
  _case('quran not downloaded', AppRoutes.quran, rec: RenderRec.notDownloaded),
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
  _case('hadith open', AppRoutes.hadith, open: _openHadith),
  _case('hadith empty', AppRoutes.hadith, empty: true),
  _case('adhkar', AppRoutes.adhkar),
  _case('prayer', AppRoutes.prayer),
  _case('downloads', AppRoutes.downloads),
  _case('settings', AppRoutes.settings),
  _case('settings empty', AppRoutes.settings, empty: true),
  _case('more', AppRoutes.more),
  _case('account', AppRoutes.account),
];

/// Screens that do not fit a phone window yet, as "case @ size": what the
/// test reported when this list was last brought up to date.
// Locations are under lib/features/; the pixels are the largest overflow.
const _stillOverflows = <String, String>{
  'playlists @ 390x844':
      'playlists/ui/playlist_detail.dart:56 right 205px; library/ui/track_list_tile.dart:80 right 93px',
  'playlists @ 360x740':
      'playlists/ui/playlist_detail.dart:56 right 235px; playlists/ui/playlist_detail.dart:188 right 21px; library/ui/track_list_tile.dart:80 right 123px',
  'playlists @ 320x568':
      'playlists/ui/playlist_detail.dart:56 right 275px; playlists/ui/playlist_detail.dart:188 right 61px; library/ui/track_list_tile.dart:80 right 163px',
  'playlists empty @ 320x568':
      'playlists/ui/playlists_screen.dart:209 right 7px; playlists/ui/playlists_screen.dart:197 bottom 193px',
  'quran @ 390x844':
      'quran/ui/ayah_reader_header.dart:101 right 15px; quran/ui/ayah_tile.dart:66 right 26px',
  'quran @ 360x740':
      'quran/ui/ayah_reader_header.dart:101 right 45px; quran/ui/ayah_tile.dart:66 right 56px',
  'quran @ 320x568': 'quran/ui/ayah_reader_header.dart:101 right 85px',
  'quran reciting @ 390x844':
      'quran/ui/ayah_reader_header.dart:101 right 15px; quran/ui/ayah_tile.dart:66 right 26px',
  'quran reciting @ 360x740':
      'quran/ui/ayah_reader_header.dart:101 right 45px; quran/ui/ayah_tile.dart:66 right 56px',
  'quran reciting @ 320x568': 'quran/ui/ayah_reader_header.dart:101 right 85px',
  'quran not downloaded @ 390x844':
      'quran/ui/ayah_reader_header.dart:101 right 15px; recitation/ui/recitation_notice_strip.dart:127 right 77px; quran/ui/ayah_reader.dart:180 bottom 349px',
  'quran not downloaded @ 360x740':
      'quran/ui/ayah_reader_header.dart:101 right 45px; recitation/ui/recitation_notice_strip.dart:127 right 107px; quran/ui/ayah_reader.dart:180 bottom 450px',
  'quran not downloaded @ 320x568':
      'quran/ui/ayah_reader_header.dart:101 right 85px; recitation/ui/recitation_notice_strip.dart:127 right 147px; quran/ui/ayah_reader.dart:180 bottom 617px',
  'quran progress @ 390x844':
      'quran/ui/ayah_reader_header.dart:101 right 15px; quran/ui/ayah_tile.dart:66 right 26px; reading/ui/reading_progress_view.dart:47 right 76px; reading/ui/reading_progress_view.dart:128 right 102px; reading/ui/reading_progress_cards.dart:62 right 105px',
  'quran progress @ 360x740':
      'quran/ui/ayah_reader_header.dart:101 right 45px; quran/ui/ayah_tile.dart:66 right 56px; reading/ui/reading_progress_view.dart:47 right 106px',
  'quran progress @ 320x568':
      'quran/ui/ayah_reader_header.dart:101 right 85px; reading/ui/reading_progress_view.dart:47 right 146px',
  'quran bookmarks @ 390x844':
      'quran/ui/ayah_reader_header.dart:101 right 15px; quran/ui/ayah_tile.dart:66 right 26px; quran/ui/bookmarks_view.dart:77 right 137px',
  'quran bookmarks @ 360x740':
      'quran/ui/ayah_reader_header.dart:101 right 45px; quran/ui/ayah_tile.dart:66 right 56px; quran/ui/bookmarks_view.dart:77 right 167px',
  'quran bookmarks @ 320x568':
      'quran/ui/ayah_reader_header.dart:101 right 85px; quran/ui/bookmarks_view.dart:77 right 207px',
  'hadith open @ 390x844':
      'hadith/ui/hadith_list_view.dart:74 right 7px; hadith/ui/hadith_detail_view.dart:41 right 219px',
  'hadith open @ 360x740': 'hadith/ui/hadith_list_view.dart:74 right 37px',
  'hadith empty @ 390x844':
      'hadith/ui/hadith_reader_pane.dart:154 right 5px; hadith/ui/hadith_reader_pane.dart:129 bottom 261px',
  'hadith empty @ 360x740':
      'hadith/ui/hadith_reader_pane.dart:129 bottom 761px',
  'adhkar @ 360x740': 'adhkar/ui/adhkar_list.dart:22 right 26px',
  'adhkar @ 320x568': 'adhkar/ui/adhkar_list.dart:22 right 66px',
  'settings @ 320x568': 'prayer/ui/athan_settings_tiles.dart:186 right 11px',
  'settings empty @ 320x568':
      'prayer/ui/athan_settings_tiles.dart:186 right 11px',
};

final _runSkipped = Platform.environment['PHONE_SCREENS_ALL'] == '1';

void main() {
  setUpAll(loadAppFonts);

  for (final c in _cases) {
    for (final size in phoneSizes) {
      final id = '${c.name} @ ${sizeName(size)}';
      final known = _stillOverflows[id];
      // A group, because only a group's skip carries a reason.
      group(
        id,
        () {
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
        },
        skip: known != null && !_runSkipped
            ? 'not fitted to a phone window yet: $known'
            : null,
      );
    }
  }
}
