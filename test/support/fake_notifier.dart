import 'dart:async';

import 'package:deen_audio/core/notifications/alert_notifier.dart';

/// Records the notifications shown; [tapController] simulates clicks.
class FakeNotifier implements AlertNotifier {
  final shown = <AppNotification>[];
  final tapController = StreamController<NotificationTap>.broadcast();

  @override
  Future<bool> init() async => true;
  @override
  Future<void> show(AppNotification n) async => shown.add(n);
  @override
  Future<void> cancel(int id) async {}
  @override
  Stream<NotificationTap> get taps => tapController.stream;
  @override
  Future<void> dispose() => tapController.close();
}
