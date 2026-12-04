import 'package:flutter/services.dart';

/// Messages from the native runner about this running copy of the app:
///
/// - `activate`: the user started the app again. The runner allows only one
///   copy, so the second launch hands over to this one, which should show
///   and focus its window (it may be hidden in the tray).
/// - `quit`: the OS is ending the session, or the Windows installer asked
///   the app to close for an upgrade.
class InstanceChannel {
  InstanceChannel({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  /// Must match windows/runner/flutter_window.cpp and
  /// linux/runner/my_application.cc.
  static const channelName = 'deen_audio/instance';

  final MethodChannel _channel;

  void listen({
    required Future<void> Function() onActivate,
    required Future<void> Function() onQuit,
  }) {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'activate':
          await onActivate();
        case 'quit':
          await onQuit();
      }
      return null;
    });
  }

  void dispose() => _channel.setMethodCallHandler(null);
}
