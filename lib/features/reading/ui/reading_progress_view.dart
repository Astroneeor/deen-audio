import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../data/reading_stats.dart';
import '../providers/reading_providers.dart';
import 'reading_progress_cards.dart';
import 'reading_week_panel.dart';

/// "Your reading": the Quran screen's progress pane. Continue where you
/// stopped, a quiet streak and weekly time, and progress through the khatm.
class ReadingProgressView extends ConsumerWidget {
  const ReadingProgressView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(readingStatsProvider);
    return SingleChildScrollView(
      padding: context.isCompact
          ? const EdgeInsets.all(SakinaShape.space4)
          : const EdgeInsets.fromLTRB(28, 24, 28, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Header(),
          const SizedBox(height: SakinaShape.space5),
          stats.when(
            data: (s) => _Body(stats: s),
            loading: () => const _Skeleton(),
            error: (e, _) => Text(
              'Reading history could not be loaded.',
              style: TextStyle(color: context.sk.alertText),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final note = Text(
      'Noted only while the reader is open and you are reading. '
      'Kept on this device.',
      style: TextStyle(fontSize: SakinaType.xs, color: sk.textMuted),
    );
    // A phone has the title and back in its top bar.
    if (context.isCompact) return note;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Your reading', style: context.display(SakinaType.xl)),
              const SizedBox(height: SakinaShape.space1),
              note,
            ],
          ),
        ),
        TextButton.icon(
          onPressed: () => ref.read(quranPaneProvider.notifier).showReader(),
          style: TextButton.styleFrom(foregroundColor: sk.accentText),
          icon: const Icon(Icons.menu_book_outlined, size: 16),
          label: const Text('Back to reader'),
        ),
      ],
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.stats});
  final ReadingStats stats;

  /// Pane width from which the khatm and rhythm panels sit side by side.
  static const _sideBySide = 560.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ContinueCard(stats: stats),
        const SizedBox(height: SakinaShape.space4),
        // Side by side where both fit; one above the other in a narrow pane.
        LayoutBuilder(
          builder: (context, box) => box.maxWidth < _sideBySide
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KhatmPanel(khatm: stats.khatm),
                    const SizedBox(height: SakinaShape.space4),
                    RhythmPanel(stats: stats),
                  ],
                )
              : IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 3, child: KhatmPanel(khatm: stats.khatm)),
                      const SizedBox(width: SakinaShape.space4),
                      Expanded(flex: 2, child: RhythmPanel(stats: stats)),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: SakinaShape.space4),
        ReadingWeekPanel(week: stats.week),
      ],
    );
  }
}

class _ContinueCard extends ConsumerWidget {
  const _ContinueCard({required this.stats});
  final ReadingStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final at = stats.continueAt;
    return ReadingPanel(
      accentEdge: true,
      // On a phone the button goes under the text.
      child: Flex(
        direction: context.isCompact ? Axis.vertical : Axis.horizontal,
        crossAxisAlignment: context.isCompact
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        mainAxisSize: context.isCompact ? MainAxisSize.min : MainAxisSize.max,
        children: [
          Flexible(
            fit: context.isCompact ? FlexFit.loose : FlexFit.tight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ReadingCaption(at == null ? 'Begin' : 'Continue reading'),
                const SizedBox(height: SakinaShape.space2),
                if (at != null) ...[
                  Text(
                    at.surah.name,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: AppFonts.quranText,
                      fontSize: 26,
                      height: 1.5,
                      color: sk.accentText,
                    ),
                  ),
                  Text(
                    '${at.surah.englishName} · ayah ${at.ayah} of '
                    '${at.surah.numberOfAyahs}',
                    style: TextStyle(fontSize: SakinaType.sm, color: sk.text),
                  ),
                ] else
                  Text(
                    'Open any surah. Your place and progress will gather '
                    'here as you read.',
                    style: TextStyle(fontSize: SakinaType.sm, color: sk.text),
                  ),
              ],
            ),
          ),
          const SizedBox(width: SakinaShape.space4, height: SakinaShape.space3),
          FilledButton(
            onPressed: () => ref
                .read(quranPaneProvider.notifier)
                .openSurah(at?.surah.number ?? 1),
            style: FilledButton.styleFrom(
              backgroundColor: sk.accentFill,
              foregroundColor: sk.onAccent,
              shape: const RoundedRectangleBorder(
                borderRadius: SakinaShape.radius,
              ),
            ),
            child: Text(at == null ? 'Start with Al-Fatiha' : 'Continue'),
          ),
        ],
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ShimmerBox(width: double.infinity, height: 112),
      SizedBox(height: SakinaShape.space4),
      ShimmerBox(width: double.infinity, height: 152),
      SizedBox(height: SakinaShape.space4),
      ShimmerBox(width: double.infinity, height: 132),
    ],
  );
}
