import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../providers/settings_providers.dart';

/// Settings tile: night, manuscript, or follow the system.
class ThemeChoiceTile extends ConsumerWidget {
  const ThemeChoiceTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choice = ref.watch(themeChoiceProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.contrast, color: context.sk.textMuted, size: 18),
              const SizedBox(width: 12),
              Text(
                'Theme',
                style: TextStyle(color: context.sk.text, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedButton<ThemeChoice>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              shape: const RoundedRectangleBorder(
                borderRadius: SakinaShape.radius,
              ),
              selectedBackgroundColor: context.sk.accentFill,
              selectedForegroundColor: context.sk.onAccent,
              foregroundColor: context.sk.text,
              side: BorderSide(color: context.sk.rule),
            ),
            segments: [
              for (final c in ThemeChoice.values)
                ButtonSegment(value: c, label: Text(c.label)),
            ],
            selected: {choice},
            onSelectionChanged: (s) =>
                ref.read(themeChoiceProvider.notifier).set(s.first),
          ),
        ],
      ),
    );
  }
}
