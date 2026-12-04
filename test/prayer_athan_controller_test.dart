import 'package:adhan/adhan.dart';
import 'package:deen_audio/core/notifications/alert_notifier.dart';
import 'package:deen_audio/features/prayer/data/alert_plan.dart';
import 'package:deen_audio/features/prayer/data/alert_sounds.dart';
import 'package:deen_audio/features/prayer/data/alert_text.dart';
import 'package:deen_audio/features/prayer/data/athan_controller.dart';
import 'package:deen_audio/features/prayer/data/athan_playback.dart';
import 'package:deen_audio/features/prayer/data/prayer_alert_settings.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_notifier.dart';
import 'support/memory_file_store.dart';

/// Alerts finish immediately.
class _Audio implements AlertAudio {
  _Audio({this.playing = false});
  bool playing;
  final calls = <String>[];
  @override
  bool get isPlaying => playing;
  @override
  Future<void> pauseForAlert() async => calls.add('pause');
  @override
  Future<void> resumeAfterAlert() async => calls.add('resume');
  @override
  Future<void> playAlert(String path) async => calls.add('alert:$path');
  @override
  Future<void> stopAlert() async => calls.add('stop');
}

DueAlert _due(AlertMode mode, {Prayer prayer = Prayer.asr,
    AlertKind kind = AlertKind.prayer, bool late = false}) {
  final time = DateTime(2026, 12, 1, 15, 30);
  return DueAlert(
    PlannedAlert(
      prayer: prayer,
      kind: kind,
      at: kind == AlertKind.reminder
          ? time.subtract(const Duration(minutes: 10))
          : time,
      prayerTime: time,
      mode: mode,
      key: alertKey(prayer, DateTime.utc(2026, 12, 1), kind),
    ),
    mode,
    late: late,
  );
}

void main() {
  late FakeNotifier notifier;
  late _Audio audio;
  late MemoryFileStore files;
  String? custom;
  var downloaded = false;
  var settings = const PrayerAlertSettings();

  AthanController controller() => AthanController(
        notifier: notifier,
        playback: AthanPlayback(audio),
        sounds: AlertSounds(
          files: files,
          loadChime: () async => [1, 2, 3],
          downloadedAthan: () async =>
              downloaded ? 'audio/$athanPackId/athan.mp3' : null,
          customAthan: () => custom,
          fileExists: (p) async => p == '/home/me/my-athan.mp3',
        ),
        settings: () => settings,
      );

  setUp(() {
    notifier = FakeNotifier();
    audio = _Audio(playing: true);
    files = MemoryFileStore();
    files.files['audio/$athanPackId/athan.mp3'] = [9];
    custom = null;
    downloaded = false;
    settings = const PrayerAlertSettings();
  });

  test('silent: a notification and no sound', () async {
    await controller().deliver(_due(AlertMode.silent));
    expect(notifier.shown.single.title, 'Asr · 3:30 PM');
    expect(notifier.shown.single.body, 'It is time for Asr.');
    expect(notifier.shown.single.stopAction, isFalse);
    expect(audio.calls, isEmpty);
  });

  test('chime: plays over recitation, written once to the store', () async {
    await controller().deliver(_due(AlertMode.chime));
    await controller().deliver(_due(AlertMode.chime));
    expect(audio.calls, List.filled(2, 'alert:/memory/alerts/chime.wav'));
    expect(files.bytesOf(AlertSounds.chimeRel), [1, 2, 3]);
  });

  test('athan downloaded: pause, athan, resume; Stop action offered',
      () async {
    downloaded = true;
    await controller().deliver(_due(AlertMode.athan));
    expect(notifier.shown.single.stopAction, isTrue);
    expect(audio.calls,
        ['pause', 'alert:/memory/audio/$athanPackId/athan.mp3', 'resume']);
  });

  test('athan with resume off leaves recitation paused', () async {
    downloaded = true;
    settings = settings.copyWith(resumeAfterAthan: false);
    await controller().deliver(_due(AlertMode.athan));
    expect(audio.calls, ['pause', 'alert:/memory/audio/$athanPackId/athan.mp3']);
  });

  test("the user's own file wins over the download", () async {
    downloaded = true;
    custom = '/home/me/my-athan.mp3';
    await controller().deliver(_due(AlertMode.athan));
    expect(audio.calls, contains('alert:/home/me/my-athan.mp3'));
  });

  test('a chosen file that has gone missing falls back to the download',
      () async {
    downloaded = true;
    custom = '/home/me/deleted.mp3';
    await controller().deliver(_due(AlertMode.athan));
    expect(audio.calls, contains('alert:/memory/audio/$athanPackId/athan.mp3'));
  });

  test('no athan available: the chime instead, nothing paused', () async {
    await controller().deliver(_due(AlertMode.athan));
    expect(audio.calls, ['alert:/memory/alerts/chime.wav']);
  });

  test('late and reminder texts', () async {
    final late = notificationFor(_due(AlertMode.silent, late: true));
    expect(late.body, 'Asr began at 3:30 PM.');
    final reminder =
        notificationFor(_due(AlertMode.silent, kind: AlertKind.reminder));
    expect(reminder.title, 'Asr in 10 min');
    expect(reminder.body, 'Asr is at 3:30 PM.');
    // The prayer's notification replaces its reminder.
    expect(reminder.id, notificationFor(_due(AlertMode.silent)).id);
    final sunrise =
        notificationFor(_due(AlertMode.silent, prayer: Prayer.sunrise));
    expect(sunrise.body, contains('Fajr has ended'));
  });

  test('"Stop athan" stops; a click on the notification opens Prayer',
      () async {
    final c = controller();
    expect(
      await c.handleTap(
          const NotificationTap(actionId: AlertNotifier.stopAthanAction)),
      isFalse,
    );
    expect(audio.calls, ['stop']);
    expect(await c.handleTap(const NotificationTap(payload: 'prayer')), isTrue);
    // Windows reports the payload as the action id of a body click.
    expect(
        await c.handleTap(
            const NotificationTap(actionId: 'prayer', payload: 'prayer')),
        isTrue);
  });

  test('notification ids are stable 31-bit numbers', () {
    expect(notificationIdFor('asr@2026-12-01'),
        notificationIdFor('asr@2026-12-01'));
    expect(notificationIdFor('asr@2026-12-01'),
        isNot(notificationIdFor('asr@2026-12-02')));
    expect(notificationIdFor('x'), inInclusiveRange(0, 0x7fffffff));
  });
}
