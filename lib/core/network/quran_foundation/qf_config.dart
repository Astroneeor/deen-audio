/// Where Quran Foundation (quran.com) API requests go and how they are
/// authorised.
///
/// Two set-ups:
/// * **Proxy** (`QF_PROXY_URL`): requests go to the owner's server, which
///   holds the client secret and adds `x-auth-token` / `x-client-id`. The
///   app sends no credentials. This is how release builds should run: the
///   secret must never ship in the binary.
/// * **Direct** (development): `QF_CLIENT_ID` and `QF_CLIENT_SECRET` from
///   `--dart-define`; the app gets OAuth2 client-credentials tokens itself.
///   Never commit them.
///
/// `QF_ENV=prelive` selects the pre-live environment (limited content);
/// `QF_SCOPE` overrides the token scope (default `content`; newer granular
/// apps use their granted scopes, e.g. `content.sync.read`).
class QfConfig {
  const QfConfig({
    required this.contentBase,
    this.tokenUrl,
    this.clientId,
    this.clientSecret,
    this.scope = 'content',
  });

  /// Base the API's `/api/v4/...` paths are appended to:
  /// `https://apis.quran.foundation/content` or the proxy's equivalent.
  final Uri contentBase;

  /// OAuth2 token endpoint; null when going through a proxy.
  final Uri? tokenUrl;
  final String? clientId;
  final String? clientSecret;
  final String scope;

  static final production = Uri.parse('https://apis.quran.foundation/content');
  static final prelive = Uri.parse(
    'https://apis-prelive.quran.foundation/content',
  );
  static final productionToken = Uri.parse(
    'https://oauth2.quran.foundation/oauth2/token',
  );
  static final preliveToken = Uri.parse(
    'https://prelive-oauth2.quran.foundation/oauth2/token',
  );

  bool get viaProxy => tokenUrl == null;

  /// Whether requests can be made at all (a proxy, or both credentials).
  bool get isConfigured =>
      viaProxy ||
      (clientId?.isNotEmpty == true && clientSecret?.isNotEmpty == true);

  /// Reads the `--dart-define` values described above.
  factory QfConfig.fromEnvironment() => QfConfig.from(
    proxyUrl: const String.fromEnvironment('QF_PROXY_URL'),
    environment: const String.fromEnvironment('QF_ENV'),
    clientId: const String.fromEnvironment('QF_CLIENT_ID'),
    clientSecret: const String.fromEnvironment('QF_CLIENT_SECRET'),
    scope: const String.fromEnvironment('QF_SCOPE'),
  );

  /// Builds a config from raw values (empty strings mean unset).
  factory QfConfig.from({
    String proxyUrl = '',
    String environment = '',
    String clientId = '',
    String clientSecret = '',
    String scope = '',
  }) {
    final s = scope.isEmpty ? 'content' : scope;
    if (proxyUrl.isNotEmpty) {
      final base = Uri.parse(proxyUrl);
      if (!base.isScheme('https') && !base.isScheme('http')) {
        throw FormatException('QF_PROXY_URL must be an http(s) URL');
      }
      return QfConfig(contentBase: base, scope: s);
    }
    final pre = environment == 'prelive';
    return QfConfig(
      contentBase: pre ? prelive : production,
      tokenUrl: pre ? preliveToken : productionToken,
      clientId: clientId.isEmpty ? null : clientId,
      clientSecret: clientSecret.isEmpty ? null : clientSecret,
      scope: s,
    );
  }

  /// The absolute URL of an API path (`/api/v4/...`, as the API returns
  /// in `next_page_url` and `snapshot_url`).
  Uri resolve(String pathAndQuery) {
    final rel = Uri.parse(pathAndQuery);
    final basePath = contentBase.path.endsWith('/')
        ? contentBase.path.substring(0, contentBase.path.length - 1)
        : contentBase.path;
    return contentBase.replace(
      path: '$basePath${rel.path}',
      query: rel.hasQuery ? rel.query : null,
    );
  }
}
