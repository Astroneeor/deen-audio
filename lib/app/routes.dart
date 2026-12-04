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

  /// The tabs that have pages under them, `<tab>/<page>`: an open surah
  /// (`/quran/2`, with an optional `?ayah=255`), `/quran/bookmarks`,
  /// `/quran/progress`, a playlist, an adhkar chapter, how deep the hadith
  /// browser is. Each of these screens keeps its URL and its state in step
  /// with a `RouteMirror`, so browser back and the system back gesture
  /// return to the list.
  static const withPages = {quran, hadith, playlists, adhkar};

  /// The page [page] under the tab at [tab].
  static String pageOf(String tab, Object page) =>
      '$tab/${Uri.encodeComponent('$page')}';

  /// The Quran reader at [surah], scrolled to [ayah] when given.
  static String surah(int surah, {int? ayah}) =>
      '$quran/$surah${ayah == null ? '' : '?ayah=$ayah'}';
}
