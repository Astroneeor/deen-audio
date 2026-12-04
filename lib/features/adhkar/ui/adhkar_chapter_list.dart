import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../../../core/text/arabic_search_text.dart';
import '../data/adhkar_repository.dart';
import '../providers/adhkar_providers.dart';

/// The chapter panel: a filter, the daily chapters, then all 132. The
/// book is in Arabic (its English is not bundled yet), so the filter says
/// so in English and the daily sets carry an English label.
class AdhkarChapterList extends ConsumerWidget {
  const AdhkarChapterList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final book = ref.watch(hisnBookProvider);
    final typed = ref.watch(chapterFilterProvider).trim();
    final filter = arabicIndexText(typed);
    bool shown(AdhkarChapter c) => HisnBook.matches(
      c,
      foldedTitle: arabicIndexText(c.title),
      arabicQuery: filter,
      typed: typed,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            // Arabic is typed right to left; the English hint (and
            // "morning", "evening") reads left to right.
            textDirection: _hasArabic(typed)
                ? TextDirection.rtl
                : TextDirection.ltr,
            style: const TextStyle(fontFamily: SakinaType.arabic),
            decoration: const InputDecoration(
              isDense: true,
              hintText: 'Search chapters (Arabic titles)',
              hintStyle: TextStyle(
                fontFamily: SakinaType.text,
                fontSize: SakinaType.xs + 1,
              ),
              prefixIcon: Icon(Icons.search, size: 18),
            ),
            onChanged: (v) =>
                ref.read(chapterFilterProvider.notifier).state = v,
          ),
        ),
        Expanded(
          child: switch (book) {
            AsyncData(:final value) => ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                if (typed.isEmpty) ...[
                  const _Label('DAILY'),
                  for (final c in value.featured) _ChapterTile(chapter: c),
                  const _Label('ALL CHAPTERS'),
                ],
                for (final c in value.chapters)
                  if (typed.isEmpty || shown(c))
                    _ChapterTile(chapter: c, numbered: true),
              ],
            ),
            AsyncError(:final error) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                "Couldn't load Hisn al-Muslim: $error",
                style: TextStyle(color: context.sk.alertText),
              ),
            ),
            _ => ListView(
              padding: const EdgeInsets.all(12),
              children: [
                for (var i = 0; i < 8; i++)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: ShimmerBox(width: double.infinity, height: 22),
                  ),
              ],
            ),
          },
        ),
      ],
    );
  }
}

bool _hasArabic(String text) => text.runes.any((r) => r >= 0x600 && r <= 0x6FF);

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
    child: Text(
      text,
      style: TextStyle(
        fontSize: SakinaType.xs,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: context.sk.brassText,
      ),
    ),
  );
}

class _ChapterTile extends ConsumerWidget {
  const _ChapterTile({required this.chapter, this.numbered = false});

  final AdhkarChapter chapter;
  final bool numbered;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    // On a phone the list is a page of its own: nothing is "open" in it.
    final selected =
        !context.isCompact &&
        ref.watch(selectedChapterIdProvider) == chapter.id;
    return Material(
      color: selected ? sk.raised : Colors.transparent,
      child: InkWell(
        onTap: () => ref.read(adhkarPagesProvider).open(chapter.id),
        child: Container(
          // Finger-sized on a phone.
          constraints: BoxConstraints(
            minHeight: context.isCompact ? compactTapTarget : 0,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: selected ? sk.brass : Colors.transparent,
                width: SakinaShape.ruleStrong,
              ),
            ),
          ),
          child: Row(
            children: [
              if (numbered)
                SizedBox(
                  width: 30,
                  child: Text(
                    '${chapter.id}',
                    style: TextStyle(
                      fontSize: SakinaType.xs,
                      color: sk.textMuted,
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      chapter.title,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: SakinaType.arabic,
                        fontSize: SakinaType.sm + 1,
                        color: selected ? sk.accentText : sk.text,
                      ),
                    ),
                    if (HisnBook.uiLabels[chapter.id] case final label?)
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: SakinaType.xs,
                          color: sk.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
