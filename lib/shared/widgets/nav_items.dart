import 'package:flutter/material.dart';

import '../../app/routes.dart';

/// One place the user can go: its label, icons and route. Shared by the
/// sidebar (desktop) and the bottom navigation and More page (compact).
@immutable
class NavItem {
  const NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;

  /// Whether [location] (a route path) is this place.
  bool matches(String location) => location.startsWith(route);

  static const home = NavItem(
    label: 'Home',
    icon: Icons.home_outlined,
    activeIcon: Icons.home,
    route: AppRoutes.home,
  );
  static const library = NavItem(
    label: 'Library',
    icon: Icons.library_music_outlined,
    activeIcon: Icons.library_music,
    route: AppRoutes.library,
  );
  static const playlists = NavItem(
    label: 'Playlists',
    icon: Icons.queue_music_outlined,
    activeIcon: Icons.queue_music,
    route: AppRoutes.playlists,
  );
  static const quran = NavItem(
    label: 'Quran',
    icon: Icons.menu_book_outlined,
    activeIcon: Icons.menu_book,
    route: AppRoutes.quran,
  );
  static const hadith = NavItem(
    label: 'Hadith',
    icon: Icons.auto_stories_outlined,
    activeIcon: Icons.auto_stories,
    route: AppRoutes.hadith,
  );
  static const adhkar = NavItem(
    label: 'Adhkar',
    icon: Icons.auto_awesome_outlined,
    activeIcon: Icons.auto_awesome,
    route: AppRoutes.adhkar,
  );
  static const prayer = NavItem(
    label: 'Prayer',
    icon: Icons.mosque_outlined,
    activeIcon: Icons.mosque,
    route: AppRoutes.prayer,
  );
  static const downloads = NavItem(
    label: 'Downloads',
    icon: Icons.download_outlined,
    activeIcon: Icons.download,
    route: AppRoutes.downloads,
  );
  static const settings = NavItem(
    label: 'Settings',
    icon: Icons.settings_outlined,
    activeIcon: Icons.settings,
    route: AppRoutes.settings,
  );
  static const account = NavItem(
    label: 'Account',
    icon: Icons.person_outline,
    activeIcon: Icons.person,
    route: AppRoutes.account,
  );
  static const more = NavItem(
    label: 'More',
    icon: Icons.more_horiz,
    activeIcon: Icons.more_horiz,
    route: AppRoutes.more,
  );

  /// The sidebar's entries, in order (Settings sits apart at its foot).
  static const sidebar = [
    home,
    library,
    playlists,
    quran,
    hadith,
    adhkar,
    prayer,
    downloads,
  ];

  /// The bottom navigation: what a phone user opens daily, then More.
  static const bottomBar = [home, quran, adhkar, prayer, more];

  /// What the More page lists.
  static const morePage = [
    library,
    hadith,
    playlists,
    downloads,
    settings,
    account,
  ];

  /// Every place, for looking one up by route.
  static const all = [...sidebar, settings, account, more];

  /// The place at [location], or null.
  static NavItem? at(String location) {
    for (final item in all) {
      if (item.matches(location)) return item;
    }
    return null;
  }
}
