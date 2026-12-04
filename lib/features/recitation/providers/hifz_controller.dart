import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/audio/ayah_loop.dart';
import 'recitation_controller.dart';
import 'recitation_providers.dart';

/// An active hifz loop: ayahs [from]–[to] of the open surah, played [times]
/// times in all (null: until stopped), with [gap] of silence between plays.
class HifzLoop {
  const HifzLoop({
    required this.from,
    required this.to,
    this.times,
    this.gap = Duration.zero,
    this.completed = 0,
  });

  final int from, to;
  final int? times;
  final Duration gap;

  /// Plays finished so far.
  final int completed;

  bool get singleAyah => from == to;

  HifzLoop withCompleted(int n) =>
      HifzLoop(from: from, to: to, times: times, gap: gap, completed: n);
}

/// Repeats one ayah or a range of ayahs of the open surah for memorising,
/// by seeking within the full-surah recording using the ayah timings that
/// follow-along loads ([surahTimingsProvider]). State is the active loop,
/// or null.
class HifzController extends StateNotifier<HifzLoop?> {
  HifzController(this._ref) : super(null);

  final Ref _ref;
  AyahLoop? _loop;
  Timer? _gapTimer;

  /// Repeat choices offered by the reader.
  static const repeatCounts = [3, 5, 7, 10];

  AudioPlayerService get _audio => _ref.read(audioPlayerServiceProvider);

  /// Whether the open surah can be looped: it has ayah timings.
  bool get available => _ref.read(surahTimingsProvider).valueOrNull != null;

  /// Plays [ayah] [times] times (null: until stopped).
  Future<bool> repeatAyah(int ayah, {int? times = 3, Duration? gap}) =>
      loopRange(ayah, ayah, times: times, gap: gap ?? Duration.zero);

  /// Loops ayahs [from]–[to]. Starts the surah's recitation if it is not
  /// the loaded track. Returns false (and does nothing) without timings for
  /// both ends.
  Future<bool> loopRange(
    int from,
    int to, {
    int? times,
    Duration gap = Duration.zero,
  }) async {
    final timings = _ref.read(surahTimingsProvider).valueOrNull;
    if (timings == null || to < from) return false;
    final first = timings.spans.where((s) => s.ayah == from).firstOrNull;
    final last = timings.spans.where((s) => s.ayah == to).firstOrNull;
    if (first == null || last == null || last.toMs <= first.fromMs) {
      return false;
    }
    stop();
    final start = Duration(milliseconds: first.fromMs);
    // The surah's last ayah runs to the end of the file: see
    // [AyahLoop.marginAtTrackEnd].
    final toFileEnd = timings.spans.every((s) => s.toMs <= last.toMs);
    _loop = AyahLoop(
      start: start,
      end: Duration(milliseconds: last.toMs),
      times: times,
      endMargin: toFileEnd
          ? AyahLoop.marginAtTrackEnd(_audio.speed)
          : AyahLoop.defaultEndMargin,
    );
    state = HifzLoop(from: from, to: to, times: times, gap: gap);
    if (!_ref.read(recitationPlaybackProvider).loaded) {
      await _ref.read(recitationControllerProvider).togglePlay();
    }
    await _audio.seek(start);
    if (!_ref.read(recitationPlaybackProvider).playing) await _audio.resume();
    return true;
  }

  /// Stops looping; playback carries on.
  void stop() {
    if (_gapTimer != null) _audio.cancelGap();
    _gapTimer?.cancel();
    _gapTimer = null;
    _loop = null;
    state = null;
  }

  /// Fed every playback position by [hifzControllerProvider].
  void onPosition(Duration pos) {
    final loop = _loop;
    if (loop == null) return;
    if (_gapTimer != null) {
      if (_audio.inGap) return;
      // Something else ended the silence (the user, the sleep timer, an
      // athan) and left playback at the loop's start: the loop carries on
      // whenever playback does.
      _gapTimer!.cancel();
      _gapTimer = null;
    }
    switch (loop.onPosition(pos)) {
      case LoopStep.none:
        return;
      case LoopStep.done || LoopStep.left:
        stop();
      case LoopStep.restart:
        state = state?.withCompleted(loop.completed);
        _restart(loop);
    }
  }

  void _restart(AyahLoop loop) {
    final gap = state?.gap ?? Duration.zero;
    if (gap <= Duration.zero) {
      _audio.seek(loop.start);
      return;
    }
    // A gap the player knows about, not a plain pause: a pause, a play, the
    // sleep timer or an athan in the silence then wins over this timer.
    _audio.pauseForGap(loop.start);
    _gapTimer = Timer(gap, () {
      _gapTimer = null;
      if (identical(_loop, loop)) _audio.resumeFromGap();
    });
  }

  @override
  void dispose() {
    _gapTimer?.cancel();
    super.dispose();
  }
}

/// Provides the hifz loop controller (null state: no loop). The reader's
/// ayah menus call [HifzController.repeatAyah] / [HifzController.loopRange];
/// the loop stops by itself when the recitation is no longer the loaded
/// track (another surah, or the queue moved on).
final hifzControllerProvider = StateNotifierProvider<HifzController, HifzLoop?>(
  (ref) {
    final controller = HifzController(ref);
    ref.listen(positionProvider, (_, next) {
      final pos = next.valueOrNull;
      if (pos != null) controller.onPosition(pos);
    });
    ref.listen(recitationPlaybackProvider.select((p) => p.loaded), (
      was,
      loaded,
    ) {
      if (was == true && !loaded) controller.stop();
    });
    return controller;
  },
);
