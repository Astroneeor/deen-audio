import 'dart:convert';

/// The keys of the alerts already fired on this device (see
/// [PlannedAlert.key]), persisted so an alert never fires twice — not after a
/// restart, a clock change or a location change.
///
/// Keeps the most recent [capacity] keys; three days of alerts with
/// reminders are 36, so older keys can no longer be planned again.
class FiredAlertLog {
  FiredAlertLog({
    required Future<String?> Function() read,
    required Future<void> Function(String json) write,
  })  : _read = read,
        _write = write;

  static const capacity = 48;

  final Future<String?> Function() _read;
  final Future<void> Function(String json) _write;

  /// Oldest first.
  final _keys = <String>[];
  Future<void> _pending = Future.value();

  Set<String> get keys => _keys.toSet();

  bool contains(String key) => _keys.contains(key);

  /// Reads the stored keys; a missing or damaged value means none.
  Future<void> load() async {
    String? raw;
    try {
      raw = await _read();
    } catch (_) {
      raw = null;
    }
    final stored = <String>[];
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) stored.addAll(decoded.whereType<String>());
      } on FormatException {
        // damaged: start empty
      }
    }
    // Keys added while loading stay, after the stored ones.
    final added = List.of(_keys);
    _keys
      ..clear()
      ..addAll(stored.where((k) => !added.contains(k)))
      ..addAll(added);
    _trim();
  }

  /// Records [key] in memory at once and persists it in order, quietly.
  void add(String key) {
    if (_keys.contains(key)) return;
    _keys.add(key);
    _trim();
    final json = jsonEncode(_keys);
    _pending = _pending.then((_) => _write(json)).catchError((Object _) {});
  }

  /// Completes when every [add] so far has been written.
  Future<void> flush() => _pending;

  void _trim() {
    if (_keys.length > capacity) _keys.removeRange(0, _keys.length - capacity);
  }
}
