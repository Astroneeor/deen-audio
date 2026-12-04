import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/track.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/sakina_glow.dart';
import '../../../shared/widgets/sakina_label.dart';
import '../../../shared/widgets/star_specks.dart';
import '../providers/now_playing_providers.dart';
import 'follow_along_pane.dart';
import 'now_playing_compact.dart';

/// Now playing, composed like an editorial poster: a narrow metadata column
/// on the left, a brass strip, and the surah name as a monumental
/// calligraphic hero that crosses the strip, with the recited ayah glowing
/// below it. Non-Quran tracks use the same composition with the title as
/// the hero. The close button closes it, and so does Esc (handled by the
/// shell, see `ShellLayers`, so it works wherever keyboard focus is).
///
/// In the compact (phone) layout it is [NowPlayingCompact] instead: full
/// screen, portrait, with the player's controls in it.
class NowPlayingView extends ConsumerWidget {
  const NowPlayingView({super.key});

  static const viewKey = ValueKey('now-playing-view');

  void _close(WidgetRef ref) =>
      ref.read(nowPlayingOpenProvider.notifier).state = false;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final np = ref.watch(nowPlayingProvider);
    final sk = context.sk;
    final compact = context.isCompact;
    return Focus(
      autofocus: true,
      child: Material(
        key: viewKey,
        color: sk.bg,
        child: StarSpecks(
          seed: 31,
          density: 1.2,
          child: compact
              ? NowPlayingCompact(np: np, onClose: () => _close(ref))
              : Padding(
                  padding: const EdgeInsets.fromLTRB(40, 28, 28, 28),
                  child: LayoutBuilder(
                    builder: (context, c) => Stack(
                      clipBehavior: Clip.none,
                      children: [
                        if (np != null) ..._composition(context, np, c.biggest),
                        Positioned(
                          top: -8,
                          right: -4,
                          child: IconButton(
                            onPressed: () => _close(ref),
                            tooltip: 'Close (Esc)',
                            icon: const Icon(Icons.close),
                            color: sk.textMuted,
                            iconSize: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  List<Widget> _composition(BuildContext context, NowPlaying np, Size size) {
    final sk = context.sk;
    final strip = size.width * 0.34;
    final surah = np.surah;
    final hero = (size.height * 0.27).clamp(96.0, 184.0);
    return [
      // The strip: a 2 px brass rule down the top two thirds, the column
      // line the hero is allowed to cross.
      Positioned(
        left: strip,
        top: 0,
        width: SakinaShape.ruleStrong,
        height: size.height * 0.62,
        child: ColoredBox(color: sk.brass.withValues(alpha: 0.55)),
      ),
      Positioned(
        left: 0,
        top: 0,
        bottom: 0,
        width: strip - SakinaShape.space5,
        child: _MetaColumn(np: np),
      ),
      Positioned(
        // Only the calligraphic surah name crosses the strip. A plain title
        // starts right of it, clear of the artist in the left column.
        left: surah != null
            ? strip - size.width * 0.08
            : strip + SakinaShape.space5,
        right: SakinaShape.space6,
        top: SakinaShape.space5,
        child: surah != null
            // Starts left of the strip and crosses it, whatever its length;
            // a long name scales down instead of wrapping.
            ? Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: SakinaGlowText(
                    surah.name,
                    strength: 0.55,
                    textDirection: TextDirection.rtl,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: AppFonts.quranText,
                      fontSize: hero,
                      height: 1.25,
                      color: sk.accentText,
                    ),
                  ),
                ),
              )
            : Padding(
                padding: const EdgeInsets.only(top: SakinaShape.space6),
                child: Text(
                  np.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: context.display(
                    (size.height * 0.1).clamp(40.0, 72.0),
                    color: sk.accentText,
                  ),
                ),
              ),
      ),
      if (surah != null)
        Positioned(
          left: strip + SakinaShape.space6,
          right: 0,
          top: hero * 1.7 + SakinaShape.space5,
          bottom: 0,
          child: FollowAlongPane(follow: np.follow),
        ),
    ];
  }
}

/// What kind of audio a track is, as now playing labels it.
String nowPlayingKind(TrackType? t) => switch (t) {
  TrackType.quran || null => 'Recitation',
  TrackType.adhkar => 'Adhkar',
  TrackType.nasheed => 'Nasheed',
  TrackType.whiteNoise => 'Ambience',
};

/// Left column: label, name, meaning, reciter / artist, and a bottom label.
class _MetaColumn extends StatelessWidget {
  const _MetaColumn({required this.np});

  final NowPlaying np;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final s = np.surah;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SakinaLabel('Now playing'),
        const SizedBox(height: SakinaShape.space5),
        Text(
          s?.englishName ?? np.artist ?? nowPlayingKind(np.type),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.display(SakinaType.xl),
        ),
        if (s != null) ...[
          const SizedBox(height: SakinaShape.space1),
          Text(
            s.englishNameTranslation,
            style: TextStyle(fontSize: SakinaType.sm, color: sk.textMuted),
          ),
        ],
        const SizedBox(height: SakinaShape.space5),
        if (s != null && np.artist != null)
          SakinaLabel(np.artist!, color: sk.accentText, maxLines: 2)
        else if (s == null)
          SakinaLabel(nowPlayingKind(np.type), color: sk.accentText),
        const Spacer(),
        if (s != null)
          SakinaLabel(
            'Surah ${s.number} · ${s.revelationType} · '
            '${s.numberOfAyahs} ayahs',
            color: sk.textMuted,
          ),
      ],
    );
  }
}
