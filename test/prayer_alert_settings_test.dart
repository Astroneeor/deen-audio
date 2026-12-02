import 'package:adhan/adhan.dart';
import 'package:deen_audio/features/prayer/data/prayer_alert_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AlertMode', () {
    test('a bell click cycles silent → chime → athan → off → silent', () {
      expect(AlertMode.silent.next, AlertMode.chime);
      expect(AlertMode.chime.next, AlertMode.athan);
      expect(AlertMode.athan.next, AlertMode.off);
      expect(AlertMode.off.next, AlertMode.silent);
    });

    test('only chime and athan make a sound', () {
      expect(AlertMode.off.hasSound, isFalse);
      expect(AlertMode.silent.hasSound, isFalse);
      expect(AlertMode.chime.hasSound, isTrue);
      expect(AlertMode.athan.hasSound, isTrue);
    });
  });

  group('PrayerAlertSettings defaults', () {
    const s = PrayerAlertSettings();

    test('five prayers notify silently, sunrise is off', () {
      for (final p in [
        Prayer.fajr,
        Prayer.dhuhr,
        Prayer.asr,
        Prayer.maghrib,
        Prayer.isha,
      ]) {
        expect(s.modeOf(p), AlertMode.silent, reason: p.name);
      }
      expect(s.modeOf(Prayer.sunrise), AlertMode.off);
    });

    test('no reminder, resume after athan, quiet hours off', () {
      expect(s.reminderMinutes, 0);
      expect(s.resumeAfterAthan, isTrue);
      expect(s.quietHours.enabled, isFalse);
      expect(s.anyEnabled, isTrue);
    });
  });

  group('PrayerAlertSettings JSON', () {
    test('round-trips every field', () {
      final s = const PrayerAlertSettings()
          .withMode(Prayer.fajr, AlertMode.athan)
          .withMode(Prayer.sunrise, AlertMode.chime)
          .copyWith(
            reminderMinutes: 10,
            resumeAfterAthan: false,
            quietHours: const QuietHours(
              enabled: true,
              startMinute: 22 * 60,
              endMinute: 5 * 60 + 30,
            ),
          );
      final back = PrayerAlertSettings.fromJson(s.toJson());
      expect(back, s);
      expect(back.modeOf(Prayer.fajr), AlertMode.athan);
      expect(back.modeOf(Prayer.sunrise), AlertMode.chime);
    });

    test('damaged values fall back to the defaults, field by field', () {
      final s = PrayerAlertSettings.fromJson({
        'modes': {'fajr': 'loud', 'asr': 'athan', 'none': 'athan'},
        'reminderMinutes': -4,
        'resumeAfterAthan': 'yes',
        'quietHours': {'enabled': true, 'startMinute': 5000, 'endMinute': 60},
      });
      expect(s.modeOf(Prayer.fajr), AlertMode.silent);
      expect(s.modeOf(Prayer.asr), AlertMode.athan);
      expect(s.reminderMinutes, 0);
      expect(s.resumeAfterAthan, isTrue);
      expect(s.quietHours.enabled, isFalse);
    });

    test('all off reports nothing enabled', () {
      var s = const PrayerAlertSettings();
      for (final p in PrayerAlertSettings.alertPrayers) {
        s = s.withMode(p, AlertMode.off);
      }
      expect(s.anyEnabled, isFalse);
    });
  });

  group('QuietHours', () {
    test('a window inside one day', () {
      const q = QuietHours(enabled: true, startMinute: 13 * 60, endMinute: 14 * 60);
      expect(q.contains(12 * 60 + 59), isFalse);
      expect(q.contains(13 * 60), isTrue);
      expect(q.contains(13 * 60 + 59), isTrue);
      expect(q.contains(14 * 60), isFalse);
    });

    test('a window across midnight', () {
      const q = QuietHours(enabled: true, startMinute: 22 * 60, endMinute: 5 * 60);
      expect(q.contains(23 * 60), isTrue);
      expect(q.contains(0), isTrue);
      expect(q.contains(4 * 60 + 59), isTrue);
      expect(q.contains(5 * 60), isFalse);
      expect(q.contains(12 * 60), isFalse);
    });

    test('disabled or empty windows contain nothing', () {
      const off = QuietHours(enabled: false, startMinute: 0, endMinute: 1439);
      const empty = QuietHours(enabled: true, startMinute: 60, endMinute: 60);
      expect(off.contains(30), isFalse);
      expect(empty.contains(60), isFalse);
    });
  });
}
