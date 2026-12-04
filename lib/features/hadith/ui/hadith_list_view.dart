import 'package:flutter/material.dart';

import '../../../core/models/hadith.dart';
import '../../../core/text/arabic_search_text.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/shimmer_box.dart';

/// A list of hadith (a category, saved hadith or search results).
class HadithListView extends StatelessWidget {
  const HadithListView({
    super.key,
    required this.hadiths,
    required this.onOpen,
    this.showCollection = false,
  });

  final List<HadithSummary> hadiths;
  final ValueChanged<HadithSummary> onOpen;

  /// Name the collection on each row (search results, saved hadith).
  final bool showCollection;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: EdgeInsets.symmetric(
        horizontal: context.isCompact ? SakinaShape.space3 : SakinaShape.space5,
        vertical: context.isCompact ? SakinaShape.space2 : SakinaShape.space4,
      ),
      itemCount: hadiths.length,
      separatorBuilder: (_, __) => Divider(height: 1, color: context.sk.rule),
      itemBuilder: (_, i) => HadithListTile(
        hadith: hadiths[i],
        showCollection: showCollection,
        onTap: () => onOpen(hadiths[i]),
      ),
    );
  }
}

/// One hadith row: number, heading (English title or opening Arabic) and,
/// optionally, its collection.
class HadithListTile extends StatelessWidget {
  const HadithListTile({
    super.key,
    required this.hadith,
    required this.onTap,
    this.showCollection = false,
    this.selected = false,
    this.onHover,
  });

  final HadithSummary hadith;
  final VoidCallback onTap;
  final bool showCollection;
  final bool selected;
  final VoidCallback? onHover;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final heading = hadith.heading;
    final arabic = containsArabic(heading) && hadith.title == null;
    return InkWell(
      onTap: onTap,
      onHover: (h) => h ? onHover?.call() : null,
      borderRadius: SakinaShape.radius,
      child: Container(
        color: selected ? sk.raised : null,
        padding: const EdgeInsets.symmetric(
          horizontal: SakinaShape.space2,
          vertical: SakinaShape.space3,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 52,
              child: Text(
                hadith.number,
                style: TextStyle(
                  fontSize: SakinaType.xs,
                  fontWeight: FontWeight.w600,
                  color: sk.brassText,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    heading,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textDirection: arabic ? TextDirection.rtl : null,
                    style: arabic
                        ? context.arabicText(SakinaType.md, color: sk.text)
                        : TextStyle(
                            fontSize: SakinaType.sm,
                            height: 1.45,
                            color: sk.text,
                          ),
                  ),
                  if (showCollection && hadith.collectionTitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        hadith.collectionTitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: SakinaType.xs,
                          color: sk.textMuted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shimmer rows while a list loads.
class HadithListSkeleton extends StatelessWidget {
  const HadithListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(SakinaShape.space5),
      children: [
        for (var i = 0; i < 6; i++) ...[
          const ShimmerBox(width: double.infinity, height: 16),
          const SizedBox(height: 6),
          const ShimmerBox(width: 260, height: 12),
          const SizedBox(height: 20),
        ],
      ],
    );
  }
}
