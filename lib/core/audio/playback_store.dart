import 'dart:convert';

import '../database/device_settings_repository.dart';
import '../database/settings_repository.dart';
import '../models/track.dart';
import 'queue_manager.dart';
import 'track_codec.dart';

/// Playback preferences restored at launch.
class PlaybackPrefs {
  const PlaybackPrefs({
    this.volume = 1.0,
    this.shuffle = false,
    this.repeat = RepeatMode.none,
    this.speed = 1.0,
  });

  final double volume;
  final bool shuffle;
  final RepeatMode repeat;
  final double speed;
}

/// The queue that was loaded when the app last ran.
class SavedSession {
  const SavedSession({
    required this.tracks,
    this.order,
    this.index = 0,
    this.position = Duration.zero,
  });

  /// The queue in its original (unshuffled) order.
  final List<Track> tracks;

  /// The played order as indices into [tracks]; null when unshuffled.
  final List<int>? order;
  final int index;
  final Duration position;
}

/// Reads and writes playback state. Shuffle, repeat and speed are user
/// settings (synced); volume, the session and resume positions are about
/// this device's files and speakers, so they stay device-local.
class PlaybackStore {
  PlaybackStore(this._settings, this._device);

  final SettingsRepository _settings;
  final DeviceSettingsRepository _device;

  static const shuffleKey = 'playback.shuffle';
  static const repeatKey = 'playback.repeat';
  static const speedKey = 'playback.speed';
  static const volumeKey = 'playback.volume';
  static const queueKey = 'playback.session.queue';
  static const positionKey = 'playback.session.position';
  static const resumeKey = 'playback.resume';

  /// Most resume positions kept; the oldest are dropped first.
  static const maxResume = 100;

  Future<Object?> _readSetting(String key) async {
    try {
      return await _settings.read(key);
    } catch (_) {
      return null;
    }
  }

  Future<Object?> _readDevice(String key) async {
    try {
      final raw = await _device.read(key);
      return raw == null ? null : jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  /// Best-effort: a failed write keeps playing with the in-memory state.
  Future<void> _writeDevice(String key, Object? value) async {
    try {
      await _device.write(key, jsonEncode(value));
    } catch (_) {}
  }

  Future<void> _writeSetting(String key, Object? value) async {
    try {
      await _settings.write(key, value);
    } catch (_) {}
  }

  Future<PlaybackPrefs> loadPrefs() async {
    final shuffle = await _readSetting(shuffleKey);
    final repeat = await _readSetting(repeatKey);
    final speed = await _readSetting(speedKey);
    final volume = await _readDevice(volumeKey);
    return PlaybackPrefs(
      shuffle: shuffle == true,
      repeat:
          RepeatMode.values.where((m) => m.name == repeat).firstOrNull ??
          RepeatMode.none,
      speed: speed is num && speed >= 0.5 && speed <= 2.0
          ? speed.toDouble()
          : 1.0,
      volume: volume is num && volume >= 0 && volume <= 1
          ? volume.toDouble()
          : 1.0,
    );
  }

  Future<void> saveShuffle(bool on) => _writeSetting(shuffleKey, on);
  Future<void> saveRepeat(RepeatMode m) => _writeSetting(repeatKey, m.name);
  Future<void> saveSpeed(double s) => _writeSetting(speedKey, s);
  Future<void> saveVolume(double v) => _writeDevice(volumeKey, v);

  Future<SavedSession?> loadSession() async {
    final queue = await _readDevice(queueKey);
    if (queue is! Map || queue['tracks'] is! List) return null;
    final tracks = <Track>[];
    for (final j in queue['tracks'] as List) {
      final t = trackFromJson(j);
      if (t == null) return null;
      tracks.add(t);
    }
    if (tracks.isEmpty) return null;
    final order = queue['order'];
    final pos = await _readDevice(positionKey);
    final index = pos is Map && pos['index'] is int ? pos['index'] as int : 0;
    final ms = pos is Map && pos['ms'] is int ? pos['ms'] as int : 0;
    return SavedSession(
      tracks: tracks,
      order: order is List && order.every((i) => i is int)
          ? order.cast<int>()
          : null,
      index: index,
      position: Duration(milliseconds: ms < 0 ? 0 : ms),
    );
  }

  /// Saves the queue (on change only: it can be long).
  Future<void> saveQueue(List<Track> original, List<int>? order) =>
      _writeDevice(queueKey, {
        'tracks': [for (final t in original) trackToJson(t)],
        'order': ?order,
      });

  /// Saves where in the queue playback is (often: it is small).
  Future<void> savePosition(int index, Duration position) => _writeDevice(
    positionKey,
    {'index': index, 'ms': position.inMilliseconds},
  );

  Future<void> clearSession() async {
    await _writeDevice(queueKey, null);
    await _writeDevice(positionKey, null);
  }

  /// Resume positions by [resumeKeyOf], oldest first.
  Future<Map<String, int>> loadResume() async {
    final raw = await _readDevice(resumeKey);
    if (raw is! Map) return {};
    return {
      for (final e in raw.entries)
        if (e.key is String && e.value is int) e.key as String: e.value as int,
    };
  }

  Future<void> saveResume(Map<String, int> positions) {
    final keep = positions.entries.toList();
    final trimmed = keep.length > maxResume
        ? keep.sublist(keep.length - maxResume)
        : keep;
    return _writeDevice(resumeKey, Map.fromEntries(trimmed));
  }
}
