import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_info.dart';
import '../../../core/database/device_settings_repository.dart';
import '../../../core/platform/platform_capabilities.dart';
import '../../../core/providers/foundation_providers.dart';
import '../../downloads/providers/download_providers.dart';
import '../data/update_checker.dart';

/// Opens a web address in the system browser; false when it could not.
typedef LinkOpener = Future<bool> Function(String url);

/// Provides the [LinkOpener] (url_launcher); tests override it.
final linkOpenerProvider = Provider<LinkOpener>(
  (ref) => (url) async {
    try {
      return await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  },
);

/// Device-local storage, looked up on each use so that a missing database
/// is a failed read (the check then stays quiet), not a failed provider.
class _DeviceStore implements UpdateStore {
  _DeviceStore(this._device);

  final DeviceSettingsRepository Function() _device;

  @override
  Future<String?> read(String key) async => _device().read(key);

  @override
  Future<void> write(String key, String value) async =>
      _device().write(key, value);
}

/// Provides the [UpdateChecker], or null where the app must not look for
/// updates itself: the web app (the page is always current) and store
/// builds (the store delivers them).
final updateCheckerProvider = Provider<UpdateChecker?>((ref) {
  if (AppInfo.storeBuild ||
      !ref.watch(platformCapabilitiesProvider).canCheckForUpdates) {
    return null;
  }
  return UpdateChecker(
    client: ref.watch(downloadHttpClientProvider),
    store: _DeviceStore(() => ref.read(deviceSettingsRepositoryProvider)),
  );
});

/// What the update notice and its Settings switch show.
@immutable
class UpdateState {
  const UpdateState({
    this.supported = false,
    this.enabled = false,
    this.available,
  });

  /// False on web and store builds: no switch, no notice.
  final bool supported;

  /// The daily check is switched on (the user's choice; off by default).
  final bool enabled;

  /// A newer version worth mentioning, or null.
  final String? available;
}

/// Holds the update notice. When first read (the app opens on Home, which
/// reads it) it runs the daily check, but only if the user has switched
/// the check on; otherwise nothing is requested.
class UpdateController extends StateNotifier<UpdateState> {
  UpdateController(this._checker)
    : super(UpdateState(supported: _checker != null)) {
    loaded = _load();
  }

  final UpdateChecker? _checker;

  /// Completes when the first check is done.
  late final Future<void> loaded;

  Future<void> _load() async {
    final checker = _checker;
    if (checker == null) return;
    try {
      final enabled = await checker.enabled();
      final available = enabled ? await checker.available() : null;
      if (!mounted) return;
      state = UpdateState(
        supported: true,
        enabled: enabled,
        available: available,
      );
    } catch (_) {
      // No database (a test) or a failed read: stay quiet.
    }
  }

  /// The Settings switch. Turning it on checks at once if a check is due.
  Future<void> setEnabled(bool on) async {
    final checker = _checker;
    if (checker == null) return;
    state = UpdateState(supported: true, enabled: on);
    try {
      await checker.setEnabled(on);
    } catch (_) {
      return; // kept for this run only
    }
    if (on) await _load();
  }

  /// Hides the notice for the version on offer.
  Future<void> dismiss() async {
    final version = state.available;
    if (version == null) return;
    state = UpdateState(supported: true, enabled: state.enabled);
    await _checker?.dismiss(version).catchError((Object _) {});
  }
}

/// Provides the update notice state: whether a newer version is published
/// and whether the daily check is on.
final updateControllerProvider =
    StateNotifierProvider<UpdateController, UpdateState>(
      (ref) => UpdateController(ref.watch(updateCheckerProvider)),
    );
