import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../providers/appearance_providers.dart';
import '../providers/settings_providers.dart';

/// Settings tile: night, manuscript, layl, or follow the system.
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
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: SakinaShape.space4,
            runSpacing: SakinaShape.space2,
            children: [
              // Four segments do not fit a phone: chips that wrap instead.
              if (context.isCompact)
                Wrap(
                  spacing: SakinaShape.space2,
                  children: [
                    for (final c in ThemeChoice.values)
                      ChoiceChip(
                        label: Text(c.label),
                        selected: c == choice,
                        showCheckmark: false,
                        shape: RoundedRectangleBorder(
                          borderRadius: SakinaShape.radius,
                          side: BorderSide(color: context.sk.rule),
                        ),
                        backgroundColor: context.sk.surface,
                        selectedColor: context.sk.accentFill,
                        labelStyle: TextStyle(
                          fontSize: SakinaType.sm,
                          color: c == choice
                              ? context.sk.onAccent
                              : context.sk.text,
                        ),
                        onSelected: (_) =>
                            ref.read(themeChoiceProvider.notifier).set(c),
                      ),
                  ],
                )
              else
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
              const StarSpecksSwitch(),
            ],
          ),
        ],
      ),
    );
  }
}

/// Inline switch: the faint star-speck texture (sidebar header, empty
/// states, now playing) on or off. Never drawn behind reading text.
class StarSpecksSwitch extends ConsumerWidget {
  const StarSpecksSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(starSpecksProvider);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Star specks',
          style: TextStyle(
            color: context.sk.textMuted,
            fontSize: SakinaType.sm,
          ),
        ),
        const SizedBox(width: SakinaShape.space2),
        Switch(
          value: on,
          onChanged: (v) => ref.read(starSpecksProvider.notifier).set(v),
        ),
      ],
    );
  }
}
