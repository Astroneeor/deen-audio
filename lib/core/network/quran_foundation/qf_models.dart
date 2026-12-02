/// Quran Foundation Content Sync resource groups this app stores.
enum QfGroup {
  translations('translations', '/api/v4/resources/translations'),
  tafsirs('tafsirs', '/api/v4/resources/tafsirs'),
  wordByWord(
    'word_by_word_translations',
    '/api/v4/resources/word_by_word_translations',
  ),

  /// Only used for where each word sits (word-by-word needs it).
  quranCore('quran_core', null);

  const QfGroup(this.name, this.listPath);

  /// The group's name in Content Sync (`resources=<name>:<id>`).
  final String name;

  /// The endpoint listing the group's resources (null: singleton).
  final String? listPath;

  /// The JSON key of the list in the list endpoint's answer.
  String get listKey => name;

  static QfGroup? byName(String name) =>
      values.where((g) => g.name == name).firstOrNull;
}

/// One downloadable resource (a translation, tafsir or word-by-word set).
class QfResource {
  const QfResource({
    required this.group,
    required this.id,
    required this.name,
    this.authorName,
    this.languageName,
    this.slug,
  });

  final QfGroup group;
  final int id;
  final String name;
  final String? authorName;
  final String? languageName;
  final String? slug;

  /// `<group>:<id>`, the Content Sync `resources` filter for it.
  String get filter => '${group.name}:$id';

  /// The content pack id it is installed under.
  String get packId => 'qf-${group.name}-$id';

  factory QfResource.fromJson(QfGroup group, Map<String, dynamic> j) =>
      QfResource(
        group: group,
        id: (j['id'] as num).toInt(),
        name: '${j['name'] ?? j['slug'] ?? j['id']}',
        authorName: j['author_name'] as String?,
        languageName: j['language_name'] as String?,
        slug: j['slug'] as String?,
      );
}

/// One Content Sync change (`sync.mutations[]`).
class QfMutation {
  const QfMutation({
    required this.sequence,
    required this.type,
    required this.group,
    required this.resourceId,
    this.recordType,
    this.recordKey,
    this.data,
    this.snapshotUrl,
  });

  final int sequence;

  /// RESOURCE_CREATE | RESOURCE_UPDATE | RESOURCE_INVALIDATE |
  /// RESOURCE_DELETE | ROW_CREATE | ROW_UPDATE | ROW_DELETE.
  final String type;
  final String group;
  final int resourceId;
  final String? recordType;
  final String? recordKey;
  final Map<String, dynamic>? data;
  final String? snapshotUrl;

  factory QfMutation.fromJson(Map<String, dynamic> j) => QfMutation(
    sequence: (j['sequence'] as num?)?.toInt() ?? 0,
    type: j['type'] as String,
    group: j['resource_group'] as String,
    resourceId: (j['resource_id'] as num).toInt(),
    recordType: j['record_type'] as String?,
    recordKey: j['record_key']?.toString(),
    data: j['data'] as Map<String, dynamic>?,
    snapshotUrl: j['snapshot_url'] as String?,
  );
}

/// One page of `/resources/sync`.
class QfSyncPage {
  const QfSyncPage({
    required this.mutations,
    required this.hasMore,
    this.nextPageUrl,
    this.nextSyncToken,
  });

  final List<QfMutation> mutations;
  final bool hasMore;
  final String? nextPageUrl;

  /// Only on the final page.
  final String? nextSyncToken;

  factory QfSyncPage.fromJson(Map<String, dynamic> root) {
    final s = (root['sync'] as Map<String, dynamic>?) ?? root;
    return QfSyncPage(
      mutations: [
        for (final m in (s['mutations'] as List?) ?? const [])
          QfMutation.fromJson(m as Map<String, dynamic>),
      ]..sort((a, b) => a.sequence.compareTo(b.sequence)),
      hasMore: s['has_more'] == true,
      nextPageUrl: s['next_page_url'] as String?,
      nextSyncToken: s['next_sync_token'] as String?,
    );
  }
}

/// A failed API call, with the API's error `type` when it gave one (e.g.
/// `resync_required`).
class QfApiException implements Exception {
  const QfApiException(this.status, this.type, this.message);

  final int status;
  final String? type;
  final String message;

  bool get resyncRequired => type == 'resync_required';

  @override
  String toString() =>
      'Quran Foundation API: HTTP $status ${type ?? ''} $message';
}
