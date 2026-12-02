import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:deen_audio/features/library/providers/library_providers.dart';
import 'package:deen_audio/features/library/ui/track_list_tile.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Svc implements AudioPlayerService {
  final calls = <String>[];

  @override
  Future<void> playNext(Track track) async => calls.add('next ${track.title}');

  @override
  Future<void> addToQueue(Track track) async =>
      calls.add('queue ${track.title}');

  @override
  Future<void> playQueue(List<Track> tracks, {int startIndex = 0}) async =>
      calls.add('play $startIndex');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Track _t(int i) => Track()
  ..id = i
  ..title = 'Track $i'
  ..artist = 'Artist'
  ..type = TrackType.nasheed
  ..trackKey = 'lib:$i.mp3'
  ..filePath = '/m/$i.mp3';

Future<_Svc> _pump(WidgetTester tester) async {
  final svc = _Svc();
  final tracks = [_t(1), _t(2)];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        audioPlayerServiceProvider.overrideWithValue(svc),
        tracksStreamProvider.overrideWith((ref) => Stream.value(tracks)),
        currentTrackProvider.overrideWith(
          (ref) => Stream<MediaItem?>.value(null),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              for (var i = 0; i < 2; i++)
                TrackListTile(track: tracks[i], queue: tracks, index: i),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return svc;
}

void main() {
  testWidgets('right-click opens the menu at the pointer; Play next works', (
    tester,
  ) async {
    final svc = await _pump(tester);
    final at = tester.getCenter(find.text('Track 2'));
    await tester.tapAt(at, buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Play next'), findsOneWidget);
    expect(find.text('Add to queue'), findsOneWidget);
    expect(find.text('Add to playlist…'), findsOneWidget);
    // The menu opens where the pointer was, not in a corner.
    final menuTop = tester.getTopLeft(find.text('Play').last);
    expect((menuTop.dy - at.dy).abs(), lessThan(80));

    await tester.tap(find.text('Play next'));
    await tester.pumpAndSettle();
    expect(svc.calls, ['next Track 2']);
    expect(find.text('Playing next: Track 2'), findsOneWidget);
  });

  testWidgets('Add to queue from the menu, and long-press opens it too', (
    tester,
  ) async {
    final svc = await _pump(tester);
    await tester.longPress(find.text('Track 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to queue'));
    await tester.pumpAndSettle();
    expect(svc.calls, ['queue Track 1']);
  });

  testWidgets('Shift+F10 opens the menu for the focused row', (tester) async {
    await _pump(tester);
    // Focus the first row's ink well.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.f10);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(find.text('Play next'), findsOneWidget);
  });

  testWidgets('a tap plays the list from that row', (tester) async {
    final svc = await _pump(tester);
    await tester.tap(find.text('Track 2'));
    expect(svc.calls, ['play 1']);
  });
}
