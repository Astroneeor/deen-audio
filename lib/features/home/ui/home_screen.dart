import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/sakina_ornament.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../adhkar/data/adhkar_repository.dart';
import '../../adhkar/providers/adhkar_providers.dart';
import '../../library/providers/favourite_providers.dart';
import '../../library/ui/track_list_tile.dart';
import '../../prayer/providers/prayer_providers.dart';
import '../data/home_time.dart';
import '../providers/home_providers.dart';
import 'home_card.dart';

/// Home: three "Continue" cards (listening, reading, today's adhkar) so any
/// of the app's three activities is one click away, and recently played.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final now = ref.watch(clockProvider)();
    final recent = ref.watch(recentlyPlayedProvider);
    final schedule = ref.watch(prayerScheduleProvider);
    final next = schedule == null
        ? null
        : '${_cap(schedule.next.name)} at '
              '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(schedule.nextTime))}';

    // A phone keeps narrower margins.
    final compact = context.isCompact;
    final side = compact ? 16.0 : 32.0;
    final tiles = compact ? 0.0 : 12.0;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(side, compact ? 16 : 28, side, 0),
          sliver: SliverList.list(
            children: [
              Row(
                children: [
                  const SakinaStar(size: 22),
                  const SizedBox(width: SakinaShape.space3),
                  Flexible(
                    child: Text(
                      'As-salāmu ʿalaykum',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.display(SakinaType.xl),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: SakinaShape.space1),
              Text(
                next == null ? formatDay(now) : '${formatDay(now)} · $next',
                style: TextStyle(color: sk.textMuted, fontSize: 13),
              ),
              const SizedBox(height: SakinaShape.space5),
              const _ContinueCards(),
              const SizedBox(height: SakinaShape.space6),
              Text('Recently played', style: context.display(SakinaType.lg)),
              const SizedBox(height: SakinaShape.space2),
            ],
          ),
        ),
        if (recent.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(side, 16, side, 32),
              child: Text(
                'What you play shows up here.',
                style: TextStyle(color: sk.textMuted, fontSize: 13),
              ),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(tiles, 0, tiles, 32),
            sliver: SliverFixedExtentList.builder(
              itemExtent: TrackListTile.height,
              itemCount: recent.length,
              itemBuilder: (_, i) => TrackListTile(
                key: ValueKey(recent[i].trackKey),
                track: recent[i],
                queue: recent,
                index: i,
              ),
            ),
          ),
      ],
    );
  }

  static String _cap(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
}

class _ContinueCards extends ConsumerWidget {
  const _ContinueCards();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(homeActionsProvider);
    final played = ref.watch(homeLastPlayedProvider);
    final read = ref.watch(homeLastReadProvider);
    final time = ref.watch(homeAdhkarTimeProvider);
    final now = ref.watch(clockProvider)();
    final morning = time == AdhkarTime.morning;
    final count = ref
        .watch(hisnBookProvider)
        .valueOrNull
        ?.chapter(HisnBook.morningEveningId)
        ?.items
        .length;

    final cards = [
      played == null
          ? HomeCard(
              label: 'Continue listening',
              icon: Icons.headphones_outlined,
              title: 'Nothing played yet',
              detail: 'Recitations, adhkar and nasheeds in your Library',
              action: 'Open Library',
              onTap: () => context.go(AppRoutes.library),
            )
          : HomeCard(
              label: 'Continue listening',
              icon: Icons.headphones_outlined,
              title: played.title,
              detail: [
                if (played.artist != null) played.artist!,
                formatAgo(played.lastPlayed!, now.toUtc()),
              ].join(' · '),
              action: 'Play',
              onTap: () => actions.continueListening(played),
            ),
      HomeCard(
        label: 'Continue reading',
        icon: Icons.menu_book_outlined,
        title: read == null ? 'Al-Faatiha' : read.surah.englishName,
        arabic: read?.surah.name,
        detail: read == null
            ? 'Begin at the opening'
            : 'Ayah ${read.ayah} of ${read.surah.numberOfAyahs}',
        action: 'Open the reader',
        onTap: () {
          actions.continueReading(read?.surah.number ?? 1, read?.ayah ?? 1);
          context.go(AppRoutes.quran);
        },
      ),
      HomeCard(
        label: "Today's adhkar",
        icon: morning ? Icons.wb_twilight_outlined : Icons.nights_stay_outlined,
        title: morning ? 'Morning adhkar' : 'Evening adhkar',
        detail: [
          morning ? 'After Fajr, before Dhuhr' : 'From Asr into the night',
          if (count != null && count > 0) '$count adhkar',
        ].join(' · '),
        action: 'Begin',
        onTap: () {
          actions.openAdhkar();
          context.go(AppRoutes.adhkar);
        },
      ),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        // Three across when there is room, else stacked.
        if (c.maxWidth < 640) {
          return Column(
            children: [
              for (final card in cards) ...[
                card,
                const SizedBox(height: SakinaShape.space4),
              ],
            ],
          );
        }
        return Row(
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              if (i > 0) const SizedBox(width: SakinaShape.space4),
              Expanded(child: cards[i]),
            ],
          ],
        );
      },
    );
  }
}
