import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/utils/duration_formatter.dart';
import '../../prayer/providers/prayer_providers.dart';
import '../../recitation/providers/reciter_providers.dart';
import '../data/home_time.dart';
import '../providers/home_providers.dart';
import 'home_card.dart';

/// Home's listening card. It continues what the player holds (the session
/// put back at launch, streamed or local), else the last Library play;
/// before that it offers one action, "Listen now": Al-Faatiha and onward by
/// the default reciter, streamed, with nothing to download or set up first.
class HomeListenCard extends ConsumerWidget {
  const HomeListenCard({super.key});

  static const _icon = Icons.headphones_outlined;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(homeActionsProvider);
    // What the player holds comes first: a session put back at launch (a
    // streamed surah included) is continued, never replaced.
    final session = ref.watch(homeSessionProvider);
    if (session != null) {
      final track = session.track;
      final at = session.at;
      return HomeCard(
        label: session.playing ? 'Now playing' : 'Continue listening',
        icon: _icon,
        title: track.title,
        detail: [
          if (track.artist != null) track.artist!,
          if (!session.playing && at >= const Duration(seconds: 1))
            'at ${formatDuration(at)}',
        ].join(' · '),
        action: session.playing ? 'Pause' : 'Resume',
        onTap: actions.toggleSession,
      );
    }
    final played = ref.watch(homeLastPlayedProvider);
    if (played != null) {
      final now = ref.watch(clockProvider)();
      return HomeCard(
        label: 'Continue listening',
        icon: _icon,
        title: played.title,
        detail: [
          if (played.artist != null) played.artist!,
          formatAgo(played.lastPlayed!, now.toUtc()),
        ].join(' · '),
        action: 'Play',
        onTap: () => actions.continueListening(played),
      );
    }

    final starter = ref.watch(homeStarterProvider);
    if (starter == null) {
      // No catalog (still loading, or it failed) and no audio of the user's.
      return HomeCard(
        label: 'Start listening',
        icon: _icon,
        title: 'Nothing played yet',
        detail: 'Add your audio in the Library',
        action: 'Open Library',
        onTap: () => context.go(AppRoutes.library),
      );
    }
    final offline = starter.streaming && ref.watch(homeStreamTroubleProvider);
    return HomeCard(
      label: 'Start listening',
      icon: _icon,
      title: 'Al-Faatiha',
      detail: offline
          // Short enough for two lines in the narrowest card.
          ? "Couldn't connect. Recitation is streamed."
          : starter.reciter,
      detailMaxLines: offline ? 2 : 1,
      footnote: const _ChangeReciter(),
      action: offline ? 'Try again' : 'Listen now',
      onTap: actions.listenNow,
    );
  }
}

/// "Change reciter": a quiet link that lists the reciters; the pick becomes
/// the default reciter (the same setting as in Settings).
class _ChangeReciter extends ConsumerWidget {
  const _ChangeReciter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final choices = ref.watch(reciterChoicesProvider);
    final current = ref.watch(preferredReciterProvider);
    if (choices.length < 2) return const SizedBox.shrink();
    return PopupMenuButton<String>(
      tooltip: 'Choose who recites',
      position: PopupMenuPosition.under,
      offset: const Offset(0, -20), // under the words, not the tap area
      color: sk.raised,
      shape: RoundedRectangleBorder(
        borderRadius: SakinaShape.radius,
        side: BorderSide(color: sk.rule),
      ),
      onSelected: ref.read(homeActionsProvider).chooseReciter,
      itemBuilder: (_) => [
        for (final r in choices)
          PopupMenuItem(
            value: r,
            // Finger-sized on a phone.
            height: context.isCompact ? compactTapTarget : 40,
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  child: r == current
                      ? Icon(Icons.check, size: 16, color: sk.accentText)
                      : null,
                ),
                Flexible(
                  child: Text(
                    r,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: sk.text),
                  ),
                ),
              ],
            ),
          ),
      ],
      // The words stay where they were; the tap area reaches 44 px down,
      // so a near miss on a phone does not start playback instead.
      child: SizedBox(
        height: 44,
        child: Align(
          alignment: Alignment.topLeft,
          widthFactor: 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              'Change reciter',
              style: TextStyle(
                fontSize: SakinaType.xs,
                color: sk.textMuted,
                decoration: TextDecoration.underline,
                decorationColor: sk.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
