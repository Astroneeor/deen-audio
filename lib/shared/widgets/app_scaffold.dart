import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/theme/sakina_tokens.dart';
import '../../features/library/ui/player_bar.dart';
import '../../features/quran/ui/search/open_quran_search.dart';
import 'playback_shortcut_actions.dart';
import 'playback_shortcut_scope.dart';
import 'sidebar.dart';

/// Shell widget wrapping every screen:
///   Sidebar | main content
///   ──────────────────────
///   Persistent PlayerBar
///
/// Also wires the global keyboard shortcuts (listed in
/// [playbackShortcutHelp], shown with "?"; see [PlaybackShortcutScope] for
/// when they are suppressed) and Ctrl+F / K for Quran search (see
/// [QuranSearchShortcuts]).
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
    return QuranSearchShortcuts(child: PlaybackShortcutScope(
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
                  Expanded(child: child),
                ],
              ),
            ),
            const PlayerBar(),
          ],
        ),
      ),
    ));
  }
}
