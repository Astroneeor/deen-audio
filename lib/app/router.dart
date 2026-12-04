import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../features/account/ui/account_page.dart';
import '../features/adhkar/ui/adhkar_screen.dart';
import '../features/downloads/ui/downloads_screen.dart';
import '../features/hadith/ui/hadith_screen.dart';
import '../features/home/ui/home_screen.dart';
import '../features/library/ui/library_screen.dart';
import '../features/playlists/ui/playlists_screen.dart';
import '../features/prayer/ui/prayer_screen.dart';
import '../features/quran/ui/quran_screen.dart';
import '../features/settings/ui/settings_screen.dart';
import '../shared/widgets/app_scaffold.dart';
import '../shared/widgets/compact/more_page.dart';
import 'branch_transition_stack.dart';
import 'routes.dart';

export 'routes.dart';

/// Each tab: its path and its screen. One shell branch per entry, so every
/// tab keeps its own state while another is shown.
final appTabs = <String, Widget Function()>{
  AppRoutes.home: () => const HomeScreen(),
  AppRoutes.library: () => const LibraryScreen(),
  AppRoutes.playlists: () => const PlaylistsScreen(),
  AppRoutes.quran: () => const QuranScreen(),
  AppRoutes.hadith: () => const HadithScreen(),
  AppRoutes.adhkar: () => const AdhkarScreen(),
  AppRoutes.prayer: () => const PrayerScreen(),
  AppRoutes.downloads: () => const DownloadsScreen(),
  AppRoutes.settings: () => const SettingsScreen(),
  // Reached from the compact layout's bottom navigation only.
  AppRoutes.more: () => const MorePage(),
  AppRoutes.account: () => const AccountPage(),
};

/// The app's route tree: a stateful shell (sidebar, player bar, queue
/// panel; or the compact shell in a narrow window) around one branch per tab; switching tabs fades between them
/// (see [BranchTransitionStack]). [tabs] lets tests add or replace screens.
GoRouter createAppRouter({
  String initialLocation = AppRoutes.landing,
  Map<String, Widget Function()>? tabs,
}) {
  final all = tabs ?? appTabs;
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      StatefulShellRoute(
        builder: (context, state, shell) => AppScaffold(child: shell),
        navigatorContainerBuilder: (context, shell, children) =>
            BranchTransitionStack(
              index: shell.currentIndex,
              children: children,
            ),
        branches: [
          for (final e in all.entries)
            StatefulShellBranch(routes: [_tab(e.key, e.value)]),
        ],
      ),
    ],
  );
}

/// The route of one tab. A tab in [AppRoutes.withPages] also has
/// `<tab>/:page` under it. The screen is the same widget at both (it shows
/// the page its state names, see `RouteMirror`), so the pages themselves
/// are empty: they exist for the URL and for back to pop.
RouteBase _tab(String path, Widget Function() screen) {
  if (!AppRoutes.withPages.contains(path)) {
    return GoRoute(
      path: path,
      pageBuilder: (context, state) => NoTransitionPage(child: screen()),
    );
  }
  Page<void> empty(BuildContext context, GoRouterState state) =>
      const NoTransitionPage(child: SizedBox.shrink());
  return ShellRoute(
    pageBuilder: (context, state, pages) => NoTransitionPage(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Built so that back has a page to pop; never seen or focused.
          Offstage(child: ExcludeFocus(child: pages)),
          screen(),
        ],
      ),
    ),
    routes: [
      GoRoute(
        path: path,
        pageBuilder: empty,
        routes: [GoRoute(path: ':page', pageBuilder: empty)],
      ),
    ],
  );
}

/// The app's router.
final router = createAppRouter();
