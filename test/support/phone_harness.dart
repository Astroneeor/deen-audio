// Phone-sized rendering on top of app_render_harness.dart: the three phone
// windows every compact layout is checked at, [pumpPhone] to pump any route
// at one of them in any theme, [layoutErrorsOf] to collect overflow (and
// other layout) errors instead of failing on the first, and [lightTabs] to
// pump the real shell around featherweight screens.
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/shared/widgets/compact/more_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_render_harness.dart';

/// iPhone 14 / 15, a common Android size, and the smallest phone supported
/// (iPhone SE 1st generation).
const phoneSizes = [Size(390, 844), Size(360, 740), Size(320, 568)];

/// "390x844".
String sizeName(Size s) => '${s.width.round()}x${s.height.round()}';

/// Notch and home indicator of an iPhone in portrait, for [pumpPhone].
const phoneInsets = EdgeInsets.only(top: 47, bottom: 34);

Future<void> settle(WidgetTester tester, [int frames = 6]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Pumps the real app shell at [route] in a phone window of [size].
///
/// With [tabs] the screens are replaced (see [lightTabs]); otherwise they
/// are the real ones, filled by the render harness's fixtures. [insets]
/// become the window's safe-area padding (notch, home indicator).
Future<void> pumpPhone(
  WidgetTester tester,
  String route, {
  required String theme,
  required Size size,
  Map<String, Widget Function()>? tabs,
  EdgeInsets insets = EdgeInsets.zero,
  bool empty = false,
  RenderRec rec = RenderRec.ready,
  RenderNp np = RenderNp.none,
  bool queued = true,
  List<Override> extra = const [],
  Future<void> Function()? after,
}) async {
  if (insets != EdgeInsets.zero) {
    tester.view.padding = FakeViewPadding(
      left: insets.left,
      top: insets.top,
      right: insets.right,
      bottom: insets.bottom,
    );
    tester.view.viewPadding = tester.view.padding;
  }
  await renderApp(
    tester,
    'phone $route ${sizeName(size)}',
    route,
    theme: theme,
    size: size,
    tabs: tabs,
    empty: empty,
    rec: rec,
    np: np,
    queued: queued,
    extra: extra,
    after: after,
  );
}

/// Runs [body] and returns the layout errors Flutter reported meanwhile (a
/// RenderFlex overflow, an unbounded height, ...), one line each with the
/// lib/ source location when the report has one, prefixed by the step set
/// through [LayoutErrors.step].
Future<List<String>> layoutErrorsOf(
  Future<void> Function(LayoutErrors errors) body,
) async {
  final errors = LayoutErrors();
  final original = FlutterError.onError;
  FlutterError.onError = (d) {
    // The report wraps long lines, so drop the whitespace before looking
    // for the widget's source location.
    final text = d.toString().replaceAll(RegExp(r'\s+'), '');
    final where = RegExp(r'lib/[\w/]+\.dart:\d+').firstMatch(text)?.group(0);
    errors.lines.add(
      '[${errors.step}] ${d.exceptionAsString().split('\n').first} '
      '@ ${where ?? '?'}',
    );
  };
  try {
    await body(errors);
  } finally {
    FlutterError.onError = original;
  }
  return errors.lines;
}

class LayoutErrors {
  final lines = <String>[];

  /// What the test is doing now; names the errors that follow.
  String step = 'plain';
}

/// A stand-in screen: its route as text, a counter that shows whether the
/// tab kept its state, and a long list to scroll.
class LightScreen extends StatefulWidget {
  const LightScreen(this.route, {super.key});

  final String route;

  @override
  State<LightScreen> createState() => _LightScreenState();
}

class _LightScreenState extends State<LightScreen> {
  var _taps = 0;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        ListTile(
          title: Text('screen ${widget.route}'),
          subtitle: Text('taps $_taps'),
          onTap: () => setState(() => _taps++),
        ),
        for (var i = 0; i < 30; i++) ListTile(title: Text('row $i')),
      ],
    );
  }
}

/// Every route of the app with a [LightScreen] in place of its screen, so a
/// shell test does not depend on any screen's own layout. The More page is
/// part of the shell and stays real.
final lightTabs = <String, Widget Function()>{
  for (final route in appTabs.keys)
    route: route == AppRoutes.more
        ? () => const MorePage()
        : () => LightScreen(route),
};

/// The [LightScreen] for [route], where it can be seen and tapped.
Finder lightScreen(String route) => find.text('screen $route').hitTestable();
