import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/models/playlist.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:deen_audio/features/library/providers/library_providers.dart';
import 'package:deen_audio/features/playlists/data/playlist_repository.dart';
import 'package:deen_audio/features/playlists/providers/playlist_providers.dart';
import 'package:deen_audio/features/playlists/ui/playlists_screen.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repo implements PlaylistRepository {
  final calls = <String>[];

  @override
  Future<String> create(String name) async {
    calls.add('create $name');
    return 'new';
  }

  @override
  Future<void> rename(String id, String name) async =>
      calls.add('rename $id $name');

  @override
  Future<void> addTracks(String id, List<String> keys) async =>
      calls.add('add $id ${keys.join(',')}');

  @override
  Future<void> removeItem(String itemId) async => calls.add('remove $itemId');

  @override
  Future<void> delete(String id) async => calls.add('delete $id');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Svc implements AudioPlayerService {
  final calls = <String>[];

  @override
  Future<void> playQueue(List<Track> tracks, {int startIndex = 0}) async =>
      calls.add('play ${tracks.map((t) => t.title).join(',')}');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Track _t(int i) => Track()
  ..id = i
  ..title = 'Track $i'
  ..artist = 'Artist'
  ..type = TrackType.nasheed
  ..trackKey = 'lib:$i'
  ..filePath = '/m/$i.mp3';

Playlist _p(String id, String name, List<int> keys) => Playlist()
  ..id = id
  ..name = name
  ..items = [
    for (final k in keys) PlaylistItem(id: '$id-$k', trackKey: 'lib:$k'),
  ];

Future<(_Repo, _Svc)> _pump(WidgetTester tester, List<Playlist> lists) async {
  tester.view.physicalSize = const Size(1200, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = _Repo();
  final svc = _Svc();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        playlistRepositoryProvider.overrideWithValue(repo),
        playlistsProvider.overrideWith((ref) => Stream.value(lists)),
        tracksStreamProvider.overrideWith(
          (ref) => Stream.value([_t(1), _t(2), _t(3)]),
        ),
        audioPlayerServiceProvider.overrideWithValue(svc),
        currentTrackProvider.overrideWith(
          (ref) => Stream<MediaItem?>.value(null),
        ),
      ],
      child: const MaterialApp(home: Scaffold(body: PlaylistsScreen())),
    ),
  );
  await tester.pumpAndSettle();
  return (repo, svc);
}

void main() {
  testWidgets('no playlists: create one from the empty state', (tester) async {
    final (repo, _) = await _pump(tester, []);
    expect(find.text('No playlists yet'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'New playlist'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Before Fajr');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(repo.calls, ['create Before Fajr']);
  });

  testWidgets('opens the first playlist and plays it in order', (tester) async {
    final (_, svc) = await _pump(tester, [
      _p('a', 'Alpha', [2, 1]),
      _p('b', 'Beta', [3]),
    ]);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Play'));
    expect(svc.calls, ['play Track 2,Track 1']);
    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();
    expect(find.text('Track 3'), findsOneWidget);
  });

  testWidgets('rename from the playlist menu', (tester) async {
    final (repo, _) = await _pump(tester, [
      _p('a', 'Alpha', [1]),
    ]);
    await tester.tapAt(
      tester.getCenter(find.text('Alpha').first),
      buttons: kSecondaryButton,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Dawn');
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    expect(repo.calls, ['rename a Dawn']);
  });

  testWidgets('add tracks from the Library', (tester) async {
    final (repo, _) = await _pump(tester, [
      _p('a', 'Alpha', [1]),
    ]);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Add tracks'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Track 3'));
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Track 2'));
    await tester.pump();
    await tester.tap(find.text('Add 2'));
    await tester.pumpAndSettle();
    expect(repo.calls, ['add a lib:2,lib:3'], reason: 'Library order');
  });

  testWidgets('remove a track from the playlist via its menu', (tester) async {
    final (repo, _) = await _pump(tester, [
      _p('a', 'Alpha', [1, 2]),
    ]);
    await tester.tapAt(
      tester.getCenter(find.text('Track 2')),
      buttons: kSecondaryButton,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove from playlist'));
    await tester.pumpAndSettle();
    expect(repo.calls, ['remove a-2']);
  });

  testWidgets('a track no longer in the Library is shown and removable', (
    tester,
  ) async {
    final (repo, _) = await _pump(tester, [
      _p('a', 'Alpha', [9]),
    ]);
    expect(find.text('Not in the Library any more'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove from playlist'));
    expect(repo.calls, ['remove a-9']);
  });
}
