import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../reading/providers/reading_providers.dart';
import '../providers/quran_providers.dart';

/// "Bookmarks" row in the Quran screen's surah panel, under "Your reading".
/// Opens the Bookmarks pane (or returns to the reader when it is open).
class BookmarksEntryTile extends ConsumerWidget {
  const BookmarksEntryTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final active = ref.watch(quranPaneProvider) == QuranPane.bookmarks;
    final count = ref.watch(
      bookmarksStreamProvider.select((b) => b.valueOrNull?.length ?? 0),
    );
    final pane = ref.read(quranPaneProvider.notifier);

    return Semantics(
      button: true,
      selected: active,
      child: Material(
        color: active ? sk.raised : Colors.transparent,
        child: InkWell(
          onTap: active ? pane.showReader : pane.showBookmarks,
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
                  active ? Icons.bookmark : Icons.bookmark_border,
                  size: 18,
                  color: active ? sk.brassText : sk.textMuted,
                ),
                const SizedBox(width: SakinaShape.space3),
                Expanded(
                  child: Text(
                    'Bookmarks',
                    style: TextStyle(
                      fontSize: SakinaType.sm,
                      color: active ? sk.brassText : sk.text,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                if (count > 0)
                  Text(
                    '$count',
                    style: TextStyle(
                      fontSize: SakinaType.xs,
                      color: sk.textMuted,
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
