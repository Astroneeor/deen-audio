// Small controls must still be tall enough to tap on a phone (44 px), and
// the Sources dialog must fit a phone's width.
import 'package:deen_audio/core/theme/app_theme.dart';
import 'package:deen_audio/features/account/ui/advanced_server.dart';
import 'package:deen_audio/features/prayer/data/city_index.dart';
import 'package:deen_audio/features/prayer/providers/city_providers.dart';
import 'package:deen_audio/features/prayer/ui/city_picker.dart';
import 'package:deen_audio/features/prayer/ui/prayer_place.dart';
import 'package:deen_audio/features/settings/providers/location_settings.dart';
import 'package:deen_audio/features/settings/ui/sources_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_render_harness.dart' show loadAppFonts;

const _cities = '@CA\tCanada\nCalgary\t\t\tCA\t51.05\t-114.09\n';

Future<void> _pump(WidgetTester tester, Widget child, {double width = 320}) {
  tester.view.physicalSize = Size(width, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        cityIndexProvider.overrideWith((ref) async => CityIndex.parse(_cities)),
      ],
      child: MaterialApp(
        theme: AppTheme.night,
        home: Scaffold(
          body: Padding(padding: const EdgeInsets.all(16), child: child),
        ),
      ),
    ),
  );
}

double _tapHeight(WidgetTester tester, String words, Type type) => tester
    .getSize(find.ancestor(of: find.text(words), matching: find.byType(type)))
    .height;

void main() {
  setUpAll(loadAppFonts); // real metrics: the sizes depend on them

  testWidgets('a city in the search results is 44 px tall', (tester) async {
    await _pump(tester, const CityPicker());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'calg');
    await tester.pumpAndSettle();
    expect(_tapHeight(tester, 'Calgary, Canada', InkWell), 44);
  });

  testWidgets('"Advanced: use my own server" is 44 px tall', (tester) async {
    await _pump(tester, const AdvancedServer(hasServer: false));
    expect(_tapHeight(tester, 'Advanced: use my own server', InkWell), 44);
    await tester.tap(find.text('Advanced: use my own server'));
    await tester.pump();
    expect(find.text('Set up server'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('"Change" beside the prayer place is 44 px tall', (tester) async {
    await _pump(
      tester,
      const PrayerPlaceLine(
        location: LocationSettings(
          latitude: 51.05,
          longitude: -114.09,
          placeName: 'Calgary, Canada',
        ),
      ),
    );
    expect(
      tester.getSize(find.widgetWithText(TextButton, 'Change')).height,
      greaterThanOrEqualTo(44),
    );
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 360.0, 900.0]) {
    testWidgets('the Sources dialog closes with a readable line and its '
        'button at $width px', (tester) async {
      await _pump(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showSourcesDialog(context),
            child: const Text('open'),
          ),
        ),
        width: width,
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final sentence = find.textContaining('built with Flutter');
      await tester.scrollUntilVisible(
        sentence,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final text = tester.getRect(sentence);
      final button = tester.getRect(
        find.widgetWithText(OutlinedButton, 'Open-source licences'),
      );
      // The sentence has real room: no column a word wide.
      expect(text.width, greaterThan(150));
      expect(text.height, lessThan(60));
      if (width < 500) {
        expect(button.top, greaterThanOrEqualTo(text.bottom)); // stacked
      } else {
        expect(button.left, greaterThanOrEqualTo(text.right)); // side by side
      }
    });
  }
}
