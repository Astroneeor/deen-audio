import 'package:flutter/foundation.dart';

import 'desktop_window.dart';
import 'tray_port.dart';

/// Playback actions the tray menu offers.
abstract class ShellPlayer {
  void playPause();
  void next();
  void previous();
}

/// Ties the window, the tray and playback together: the tray menu (show /
/// hide, play / pause, next, previous, now playing, quit) and what closing
/// the window does (hide to the tray while "Keep running in tray" is on and
/// a tray exists; otherwise quit).
class DesktopShell {
  DesktopShell({
    required DesktopWindow window,
    required TrayPort tray,
    required ShellPlayer player,
    Future<void> Function()? saveWindow,
  }) : _window = window,
       _tray = tray,
       _player = player,
       _saveWindow = saveWindow;

  final DesktopWindow _window;
  final TrayPort _tray;
  final ShellPlayer _player;
  final Future<void> Function()? _saveWindow;

  bool _trayAvailable = false;
  bool _keepInTray = true;
  bool _visible = true;
  bool _playing = false;
  String? _title;
  bool _quitting = false;
  Future<void> _work = Future.value();

  /// Whether the tray icon is up (false: no tray on this desktop).
  bool get trayAvailable => _trayAvailable;

  /// Completes when the window / tray work queued so far is done.
  Future<void> get idle => _work;

  Future<void> start({required bool keepInTray}) async {
    _keepInTray = keepInTray;
    _visible = await _window.isVisible();
    // Closing is always handled here, so the placement is saved on quit too.
    await _window.setPreventClose(true);
    _window.addListener(onClose: () => _queue(_onCloseRequested));
    _trayAvailable = await _tray.init(
      onAction: (key) => _queue(() => _onAction(key)),
      onIconClick: () => _queue(_toggleWindow),
    );
    if (_trayAvailable) await _refreshMenu();
  }

  Future<void> setKeepInTray(bool keep) async => _keepInTray = keep;

  /// Call when playback starts / stops or the track changes.
  Future<void> updatePlayback({required bool playing, String? title}) async {
    if (playing == _playing && title == _title) return;
    _playing = playing;
    _title = title;
    if (_trayAvailable) await _refreshMenu();
  }

  /// Shows and focuses the window (also used when hidden in the tray).
  Future<void> showWindow() => _queue(_show);

  /// Saves the window placement, removes the tray icon and ends the app.
  Future<void> quit() => _queue(_quit);

  Future<void> _queue(Future<void> Function() job) =>
      _work = _work.then((_) => job()).catchError((Object e) {
        debugPrint('Desktop shell action failed: $e');
      });

  Future<void> _onCloseRequested() async {
    if (_trayAvailable && _keepInTray) {
      await _saveWindow?.call();
      await _window.hide();
      _visible = false;
      await _refreshMenu();
    } else {
      await _quit();
    }
  }

  Future<void> _onAction(String key) async {
    switch (key) {
      case 'toggleWindow':
        await _toggleWindow();
      case 'playPause':
        _player.playPause();
      case 'next':
        _player.next();
      case 'previous':
        _player.previous();
      case 'quit':
        await _quit();
    }
  }

  Future<void> _toggleWindow() async {
    // Ask the window: it may have been shown or hidden some other way.
    // A minimised window counts as visible on Windows; a tray click should
    // bring it back, not hide it.
    _visible = await _window.isVisible() && !await _window.isMinimized();
    if (_visible) {
      await _saveWindow?.call();
      await _window.hide();
      _visible = false;
    } else {
      await _window.show();
      _visible = true;
    }
    if (_trayAvailable) await _refreshMenu();
  }

  Future<void> _show() async {
    await _window.show();
    _visible = true;
    if (_trayAvailable) await _refreshMenu();
  }

  Future<void> _quit() async {
    if (_quitting) return;
    _quitting = true;
    try {
      await _saveWindow?.call();
      if (_trayAvailable) await _tray.dispose();
    } finally {
      await _window.destroy();
    }
  }

  /// Tray menus do not wrap; keep long titles to one readable line.
  static String _short(String s) =>
      s.length <= 48 ? s : '${s.substring(0, 47).trimRight()}…';

  Future<void> _refreshMenu() {
    final hasTrack = _title != null && _title!.isNotEmpty;
    return _tray.setMenu([
      TrayEntry(
        'toggleWindow',
        _visible ? 'Hide Deen Audio' : 'Show Deen Audio',
      ),
      const TrayEntry.separator(),
      TrayEntry(
        'nowPlaying',
        hasTrack ? _short(_title!) : 'Nothing playing',
        enabled: false,
      ),
      TrayEntry('playPause', _playing ? 'Pause' : 'Play', enabled: hasTrack),
      TrayEntry('next', 'Next', enabled: hasTrack),
      TrayEntry('previous', 'Previous', enabled: hasTrack),
      const TrayEntry.separator(),
      const TrayEntry('quit', 'Quit Deen Audio'),
    ]);
  }
}
