import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/theme/sakina_tokens.dart';

/// One calm line above the player bar's controls saying why there is no
/// sound (a file or stream that would not open, a start the platform
/// refused). Takes no room when all is well; goes away by itself once
/// something plays.
class PlayerBarNotice extends ConsumerWidget {
  const PlayerBarNotice({
    super.key,
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 0),
  });

  /// Around the line, while it shows.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final message = ref.watch(
      playbackErrorProvider.select((e) => e.valueOrNull?.message()),
    );
    return AnimatedSize(
      duration: SakinaShape.settle,
      curve: SakinaShape.ease,
      alignment: Alignment.topCenter,
      child: message == null
          ? const SizedBox(width: double.infinity)
          : Semantics(
              liveRegion: true,
              child: Padding(
                padding: padding,
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 14,
                      color: context.sk.brassText,
                    ),
                    const SizedBox(width: SakinaShape.space2),
                    Expanded(
                      child: Text(
                        message,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: context.sk.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
