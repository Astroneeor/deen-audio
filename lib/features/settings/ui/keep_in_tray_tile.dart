import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/desktop/desktop_providers.dart';
import '../../../core/theme/sakina_tokens.dart';

/// Settings tile: whether closing the window keeps the app in the tray.
class KeepInTrayTile extends ConsumerWidget {
  const KeepInTrayTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final keep = ref.watch(keepInTrayProvider);
    final noTray = ref.watch(trayAvailableProvider) == false;
    final toggle = ref.read(keepInTrayProvider.notifier).toggle;
    final subtitle = noTray
        ? 'No system tray on this desktop, so closing the window quits. '
              'On GNOME, enable the AppIndicator extension.'
        : 'Closing the window keeps Deen Audio in the tray, so athan and '
              'recitation carry on. Quit from the tray menu.';

    return MergeSemantics(
      child: InkWell(
        onTap: toggle,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              Icon(Icons.move_to_inbox_outlined, color: sk.textMuted, size: 18),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Keep running in tray',
                      style: TextStyle(color: sk.text, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(color: sk.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Switch(
                value: keep,
                onChanged: (_) => toggle(),
                activeThumbColor: sk.onAccent,
                activeTrackColor: sk.accentFill,
                inactiveThumbColor: sk.textMuted,
                inactiveTrackColor: sk.raised,
                trackOutlineColor: WidgetStatePropertyAll(sk.rule),
                focusColor: sk.focusRing.withValues(alpha: 0.24),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
