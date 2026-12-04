// Everything that can be tapped on a phone is at least 44 x 44: on every
// screen and page of the compact layout, each thing with a tap action (as
// the accessibility tree reports it, which is the area a finger can hit)
// is measured.
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/core/models/content_pack.dart';
import 'package:deen_audio/features/quran/providers/qf_reader_providers.dart';
import 'package:deen_audio/features/quran/ui/qf/tafsir_panel.dart';
import 'package:deen_audio/shared/layout/compact_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_render_harness.dart';
import 'support/fake_hadith.dart';
import 'support/phone_harness.dart';
import 'support/product_render.dart';

const _size = Size(360, 740);

/// The tappable things on screen smaller than a finger, as "label WxH".
List<String> _tooSmall(WidgetTester tester) {
  final small = <String>[];

  void visit(SemanticsNode node) {
    final data = node.getSemanticsData();
    // A node's rect is in its own (logical) coordinates, already cut to
    // the scrolling list or window that clips it.
    final rect = node.rect;
    final clip = node.parentPaintClipRect;
    bool cut(double a, double b, double from, double to) =>
        a <= from + 0.5 || b >= to - 0.5;
    final narrow =
        rect.width < compactTapTarget - 0.5 &&
        // Cut off at a list's edge: it scrolls into full view.
        !(clip != null && cut(rect.left, rect.right, clip.left, clip.right));
    final low =
        rect.height < compactTapTarget - 0.5 &&
        !(clip != null && cut(rect.top, rect.bottom, clip.top, clip.bottom));
    if (data.hasAction(SemanticsAction.tap) &&
        !data.flagsCollection.isHidden &&
        !rect.isEmpty &&
        (narrow || low)) {
      final label = data.label.isNotEmpty
          ? data.label
          : data.tooltip.isNotEmpty
          ? data.tooltip
          : data.value;
      small.add(
        '"${label.split('\n').first}" '
        '${rect.width.round()}x${rect.height.round()}',
      );
    }
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  final owner = tester.binding.renderViews.first.owner!.semanticsOwner!;
  // Under the root, whose own rect is in device pixels.
  owner.rootSemanticsNode!.visitChildren((child) {
    visit(child);
    return true;
  });
  return small;
}

typedef _Page = ({
  String name,
  String route,
  Future<void> Function(WidgetTester tester)? open,
});

/// A downloaded tafsir, so that every ayah has its tafsir button.
final _tafsir = InstalledPack(
  id: 'tafsir-169',
  kind: 'tafsir',
  title: 'Ibn Kathir (abridged)',
  version: '1',
  attribution: 'Test fixture',
  sourceUrl: 'https://example.org/tafsir',
  installedAt: DateTime.utc(2026),
);
final _installed = <Override>[activeTafsirProvider.overrideWithValue(_tafsir)];

Future<void> _taps(WidgetTester tester, List<String> labels) async {
  for (final label in labels) {
    await tester.tap(find.text(label).first);
    await settle(tester);
  }
}

final _pages = <_Page>[
  (name: 'home', route: AppRoutes.home, open: null),
  (name: 'library', route: AppRoutes.library, open: null),
  (name: 'playlists', route: AppRoutes.playlists, open: null),
  (
    name: 'playlist',
    route: AppRoutes.playlists,
    open: (t) => _taps(t, ['Before Fajr']),
  ),
  (name: 'quran', route: AppRoutes.quran, open: null),
  (name: 'quran reader', route: AppRoutes.surah(1), open: null),
  (
    name: 'quran bookmarks',
    route: AppRoutes.quran,
    open: (t) => _taps(t, ['Bookmarks']),
  ),
  (
    name: 'quran progress',
    route: AppRoutes.quran,
    open: (t) => _taps(t, ['Your reading']),
  ),
  (name: 'hadith', route: AppRoutes.hadith, open: null),
  (
    name: 'hadith category',
    route: AppRoutes.hadith,
    open: (t) => _taps(t, [fixtureCollection.title, 'Virtues and Manners']),
  ),
  (
    name: 'hadith open',
    route: AppRoutes.hadith,
    open: (t) => _taps(t, [
      fixtureCollection.title,
      'Virtues and Manners',
      fixtureHadith.title!,
    ]),
  ),
  (name: 'adhkar', route: AppRoutes.adhkar, open: null),
  (
    name: 'adhkar chapter',
    route: AppRoutes.pageOf(AppRoutes.adhkar, 27),
    open: null,
  ),
  (
    name: 'tasbih',
    route: AppRoutes.adhkar,
    open: (t) async {
      await t.tap(find.byTooltip('Open Tasbih Counter').first);
      await settle(t);
    },
  ),
  (name: 'prayer', route: AppRoutes.prayer, open: null),
  (name: 'downloads', route: AppRoutes.downloads, open: null),
  (name: 'settings', route: AppRoutes.settings, open: null),
  (name: 'more', route: AppRoutes.more, open: null),
  (name: 'account', route: AppRoutes.account, open: null),
];

/// The product round's states: (page, a first launch, its overrides).
final _states = <(_Page, bool, List<Override>)>[
  (
    (name: 'home first run', route: AppRoutes.home, open: null),
    true,
    [...renderNoCity, ...renderUpdate()],
  ),
  (
    (name: 'home first run offline', route: AppRoutes.home, open: null),
    true,
    renderStreamTrouble,
  ),
  (
    (
      name: 'prayer city search',
      route: AppRoutes.prayer,
      open: (t) => searchCity(t, 'port'),
    ),
    false,
    [...renderNoCity, ...renderWebPhone],
  ),
  (
    (
      name: 'settings city search and coordinates',
      route: AppRoutes.settings,
      open: (t) async {
        await tapInView(t, find.text('Enter coordinates manually'));
        await searchCity(t, 'port');
      },
    ),
    false,
    [...renderNoCity, ...renderWebPhone],
  ),
  (
    (name: 'settings update notice', route: AppRoutes.settings, open: null),
    false,
    renderUpdate(),
  ),
  (
    (name: 'settings sources', route: AppRoutes.settings, open: openSources),
    false,
    const [],
  ),
  (
    (
      name: 'account advanced server',
      route: AppRoutes.account,
      open: openAdvancedServer,
    ),
    false,
    renderSignedOut,
  ),
];

void main() {
  setUpAll(loadAppFonts);

  for (final (page, empty, extra) in [
    for (final page in _pages) (page, false, const <Override>[]),
    ..._states,
  ]) {
    testWidgets('${page.name}: nothing tappable is under 44 x 44', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpPhone(
        tester,
        page.route,
        theme: 'night',
        size: _size,
        empty: empty,
        np: RenderNp.nasheed,
        extra: [..._installed, ...extra],
      );
      if (page.open != null) await page.open!(tester);
      await settle(tester);
      if (page.name == 'quran reader') {
        expect(find.byType(AyahTafsirButton).hitTestable(), findsWidgets);
        expect(find.byTooltip('Tafsir').hitTestable(), findsWidgets);
      }
      final small = _tooSmall(tester);
      debugPrint('TAPS ${page.name}: $small');
      expect(small, isEmpty, reason: small.join('\n'));
      semantics.dispose();
    });
  }
}
