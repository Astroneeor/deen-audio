import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../features/adhkar/ui/adhkar_screen.dart';
import '../features/downloads/ui/downloads_screen.dart';
import '../features/hadith/ui/hadith_screen.dart';
import '../features/home/ui/home_screen.dart';
import '../features/library/ui/library_screen.dart';
import '../features/library/ui/queue/queue_panel_host.dart';
import '../features/playlists/ui/playlists_screen.dart';
import '../features/prayer/ui/prayer_screen.dart';
import '../features/quran/ui/quran_screen.dart';
import '../features/settings/ui/settings_screen.dart';
import '../shared/widgets/app_scaffold.dart';
import 'branch_transition_stack.dart';

/// Route path constants
class AppRoutes {
  AppRoutes._();

  static const String home = '/home';
  static const String quran = '/quran';
  static const String library = '/library';
  static const String playlists = '/playlists';
  static const String adhkar = '/adhkar';
  static const String hadith = '/hadith';
  static const String prayer = '/prayer';
  static const String downloads = '/downloads';
  static const String settings = '/settings';

  /// Where the app opens.
  static const String landing = home;
}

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
};

/// The app's route tree: a stateful shell (sidebar, player bar, queue
/// panel) around one branch per tab; switching tabs fades between them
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
        builder: (context, state, shell) =>
            AppScaffold(child: QueuePanelHost(child: shell)),
        navigatorContainerBuilder: (context, shell, children) =>
            BranchTransitionStack(
              index: shell.currentIndex,
              children: children,
            ),
        branches: [
          for (final e in all.entries)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: e.key,
                  pageBuilder: (context, state) =>
                      NoTransitionPage(child: e.value()),
                ),
              ],
            ),
        ],
      ),
    ],
  );
}

/// The app's router.
final router = createAppRouter();
