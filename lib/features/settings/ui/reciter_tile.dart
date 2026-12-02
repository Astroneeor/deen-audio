import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../recitation/providers/reciter_providers.dart';

/// Settings tile: the reciter the Quran reader plays by default.
class DefaultReciterTile extends ConsumerWidget {
  const DefaultReciterTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choices = ref.watch(reciterChoicesProvider);
    final saved = ref.watch(defaultReciterProvider);
    // A saved reciter that is no longer offered still shows as chosen.
    final options = [
      ...choices,
      if (saved != null && !choices.contains(saved)) saved,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Row(
        children: [
          Icon(
            Icons.record_voice_over_outlined,
            color: context.sk.textMuted,
            size: 18,
          ),
          const SizedBox(width: 12),
          Text(
            'Default reciter',
            style: TextStyle(color: context.sk.text, fontSize: 14),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: DropdownButton<String?>(
                value: saved,
                isExpanded: true,
                dropdownColor: context.sk.surface,
                style: TextStyle(
                  fontFamily: SakinaType.text,
                  color: context.sk.text,
                  fontSize: 13,
                ),
                underline: const SizedBox(),
                onChanged: (v) =>
                    ref.read(defaultReciterProvider.notifier).set(v),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(
                      'Choose for me',
                      style: TextStyle(color: context.sk.textMuted),
                    ),
                  ),
                  for (final r in options)
                    DropdownMenuItem<String?>(
                      value: r,
                      child: Text(r, overflow: TextOverflow.ellipsis),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
