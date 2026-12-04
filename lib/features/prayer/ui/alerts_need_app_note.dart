import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/platform_capabilities.dart';
import '../../../core/theme/sakina_tokens.dart';

/// Plain statement of when alerts can fire. In a browser there is no tray
/// and no notification: the page has to be open, and it says so.
class AlertsNeedAppNote extends ConsumerWidget {
  const AlertsNeedAppNote({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final caps = ref.watch(platformCapabilitiesProvider);
    final desktop = caps.hasTray && caps.hasLocalNotifications;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: sk.textMuted, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              desktop
                  ? 'Alerts need Deen Audio running — in a window or in the '
                        'tray. Nothing sounds while the app is closed. If '
                        'the computer was asleep at prayer time, a quiet '
                        'notification appears when it wakes (within 30 '
                        'minutes). Choose each prayer\'s alert with its '
                        'bell on the Prayer screen.'
                  : 'Alerts sound only while Deen Audio is open. Nothing '
                        'sounds or shows while it is closed or the device '
                        'is asleep. Choose each prayer\'s alert with its '
                        'bell on the Prayer screen.',
              style: TextStyle(color: sk.textMuted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
