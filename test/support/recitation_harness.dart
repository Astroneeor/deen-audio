import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/audio/queue_manager.dart';
import 'package:deen_audio/core/models/ayah_timings.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/features/downloads/data/catalog.dart';
import 'package:deen_audio/features/downloads/providers/download_providers.dart';
import 'package:deen_audio/features/library/providers/library_providers.dart';
import 'package:deen_audio/features/recitation/providers/recitation_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'memory_file_store.dart';
import 'recording_settings_repository.dart';

/// Records the playback calls the recitation controller makes.
class RecordingAudioService implements AudioPlayerService {
  final calls = <String>[];
  List<Track>? queue;
  int? startIndex;
  Duration? seekedTo;

  @override
  Future<void> playQueue(List<Track> tracks, {int startIndex = 0}) async {
    calls.add('playQueue');
    queue = tracks;
    this.startIndex = startIndex;
  }

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> resume() async => calls.add('resume');

  @override
  Future<void> seek(Duration position) async {
    calls.add('seek');
    seekedTo = position;
  }

  @override
  double get speed => 1;

  /// Set by [pauseForGap]; a test clears it to stand for a pause, a play,
  /// the sleep timer or an athan ending the gap.
  @override
  bool inGap = false;

  @override
  Future<void> pauseForGap(Duration resumeAt) async {
    calls.add('pauseForGap');
    seekedTo = resumeAt;
    inGap = true;
  }

  @override
  Future<bool> resumeFromGap() async {
    if (!inGap) return false;
    inGap = false;
    calls.add('resumeFromGap');
    return true;
  }

  @override
  void cancelGap() {
    if (inGap) calls.add('cancelGap');
    inGap = false;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The fixture catalog; Al-Faatiha of "Test Reciter" offers timings.
Catalog timedFixtureCatalog() {
  final json =
      jsonDecode(File('test/fixtures/catalog_fixture.json').readAsStringSync())
          as Map<String, dynamic>;
  ((json['packs'] as List).first['files'] as List).first['timingsUrl'] =
      'https://example.com/timings/001.json';
  return Catalog.parse(jsonEncode(json));
}

/// A Quran track; downloaded ones are keyed by catalog file id.
Track quranTrack(
  int surah, {
  String artist = 'Test Reciter',
  bool downloaded = true,
}) {
  final n = surah.toString().padLeft(3, '0');
  return Track()
    ..id = surah
    ..title = '$surah. Surah'
    ..artist = artist
    ..type = TrackType.quran
    ..surahNumber = '$surah'
    ..source = downloaded ? TrackSourceKind.downloaded : TrackSourceKind.scanned
    ..trackKey = downloaded ? 'dl:test-reciter-$n' : 'lib:$artist/$n.mp3'
    ..filePath = downloaded
        ? '/store/audio/test-reciter/$n.mp3'
        : '/music/$artist/$n.mp3';
}

/// Store path of the fixture Al-Faatiha's timings.
const fatihaTimingsPath = 'audio/test-reciter/001.mp3.timings.json';

/// Timings for Al-Faatiha: ayah n starts at (n-1) * 5 s.
AyahTimings fatihaTimings() => AyahTimings(
  surahNumber: 1,
  spans: [for (var a = 1; a <= 7; a++) AyahSpan(a, (a - 1) * 5000, a * 5000)],
);

/// A container wired for recitation tests: Library [tracks], the timed
/// fixture catalog, an in-memory file store and settings, and controllable
/// player streams.
class RecitationHarness {
  RecitationHarness(this.tracks, {this.extra = const []});

  /// More overrides, e.g. a download service.
  final List<Override> extra;

  final List<Track> tracks;
  final files = MemoryFileStore(base: '/store');
  final settings = RecordingSettingsRepository();
  final audio = RecordingAudioService();
  final queue = StreamController<QueueState>.broadcast();
  final playback = StreamController<PlaybackState>.broadcast();
  final position = StreamController<Duration>.broadcast();
  late final ProviderContainer container = ProviderContainer(
    overrides: [
      tracksStreamProvider.overrideWith((ref) => Stream.value(tracks)),
      catalogProvider.overrideWith((ref) async => timedFixtureCatalog()),
      fileStoreProvider.overrideWithValue(files),
      settingsRepositoryProvider.overrideWithValue(settings),
      audioPlayerServiceProvider.overrideWithValue(audio),
      queueStateProvider.overrideWith((ref) => queue.stream),
      playbackStateProvider.overrideWith((ref) => playback.stream),
      positionProvider.overrideWith((ref) => position.stream),
      ...extra,
    ],
  );

  Future<void> saveTimings(
    AyahTimings t, [
    String path = fatihaTimingsPath,
  ]) async {
    final sink = await files.openAppend(path);
    sink.add(utf8.encode(t.encode()));
    await sink.close();
  }

  /// Subscribes to the Library and waits for it and the catalog to load.
  Future<void> ready() async {
    container.listen(tracksStreamProvider, (_, __) {});
    container.listen(surahRecitationProvider, (_, __) {});
    await container.read(tracksStreamProvider.future);
    await container.read(catalogProvider.future);
    await settle();
  }

  /// Lets streams and futures deliver.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  void dispose() {
    container.dispose();
    queue.close();
    playback.close();
    position.close();
  }
}
