import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/settings_repository.dart';
import '../../../core/providers/foundation_providers.dart';

export 'location_settings.dart';

/// Settings keys in the database `settings` table.
const _fontSizeKey = 'quran.fontSize';
const _themeKey = 'appearance.theme';

/// Reads [key], treating a failed read like a missing value.
Future<Object?> _readOrNull(SettingsRepository repo, String key) async {
  try {
    return await repo.read(key);
  } catch (_) {
    return null;
  }
}

/// Persistence is best-effort: a failed write keeps the in-memory state.
Future<void> _writeQuietly(SettingsRepository repo, String key, Object? v) =>
    repo.write(key, v).catchError((Object _) {});

// ── Quran font size ───────────────────────────────────────────────────────────

/// Persisted Quran body font size.  Default 26.  Range 18–48.
class QuranFontSizeNotifier extends StateNotifier<double> {
  static const defaultSize = 26.0;
  static const minSize = 18.0;
  static const maxSize = 48.0;

  final SettingsRepository _repo;

  /// Set once the user changes the value; a still-running initial load must
  /// then not overwrite it with the older value from disk.
  bool _changed = false;

  /// Completes when the saved value has been read (or found missing).
  late final Future<void> loaded;

  /// [initial]: read by main.dart before the first frame (not reloaded).
  QuranFontSizeNotifier(this._repo, {double? initial})
    : super(initial ?? defaultSize) {
    loaded = initial == null ? _load() : Future.value();
  }

  Future<void> _load() async {
    final raw = await _readOrNull(_repo, _fontSizeKey);
    if (raw is! num || !mounted || _changed) return;
    final val = raw.toDouble();
    if (val >= minSize && val <= maxSize) state = val;
  }

  Future<void> set(double size) {
    _changed = true;
    state = size.clamp(minSize, maxSize).toDouble();
    return _writeQuietly(_repo, _fontSizeKey, state);
  }
}

/// Quran body font size — persisted across restarts.
final quranFontSizeProvider =
    StateNotifierProvider<QuranFontSizeNotifier, double>(
      (ref) => QuranFontSizeNotifier(ref.watch(settingsRepositoryProvider)),
    );

// ── Appearance ────────────────────────────────────────────────────────────────

/// Which Sakina theme the app uses: follow the system, or a fixed one.
enum ThemeChoice {
  system('system', 'Follow system', ThemeMode.system),
  night('night', 'Night', ThemeMode.dark),
  manuscript('manuscript', 'Manuscript', ThemeMode.light),
  layl('layl', 'Layl', ThemeMode.dark);

  const ThemeChoice(this.id, this.label, this.mode);
  final String id;
  final String label;
  final ThemeMode mode;

  static ThemeChoice fromId(Object? id) => ThemeChoice.values.firstWhere(
    (c) => c.id == id,
    orElse: () => ThemeChoice.system,
  );
}

class ThemeChoiceNotifier extends StateNotifier<ThemeChoice> {
  final SettingsRepository _repo;

  /// See [QuranFontSizeNotifier._changed].
  bool _changed = false;

  /// Completes when the saved choice has been read (or found missing).
  late final Future<void> loaded;

  /// [initial]: read by main.dart before the first frame (not reloaded).
  ThemeChoiceNotifier(this._repo, {ThemeChoice? initial})
    : super(initial ?? ThemeChoice.system) {
    loaded = initial == null ? _load() : Future.value();
  }

  Future<void> _load() async {
    final raw = await _readOrNull(_repo, _themeKey);
    if (!mounted || _changed) return;
    state = ThemeChoice.fromId(raw);
  }

  Future<void> set(ThemeChoice choice) {
    _changed = true;
    state = choice;
    return _writeQuietly(_repo, _themeKey, choice.id);
  }
}

/// Theme choice (night / manuscript / layl / follow system), persisted.
final themeChoiceProvider =
    StateNotifierProvider<ThemeChoiceNotifier, ThemeChoice>(
      (ref) => ThemeChoiceNotifier(ref.watch(settingsRepositoryProvider)),
    );
