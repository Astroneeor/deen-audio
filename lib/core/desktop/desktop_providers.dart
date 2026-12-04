import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/audio_player_service.dart';
import '../providers/foundation_providers.dart';
import 'desktop_shell.dart';
import 'desktop_startup.dart';
import 'instance_channel.dart';
import 'tray_port.dart';

/// Provides what main.dart prepared before the first frame (window, saved
/// sidebar / tray preferences); [DesktopStartup.none] in tests.
final desktopStartupProvider = Provider<DesktopStartup>(
  (ref) => DesktopStartup.none,
);

/// A device-local on/off preference: starts from the value read at startup,
/// saves every change (best-effort: a failed write keeps the new state).
class DeviceFlagNotifier extends StateNotifier<bool> {
  DeviceFlagNotifier(super.initial, this._persist);

  final Future<void> Function(bool value) _persist;

  Future<void> set(bool value) async {
    state = value;
    try {
      await _persist(value);
    } catch (e) {
      debugPrint('Could not save a desktop preference: $e');
    }
  }

  Future<void> toggle() => set(!state);
}

DeviceFlagNotifier _flag(Ref ref, String key, bool initial) =>
    DeviceFlagNotifier(
      initial,
      (v) => ref.read(deviceSettingsRepositoryProvider).write(key, '$v'),
    );

/// Whether the sidebar is collapsed to its icon rail (Ctrl+B), persisted.
final sidebarCollapsedProvider =
    StateNotifierProvider<DeviceFlagNotifier, bool>(
      (ref) => _flag(
        ref,
        sidebarCollapsedKey,
        ref.watch(desktopStartupProvider).sidebarCollapsed,
      ),
    );

/// Whether closing the window hides it to the tray (default on) instead of
/// quitting, persisted.
final keepInTrayProvider = StateNotifierProvider<DeviceFlagNotifier, bool>(
  (ref) =>
      _flag(ref, keepInTrayKey, ref.watch(desktopStartupProvider).keepInTray),
);

/// Whether a tray icon is up: null until known (or with no native window),
/// false when this desktop has no tray.
final trayAvailableProvider = StateProvider<bool?>((ref) => null);

class _ServicePlayer implements ShellPlayer {
  _ServicePlayer(this._ref);
  final Ref _ref;

  @override
  void playPause() {
    final svc = _ref.read(audioPlayerServiceProvider);
    final playing =
        _ref.read(playbackStateProvider).valueOrNull?.playing ?? false;
    playing ? svc.pause() : svc.resume();
  }

  @override
  void next() => _ref.read(audioPlayerServiceProvider).skipNext();
  @override
  void previous() => _ref.read(audioPlayerServiceProvider).skipPrevious();
}

/// Provides the running [DesktopShell] (tray menu + close-to-tray), started
/// on first read and kept in step with playback and the "Keep running in
/// tray" setting; null without a native window.
final desktopShellProvider = Provider<DesktopShell?>((ref) {
  final startup = ref.watch(desktopStartupProvider);
  final window = startup.window;
  if (window == null) return null;
  final shell = DesktopShell(
    window: window,
    tray: TrayManagerPort(),
    player: _ServicePlayer(ref),
    saveWindow: startup.tracker?.save,
  );

  void syncPlayback() => shell.updatePlayback(
    playing: ref.read(playbackStateProvider).valueOrNull?.playing ?? false,
    title: ref.read(currentTrackProvider).valueOrNull?.title,
  );

  shell
      .start(keepInTray: ref.read(keepInTrayProvider))
      .then((_) {
        ref.read(trayAvailableProvider.notifier).state = shell.trayAvailable;
        syncPlayback();
      })
      .catchError((Object e) {
        debugPrint('Desktop shell did not start: $e');
        ref.read(trayAvailableProvider.notifier).state = false;
      });
  // A second launch, or the OS / installer asking the app to close.
  final instance = InstanceChannel()
    ..listen(onActivate: shell.showWindow, onQuit: shell.quit);
  ref.onDispose(instance.dispose);
  ref.listen<bool>(keepInTrayProvider, (_, keep) => shell.setKeepInTray(keep));
  ref.listen(playbackStateProvider, (_, __) => syncPlayback());
  ref.listen(currentTrackProvider, (_, __) => syncPlayback());
  return shell;
});
