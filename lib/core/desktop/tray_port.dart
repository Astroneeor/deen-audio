import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:tray_manager/tray_manager.dart';

/// One tray menu row: a clickable item (or a disabled label) or a separator.
class TrayEntry {
  const TrayEntry(this.key, this.label, {this.enabled = true});
  const TrayEntry.separator()
      : key = '',
        label = '',
        enabled = false;

  final String key;
  final String label;
  final bool enabled;

  bool get isSeparator => key.isEmpty;

  @override
  String toString() => isSeparator ? '---' : '$key:$label${enabled ? '' : ' (off)'}';
}

/// What the app needs from the system tray. Real implementation:
/// [TrayManagerPort]; tests use a fake.
abstract class TrayPort {
  /// Puts the icon in the tray. Returns false when there is no tray to put
  /// it in; the app then keeps the normal close behaviour.
  Future<bool> init({
    required void Function(String key) onAction,
    required void Function() onIconClick,
  });

  Future<void> setMenu(List<TrayEntry> entries);

  Future<void> dispose();
}

/// [TrayPort] backed by tray_manager.
class TrayManagerPort with TrayListener implements TrayPort {
  void Function(String key)? _onAction;
  void Function()? _onIconClick;

  @override
  Future<bool> init({
    required void Function(String key) onAction,
    required void Function() onIconClick,
  }) async {
    _onAction = onAction;
    _onIconClick = onIconClick;
    if (Platform.isLinux && !await linuxTrayHostRunning()) {
      debugPrint('No system tray (StatusNotifier) host on this desktop: '
          'closing the window will quit. On GNOME, enable the AppIndicator '
          'extension.');
      return false;
    }
    try {
      await trayManager.setIcon(
        Platform.isWindows
            ? 'assets/tray/tray_icon.ico'
            : Platform.isMacOS
                ? 'assets/tray/tray_icon_template.png'
                : 'assets/tray/tray_icon.png',
        isTemplate: Platform.isMacOS,
      );
      if (!Platform.isLinux) await trayManager.setToolTip('Deen Audio');
      trayManager.addListener(this);
      return true;
    } catch (e) {
      // Linux without libayatana-appindicator3, or any plugin failure.
      debugPrint('System tray unavailable: $e');
      return false;
    }
  }

  @override
  Future<void> setMenu(List<TrayEntry> entries) => trayManager.setContextMenu(
        Menu(items: [
          for (final e in entries)
            e.isSeparator
                ? MenuItem.separator()
                : MenuItem(key: e.key, label: e.label, disabled: !e.enabled),
        ]),
      );

  @override
  Future<void> dispose() async {
    trayManager.removeListener(this);
    try {
      await trayManager.destroy();
    } catch (_) {}
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    final key = menuItem.key;
    if (key != null) _onAction?.call(key);
  }

  // Linux (AppIndicator) only ever shows the menu; on Windows a left click
  // toggles the window and a right click opens the menu, as is customary.
  @override
  void onTrayIconMouseDown() {
    if (Platform.isMacOS) {
      trayManager.popUpContextMenu();
    } else {
      _onIconClick?.call();
    }
  }

  @override
  void onTrayIconRightMouseDown() => trayManager.popUpContextMenu();
}

/// Whether a StatusNotifier host (KDE, GNOME's AppIndicator extension,
/// XFCE, Cinnamon...) is on the session bus, i.e. whether a tray icon would
/// actually be seen. Without one, hiding to the tray would strand the
/// window, so the caller keeps the normal close behaviour.
Future<bool> linuxTrayHostRunning() async {
  try {
    final r = await Process.run('gdbus', [
      'call',
      '--session',
      '--dest',
      'org.freedesktop.DBus',
      '--object-path',
      '/org/freedesktop/DBus',
      '--method',
      'org.freedesktop.DBus.NameHasOwner',
      'org.kde.StatusNotifierWatcher',
    ]);
    return r.exitCode == 0 && '${r.stdout}'.contains('true');
  } catch (e) {
    debugPrint('Could not check for a system tray host: $e');
    return false;
  }
}
