import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../data/reading_format.dart';
import '../providers/reading_providers.dart';

/// "Your reading" row at the top of the Quran screen's surah panel. Opens
/// the progress pane (or returns to the reader when it is already open).
class ReadingEntryTile extends ConsumerWidget {
  const ReadingEntryTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final active = ref.watch(quranPaneProvider) == QuranPane.progress;
    final khatm = ref.watch(
      readingStatsProvider.select((s) => s.valueOrNull?.khatm.fraction),
    );
    final color = active ? sk.brassText : sk.text;
    final pane = ref.read(quranPaneProvider.notifier);

    return Semantics(
      button: true,
      selected: active,
      child: Material(
        color: active ? sk.raised : Colors.transparent,
        child: InkWell(
          onTap: active ? pane.showReader : pane.showProgress,
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: active ? sk.brass : Colors.transparent,
                  width: 3,
                ),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(13, 12, 16, 12),
            child: Row(
              children: [
                Icon(
                  active ? Icons.auto_stories : Icons.auto_stories_outlined,
                  size: 18,
                  color: active ? sk.brassText : sk.textMuted,
                ),
                const SizedBox(width: SakinaShape.space3),
                Expanded(
                  child: Text(
                    'Your reading',
                    style: TextStyle(
                      fontSize: SakinaType.sm,
                      color: color,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                if (khatm != null && khatm > 0)
                  Tooltip(
                    message: 'Khatm progress',
                    child: Text(
                      formatPercent(khatm),
                      style: TextStyle(
                        fontSize: SakinaType.xs,
                        color: sk.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
