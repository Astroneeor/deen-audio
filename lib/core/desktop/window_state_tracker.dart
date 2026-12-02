import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../database/device_settings_repository.dart';
import 'desktop_window.dart';
import 'window_geometry.dart';

/// Reads and writes [WindowLayoutMemory] in the device settings (never
/// synced: screen layouts belong to one machine).
class WindowLayoutStore {
  WindowLayoutStore(this._device);

  static const key = 'desktop.windowLayout';

  final DeviceSettingsRepository _device;

  Future<WindowLayoutMemory> load() async {
    try {
      return WindowLayoutMemory.fromJson(await _device.read(key));
    } catch (e) {
      debugPrint('Could not read the window layout: $e');
      return const WindowLayoutMemory();
    }
  }

  Future<void> save(WindowLayoutMemory memory) =>
      _device.write(key, memory.toJson());
}

/// Restores the window's placement at startup and saves it (per display,
/// debounced) whenever it is moved, resized, maximised or restored.
class WindowStateTracker {
  WindowStateTracker._(
    this._window,
    this._store,
    this._memory,
    this._normalBounds,
    this.startMaximized,
    this._debounce,
  );

  static const debounce = Duration(milliseconds: 500);

  final DesktopWindow _window;
  final WindowLayoutStore _store;
  final Duration _debounce;
  WindowLayoutMemory _memory;

  /// Last bounds seen while not maximised: what a maximised window returns
  /// to, so that is what gets saved.
  Rect _normalBounds;

  /// Whether the saved placement was maximised.
  final bool startMaximized;

  Timer? _timer;
  Future<void> _saving = Future.value();

  /// Applies the minimum size and the saved placement fitted to the screens
  /// connected now. With [maximizeNow] false a saved maximised state is only
  /// reported in [startMaximized], for the caller to apply after the first
  /// frame (maximising a hidden window shows it on some platforms).
  static Future<WindowStateTracker> restore(
    DesktopWindow window,
    WindowLayoutStore store, {
    required bool maximizeNow,
    Duration debounce = debounce,
  }) async {
    await window.setMinimumSize(minimumWindowSize);
    final memory = await store.load();
    final start = resolveStartupWindow(
      memory,
      await window.screens(),
      minimumSize: minimumWindowSize,
    );
    await window.setBounds(start.bounds);
    if (start.maximized && maximizeNow) await window.maximize();
    final tracker = WindowStateTracker._(
      window,
      store,
      memory,
      start.bounds,
      start.maximized,
      debounce,
    );
    window.addListener(onGeometry: tracker.geometryChanged);
    return tracker;
  }

  /// True while a save is scheduled but has not run yet.
  bool get pendingSave => _timer?.isActive ?? false;

  /// Completes when the save in progress (if any) has finished.
  Future<void> get idle => _saving;

  /// Call on every move / resize / maximise / restore.
  void geometryChanged() {
    _timer?.cancel();
    _timer = Timer(_debounce, () => unawaited(save()));
  }

  /// Saves the current placement now (also used before hiding or quitting).
  Future<void> save() {
    _timer?.cancel();
    return _saving = _saving.then((_) => _saveNow()).catchError((Object e) {
      debugPrint('Could not save the window layout: $e');
    });
  }

  Future<void> _saveNow() async {
    final maximized = await _window.isMaximized();
    if (!maximized) _normalBounds = await _window.bounds();
    final screens = await _window.screens();
    final screen = screenFor(_normalBounds, screens);
    _memory = _memory.remember(
      screen?.key ?? 'default',
      SavedWindow(_normalBounds, maximized: maximized),
    );
    await _store.save(_memory);
  }
}
