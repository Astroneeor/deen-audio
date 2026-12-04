import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the platform the app is running on can do. UI reads this (through
/// [platformCapabilitiesProvider]) to hide controls that cannot work, rather
/// than asking `kIsWeb` or `Platform.*` in each widget.
@immutable
class PlatformCapabilities {
  const PlatformCapabilities({
    required this.isWeb,
    required this.hasTray,
    required this.hasWindowControl,
    required this.canScanFolders,
    required this.canPickFiles,
    required this.canDownloadFiles,
    required this.hasLocalNotifications,
    required this.hasKeyboardShortcuts,
  });

  /// Windows, macOS and Linux: everything.
  static const desktop = PlatformCapabilities(
    isWeb: false,
    hasTray: true,
    hasWindowControl: true,
    canScanFolders: true,
    canPickFiles: true,
    canDownloadFiles: true,
    hasLocalNotifications: true,
    hasKeyboardShortcuts: true,
  );

  /// The installable web app. [keyboard] is false on a phone or tablet.
  const PlatformCapabilities.web({required bool keyboard})
    : isWeb = true,
      hasTray = false,
      hasWindowControl = false,
      canScanFolders = false,
      canPickFiles = false,
      canDownloadFiles = false,
      hasLocalNotifications = false,
      hasKeyboardShortcuts = keyboard;

  /// The capabilities of a build: [web] is `kIsWeb`, [os] the operating
  /// system the browser (or the app) runs on.
  factory PlatformCapabilities.of({
    required bool web,
    required TargetPlatform os,
  }) {
    if (!web) return desktop;
    final touch =
        os == TargetPlatform.iOS ||
        os == TargetPlatform.android ||
        os == TargetPlatform.fuchsia;
    return PlatformCapabilities.web(keyboard: !touch);
  }

  /// Running in a browser (or installed from one).
  final bool isWeb;

  /// A tray icon and "keep running in tray".
  final bool hasTray;

  /// The app owns a native window: size and position memory, background
  /// colour, hide and show.
  final bool hasWindowControl;

  /// The user can point the app at a folder of their own audio.
  final bool canScanFolders;

  /// A picked file comes back as a path the player can open later (custom
  /// athan recording). False on web, where a pick has no lasting path.
  final bool canPickFiles;

  /// Large audio (recitation, athan) can be downloaded and kept. False on
  /// web in this version, which has no recitation at all until the player
  /// can stream it. Small content packs (hadith, ayah timings) are stored
  /// on every platform.
  final bool canDownloadFiles;

  /// Notifications shown by the running app (athan, reminders).
  final bool hasLocalNotifications;

  /// A hardware keyboard is expected, so shortcut hints are worth showing.
  final bool hasKeyboardShortcuts;
}

/// Provides what this platform can do; tests override it to exercise the
/// web or desktop variants of a screen.
final platformCapabilitiesProvider = Provider<PlatformCapabilities>(
  (ref) => PlatformCapabilities.of(web: kIsWeb, os: defaultTargetPlatform),
);

/// Provides where the database lives when that is worth telling the user: on
/// web the browser storage drift picked (see [describeWebStorage]); null on
/// desktop, where it is a file in the app-support folder. Overridden in
/// main.dart.
final databaseStorageProvider = Provider<DatabaseStorage?>((ref) => null);

/// The browser storage behind the database, for Settings → About.
@immutable
class DatabaseStorage {
  const DatabaseStorage({
    required this.mode,
    required this.label,
    required this.persistent,
  });

  /// drift's name for it, e.g. `opfsLocks` or `sharedIndexedDb`.
  final String mode;

  /// Plain-language name.
  final String label;

  /// False when everything is lost as soon as the tab closes.
  final bool persistent;
}

/// Describes a drift `WasmStorageImplementation` name for the About screen.
DatabaseStorage describeWebStorage(String mode) => switch (mode) {
  'opfsShared' || 'opfsLocks' => DatabaseStorage(
    mode: mode,
    label: 'Browser file storage (OPFS)',
    persistent: true,
  ),
  'sharedIndexedDb' || 'unsafeIndexedDb' => DatabaseStorage(
    mode: mode,
    label: 'Browser database (IndexedDB)',
    persistent: true,
  ),
  'inMemory' => DatabaseStorage(
    mode: mode,
    label: 'Memory only: this browser offers no storage, nothing is kept',
    persistent: false,
  ),
  _ => DatabaseStorage(mode: mode, label: mode, persistent: true),
};
