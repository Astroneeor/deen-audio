import 'package:flutter/material.dart';

import '../../../../core/models/track.dart';
import '../../../../core/theme/sakina_tokens.dart';
import '../../../../shared/widgets/context_menu.dart';

/// One queue entry: title and artist, a drag handle and a remove button for
/// up-next rows, and a menu (right-click / Shift+F10) with the same actions.
class QueueRow extends StatelessWidget {
  const QueueRow({
    super.key,
    required this.track,
    required this.onTap,
    this.isCurrent = false,
    this.dragIndex,
    this.onRemove,
    this.onMoveUp,
    this.onMoveDown,
  });

  final Track track;
  final bool isCurrent;

  /// Index within the reorderable list; null for the now-playing row.
  final int? dragIndex;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final row = Material(
      color: isCurrent ? sk.raised : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 56,
          padding: const EdgeInsets.only(left: 16, right: 4),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: isCurrent ? sk.brass : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Row(
            children: [
              if (isCurrent)
                Icon(Icons.graphic_eq, size: 16, color: sk.nowMark)
              else
                Icon(Icons.music_note_outlined, size: 16, color: sk.textMuted),
              const SizedBox(width: SakinaShape.space3),
              Expanded(child: _titles(context)),
              if (onRemove != null)
                IconButton(
                  tooltip: 'Remove from queue',
                  icon: const Icon(Icons.close_rounded, size: 16),
                  color: sk.textMuted,
                  onPressed: onRemove,
                ),
              if (dragIndex != null)
                ReorderableDragStartListener(
                  index: dragIndex!,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.grab,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        Icons.drag_indicator_rounded,
                        size: 18,
                        color: sk.textMuted,
                        semanticLabel: 'Drag to reorder',
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (isCurrent) return row;
    return ContextMenuRegion(
      actions: () => [
        ContextMenuAction(
          label: 'Play now',
          icon: Icons.play_arrow_rounded,
          onSelected: onTap,
        ),
        ContextMenuAction(
          label: 'Move up',
          icon: Icons.arrow_upward_rounded,
          onSelected: onMoveUp,
        ),
        ContextMenuAction(
          label: 'Move down',
          icon: Icons.arrow_downward_rounded,
          onSelected: onMoveDown,
        ),
        ContextMenuAction(
          label: 'Remove from queue',
          icon: Icons.close_rounded,
          dividerBefore: true,
          onSelected: onRemove,
        ),
      ],
      child: row,
    );
  }

  Widget _titles(BuildContext context) {
    final sk = context.sk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          track.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
            color: isCurrent ? sk.brassText : sk.text,
          ),
        ),
        if (track.artist != null)
          Text(
            track.artist!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: sk.textMuted),
          ),
      ],
    );
  }
}
