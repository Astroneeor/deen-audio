import 'package:adhan/adhan.dart' show Prayer;
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/device_settings_repository.dart';
import '../../../core/database/settings_repository.dart';
import '../../../core/providers/foundation_providers.dart';
import '../data/prayer_alert_settings.dart';

/// Synced user setting holding [PrayerAlertSettings] as JSON.
const prayerAlertsKey = 'prayer.alerts';

/// Device-only settings: the athan file picked on this computer, and the
/// alerts already fired here.
const customAthanFileKey = 'prayer.athanFile';
const firedAlertsKey = 'prayer.firedAlerts';

/// Persisted alert preferences. Writes are best-effort: a failed write keeps
/// the in-memory state, like the other settings notifiers.
class PrayerAlertSettingsNotifier extends StateNotifier<PrayerAlertSettings> {
  PrayerAlertSettingsNotifier(this._repo) : super(const PrayerAlertSettings()) {
    loaded = _load();
  }

  final SettingsRepository _repo;
  bool _changed = false;

  /// Completes when the saved settings have been read (or found missing).
  late final Future<void> loaded;

  Future<void> _load() async {
    Object? raw;
    try {
      raw = await _repo.read(prayerAlertsKey);
    } catch (_) {
      raw = null;
    }
    if (!mounted || _changed) return;
    if (raw is Map<String, dynamic>) {
      state = PrayerAlertSettings.fromJson(raw);
    }
  }

  Future<void> _set(PrayerAlertSettings next) {
    _changed = true;
    state = next;
    return _repo
        .write(prayerAlertsKey, next.toJson())
        .catchError((Object _) {});
  }

  /// The bell: silent → chime → athan → off → silent.
  Future<void> cycle(Prayer prayer) =>
      _set(state.withMode(prayer, state.modeOf(prayer).next));

  Future<void> setMode(Prayer prayer, AlertMode mode) =>
      _set(state.withMode(prayer, mode));

  Future<void> setReminderMinutes(int minutes) =>
      _set(state.copyWith(reminderMinutes: minutes));

  Future<void> setResumeAfterAthan(bool resume) =>
      _set(state.copyWith(resumeAfterAthan: resume));

  Future<void> setQuietHours(QuietHours quiet) =>
      _set(state.copyWith(quietHours: quiet));
}

/// Athan / reminder preferences (per-prayer mode, reminder, quiet hours,
/// resume after athan) — synced, persisted across restarts.
final prayerAlertSettingsProvider =
    StateNotifierProvider<PrayerAlertSettingsNotifier, PrayerAlertSettings>(
      (ref) =>
          PrayerAlertSettingsNotifier(ref.watch(settingsRepositoryProvider)),
    );

/// The athan file chosen on this device (null: use the download pack).
class CustomAthanFileNotifier extends StateNotifier<String?> {
  CustomAthanFileNotifier(this._repo) : super(null) {
    loaded = _load();
  }

  final DeviceSettingsRepository _repo;
  bool _changed = false;
  late final Future<void> loaded;

  Future<void> _load() async {
    String? raw;
    try {
      raw = await _repo.read(customAthanFileKey);
    } catch (_) {
      raw = null;
    }
    if (!mounted || _changed) return;
    state = raw == null || raw.isEmpty ? null : raw;
  }

  Future<void> set(String? path) {
    _changed = true;
    state = path == null || path.isEmpty ? null : path;
    return _repo
        .write(customAthanFileKey, state ?? '')
        .catchError((Object _) {});
  }
}

/// Path of the athan file the user picked on this computer, if any.
final customAthanFileProvider =
    StateNotifierProvider<CustomAthanFileNotifier, String?>(
      (ref) =>
          CustomAthanFileNotifier(ref.watch(deviceSettingsRepositoryProvider)),
    );

/// Opens the system dialog to pick an athan recording; null when cancelled.
final athanFilePickerProvider = Provider<Future<String?> Function()>(
  (ref) => () async {
    final result = await FilePicker.platform.pickFiles(
      dialogTitle: 'Choose an athan recording',
      type: FileType.audio,
    );
    return result?.files.single.path;
  },
);
