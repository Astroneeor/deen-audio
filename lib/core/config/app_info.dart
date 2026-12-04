/// Facts about this build that the app shows or links to.
class AppInfo {
  AppInfo._();

  /// The app's version. Kept by hand next to `version:` in pubspec.yaml;
  /// `test/app_info_test.dart` fails when the two differ, so a release
  /// cannot ship with a stale number here.
  static const version = '0.1.0';

  /// A build made for an app store (`--dart-define=DEEN_STORE_BUILD=true`):
  /// the store delivers updates, so the app never looks for them itself.
  static const storeBuild = bool.fromEnvironment('DEEN_STORE_BUILD');

  /// Where releases are published.
  static const releasesPage =
      'https://github.com/Astroneeor/deen-audio/releases';

  /// The newest published release, as JSON (`tag_name`).
  static const latestReleaseApi =
      'https://api.github.com/repos/Astroneeor/deen-audio/releases/latest';

  /// Where feedback and problem reports go.
  static const feedbackPage = 'https://github.com/Astroneeor/deen-audio/issues';
}
