// In a browser there are no notifications (platformCapabilities
// .hasLocalNotifications is false): the alert settings and the prayer screen
// must not offer or promise any, and must say when alerts can sound.
import 'package:deen_audio/app/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_render_harness.dart';
import 'support/product_render.dart';

const _phone = Size(390, 844);

/// Every piece of text on screen, lower-cased.
List<String> _texts(WidgetTester tester) => [
  for (final t in tester.widgetList<Text>(find.byType(Text)))
    (t.data ?? t.textSpan?.toPlainText() ?? '').toLowerCase(),
];

void main() {
  testWidgets('web settings: no reminder, no talk of notifications, and a '
      'plain note', (tester) async {
    await renderApp(
      tester,
      'web alert settings',
      AppRoutes.settings,
      theme: 'night',
      size: _phone,
      extra: renderWebPhone,
      after: () => Scrollable.ensureVisible(
        tester.element(find.text('Resume playback after the athan')),
        alignment: 0.5,
      ),
    );
    expect(find.text('Reminder before each prayer'), findsNothing);
    expect(find.text('ATHAN & REMINDERS'), findsNothing);
    expect(find.text('ATHAN & ALERTS'), findsOneWidget);
    expect(find.text('Quiet hours'), findsOneWidget);
    expect(find.text('No chime or athan during these hours'), findsOneWidget);
    expect(
      find.textContaining('Alerts sound only while Deen Audio is open'),
      findsOneWidget,
    );
    expect(_texts(tester).where((t) => t.contains('notification')), isEmpty);
    expect(_texts(tester).where((t) => t.contains('reminder')), isEmpty);
  });

  testWidgets('desktop settings keep the reminder and the notification '
      'wording', (tester) async {
    await renderApp(
      tester,
      'desktop alert settings',
      AppRoutes.settings,
      theme: 'night',
      after: () => Scrollable.ensureVisible(
        tester.element(find.text('Resume playback after the athan')),
        alignment: 0.5,
      ),
    );
    expect(find.text('ATHAN & REMINDERS'), findsOneWidget);
    expect(find.text('Reminder before each prayer'), findsOneWidget);
    expect(
      find.text('No chime, athan or reminders — prayer notifications only'),
      findsOneWidget,
    );
  });

  testWidgets('web prayer screen: the next prayer promises no notification', (
    tester,
  ) async {
    await renderApp(
      tester,
      'web prayer',
      AppRoutes.prayer,
      theme: 'night',
      size: _phone,
      extra: renderWebPhone,
    );
    expect(find.text('NEXT PRAYER'), findsOneWidget);
    expect(_texts(tester).where((t) => t.contains('notification')), isEmpty);
    expect(
      find.textContaining('Alerts sound only while Deen Audio is open'),
      findsOneWidget,
    );
  });
}
