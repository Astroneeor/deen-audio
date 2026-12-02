import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/settings_repository.dart';
import '../../../core/providers/foundation_providers.dart';

/// Settings key for the star-speck texture switch.
const starSpecksKey = 'appearance.starSpecks';

/// Whether the faint star-speck texture is drawn (sidebar header, empty
/// states, now playing). On by default; persisted best-effort.
class StarSpecksNotifier extends StateNotifier<bool> {
  StarSpecksNotifier(this._repo) : super(true) {
    loaded = _load();
  }

  final SettingsRepository _repo;
  bool _changed = false;

  /// Completes when the saved value has been read (or found missing).
  late final Future<void> loaded;

  Future<void> _load() async {
    Object? raw;
    try {
      raw = await _repo.read(starSpecksKey);
    } catch (_) {
      return;
    }
    if (raw is bool && mounted && !_changed) state = raw;
  }

  Future<void> set(bool on) {
    _changed = true;
    state = on;
    return _repo.write(starSpecksKey, on).catchError((Object _) {});
  }
}

/// Star-speck texture on/off — persisted across restarts.
final starSpecksProvider = StateNotifierProvider<StarSpecksNotifier, bool>(
  (ref) => StarSpecksNotifier(ref.watch(settingsRepositoryProvider)),
);
