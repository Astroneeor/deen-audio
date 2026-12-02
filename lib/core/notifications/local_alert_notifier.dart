import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'alert_notifier.dart';

/// [AlertNotifier] on flutter_local_notifications: Linux (freedesktop
/// notifications over D-Bus), macOS (UserNotifications) and Windows (toasts).
///
/// Notifications are shown by the running app when an alert is due. The OS
/// sound is suppressed everywhere: the chime and athan are played by the app
/// itself, through AudioPlayerService.
class LocalAlertNotifier implements AlertNotifier {
  static const _athanCategory = 'athan';

  /// Identifies the app's toasts to Windows; must never change.
  static const _windowsGuid = '5b1f6a8e-3c2d-4f7a-9e41-6d0c2a7b8f13';

  final _plugin = FlutterLocalNotificationsPlugin();
  final _taps = StreamController<NotificationTap>.broadcast();
  Future<bool>? _ready;

  @override
  Stream<NotificationTap> get taps => _taps.stream;

  @override
  Future<bool> init() => _ready ??= _init();

  Future<bool> _init() async {
    try {
      final ok = await _plugin.initialize(
        settings: InitializationSettings(
          linux: const LinuxInitializationSettings(
            defaultActionName: 'Open prayer times',
          ),
          macOS: DarwinInitializationSettings(
            requestSoundPermission: false,
            requestBadgePermission: false,
            notificationCategories: [
              DarwinNotificationCategory(
                _athanCategory,
                actions: [
                  DarwinNotificationAction.plain(
                    AlertNotifier.stopAthanAction,
                    'Stop athan',
                  ),
                ],
              ),
            ],
          ),
          windows: const WindowsInitializationSettings(
            appName: 'Deen Audio',
            appUserModelId: 'DeenAudio.DeenAudio',
            guid: _windowsGuid,
          ),
        ),
        onDidReceiveNotificationResponse: (r) {
          if (!_taps.isClosed) {
            _taps.add(
              NotificationTap(actionId: r.actionId, payload: r.payload),
            );
          }
        },
      );
      return ok ?? false;
    } catch (e) {
      debugPrint('Notifications unavailable: $e');
      return false;
    }
  }

  @override
  Future<void> show(AppNotification n) async {
    if (!await init()) return;
    final details = NotificationDetails(
      linux: LinuxNotificationDetails(
        suppressSound: true,
        urgency: LinuxNotificationUrgency.normal,
        actions: [
          if (n.stopAction)
            const LinuxNotificationAction(
              key: AlertNotifier.stopAthanAction,
              label: 'Stop athan',
            ),
        ],
      ),
      macOS: DarwinNotificationDetails(
        presentSound: false,
        categoryIdentifier: n.stopAction ? _athanCategory : null,
      ),
      windows: WindowsNotificationDetails(
        audio: WindowsNotificationAudio.silent(),
        actions: [
          if (n.stopAction)
            const WindowsAction(
              content: 'Stop athan',
              arguments: AlertNotifier.stopAthanAction,
            ),
        ],
      ),
    );
    try {
      await _plugin.show(
        id: n.id,
        title: n.title,
        body: n.body,
        notificationDetails: details,
        payload: n.payload,
      );
    } catch (e) {
      debugPrint('Could not show notification: $e');
    }
  }

  @override
  Future<void> cancel(int id) async {
    if (!await init()) return;
    try {
      await _plugin.cancel(id: id);
    } catch (_) {}
  }

  @override
  Future<void> dispose() => _taps.close();
}
