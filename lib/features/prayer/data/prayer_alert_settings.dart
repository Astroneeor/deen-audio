import 'package:adhan/adhan.dart' show Prayer;

/// How one prayer is announced. The bell on the Prayer screen cycles
/// silent → chime → athan → off.
enum AlertMode {
  off('off', 'Off'),
  silent('silent', 'Notification'),
  chime('chime', 'Notification + chime'),
  athan('athan', 'Notification + athan');

  const AlertMode(this.id, this.label);
  final String id;
  final String label;

  /// The mode one bell click moves to.
  AlertMode get next => switch (this) {
        AlertMode.silent => AlertMode.chime,
        AlertMode.chime => AlertMode.athan,
        AlertMode.athan => AlertMode.off,
        AlertMode.off => AlertMode.silent,
      };

  bool get hasSound => this == AlertMode.chime || this == AlertMode.athan;

  static AlertMode? fromId(Object? id) {
    for (final m in values) {
      if (m.id == id) return m;
    }
    return null;
  }
}

/// Do-not-disturb window, in minutes after local midnight. When [endMinute]
/// is before [startMinute] the window runs across midnight.
class QuietHours {
  final bool enabled;
  final int startMinute;
  final int endMinute;

  static const minutesPerDay = 24 * 60;

  const QuietHours({
    this.enabled = false,
    this.startMinute = 22 * 60,
    this.endMinute = 5 * 60,
  });

  bool contains(int minuteOfDay) {
    if (!enabled || startMinute == endMinute) return false;
    if (startMinute < endMinute) {
      return minuteOfDay >= startMinute && minuteOfDay < endMinute;
    }
    return minuteOfDay >= startMinute || minuteOfDay < endMinute;
  }

  QuietHours copyWith({bool? enabled, int? startMinute, int? endMinute}) =>
      QuietHours(
        enabled: enabled ?? this.enabled,
        startMinute: startMinute ?? this.startMinute,
        endMinute: endMinute ?? this.endMinute,
      );

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'startMinute': startMinute,
        'endMinute': endMinute,
      };

  static bool _isMinute(Object? v) => v is int && v >= 0 && v < minutesPerDay;

  /// Anything damaged turns quiet hours off rather than guessing a window.
  factory QuietHours.fromJson(Object? raw) {
    if (raw is! Map ||
        raw['enabled'] is! bool ||
        !_isMinute(raw['startMinute']) ||
        !_isMinute(raw['endMinute'])) {
      return const QuietHours();
    }
    return QuietHours(
      enabled: raw['enabled'] as bool,
      startMinute: raw['startMinute'] as int,
      endMinute: raw['endMinute'] as int,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is QuietHours &&
      enabled == other.enabled &&
      startMinute == other.startMinute &&
      endMinute == other.endMinute;

  @override
  int get hashCode => Object.hash(enabled, startMinute, endMinute);
}

/// The user's athan / reminder preferences (a synced user setting).
class PrayerAlertSettings {
  /// The times that can be announced, in the order they occur.
  static const alertPrayers = [
    Prayer.fajr,
    Prayer.sunrise,
    Prayer.dhuhr,
    Prayer.asr,
    Prayer.maghrib,
    Prayer.isha,
  ];

  /// Minutes-before choices offered for the reminder; 0 is off.
  static const reminderChoices = [0, 5, 10, 15, 20, 30, 45, 60];

  static AlertMode defaultModeOf(Prayer p) =>
      p == Prayer.sunrise ? AlertMode.off : AlertMode.silent;

  /// Only the prayers that differ from [defaultModeOf].
  final Map<Prayer, AlertMode> _modes;

  /// Reminder this many minutes before each enabled prayer; 0 is off.
  final int reminderMinutes;

  /// Resume what was playing once the athan finishes (it is always paused
  /// while the athan plays).
  final bool resumeAfterAthan;
  final QuietHours quietHours;

  const PrayerAlertSettings({
    Map<Prayer, AlertMode> modes = const {},
    this.reminderMinutes = 0,
    this.resumeAfterAthan = true,
    this.quietHours = const QuietHours(),
  }) : _modes = modes;

  AlertMode modeOf(Prayer p) => _modes[p] ?? defaultModeOf(p);

  bool get anyEnabled => alertPrayers.any((p) => modeOf(p) != AlertMode.off);

  PrayerAlertSettings withMode(Prayer p, AlertMode mode) =>
      copyWith(modes: {..._modes, p: mode});

  PrayerAlertSettings copyWith({
    Map<Prayer, AlertMode>? modes,
    int? reminderMinutes,
    bool? resumeAfterAthan,
    QuietHours? quietHours,
  }) =>
      PrayerAlertSettings(
        modes: modes ?? _modes,
        reminderMinutes: reminderMinutes ?? this.reminderMinutes,
        resumeAfterAthan: resumeAfterAthan ?? this.resumeAfterAthan,
        quietHours: quietHours ?? this.quietHours,
      );

  Map<String, dynamic> toJson() => {
        'modes': {for (final p in alertPrayers) p.name: modeOf(p).id},
        'reminderMinutes': reminderMinutes,
        'resumeAfterAthan': resumeAfterAthan,
        'quietHours': quietHours.toJson(),
      };

  /// Tolerant of damaged or hand-edited values: each field that does not
  /// parse falls back to its default on its own.
  factory PrayerAlertSettings.fromJson(Map<String, dynamic> m) {
    final rawModes = m['modes'];
    final modes = <Prayer, AlertMode>{};
    if (rawModes is Map) {
      for (final p in alertPrayers) {
        final mode = AlertMode.fromId(rawModes[p.name]);
        if (mode != null) modes[p] = mode;
      }
    }
    final reminder = m['reminderMinutes'];
    final resume = m['resumeAfterAthan'];
    return PrayerAlertSettings(
      modes: modes,
      reminderMinutes: reminder is int && reminder > 0 && reminder <= 120
          ? reminder
          : 0,
      resumeAfterAthan: resume is bool ? resume : true,
      quietHours: QuietHours.fromJson(m['quietHours']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PrayerAlertSettings &&
      alertPrayers.every((p) => modeOf(p) == other.modeOf(p)) &&
      reminderMinutes == other.reminderMinutes &&
      resumeAfterAthan == other.resumeAfterAthan &&
      quietHours == other.quietHours;

  @override
  int get hashCode => Object.hash(
        Object.hashAll(alertPrayers.map(modeOf)),
        reminderMinutes,
        resumeAfterAthan,
        quietHours,
      );
}
