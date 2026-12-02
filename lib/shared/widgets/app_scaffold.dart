import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/theme/sakina_tokens.dart';
import '../../features/library/ui/player_bar.dart';
import '../../features/now_playing/ui/now_playing_layer.dart';
import '../../features/quran/ui/search/open_quran_search.dart';
import 'playback_shortcut_scope.dart';
import 'sidebar.dart';
import 'sidebar_shortcuts.dart';

/// Shell widget wrapping every screen:
///   Sidebar | main content
///   ──────────────────────
///   Persistent PlayerBar
///
/// Also wires the global keyboard shortcuts (see [PlaybackShortcutScope] for
/// when they are suppressed):
///   Space      → play / pause
///   ← / →      → seek ±10 s
///   N           → next track
///   S           → toggle shuffle
///   Ctrl+F / K  → Quran search (see [QuranSearchShortcuts])
///   Ctrl+B      → collapse / expand the sidebar (see [SidebarShortcuts])
class AppScaffold extends ConsumerWidget {
  final Widget child;

  const AppScaffold({super.key, required this.child});

  void _onShortcut(WidgetRef ref, PlaybackShortcut shortcut) {
    final svc = ref.read(audioPlayerServiceProvider);
    final position = ref.read(positionProvider).valueOrNull ?? Duration.zero;

    switch (shortcut) {
      case PlaybackShortcut.togglePlay:
        final playing =
            ref.read(playbackStateProvider).valueOrNull?.playing ?? false;
        playing ? svc.pause() : svc.resume();
      case PlaybackShortcut.seekForward:
        svc.seek(position + const Duration(seconds: 10));
      case PlaybackShortcut.seekBackward:
        final target = position - const Duration(seconds: 10);
        svc.seek(target.isNegative ? Duration.zero : target);
      case PlaybackShortcut.next:
        svc.skipNext();
      case PlaybackShortcut.toggleShuffle:
        final shuffled =
            ref.read(queueStateProvider).valueOrNull?.shuffleEnabled ?? false;
        svc.setShuffleEnabled(!shuffled);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SidebarShortcuts(
      child: QuranSearchShortcuts(
        child: PlaybackShortcutScope(
          onShortcut: (shortcut) => _onShortcut(ref, shortcut),
          child: Scaffold(
            backgroundColor: context.sk.bg,
            body: Column(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Sidebar(),
                      VerticalDivider(width: 1, color: context.sk.rule),
                      Expanded(child: NowPlayingLayer(child: child)),
                    ],
                  ),
                ),
                const PlayerBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
