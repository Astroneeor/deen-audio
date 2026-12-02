import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/audio/audio_player_service.dart';
import '../../../../core/models/track.dart';
import '../../../../core/theme/sakina_tokens.dart';
import 'queue_panel_host.dart';
import 'queue_row.dart';

/// The play queue: what is playing now and what comes next. Up-next rows
/// can be dragged to reorder, removed, or clicked to play at once; each row
/// also has a context menu (play now, move up/down, remove) so all of it
/// works from the keyboard.
class QueuePanel extends ConsumerWidget {
  const QueuePanel({super.key});

  static const double width = 320;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(queueStateProvider).valueOrNull;
    final queue = state?.queue ?? const <Track>[];
    final current = queue.isEmpty ? null : state!.currentIndex;
    final svc = ref.read(audioPlayerServiceProvider);
    final sk = context.sk;
    final upFrom = (current ?? -1) + 1;
    final upcoming = queue.length - upFrom;

    return Container(
      color: sk.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: sk.rule)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 18, 8, 10),
            child: Row(
              children: [
                Expanded(child: Text('Queue', style: context.display(20))),
                IconButton(
                  tooltip: 'Close queue',
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () =>
                      ref.read(queuePanelOpenProvider.notifier).state = false,
                ),
              ],
            ),
          ),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: sk.rule)),
              ),
              child: current == null
                  ? const _Empty()
                  : CustomScrollView(
                      slivers: [
                        const _Label('Now playing'),
                        SliverToBoxAdapter(
                          child: QueueRow(
                            track: queue[current],
                            isCurrent: true,
                            onTap: null,
                          ),
                        ),
                        _Label(
                          upcoming == 0
                              ? 'Nothing next'
                              : 'Next up · $upcoming',
                        ),
                        SliverReorderableList(
                          itemCount: upcoming,
                          proxyDecorator: (child, _, __) =>
                              Material(color: sk.raised, child: child),
                          onReorder: (from, to) {
                            if (to > from) to -= 1;
                            svc.moveInQueue(upFrom + from, upFrom + to);
                          },
                          itemBuilder: (context, i) {
                            final at = upFrom + i;
                            return QueueRow(
                              key: queueRowKey(queue, at),
                              track: queue[at],
                              dragIndex: i,
                              onTap: () => svc.skipToIndex(at),
                              onRemove: () => svc.removeFromQueue(at),
                              onMoveUp: i == 0
                                  ? null
                                  : () => svc.moveInQueue(at, at - 1),
                              onMoveDown: i == upcoming - 1
                                  ? null
                                  : () => svc.moveInQueue(at, at + 1),
                            );
                          },
                        ),
                        const SliverToBoxAdapter(
                          child: SizedBox(height: SakinaShape.space5),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A key that stays with a queue entry while it moves: the track object,
/// plus which repeat of it this is (the same track can be queued twice).
Key queueRowKey(List<Track> queue, int index) {
  final t = queue[index];
  var repeat = 0;
  for (var i = 0; i < index; i++) {
    if (identical(queue[i], t)) repeat++;
  }
  return ValueKey((identityHashCode(t), repeat));
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            fontSize: SakinaType.xs - 1,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w600,
            color: context.sk.textMuted,
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(SakinaShape.space5),
      child: Column(
        children: [
          const SizedBox(height: SakinaShape.space6),
          Icon(Icons.queue_music_outlined, size: 36, color: context.sk.brass),
          const SizedBox(height: SakinaShape.space3),
          Text('Nothing queued', style: context.display(18)),
          const SizedBox(height: SakinaShape.space2),
          Text(
            'Play something, or choose "Add to queue" from a track\'s menu.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.sk.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
