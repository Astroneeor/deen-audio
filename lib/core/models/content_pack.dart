/// A downloaded content pack as installed on this device (a
/// `content_packs` row): what it is, which version, and the credit owed.
class InstalledPack {
  const InstalledPack({
    required this.id,
    required this.kind,
    required this.title,
    required this.version,
    required this.attribution,
    required this.sourceUrl,
    required this.installedAt,
    this.language,
    this.updateCheckUrl,
    this.checkedAt,
    this.latestVersion,
    this.syncToken,
  });

  final String id;

  /// `PackKind` name.
  final String kind;
  final String title;
  final String? language;
  final String version;
  final String attribution;
  final String sourceUrl;
  final String? updateCheckUrl;

  /// UTC.
  final DateTime installedAt;

  /// Last update check or sync (UTC).
  final DateTime? checkedAt;

  /// Newer version reported by the last update check.
  final String? latestVersion;

  /// Quran Foundation Content Sync checkpoint.
  final String? syncToken;

  bool get hasUpdate => latestVersion != null && latestVersion != version;

  /// "HadeethEnc.com · v1.25.0": the on-screen credit.
  String get credit => '$attribution · v$version';
}
