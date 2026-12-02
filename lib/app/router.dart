import 'package:go_router/go_router.dart';

import '../features/adhkar/ui/adhkar_screen.dart';
import '../features/downloads/ui/downloads_screen.dart';
import '../features/hadith/ui/hadith_screen.dart';
import '../features/library/ui/library_screen.dart';
import '../features/prayer/ui/prayer_screen.dart';
import '../features/quran/ui/quran_screen.dart';
import '../features/settings/ui/settings_screen.dart';
import '../shared/widgets/app_scaffold.dart';

/// Route path constants
class AppRoutes {
  AppRoutes._();

  static const String quran = '/quran';
  static const String library = '/library';
  static const String adhkar = '/adhkar';
  static const String hadith = '/hadith';
  static const String prayer = '/prayer';
  static const String downloads = '/downloads';
  static const String settings = '/settings';
}

final router = GoRouter(
  initialLocation: AppRoutes.library,
  routes: [
    ShellRoute(
      builder: (context, state, child) => AppScaffold(child: child),
      routes: [
        GoRoute(
          path: AppRoutes.quran,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: QuranScreen()),
        ),
        GoRoute(
          path: AppRoutes.library,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: LibraryScreen()),
        ),
        GoRoute(
          path: AppRoutes.adhkar,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: AdhkarScreen()),
        ),
        GoRoute(
          path: AppRoutes.hadith,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: HadithScreen()),
        ),
        GoRoute(
          path: AppRoutes.prayer,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: PrayerScreen()),
        ),
        GoRoute(
          path: AppRoutes.downloads,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: DownloadsScreen()),
        ),
        GoRoute(
          path: AppRoutes.settings,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: SettingsScreen()),
        ),
      ],
    ),
  ],
);
