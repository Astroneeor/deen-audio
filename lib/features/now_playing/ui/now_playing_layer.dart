import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../providers/now_playing_providers.dart';
import 'now_playing_view.dart';

/// Lays the now-playing view over [child] (the content area) while it is
/// open, with the Sakina fade + settle. The player bar stays usable below.
/// Navigating to another screen closes it; so does choosing the current
/// tab again or a search result (see `showScreen`).
class NowPlayingLayer extends ConsumerStatefulWidget {
  const NowPlayingLayer({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<NowPlayingLayer> createState() => _NowPlayingLayerState();
}

class _NowPlayingLayerState extends ConsumerState<NowPlayingLayer> {
  String? _path;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final path = GoRouterState.of(context).uri.path;
    if (_path != null && path != _path) {
      // Not during build: close after this frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(nowPlayingOpenProvider.notifier).state = false;
      });
    }
    _path = path;
  }

  @override
  Widget build(BuildContext context) {
    final open = ref.watch(nowPlayingOpenProvider);
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(excluding: open, child: widget.child),
        AnimatedSwitcher(
          duration: SakinaShape.settle,
          reverseDuration: SakinaShape.fade,
          switchInCurve: SakinaShape.ease,
          switchOutCurve: SakinaShape.ease,
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.015),
                end: Offset.zero,
              ).animate(a),
              child: child,
            ),
          ),
          child: open
              ? const BlockSemantics(child: NowPlayingView())
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// Makes the player bar's track info open (and close) the now-playing view:
/// clickable, focusable, with hover / focus / pressed states.
class NowPlayingOpener extends ConsumerWidget {
  const NowPlayingOpener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasTrack = ref.watch(currentTrackProvider).valueOrNull != null;
    final open = ref.watch(nowPlayingOpenProvider);
    if (!hasTrack && !open) return child;
    final sk = context.sk;
    final label = open ? 'Close now playing' : 'Open now playing';
    return Tooltip(
      message: label,
      waitDuration: const Duration(milliseconds: 600),
      child: Semantics(
        button: true,
        label: label,
        child: InkWell(
          onTap: () => ref.read(nowPlayingOpenProvider.notifier).state = !open,
          borderRadius: SakinaShape.radius,
          hoverColor: sk.raised,
          focusColor: sk.focusRing.withValues(alpha: 0.18),
          highlightColor: sk.raised,
          child: Padding(
            padding: const EdgeInsets.all(SakinaShape.space1),
            child: child,
          ),
        ),
      ),
    );
  }
}
