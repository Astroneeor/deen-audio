import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../../../core/text/arabic_search_text.dart';
import '../data/adhkar_repository.dart';
import '../providers/adhkar_providers.dart';

/// The chapter panel: a filter, the daily chapters, then all 132.
class AdhkarChapterList extends ConsumerWidget {
  const AdhkarChapterList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final book = ref.watch(hisnBookProvider);
    final filter = arabicIndexText(ref.watch(chapterFilterProvider).trim());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            textDirection: TextDirection.rtl,
            style: const TextStyle(fontFamily: SakinaType.arabic),
            decoration: const InputDecoration(
              isDense: true,
              hintText: 'ابحث في الأبواب',
              hintStyle: TextStyle(fontFamily: SakinaType.arabic),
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
                if (filter.isEmpty) ...[
                  const _Label('DAILY'),
                  for (final c in value.featured) _ChapterTile(chapter: c),
                  const _Label('ALL CHAPTERS'),
                ],
                for (final c in value.chapters)
                  if (filter.isEmpty ||
                      arabicIndexText(c.title).contains(filter))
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
                child: Text(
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}
