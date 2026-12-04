import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/desktop/desktop_providers.dart';
import '../../core/theme/sakina_tokens.dart';
import '../../core/theme/sakina_ornament.dart';
import '../../features/quran/ui/search/open_quran_search.dart';
import 'shell_layers.dart';
import 'star_specks.dart';
import 'sidebar_mini_player.dart';
import 'sidebar_parts.dart';

class _NavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.route,
  });
}

const _navItems = [
  _NavItem(
    label: 'Home',
    icon: Icons.home_outlined,
    activeIcon: Icons.home,
    route: AppRoutes.home,
  ),
  _NavItem(
    label: 'Library',
    icon: Icons.library_music_outlined,
    activeIcon: Icons.library_music,
    route: AppRoutes.library,
  ),
  _NavItem(
    label: 'Playlists',
    icon: Icons.queue_music_outlined,
    activeIcon: Icons.queue_music,
    route: AppRoutes.playlists,
  ),
  _NavItem(
    label: 'Quran',
    icon: Icons.menu_book_outlined,
    activeIcon: Icons.menu_book,
    route: AppRoutes.quran,
  ),
  _NavItem(
    label: 'Hadith',
    icon: Icons.auto_stories_outlined,
    activeIcon: Icons.auto_stories,
    route: AppRoutes.hadith,
  ),
  _NavItem(
    label: 'Adhkar',
    icon: Icons.auto_awesome_outlined,
    activeIcon: Icons.auto_awesome,
    route: AppRoutes.adhkar,
  ),
  _NavItem(
    label: 'Prayer',
    icon: Icons.mosque_outlined,
    activeIcon: Icons.mosque,
    route: AppRoutes.prayer,
  ),
  _NavItem(
    label: 'Downloads',
    icon: Icons.download_outlined,
    activeIcon: Icons.download,
    route: AppRoutes.downloads,
  ),
];

/// Left navigation sidebar on the Sakina surface tone: 220 px with labels,
/// or a 72 px icon rail (with tooltips and the mini player) when collapsed
/// (Ctrl+B or the header button). The width change is animated and the
/// choice persisted.
class Sidebar extends ConsumerWidget {
  const Sidebar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collapsed = ref.watch(sidebarCollapsedProvider);
    return AnimatedContainer(
      duration: SakinaShape.settle,
      curve: SakinaShape.ease,
      width: collapsed ? sidebarRailWidth : sidebarExpandedWidth,
      color: context.sk.surface,
      child: LayoutBuilder(
        builder: (context, box) =>
            _SidebarBody(rail: box.maxWidth < sidebarRailBreakpoint),
      ),
    );
  }
}

class _SidebarBody extends StatelessWidget {
  const _SidebarBody({required this.rail});

  final bool rail;

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    return ClipRect(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // A few star specks over the wordmark (Appearance can turn off).
          StarSpecks(seed: 11, density: 3, child: SidebarHeader(rail: rail)),
          const SakinaBand(),
          const SizedBox(height: SakinaShape.space2),
          // In a short window the labelled entries tighten so that all of
          // them stay in view (at the minimum window height the last ones
          // were below the fold). If even that is not enough, and in the
          // rail, the list scrolls.
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final roomy = (_navItems.length + 1) * 44 + 8;
                final dense = !rail && box.maxHeight < roomy;
                return ListView(
                  padding: const EdgeInsets.only(top: 8),
                  children: [
                    if (rail) ...[
                      const Center(child: SidebarToggleButton()),
                      const SizedBox(height: SakinaShape.space1),
                      const RailSearchButton(),
                    ] else
                      QuranSearchButton(dense: dense),
                    for (final item in _navItems)
                      _SidebarItem(
                        item: item,
                        isActive: location.startsWith(item.route),
                        rail: rail,
                        dense: dense,
                      ),
                  ],
                );
              },
            ),
          ),
          if (rail) const SidebarMiniPlayer(),
          Divider(height: 1, color: context.sk.rule),
          SidebarSettingsButton(rail: rail),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final _NavItem item;
  final bool isActive;
  final bool rail;

  /// Less padding, for a short window.
  final bool dense;

  const _SidebarItem({
    required this.item,
    required this.isActive,
    this.rail = false,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? context.sk.brassText : context.sk.textMuted;
    if (rail) {
      return RailIconButton(
        tooltip: item.label,
        icon: isActive ? item.activeIcon : item.icon,
        color: color,
        active: isActive,
        onTap: () => showScreen(context, item.route),
      );
    }
    return InkWell(
      onTap: () => showScreen(context, item.route),
      borderRadius: SakinaShape.radius,
      child: AnimatedContainer(
        duration: SakinaShape.fade,
        curve: SakinaShape.ease,
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: dense ? 5 : 10),
        decoration: BoxDecoration(
          color: isActive ? context.sk.raised : Colors.transparent,
          borderRadius: SakinaShape.radius,
          // The 4 px brass edge marks the current place, as Sakina marks the
          // current prayer period.
          border: Border(
            left: BorderSide(
              color: isActive ? context.sk.brass : Colors.transparent,
              width: 4,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(
              isActive ? item.activeIcon : item.icon,
              size: 18,
              color: color,
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 14,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
