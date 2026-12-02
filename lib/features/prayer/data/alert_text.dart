import 'package:adhan/adhan.dart' show Prayer;

import '../../../core/notifications/alert_notifier.dart';
import 'alert_plan.dart';
import 'prayer_alert_settings.dart';
import 'prayer_format.dart';

/// Payload of every prayer notification: a click opens the Prayer screen.
const prayerNotificationPayload = 'prayer';

/// The notification for [due]. A reminder and its prayer share one id, so
/// the prayer's notification replaces the reminder's.
AppNotification notificationFor(DueAlert due) {
  final a = due.alert;
  final name = prayerName(a.prayer);
  final time = formatClock(a.prayerTime);
  final baseKey = a.key.replaceFirst('/reminder', '');
  final String title;
  final String body;
  if (a.kind == AlertKind.reminder) {
    final minutes = a.prayerTime.difference(a.at).inMinutes;
    title = '$name in $minutes min';
    body = '$name is at $time.';
  } else if (a.prayer == Prayer.sunrise) {
    title = 'Sunrise · $time';
    body = due.late
        ? 'The sun rose at $time; the time for Fajr has ended.'
        : 'The sun is rising; the time for Fajr has ended.';
  } else {
    title = '$name · $time';
    body = due.late ? '$name began at $time.' : 'It is time for $name.';
  }
  return AppNotification(
    id: notificationIdFor(baseKey),
    title: title,
    body: body,
    payload: prayerNotificationPayload,
    stopAction: due.mode == AlertMode.athan,
  );
}
