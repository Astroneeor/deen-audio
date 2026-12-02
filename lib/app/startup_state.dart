import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/settings_repository.dart';
import '../core/providers/foundation_providers.dart';
import '../features/settings/providers/settings_providers.dart';

/// Appearance settings read before runApp, so the first frame already uses
/// the saved theme and Quran font size (no flash of the default ones).
class StartupState {
  const StartupState({this.theme = ThemeChoice.system, this.fontSize});

  final ThemeChoice theme;
  final double? fontSize;

  /// Settings keys, as saved by settings_providers.dart.
  static const themeKey = 'appearance.theme';
  static const fontSizeKey = 'quran.fontSize';

  /// Reads the saved values; anything unreadable falls back to defaults.
  static Future<StartupState> read(SettingsRepository repo) async {
    try {
      final size = await repo.read(fontSizeKey);
      final valid =
          size is num &&
          size >= QuranFontSizeNotifier.minSize &&
          size <= QuranFontSizeNotifier.maxSize;
      return StartupState(
        theme: ThemeChoice.fromId(await repo.read(themeKey)),
        fontSize: valid ? size.toDouble() : null,
      );
    } catch (_) {
      return const StartupState();
    }
  }

  /// Provider overrides that start the notifiers on the values read.
  List<Override> overrides() => [
    themeChoiceProvider.overrideWith(
      (ref) => ThemeChoiceNotifier(
        ref.watch(settingsRepositoryProvider),
        initial: theme,
      ),
    ),
    quranFontSizeProvider.overrideWith(
      (ref) => QuranFontSizeNotifier(
        ref.watch(settingsRepositoryProvider),
        initial: fontSize ?? QuranFontSizeNotifier.defaultSize,
      ),
    ),
  ];
}
