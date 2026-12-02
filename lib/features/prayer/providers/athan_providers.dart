import 'dart:async';

import 'package:adhan/adhan.dart' show Coordinates;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/notifications/alert_notifier.dart';
import '../../../core/notifications/notification_providers.dart';
import '../../../core/providers/foundation_providers.dart';
import '../../downloads/data/download_service.dart';
import '../../downloads/providers/download_providers.dart';
import '../../settings/providers/settings_providers.dart';
import '../data/alert_plan.dart';
import '../data/alert_scheduler.dart';
import '../data/alert_sounds.dart';
import '../data/athan_controller.dart';
import '../data/athan_playback.dart';
import '../data/fired_alert_log.dart';
import '../data/prayer_schedule.dart';
import 'athan_settings_providers.dart';
import 'prayer_providers.dart';

/// Where the chime and the athan are on disk (bundled chime, downloaded
/// pack, or the user's own file).
final alertSoundsProvider = Provider<AlertSounds>((ref) {
  return AlertSounds(
    files: ref.watch(fileStoreProvider),
    loadChime: () async =>
        (await rootBundle.load('assets/sounds/chime.wav')).buffer.asUint8List(),
    downloadedAthan: () async {
      try {
        final catalog = await ref.read(catalogProvider.future);
        final (pack, file) = catalog.requireFile(athanFileId);
        return DownloadService.pathFor(pack, file);
      } catch (_) {
        return null; // no catalog, or a catalog without the athan pack
      }
    },
    customAthan: () => ref.read(customAthanFileProvider),
  );
});

/// Which athan would play now; refreshes when the choice or download changes.
final athanSourceProvider = FutureProvider<AthanSource>((ref) {
  ref.watch(customAthanFileProvider);
  ref.watch(packItemsProvider(athanPackId));
  return ref.watch(alertSoundsProvider).source();
});

/// Pause → athan → resume coordination, over [AudioPlayerService].
final athanPlaybackProvider = Provider<AthanPlayback>(
  (ref) => AthanPlayback(
    ServiceAlertAudio(ref.watch(audioPlayerServiceProvider)),
  ),
);

/// True while the athan or chime is sounding.
final athanPlayingProvider = StreamProvider<bool>(
  (ref) => ref.watch(audioPlayerServiceProvider).alertPlayingStream,
);

/// Delivers due alerts and handles notification clicks.
final athanControllerProvider = Provider<AthanController>(
  (ref) => AthanController(
    notifier: ref.watch(alertNotifierProvider),
    playback: ref.watch(athanPlaybackProvider),
    sounds: ref.watch(alertSoundsProvider),
    settings: () => ref.read(prayerAlertSettingsProvider),
  ),
);

/// The alerts already fired on this device, persisted in device settings.
final firedAlertLogProvider = Provider<FiredAlertLog>((ref) {
  final repo = ref.watch(deviceSettingsRepositoryProvider);
  return FiredAlertLog(
    read: () => repo.read(firedAlertsKey),
    write: (json) => repo.write(firedAlertsKey, json),
  );
});

/// The running alert scheduler. Starts once the saved location and alert
/// settings are loaded and re-plans whenever either changes.
final alertSchedulerProvider = Provider<AlertScheduler>((ref) {
  final controller = ref.watch(athanControllerProvider);
  final scheduler = AlertScheduler(
    clock: ref.watch(clockProvider),
    plan: (now) {
      final loc = ref.read(locationSettingsProvider);
      if (!loc.hasLocation) return const [];
      final coords = Coordinates(loc.latitude!, loc.longitude!);
      final params = calculationParameters(loc.calculationMethod);
      return planAlerts(
        now: now,
        timesFor: (day) => DayPrayerTimes.calculate(coords, params, day),
        settings: ref.read(prayerAlertSettingsProvider),
      );
    },
    select: (plan, now, fired) => selectDue(
      plan: plan,
      now: now,
      fired: fired,
      settings: ref.read(prayerAlertSettingsProvider),
    ),
    deliver: controller.deliver,
    log: ref.watch(firedAlertLogProvider),
  );
  ref.listen(locationSettingsProvider, (_, _) => scheduler.refresh());
  ref.listen(prayerAlertSettingsProvider, (_, next) {
    if (next.anyEnabled) unawaited(ref.read(alertNotifierProvider).init());
    scheduler.refresh();
  });
  ref.onDispose(scheduler.dispose);

  unawaited(() async {
    await Future.wait([
      ref.read(locationSettingsProvider.notifier).loaded,
      ref.read(prayerAlertSettingsProvider.notifier).loaded,
    ]);
    final settings = ref.read(prayerAlertSettingsProvider);
    final loc = ref.read(locationSettingsProvider);
    // Ask for permission (macOS) up front, not at the first prayer.
    if (settings.anyEnabled && loc.hasLocation) {
      await ref.read(alertNotifierProvider).init();
    }
    await scheduler.start();
  }());
  return scheduler;
});

/// Clicks on prayer notifications.
final notificationTapsProvider = StreamProvider<NotificationTap>(
  (ref) => ref.watch(alertNotifierProvider).taps,
);

/// Starts the athan alerts for the app's lifetime (call from the root
/// widget's build). A click on a notification calls [openPrayerScreen];
/// its "Stop athan" button stops the athan.
void startAthanAlerts(
  WidgetRef ref, {
  required void Function() openPrayerScreen,
}) {
  ref.watch(alertSchedulerProvider);
  ref.listen(notificationTapsProvider, (_, next) async {
    final tap = next.valueOrNull;
    if (tap == null) return;
    if (await ref.read(athanControllerProvider).handleTap(tap)) {
      openPrayerScreen();
    }
  });
}
