import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/platform/platform_capabilities.dart';
import '../../core/theme/sakina_tokens.dart';
import '../../features/library/ui/player_bar.dart';
import '../../features/quran/ui/search/open_quran_search.dart';
import '../layout/compact_layout.dart';
import 'compact/compact_shell.dart';
import 'playback_shortcut_actions.dart';
import 'playback_shortcut_scope.dart';
import 'shell_layers.dart';
import 'sidebar.dart';
import 'sidebar_shortcuts.dart';

/// Shell widget wrapping every screen. In a window 600 px wide or more:
///   Sidebar | main content
///   ──────────────────────
///   Persistent PlayerBar
///
/// The main content is layered by [ShellLayers]: the screen, the
/// now-playing view over it, and the queue panel on top.
///
/// In a narrower window (a phone; see `compact_layout.dart` for the one
/// breakpoint) it is the [CompactShell] instead: top bar, the screen, mini
/// player, bottom navigation. The screen keeps its state when the window
/// crosses the breakpoint.
///
/// Also wires the global keyboard shortcuts (listed in
/// [playbackShortcutHelp], shown with "?"; see [PlaybackShortcutScope] for
/// when they are suppressed), Ctrl+F / K for Quran search (see
/// [QuranSearchShortcuts]) and Ctrl+B to collapse / expand the sidebar (see
/// [SidebarShortcuts]).
class AppScaffold extends ConsumerStatefulWidget {
  final Widget child;

  const AppScaffold({super.key, required this.child});

  @override
  ConsumerState<AppScaffold> createState() => _AppScaffoldState();
}

class _AppScaffoldState extends ConsumerState<AppScaffold> {
  /// Keeps the tabs' state when the layout changes around them.
  final _contentKey = GlobalKey(debugLabel: 'shell content');

  void _onShortcut(PlaybackShortcut shortcut) {
    if (shortcut == PlaybackShortcut.showHelp) {
      // The cheat sheet is for a keyboard and a desktop-sized window.
      final keyboard = ref.read(platformCapabilitiesProvider);
      if (keyboard.hasKeyboardShortcuts && !context.isCompact) {
        showPlaybackShortcutsSheet(context);
      }
      return;
    }
    PlaybackShortcutActions(ref.read(audioPlayerServiceProvider)).run(shortcut);
  }

  @override
  Widget build(BuildContext context) {
    final content = KeyedSubtree(key: _contentKey, child: widget.child);
    return SidebarShortcuts(
      child: QuranSearchShortcuts(
        child: PlaybackShortcutScope(
          onShortcut: _onShortcut,
          child: Scaffold(
            backgroundColor: context.sk.bg,
            body: context.isCompact
                ? CompactShell(child: content)
                : SafeArea(
                    child: Column(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              const Sidebar(),
                              VerticalDivider(width: 1, color: context.sk.rule),
                              Expanded(child: ShellLayers(child: content)),
                            ],
                          ),
                        ),
                        const PlayerBar(),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
