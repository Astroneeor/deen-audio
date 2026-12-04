import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../features/quran/ui/search/open_quran_search.dart';
import '../nav_items.dart';
import '../shell_layers.dart';
import 'compact_bar_override.dart';
import 'compact_mini_player.dart';
import 'compact_nav_bar.dart';
import 'compact_queue_sheet.dart';
import 'compact_top_bar.dart';

/// The shell of the compact (phone) layout, top to bottom:
///
///   top bar (title, back, search)
///   the screen
///   mini player
///   bottom navigation
///
/// Now playing opens over all of it (full screen), and the queue is a
/// bottom sheet. The bars take the notch and home-indicator padding, so the
/// screen between them is told there is none left to avoid.
class CompactShell extends StatelessWidget {
  const CompactShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CompactQueueSheetHost(
      child: ShellLayers(
        compact: true,
        child: SafeArea(
          top: false,
          bottom: false,
          child: Column(
            children: [
              const CompactShellBar(),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  removeBottom: true,
                  removeLeft: true,
                  removeRight: true,
                  child: child,
                ),
              ),
              const CompactMiniPlayer(),
              const CompactNavBar(),
            ],
          ),
        ),
      ),
    );
  }
}

/// The top bar of the current tab: its name, a back button to More for the
/// places listed there, and search; or what the screen asked for through
/// `CompactTopBarOverride`.
class CompactShellBar extends ConsumerWidget {
  const CompactShellBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.path;
    final item = NavItem.at(location);
    final spec = ref.watch(compactBarOverrideProvider(item?.route ?? location));
    final underMore = NavItem.morePage.any((i) => i.matches(location));
    return CompactTopBar(
      title: spec?.title ?? item?.label ?? 'Deen Audio',
      titleWidget: spec?.titleWidget,
      onBack:
          spec?.onBack ??
          (underMore ? () => showScreen(context, AppRoutes.more) : null),
      actions: [
        ...?spec?.actions,
        if (spec?.search ?? true) const CompactSearchAction(),
      ],
    );
  }
}

/// The search button of the compact top bar: opens the search full screen.
class CompactSearchAction extends StatelessWidget {
  const CompactSearchAction({super.key});

  @override
  Widget build(BuildContext context) {
    return CompactIconButton(
      tooltip: 'Search',
      icon: Icons.search,
      onPressed: () => showQuranSearch(context),
    );
  }
}
