import 'package:adhan/adhan.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/database/device_settings_repository.dart';
import 'package:deen_audio/core/notifications/notification_providers.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/features/prayer/data/alert_sounds.dart';
import 'package:deen_audio/features/prayer/data/prayer_alert_settings.dart';
import 'package:deen_audio/features/prayer/data/prayer_schedule.dart';
import 'package:deen_audio/features/prayer/providers/athan_providers.dart';
import 'package:deen_audio/features/prayer/providers/athan_settings_providers.dart';
import 'package:deen_audio/features/prayer/providers/prayer_providers.dart';
import 'package:deen_audio/features/settings/providers/settings_providers.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_notifier.dart';
import 'support/memory_file_store.dart';
import 'support/recording_settings_repository.dart';

class _Audio implements AudioPlayerService {
  final alerts = <String>[];
  @override
  bool get isPlaying => false;
  @override
  Future<void> playAlert(String path) async => alerts.add(path);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Device implements DeviceSettingsRepository {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _makkah = LocationSettings(
    latitude: 21.4225, longitude: 39.8262, calculationMethod: 'ummAlQura');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final asr = DayPrayerTimes.calculate(
    Coordinates(_makkah.latitude!, _makkah.longitude!),
    CalculationMethod.umm_al_qura.getParameters(),
    DateTime(2026, 12, 1),
  ).asr;

  late RecordingSettingsRepository settings;
  late _Device device;
  late FakeNotifier notifier;
  late _Audio audio;

  ProviderContainer container(DateTime Function() clock) {
    final files = MemoryFileStore();
    return ProviderContainer(overrides: [
      clockProvider.overrideWithValue(clock),
      settingsRepositoryProvider.overrideWithValue(settings),
      deviceSettingsRepositoryProvider.overrideWithValue(device),
      alertNotifierProvider.overrideWithValue(notifier),
      audioPlayerServiceProvider.overrideWithValue(audio),
      alertSoundsProvider.overrideWithValue(AlertSounds(
        files: files,
        loadChime: () async => [1],
        downloadedAthan: () async => null,
        customAthan: () => null,
      )),
    ]);
  }

  setUp(() {
    settings = RecordingSettingsRepository()
      ..values['prayer.location'] = _makkah.toJson();
    device = _Device();
    notifier = FakeNotifier();
    audio = _Audio();
  });

  test('the bell cycle is saved as a synced setting', () async {
    final c = container(DateTime.now);
    final n = c.read(prayerAlertSettingsProvider.notifier);
    await n.loaded;
    await n.cycle(Prayer.fajr);
    expect(c.read(prayerAlertSettingsProvider).modeOf(Prayer.fajr),
        AlertMode.chime);
    final saved = settings.values[prayerAlertsKey] as Map<String, dynamic>;
    expect(PrayerAlertSettings.fromJson(saved).modeOf(Prayer.fajr),
        AlertMode.chime);
    c.dispose();
  });

  test('a picked athan file is stored on this device only', () async {
    final c = container(DateTime.now);
    await c.read(customAthanFileProvider.notifier).set('/x/athan.mp3');
    expect(device.values[customAthanFileKey], '/x/athan.mp3');
    expect(settings.values.containsKey(customAthanFileKey), isFalse);
    c.dispose();
  });

  test('with the app running, Asr fires once: notification + chime', () {
    settings.values[prayerAlertsKey] =
        const PrayerAlertSettings().withMode(Prayer.asr, AlertMode.chime)
            .toJson();
    fakeAsync((async) {
      final start = asr.subtract(const Duration(minutes: 1));
      final c = container(() => start.add(async.elapsed));
      c.read(alertSchedulerProvider);
      async.elapse(const Duration(seconds: 59));
      expect(notifier.shown, isEmpty);
      async.elapse(const Duration(seconds: 2));
      expect(notifier.shown.single.title, startsWith('Asr · '));
      expect(audio.alerts, ['/memory/alerts/chime.wav']);
      expect(device.values[firedAlertsKey], contains('asr@2026-12-01'));

      async.elapse(const Duration(minutes: 5));
      expect(notifier.shown, hasLength(1));
      c.dispose();
      async.flushMicrotasks();
    });
  });

  test('without a location nothing is scheduled', () {
    settings.values.remove('prayer.location');
    fakeAsync((async) {
      final c = container(() => asr.add(async.elapsed));
      c.read(alertSchedulerProvider);
      async.elapse(const Duration(minutes: 2));
      expect(notifier.shown, isEmpty);
      c.dispose();
      async.flushMicrotasks();
    });
  });
}
