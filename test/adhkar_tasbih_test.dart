import 'package:deen_audio/features/adhkar/ui/tasbih_counter.dart';
import 'package:deen_audio/shared/widgets/playback_shortcut_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Global playback shortcuts that fired while the counter was open.
final _playback = <PlaybackShortcut>[];

Future<void> _open(WidgetTester tester) async {
  _playback.clear();
  await tester.pumpWidget(
    MaterialApp(
      home: PlaybackShortcutScope(
        onShortcut: _playback.add,
        child: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showTasbihCounter(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

/// Taps the big count area [times] times.
Future<void> _count(WidgetTester tester, int times) async {
  for (var i = 0; i < times; i++) {
    await tester.tapAt(const Offset(400, 200));
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('counts to the default target of 33 and then stops', (
    tester,
  ) async {
    await _open(tester);

    await _count(tester, 32);
    expect(find.text('32'), findsOneWidget);
    expect(find.textContaining('Complete'), findsNothing);

    await _count(tester, 1);
    expect(find.textContaining('Complete'), findsOneWidget);

    await _count(tester, 5);
    expect(
      find.text('33'),
      findsNWidgets(2), // the count and the 33 chip
      reason: 'taps after completion must not count',
    );
  });

  testWidgets('reset starts over; choosing a target restarts the count', (
    tester,
  ) async {
    await _open(tester);
    await _count(tester, 33);

    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsOneWidget);
    expect(find.textContaining('Complete'), findsNothing);

    await _count(tester, 10);
    await tester.tap(find.text('99'));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsOneWidget);

    await _count(tester, 40);
    expect(find.text('40'), findsOneWidget);
    expect(find.textContaining('Complete'), findsNothing);
  });

  testWidgets('the unlimited target never completes', (tester) async {
    await _open(tester);
    // Drawn as an icon: the bundled fonts have no infinity sign.
    await tester.tap(find.byTooltip('Count without a limit'));
    await tester.pumpAndSettle();

    await _count(tester, 1001);

    expect(find.text('1001'), findsOneWidget);
    expect(find.textContaining('Complete'), findsNothing);
  });

  testWidgets('does not overflow in a short window', (tester) async {
    tester.view.physicalSize = const Size(640, 330);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _open(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('close button dismisses the counter', (tester) async {
    await _open(tester);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Reset'), findsNothing);
  });

  testWidgets('Esc closes the counter', (tester) async {
    await _open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Reset'), findsNothing);
  });

  testWidgets('Space and Enter count, without toggling playback; a held key '
      'counts once', (tester) async {
    await _open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('4'), findsOneWidget);
    expect(_playback, isEmpty);
  });

  testWidgets('the keyboard stops at the target like a tap does', (
    tester,
  ) async {
    await _open(tester);
    for (var i = 0; i < 40; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
    }
    await tester.pumpAndSettle();
    expect(find.text('33'), findsNWidgets(2)); // the count and its chip
    expect(find.textContaining('Complete'), findsOneWidget);
  });

  testWidgets('a focused control keeps Space for itself: Tab to a target, '
      'Space chooses it', (tester) async {
    await _open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);

    // Close, 33, 99.
    for (var i = 0; i < 3; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('0'), findsOneWidget, reason: 'a new target restarts');
    expect(
      tester.getSemantics(find.text('99')),
      isSemantics(isButton: true, isSelected: true),
    );
  });

  testWidgets('the close button and the targets say what they do', (
    tester,
  ) async {
    await _open(tester);
    expect(find.byTooltip('Close (Esc)'), findsOneWidget);
    expect(find.byTooltip('Count to 33'), findsOneWidget);
    expect(find.byTooltip('Count without a limit'), findsOneWidget);
    expect(find.textContaining('Space'), findsOneWidget);
  });
}
