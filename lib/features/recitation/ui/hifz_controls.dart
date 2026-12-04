import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../library/ui/player_bar_menus.dart' show showPlayerMenu;
import '../../library/ui/player_button.dart';
import '../providers/hifz_controller.dart';
import '../providers/recitation_providers.dart';
import 'hifz_dialog.dart';

/// Reader header control for hifz repeat: while no loop runs, a repeat
/// button with quick picks for the ayah being recited and a custom range;
/// while one runs, what is repeating and a stop button. Hidden when the
/// open surah's recitation has no ayah timings. [compact] (a narrow reader
/// header) shows a running loop as one icon, its details in the tooltip.
class HifzControls extends ConsumerWidget {
  const HifzControls({super.key, this.compact = false, this.touch = false});

  final bool compact;

  /// 44 px buttons, worded for a finger (the phone reader).
  final bool touch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timings = ref.watch(surahTimingsProvider).valueOrNull;
    final loop = ref.watch(hifzControllerProvider);
    if (timings == null || timings.spans.isEmpty) return const SizedBox();
    final hifz = ref.read(hifzControllerProvider.notifier);
    if (loop != null) {
      return _ActiveLoop(
        loop: loop,
        onStop: hifz.stop,
        compact: compact,
        touch: touch,
      );
    }

    final ayahs = [for (final s in timings.spans) s.ayah];
    return Builder(
      builder: (context) => PlayerButton(
        tooltip: 'Repeat for memorising',
        icon: Icons.repeat_on_outlined,
        size: touch ? 44 : 32,
        onPressed: () async {
          final ayah = ref.read(recitingAyahProvider) ?? ayahs.first;
          final picked = await showPlayerMenu<int>(context, [
            for (final n in HifzController.repeatCounts)
              _menuItem(context, n, 'Repeat ayah $ayah  ×$n'),
            _menuItem(context, 0, 'Repeat ayah $ayah until stopped'),
            const PopupMenuDivider(height: 8),
            _menuItem(context, -1, 'Repeat a range…'),
          ]);
          if (picked == null || !context.mounted) return;
          if (picked >= 0) {
            await hifz.repeatAyah(ayah, times: picked == 0 ? null : picked);
            return;
          }
          final request = await showHifzDialog(
            context,
            ayahs: ayahs,
            from: ayah,
          );
          if (request == null) return;
          await hifz.loopRange(
            request.from,
            request.to,
            times: request.times,
            gap: request.gap,
          );
        },
      ),
    );
  }

  static PopupMenuItem<int> _menuItem(
    BuildContext context,
    int value,
    String label,
  ) => PopupMenuItem<int>(
    value: value,
    height: 36,
    child: Text(label, style: TextStyle(color: context.sk.text, fontSize: 13)),
  );
}

/// "Ayah 3 · 2/5" (or "Ayahs 2–4 · play 3"), with a stop button; when
/// [compact], only the repeat icon (tooltip "Repeating …", click stops).
class _ActiveLoop extends StatelessWidget {
  const _ActiveLoop({
    required this.loop,
    required this.onStop,
    this.compact = false,
    this.touch = false,
  });

  final HifzLoop loop;
  final VoidCallback onStop;
  final bool compact, touch;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final what = loop.singleAyah
        ? 'Ayah ${loop.from}'
        : 'Ayahs ${loop.from}–${loop.to}';
    final play = loop.completed + 1;
    final count = loop.times == null
        ? 'play $play'
        : '${play.clamp(1, loop.times!)}/${loop.times}';
    final frame = BoxDecoration(
      color: sk.raised,
      borderRadius: SakinaShape.radius,
      border: Border.all(color: sk.brass),
    );
    if (compact) {
      return DecoratedBox(
        decoration: frame,
        child: PlayerButton(
          tooltip:
              'Repeating $what · $count. ${touch ? 'Tap' : 'Click'} to stop',
          icon: Icons.repeat_on_rounded,
          iconSize: 16,
          size: touch ? 44 : 30,
          active: true,
          onPressed: onStop,
        ),
      );
    }
    return Container(
      height: 32,
      padding: const EdgeInsets.only(left: SakinaShape.space2),
      decoration: frame,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.repeat_on_rounded, size: 16, color: sk.accentText),
          const SizedBox(width: SakinaShape.space1),
          Flexible(
            child: Text(
              '$what · $count',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: sk.text,
                fontSize: SakinaType.xs,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          PlayerButton(
            tooltip: 'Stop repeating',
            icon: Icons.close_rounded,
            iconSize: 16,
            size: 30,
            onPressed: onStop,
          ),
        ],
      ),
    );
  }
}
