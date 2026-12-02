import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

import '../database/device_settings_repository.dart';
import 'desktop_window.dart';
import 'window_manager_window.dart';
import 'window_state_tracker.dart';

/// Device settings keys for the desktop shell (never synced).
const sidebarCollapsedKey = 'desktop.sidebarCollapsed';
const keepInTrayKey = 'desktop.keepInTray';

/// What main.dart prepared before the first frame: the native window (null
/// when window_manager is unavailable, e.g. in tests) and the saved desktop
/// preferences, read up front so the first frame already shows them.
class DesktopStartup {
  const DesktopStartup({
    this.window,
    this.tracker,
    this.sidebarCollapsed = false,
    this.keepInTray = true,
  });

  /// No native window: tests, or window_manager failed to start.
  static const none = DesktopStartup();

  final DesktopWindow? window;
  final WindowStateTracker? tracker;
  final bool sidebarCollapsed;

  /// Default on, so athan and background recitation keep working when the
  /// window is closed.
  final bool keepInTray;
}

bool get _isDesktop =>
    !kIsWeb && (Platform.isLinux || Platform.isWindows || Platform.isMacOS);

/// Reads the desktop preferences and puts the window back where it was
/// (size, position, maximised; fitted to the screens connected now), all
/// before runApp. The runner only shows the window once Flutter has painted
/// its first frame, so it appears in place with no blank or white frame.
/// Never throws: on failure the app starts with the platform's default
/// window and the normal close behaviour.
Future<DesktopStartup> prepareDesktop(DeviceSettingsRepository device) async {
  final collapsed = await _readFlag(device, sidebarCollapsedKey, false);
  final keepInTray = await _readFlag(device, keepInTrayKey, true);
  if (!_isDesktop) {
    return DesktopStartup(sidebarCollapsed: collapsed, keepInTray: keepInTray);
  }
  try {
    await windowManager.ensureInitialized();
    final window = WindowManagerWindow();
    // GTK maximises a window that is not shown yet without showing it; on
    // Windows and macOS maximising shows it at once, so wait for a frame.
    final tracker = await WindowStateTracker.restore(
      window,
      WindowLayoutStore(device),
      maximizeNow: Platform.isLinux,
    );
    if (tracker.startMaximized && !Platform.isLinux) {
      WidgetsBinding.instance.addPostFrameCallback((_) => window.maximize());
    }
    return DesktopStartup(
      window: window,
      tracker: tracker,
      sidebarCollapsed: collapsed,
      keepInTray: keepInTray,
    );
  } catch (e) {
    debugPrint('Window management unavailable: $e');
    return DesktopStartup(sidebarCollapsed: collapsed, keepInTray: keepInTray);
  }
}

Future<bool> _readFlag(
  DeviceSettingsRepository device,
  String key,
  bool fallback,
) async {
  try {
    final v = await device.read(key);
    return v == null ? fallback : v == 'true';
  } catch (_) {
    return fallback;
  }
}
