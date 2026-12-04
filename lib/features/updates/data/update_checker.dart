import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/config/app_info.dart';

/// Reads and writes the few device-local values the update check keeps
/// (DeviceSettingsRepository in the app).
abstract class UpdateStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

/// Looks for a newer release, quietly, and only once the user has switched
/// the check on in Settings (it is off until then, so the app sends nothing
/// of its own accord): at most one GET a day to the GitHub releases API,
/// nothing downloaded, nothing installed. Between checks the
/// last answer is reused. Any failure (offline, rate limit, no release yet)
/// means "nothing to tell" and is tried again a day later.
class UpdateChecker {
  UpdateChecker({
    required http.Client client,
    required UpdateStore store,
    DateTime Function()? clock,
    this.current = AppInfo.version,
    Uri? endpoint,
  }) : _client = client,
       _store = store,
       _clock = clock ?? DateTime.now,
       _endpoint = endpoint ?? Uri.parse(AppInfo.latestReleaseApi);

  static const enabledKey = 'updates.enabled';
  static const lastCheckKey = 'updates.lastCheck';
  static const latestKey = 'updates.latest';
  static const dismissedKey = 'updates.dismissed';
  static const interval = Duration(hours: 24);

  final http.Client _client;
  final UpdateStore _store;
  final DateTime Function() _clock;
  final Uri _endpoint;

  /// The running version.
  final String current;

  /// Whether the daily check is on: only after the user turned it on.
  Future<bool> enabled() async => await _store.read(enabledKey) == 'true';

  Future<void> setEnabled(bool on) => _store.write(enabledKey, '$on');

  /// The newer version to tell the user about, or null: none, switched
  /// off, or dismissed. Asks the network only when the last check is a day
  /// old. Never throws.
  Future<String?> available() async {
    try {
      if (!await enabled()) return null;
      final now = _clock().toUtc();
      final last = DateTime.tryParse(await _store.read(lastCheckKey) ?? '');
      var latest = await _store.read(latestKey);
      final due =
          last == null ||
          now.isBefore(last) ||
          now.difference(last) >= interval;
      if (due) {
        // Stamped first, so a failed check also waits a day.
        await _store.write(lastCheckKey, now.toIso8601String());
        final found = await _fetchLatest();
        if (found != null) {
          latest = found;
          await _store.write(latestKey, found);
        }
      }
      if (latest == null || !isNewerVersion(latest, current)) return null;
      if (await _store.read(dismissedKey) == latest) return null;
      return latest;
    } catch (_) {
      return null;
    }
  }

  /// Stops telling the user about [version]; a later one is shown again.
  Future<void> dismiss(String version) => _store.write(dismissedKey, version);

  Future<String?> _fetchLatest() async {
    try {
      final res = await _client
          .get(
            _endpoint,
            headers: const {'Accept': 'application/vnd.github+json'},
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final json = jsonDecode(res.body);
      if (json is! Map || json['draft'] == true || json['prerelease'] == true) {
        return null;
      }
      final tag = json['tag_name'];
      if (tag is! String) return null;
      final version = tag.startsWith('v') ? tag.substring(1) : tag;
      return _numbers(version) == null ? null : version;
    } catch (_) {
      return null;
    }
  }
}

/// Whether version [a] is newer than [b] ("0.2.0" over "0.1.9"). Build
/// metadata and pre-release suffixes are ignored; anything unreadable is
/// not newer.
bool isNewerVersion(String a, String b) {
  final x = _numbers(a), y = _numbers(b);
  if (x == null || y == null) return false;
  for (var i = 0; i < 3; i++) {
    if (x[i] != y[i]) return x[i] > y[i];
  }
  return false;
}

List<int>? _numbers(String version) {
  final core = version.split(RegExp(r'[+-]')).first.split('.');
  if (core.isEmpty || core.length > 3) return null;
  final out = <int>[];
  for (final part in core) {
    final n = int.tryParse(part);
    if (n == null || n < 0) return null;
    out.add(n);
  }
  while (out.length < 3) {
    out.add(0);
  }
  return out;
}
