// The phone frames of the design render: the compact layout at 390x844, as
// the web app shows it on a phone (docs/design/phone-<screen>-<theme>.png).
import 'package:deen_audio/app/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_render_harness.dart';
import 'product_render.dart';

const _phone = Size(390, 844);

/// Registers the phone frames for [theme].
void phoneFrames(String theme) {
  void frame(
    String name,
    String route, {
    bool empty = false,
    RenderRec rec = RenderRec.ready,
    RenderNp np = RenderNp.none,
    List<Override> extra = const [],
    Future<void> Function(WidgetTester tester)? after,
  }) {
    testWidgets('phone $name', (tester) async {
      await renderApp(
        tester,
        'phone-$name',
        route,
        theme: theme,
        size: _phone,
        empty: empty,
        rec: rec,
        np: np,
        extra: [...renderWebPhone, ...extra],
        after: after == null ? null : () => after(tester),
      );
    });
  }

  frame('home', AppRoutes.home, np: RenderNp.quran);
  frame('home-first-run', AppRoutes.home, empty: true, extra: renderNoCity);
  frame('quran', AppRoutes.quran);
  frame(
    'reader',
    AppRoutes.surah(1),
    rec: RenderRec.reciting,
    np: RenderNp.quran,
  );
  frame(
    'now-playing',
    AppRoutes.surah(1),
    rec: RenderRec.reciting,
    np: RenderNp.quran,
    after: (tester) => tester.tap(find.text('1. Al-Faatiha').last),
  );
  frame('adhkar', AppRoutes.adhkar);
  frame('adhkar-chapter', AppRoutes.pageOf(AppRoutes.adhkar, 27));
  frame('prayer', AppRoutes.prayer);
  frame(
    'prayer-city',
    AppRoutes.prayer,
    extra: renderNoCity,
    after: (tester) => searchCity(tester, 'port'),
  );
  frame('more', AppRoutes.more);
  frame('settings-sources', AppRoutes.settings, after: openSources);
  frame(
    'account',
    AppRoutes.account,
    extra: renderSignedOut,
    after: openAdvancedServer,
  );
}
