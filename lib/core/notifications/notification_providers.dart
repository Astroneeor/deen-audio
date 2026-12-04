import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../platform/platform_capabilities.dart';
import 'alert_notifier.dart';
import 'local_alert_notifier.dart';

/// Provides the desktop notifier (flutter_local_notifications), or a silent
/// one where the platform has no local notifications (web). Nothing touches
/// the platform until the first notification; tests override it.
final alertNotifierProvider = Provider<AlertNotifier>((ref) {
  if (!ref.watch(platformCapabilitiesProvider).hasLocalNotifications) {
    return const SilentAlertNotifier();
  }
  final notifier = LocalAlertNotifier();
  ref.onDispose(notifier.dispose);
  return notifier;
});
