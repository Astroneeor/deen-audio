import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../../quran/providers/quran_providers.dart';
import '../providers/recitation_controller.dart';
import '../providers/recitation_providers.dart';
import '../providers/reciter_providers.dart';

/// Reader header controls: the reciter picker and play / pause for the open
/// surah. Playback goes through the app's player, so the player bar and OS
/// media controls show the same recitation.
class RecitationControls extends ConsumerWidget {
  const RecitationControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recAsync = ref.watch(surahRecitationProvider);
    if (!recAsync.hasValue) {
      return recAsync.hasError
          ? const SizedBox.shrink()
          : const ShimmerBox(width: 196, height: 34);
    }
    final rec = recAsync.value;
    if (rec == null) return const SizedBox.shrink();
    final playing = ref.watch(recitationPlaybackProvider).playing;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ReciterPicker(current: rec.reciter),
        const SizedBox(width: SakinaShape.space2),
        _PlayButton(
          playing: playing,
          onPressed: rec.isAvailable
              ? () => ref.read(recitationControllerProvider).togglePlay()
              : null,
        ),
      ],
    );
  }
}

class _ReciterPicker extends ConsumerWidget {
  const _ReciterPicker({required this.current});

  final String current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choices = ref.watch(reciterChoicesProvider);
    final have = ref.watch(reciterAvailabilityProvider);
    final streams = ref.watch(reciterStreamableProvider);
    final surah = ref.watch(selectedSurahNumberProvider);
    final sk = context.sk;
    return PopupMenuButton<String>(
      tooltip: 'Choose reciter',
      position: PopupMenuPosition.under,
      color: sk.raised,
      shape: RoundedRectangleBorder(
        borderRadius: SakinaShape.radius,
        side: BorderSide(color: sk.rule),
      ),
      onSelected: (r) => ref.read(readerReciterProvider.notifier).state = r,
      itemBuilder: (_) => [
        for (final r in choices)
          PopupMenuItem(
            value: r,
            height: 40,
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  child: r == current
                      ? Icon(Icons.check, size: 16, color: sk.accentText)
                      : null,
                ),
                Expanded(
                  child: Text(
                    r,
                    style: TextStyle(fontSize: 13, color: sk.text),
                  ),
                ),
                if (!(have[r]?.contains(surah) ?? false))
                  Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: Text(
                      (streams[r]?.contains(surah) ?? false)
                          ? 'Streams'
                          : 'Not downloaded',
                      style: TextStyle(fontSize: 12, color: sk.textMuted),
                    ),
                  ),
              ],
            ),
          ),
      ],
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: SakinaShape.radius,
          border: Border.all(color: sk.rule),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.record_voice_over_outlined,
              size: 16,
              color: sk.textMuted,
            ),
            const SizedBox(width: SakinaShape.space2),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 190),
              child: Text(
                current,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: sk.text),
              ),
            ),
            Icon(Icons.arrow_drop_down, size: 18, color: sk.textMuted),
          ],
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.playing, required this.onPressed});

  final bool playing;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final enabled = onPressed != null;
    return Tooltip(
      message: !enabled
          ? 'Not available'
          : playing
          ? 'Pause recitation'
          : 'Play recitation',
      child: Material(
        color: enabled ? sk.accentFill : sk.raised,
        shape: const RoundedRectangleBorder(borderRadius: SakinaShape.radius),
        child: InkWell(
          onTap: onPressed,
          customBorder: const RoundedRectangleBorder(
            borderRadius: SakinaShape.radius,
          ),
          child: SizedBox(
            width: 34,
            height: 34,
            child: AnimatedSwitcher(
              duration: SakinaShape.fade,
              child: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                key: ValueKey(playing),
                size: 20,
                color: enabled ? sk.onAccent : sk.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
