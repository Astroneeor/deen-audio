import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/theme/sakina_tokens.dart';
import '../../features/library/ui/player_bar.dart';
import '../../features/quran/ui/search/open_quran_search.dart';
import 'playback_shortcut_actions.dart';
import 'playback_shortcut_scope.dart';
import 'shell_layers.dart';
import 'sidebar.dart';
import 'sidebar_shortcuts.dart';

/// Shell widget wrapping every screen:
///   Sidebar | main content
///   ──────────────────────
///   Persistent PlayerBar
///
/// The main content is layered by [ShellLayers]: the screen, the
/// now-playing view over it, and the queue panel on top.
///
/// Also wires the global keyboard shortcuts (listed in
/// [playbackShortcutHelp], shown with "?"; see [PlaybackShortcutScope] for
/// when they are suppressed), Ctrl+F / K for Quran search (see
/// [QuranSearchShortcuts]) and Ctrl+B to collapse / expand the sidebar (see
/// [SidebarShortcuts]).
class AppScaffold extends ConsumerWidget {
  final Widget child;

  const AppScaffold({super.key, required this.child});

  void _onShortcut(
    BuildContext context,
    WidgetRef ref,
    PlaybackShortcut shortcut,
  ) {
    if (shortcut == PlaybackShortcut.showHelp) {
      showPlaybackShortcutsSheet(context);
      return;
    }
    PlaybackShortcutActions(ref.read(audioPlayerServiceProvider)).run(shortcut);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SidebarShortcuts(
      child: QuranSearchShortcuts(
        child: PlaybackShortcutScope(
          onShortcut: (shortcut) => _onShortcut(context, ref, shortcut),
          child: Scaffold(
            backgroundColor: context.sk.bg,
            body: Column(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Sidebar(),
                      VerticalDivider(width: 1, color: context.sk.rule),
                      Expanded(child: ShellLayers(child: child)),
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
