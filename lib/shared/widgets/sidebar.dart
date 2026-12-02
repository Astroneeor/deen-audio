import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/theme/sakina_tokens.dart';
import '../../core/theme/sakina_ornament.dart';
import '../../features/quran/ui/search/open_quran_search.dart';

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

/// Left navigation sidebar — 220px wide, on the Sakina surface tone.
class Sidebar extends StatelessWidget {
  const Sidebar({super.key});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;

    return Container(
      width: 220,
      color: context.sk.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context),
          const SakinaBand(),
          const SizedBox(height: SakinaShape.space2),
          // Scrolls instead of overflowing when the window is very short.
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: 8),
              children: [
                const QuranSearchButton(),
                for (final item in _navItems)
                  _SidebarItem(
                    item: item,
                    isActive: location.startsWith(item.route),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: context.sk.rule),
          _buildSettingsButton(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Row(
        children: [
          const SakinaStar(size: 26),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              'Deen Audio',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.display(
                SakinaType.lg - 2,
                weight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsButton(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final isActive = location.startsWith(AppRoutes.settings);
    final color = isActive ? context.sk.brassText : context.sk.textMuted;
    return InkWell(
      onTap: () => context.go(AppRoutes.settings),
      child: AnimatedContainer(
        duration: SakinaShape.fade,
        curve: SakinaShape.ease,
        decoration: BoxDecoration(
          color: isActive ? context.sk.raised : Colors.transparent,
          border: Border(
            left: BorderSide(
              color: isActive ? context.sk.brass : Colors.transparent,
              width: 4,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.settings_outlined, size: 18, color: color),
              const SizedBox(width: 12),
              Text(
                'Settings',
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final _NavItem item;
  final bool isActive;

  const _SidebarItem({required this.item, required this.isActive});

  @override
  Widget build(BuildContext context) {
    final color = isActive ? context.sk.brassText : context.sk.textMuted;
    return InkWell(
      onTap: () => context.go(item.route),
      borderRadius: SakinaShape.radius,
      child: AnimatedContainer(
        duration: SakinaShape.fade,
        curve: SakinaShape.ease,
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
            Text(
              item.label,
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
