import 'package:deen_audio/core/models/track.dart';
import 'package:deen_audio/features/library/data/library_repository.dart';
import 'package:deen_audio/features/library/providers/favourite_providers.dart';
import 'package:deen_audio/features/library/providers/library_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/library_repo_harness.dart';

class _FailingRepo implements LibraryRepository {
  _FailingRepo(this._inner);
  final LibraryRepository _inner;

  @override
  Stream<List<Track>> watchAllTracks() => _inner.watchAllTracks();

  @override
  Future<void> setFavorite(Track track, bool favourite) async =>
      throw StateError('disk full');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final h = LibraryRepoHarness();
  setUp(h.setUp);
  tearDown(h.tearDown);

  Future<ProviderContainer> container({LibraryRepository? repo}) async {
    final c = ProviderContainer(
      overrides: [libraryRepositoryProvider.overrideWithValue(repo ?? h.repo)],
    );
    addTearDown(c.dispose);
    c.listen(libraryTracksProvider, (_, __) {});
    c.listen(pendingFavouritesProvider, (_, __) {});
    await c.read(tracksStreamProvider.future);
    return c;
  }

  bool favOf(ProviderContainer c, String path) => c
      .read(libraryTracksProvider)
      .requireValue
      .firstWhere((t) => t.filePath == path)
      .isFavorite;

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 50));

  test('a heart shows at once, before the database confirms it', () async {
    await h.scan([libTrack('/m/a.mp3'), libTrack('/m/b.mp3')]);
    final c = await container();
    final a = c.read(libraryTracksProvider).requireValue.first;

    final write = c.read(pendingFavouritesProvider.notifier).toggle(a);
    expect(favOf(c, '/m/a.mp3'), isTrue); // synchronous
    expect(favOf(c, '/m/b.mp3'), isFalse);

    await write;
    await settle();
    expect(c.read(pendingFavouritesProvider), isEmpty);
    expect(favOf(c, '/m/a.mp3'), isTrue);
    expect((await h.byPath('/m/a.mp3')).isFavorite, isTrue);
  });

  test('toggling twice quickly ends where the user left it', () async {
    await h.scan([libTrack('/m/a.mp3')]);
    final c = await container();
    final a = c.read(libraryTracksProvider).requireValue.first;
    final ctl = c.read(pendingFavouritesProvider.notifier);
    final w1 = ctl.toggle(a);
    final w2 = ctl.toggle(c.read(libraryTracksProvider).requireValue.first);
    expect(favOf(c, '/m/a.mp3'), isFalse);
    await Future.wait([w1, w2]);
    await settle();
    expect(favOf(c, '/m/a.mp3'), isFalse);
    expect((await h.byPath('/m/a.mp3')).isFavorite, isFalse);
  });

  test('a failed write puts the heart back', () async {
    await h.scan([libTrack('/m/a.mp3')]);
    final c = await container(repo: _FailingRepo(h.repo));
    final a = c.read(libraryTracksProvider).requireValue.first;
    await c.read(pendingFavouritesProvider.notifier).toggle(a);
    expect(c.read(pendingFavouritesProvider), isEmpty);
    expect(favOf(c, '/m/a.mp3'), isFalse);
  });

  test('the favourites filter lists only hearted tracks', () async {
    await h.scan([libTrack('/m/a.mp3'), libTrack('/m/b.mp3')]);
    await h.repo.toggleFavorite(await h.byPath('/m/b.mp3'));
    final c = await container();
    c.listen(filteredTracksProvider, (_, __) {});
    await settle();
    c.read(favouritesOnlyProvider.notifier).state = true;
    final shown = c.read(filteredTracksProvider).requireValue;
    expect([for (final t in shown) t.filePath], ['/m/b.mp3']);
  });

  test('recently played lists played tracks, newest first', () async {
    await h.scan([
      libTrack('/m/a.mp3'),
      libTrack('/m/b.mp3'),
      libTrack('/m/c.mp3'),
    ]);
    await h.repo.markPlayed(await h.byPath('/m/a.mp3'));
    h.now = h.now.add(const Duration(minutes: 5));
    await h.repo.markPlayed(await h.byPath('/m/c.mp3'));
    final c = await container();
    c.listen(recentlyPlayedProvider, (_, __) {});
    await settle();
    final recent = c.read(recentlyPlayedProvider);
    expect([for (final t in recent) t.filePath], ['/m/c.mp3', '/m/a.mp3']);
  });
}
