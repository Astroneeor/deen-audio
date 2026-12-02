import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/audio/queue_manager.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:deen_audio/features/library/ui/queue/queue_panel.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Svc implements AudioPlayerService {
  final calls = <String>[];

  @override
  Future<void> skipToIndex(int index) async => calls.add('jump $index');

  @override
  Future<void> removeFromQueue(int index) async => calls.add('remove $index');

  @override
  Future<void> moveInQueue(int from, int to) async =>
      calls.add('move $from>$to');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Track _t(int i) => Track()
  ..id = i
  ..title = 'Track $i'
  ..artist = 'Artist'
  ..type = TrackType.nasheed
  ..filePath = '/m/$i.mp3';

Future<_Svc> _pump(WidgetTester tester, QueueState state) async {
  final svc = _Svc();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        audioPlayerServiceProvider.overrideWithValue(svc),
        queueStateProvider.overrideWith((ref) => Stream.value(state)),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.centerRight,
            child: SizedBox(width: QueuePanel.width, child: QueuePanel()),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return svc;
}

void main() {
  final queue = [_t(1), _t(2), _t(3), _t(4)];

  testWidgets('shows now playing and up next', (tester) async {
    await _pump(tester, QueueState(queue: queue, currentIndex: 1));
    expect(find.text('NOW PLAYING'), findsOneWidget);
    expect(find.text('NEXT UP · 2'), findsOneWidget);
    expect(find.text('Track 2'), findsOneWidget);
    expect(find.text('Track 1'), findsNothing, reason: 'already played');
  });

  testWidgets('click jumps, the cross removes', (tester) async {
    final svc = await _pump(tester, QueueState(queue: queue, currentIndex: 1));
    await tester.tap(find.text('Track 4'));
    await tester.tap(find.byTooltip('Remove from queue').first);
    expect(svc.calls, ['jump 3', 'remove 2']);
  });

  testWidgets('the row menu moves entries (keyboard path)', (tester) async {
    final svc = await _pump(tester, QueueState(queue: queue, currentIndex: 1));
    await tester.tapAt(
      tester.getCenter(find.text('Track 4')),
      buttons: kSecondaryButton,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move up'));
    await tester.pumpAndSettle();
    expect(svc.calls, ['move 3>2']);
  });

  testWidgets('dragging the handle reorders', (tester) async {
    final svc = await _pump(tester, QueueState(queue: queue, currentIndex: 0));
    final handle = find.byIcon(Icons.drag_indicator_rounded).last;
    final g = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 16));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(0, -15));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(svc.calls.single, startsWith('move 3>'));
  });

  testWidgets('an empty queue says so', (tester) async {
    await _pump(tester, const QueueState());
    expect(find.text('Nothing queued'), findsOneWidget);
  });
}
