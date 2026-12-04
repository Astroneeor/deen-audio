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

  /// The compact layout's "More" page: the places that are not in the
  /// bottom navigation.
  static const String more = '/more';

  /// Account and sync on its own page (compact layout; the desktop layout
  /// has it inside Settings).
  static const String account = '/account';

  /// Where the app opens.
  static const String landing = home;
}
