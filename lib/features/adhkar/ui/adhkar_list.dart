import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../providers/adhkar_providers.dart';
import 'dhikr_card.dart';

/// The open chapter: its title, every dhikr with a counter, and the book's
/// credit with "وقف لله تعالى".
class AdhkarChapterView extends ConsumerWidget {
  const AdhkarChapterView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final compact = context.isCompact;
    return switch (ref.watch(selectedChapterProvider)) {
      AsyncData(value: final chapter?) => ListView(
        key: PageStorageKey('adhkar-${chapter.id}'),
        padding: compact
            ? const EdgeInsets.fromLTRB(12, 4, 12, 24)
            : const EdgeInsets.fromLTRB(24, 18, 24, 24),
        children: [
          Row(
            children: [
              TextButton.icon(
                onPressed: () =>
                    ref.read(dhikrCountsProvider.notifier).reset(chapter.items),
                icon: const Icon(Icons.restart_alt, size: 16),
                label: const Text('Reset counts'),
              ),
              // A phone has the chapter's title in its top bar.
              if (!compact) ...[
                const Spacer(),
                Flexible(
                  flex: 4,
                  child: Text(
                    chapter.title,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: SakinaType.arabic,
                      fontSize: SakinaType.lg + 2,
                      fontWeight: FontWeight.w700,
                      color: sk.accentText,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: SakinaShape.space2),
          Text(
            compact
                ? 'Tap a card to count.'
                : 'Tap a card, or focus it and press Space or Enter, to count.',
            style: TextStyle(fontSize: SakinaType.xs, color: sk.textMuted),
          ),
          if (chapter.items.every((d) => d.translation == null))
            Padding(
              padding: const EdgeInsets.only(top: SakinaShape.space1),
              child: Text(
                'Hisn al-Muslim is shown in Arabic, as published. An '
                'English translation will be added once permission to '
                'include it is confirmed.',
                style: TextStyle(fontSize: SakinaType.xs, color: sk.textMuted),
              ),
            ),
          const SizedBox(height: SakinaShape.space4),
          for (final d in chapter.items) ...[
            DhikrCard(dhikr: d),
            const SizedBox(height: SakinaShape.space3),
          ],
          const SizedBox(height: SakinaShape.space4),
          const HisnCredit(),
        ],
      ),
      AsyncError(:final error) => Center(
        child: Text(
          "Couldn't load Hisn al-Muslim: $error",
          style: TextStyle(color: sk.alertText),
        ),
      ),
      AsyncData() => Center(
        child: Text('Choose a chapter.', style: TextStyle(color: sk.textMuted)),
      ),
      _ => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: ShimmerBox(width: double.infinity, height: 120),
            ),
        ],
      ),
    };
  }
}

/// The book's credit, shown under every chapter.
class HisnCredit extends StatelessWidget {
  const HisnCredit({super.key});

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return Column(
      children: [
        Text(
          'حصن المسلم',
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: SakinaType.arabic,
            fontSize: SakinaType.sm,
            color: sk.textMuted,
          ),
        ),
        Text(
          'وقف لله تعالى',
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: SakinaType.arabic,
            fontSize: SakinaType.md,
            color: sk.brassText,
          ),
        ),
        const SizedBox(height: SakinaShape.space1),
        Text(
          'Hisn al-Muslim by Sa\'id ibn Ali ibn Wahf al-Qahtani · '
          'text from hisnmuslim.com',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: SakinaType.xs, color: sk.textMuted),
        ),
      ],
    );
  }
}
