// Pumps every main route at the smallest window the app allows (880x560)
// and at 1024x640, in every theme, with the real fonts, and expects no
// layout error: plain, with the queue panel open, with the sidebar as its
// rail, and with the now-playing view open (alone and under the queue).
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/core/desktop/desktop_window.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_render_harness.dart';
import 'support/fake_hadith.dart';
import 'support/product_render.dart';

typedef _Case = ({
  String name,
  String route,
  bool empty,
  RenderRec rec,
  RenderNp np,
  List<Override> extra,
  Future<void> Function(WidgetTester tester)? open,
  bool modal,
});

_Case _case(
  String name,
  String route, {
  bool empty = false,
  RenderRec rec = RenderRec.ready,
  RenderNp np = RenderNp.none,
  List<Override> extra = const [],
  Future<void> Function(WidgetTester tester)? open,
  // [open] leaves a dialog or menu up: the shell's own steps are skipped.
  bool modal = false,
}) => (
  name: name,
  route: route,
  empty: empty,
  rec: rec,
  np: np,
  extra: extra,
  open: open,
  modal: modal,
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _openHadith(WidgetTester tester) async {
  for (final label in [
    fixtureCollection.title,
    'Virtues and Manners',
    fixtureHadith.title!,
  ]) {
    await tester.tap(find.text(label).first);
    await _settle(tester);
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
    'quran reciting with every player extra',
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
  _case('hadith', AppRoutes.hadith, open: _openHadith),
  _case('hadith empty', AppRoutes.hadith, empty: true),
  _case('adhkar', AppRoutes.adhkar),
  _case('prayer', AppRoutes.prayer),
  _case('downloads', AppRoutes.downloads),
  _case('settings', AppRoutes.settings),
  _case('settings empty', AppRoutes.settings, empty: true),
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
    modal: true,
  ),
  _case('prayer no city', AppRoutes.prayer, extra: renderNoCity),
  _case(
    'prayer city search',
    AppRoutes.prayer,
    extra: renderNoCity,
    open: (tester) => searchCity(tester, 'port'),
  ),
  _case(
    'settings city search',
    AppRoutes.settings,
    extra: renderNoCity,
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
  _case('settings sources', AppRoutes.settings, open: openSources, modal: true),
  _case(
    'settings advanced server',
    AppRoutes.settings,
    extra: renderSignedOut,
    open: openAdvancedServer,
  ),
];

const _sizes = [minimumWindowSize, Size(1024, 640)];

Future<void> _ctrlB(WidgetTester tester) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await _settle(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFonts);

  testWidgets('home at the minimum window with large text (1.5x)', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final errors = <String>[];
    final original = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d.exceptionAsString());
    try {
      await renderApp(
        tester,
        'home large text',
        AppRoutes.home,
        theme: 'night',
        size: minimumWindowSize,
        lastRead: (surah: 36, ayah: 5),
      );
    } finally {
      FlutterError.onError = original;
    }
    expect(errors, isEmpty, reason: errors.join('\n'));
  });

  for (final theme in renderThemes.keys) {
    for (final size in _sizes) {
      final at = '${size.width.round()}x${size.height.round()}';
      group('$theme at $at', () {
        for (final c in _cases) {
          testWidgets(c.name, (tester) async {
            final errors = <String>[];
            var step = 'plain';
            final original = FlutterError.onError;
            FlutterError.onError = (d) {
              // The report wraps long lines, so drop the whitespace before
              // looking for the widget's source location.
              final text = d.toString().replaceAll(RegExp(r'\s+'), '');
              final where = RegExp(
                r'lib/[\w/]+\.dart:\d+',
              ).firstMatch(text)?.group(0);
              errors.add(
                '[$step] ${d.exceptionAsString().split('\n').first} '
                '@ ${where ?? '?'}',
              );
            };
            try {
              await renderApp(
                tester,
                c.name,
                c.route,
                theme: theme,
                size: size,
                empty: c.empty,
                rec: c.rec,
                np: c.np,
                extra: c.extra,
                queued: !c.empty,
                after: c.open == null ? null : () => c.open!(tester),
              );

              if (c.modal) return;

              step = 'queue';
              await tester.tap(find.byTooltip('Queue'));
              await _settle(tester);
              expect(find.text('Close queue'), findsNothing);
              expect(find.byTooltip('Close queue'), findsOneWidget);

              step = 'queue + rail';
              await _ctrlB(tester);

              step = 'rail';
              await tester.tap(find.byTooltip('Hide queue'));
              await _settle(tester);
              expect(find.byTooltip('Close queue'), findsNothing);

              step = 'now playing';
              await _ctrlB(tester);
              await tester.tap(find.byTooltip('Open now playing'));
              await _settle(tester);
              expect(find.byTooltip('Close (Esc)'), findsOneWidget);

              step = 'now playing + queue';
              await tester.tap(find.byTooltip('Queue'));
              await _settle(tester);
              if (find
                  .byTooltip('Close queue')
                  .hitTestable()
                  .evaluate()
                  .isEmpty) {
                errors.add('[$step] the queue panel is not on top');
              }
            } finally {
              FlutterError.onError = original;
            }
            expect(errors, isEmpty, reason: errors.join('\n'));
          });
        }
      });
    }
  }
}
