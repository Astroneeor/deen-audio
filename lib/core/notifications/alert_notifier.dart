/// A desktop notification the app shows itself, at the moment it is due.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.payload,
    this.stopAction = false,
  });

  /// Same id replaces an earlier notification of the same alert.
  final int id;
  final String title;
  final String body;

  /// Handed back in [NotificationTap.payload] when it is clicked.
  final String? payload;

  /// Offer a "Stop athan" button (where the platform shows actions).
  final bool stopAction;
}

/// The user clicked a notification or one of its buttons.
class NotificationTap {
  const NotificationTap({this.actionId, this.payload});

  /// [AlertNotifier.stopAthanAction] for the stop button; null (or, on
  /// Windows, the payload) for a click on the notification itself.
  final String? actionId;
  final String? payload;

  bool get isStopAthan => actionId == AlertNotifier.stopAthanAction;
}

/// Shows notifications and reports clicks. Implementations never throw: a
/// platform without notifications just shows nothing.
abstract class AlertNotifier {
  static const stopAthanAction = 'stop_athan';

  /// Prepares the platform side (and asks for permission on macOS).
  /// Returns false when notifications are unavailable.
  Future<bool> init();

  Future<void> show(AppNotification notification);

  Future<void> cancel(int id);

  /// Clicks on notifications and their buttons.
  Stream<NotificationTap> get taps;

  Future<void> dispose();
}

/// [AlertNotifier] for a platform with no notifications of its own (the web
/// app): shows nothing and never touches a plugin.
class SilentAlertNotifier implements AlertNotifier {
  const SilentAlertNotifier();

  @override
  Future<bool> init() async => false;

  @override
  Future<void> show(AppNotification notification) async {}

  @override
  Future<void> cancel(int id) async {}

  @override
  Stream<NotificationTap> get taps => const Stream.empty();

  @override
  Future<void> dispose() async {}
}

/// Stable 31-bit notification id for an alert key.
int notificationIdFor(String key) {
  var h = 0x811c9dc5; // FNV-1a
  for (final unit in key.codeUnits) {
    h = ((h ^ unit) * 0x01000193) & 0xffffffff;
  }
  return h & 0x7fffffff;
}
