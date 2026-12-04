/// Proxy settings, from the environment (see README.md).
class ProxyConfig {
  ProxyConfig({
    required this.clientId,
    required this.clientSecret,
    this.authUrl = 'https://oauth2.quran.foundation',
    this.apiUrl = 'https://apis.quran.foundation',
    this.port = 8080,
    this.cacheTtl = const Duration(hours: 24),
    this.cacheMaxEntries = 2000,
    this.cacheMaxBytes = 64 * 1024 * 1024,
    this.cacheMaxEntryBytes = 2 * 1024 * 1024,
    this.rateLimitPerMinute = 120,
    this.rateLimitMaxClients = 20000,
    this.upstreamPerMinute = 600,
    this.trustedProxyHops = 0,
    List<String>? allowedPrefixes,
  }) : allowedPrefixes = allowedPrefixes ?? defaultAllowedPrefixes;

  /// Content API v4 paths (after `/content/api/v4/`) the app may read:
  /// chapter and verse text, translations, tafsir, word-by-word (part of the
  /// verse endpoints) and recitations with timings. Nothing user-specific.
  static const defaultAllowedPrefixes = [
    'chapters',
    'verses/',
    'juzs',
    'quran/',
    'resources/',
    'translations/',
    'tafsirs/',
    'recitations/',
    'chapter_recitations/',
  ];

  /// Public path prefix; requests mirror the upstream layout so the app's
  /// base URL is the only thing that changes.
  static const pathPrefix = '/content/api/v4/';

  final String clientId;
  final String clientSecret;
  final String authUrl;
  final String apiUrl;
  final int port;
  final Duration cacheTtl;
  final int cacheMaxEntries;

  /// Most response bytes kept in memory; least recently used dropped first.
  final int cacheMaxBytes;

  /// Responses larger than this are passed on but not kept.
  final int cacheMaxEntryBytes;

  /// Requests per minute per client address (0 = no limit).
  final int rateLimitPerMinute;

  /// Most client addresses the rate limit remembers at once.
  final int rateLimitMaxClients;

  /// Requests per minute sent on to the Quran Foundation by the whole proxy
  /// (cache misses; 0 = no limit). Protects the API quota from callers who
  /// spread over many addresses or vary the query to miss the cache.
  final int upstreamPerMinute;

  /// Reverse proxies in front that append to `X-Forwarded-For` (0 = none:
  /// the header is ignored and the socket address identifies the client).
  final int trustedProxyHops;
  final List<String> allowedPrefixes;

  static ProxyConfig fromEnvironment(Map<String, String> env) {
    String need(String k) {
      final v = env[k];
      if (v == null || v.isEmpty) throw StateError('$k is not set');
      return v;
    }

    int num(String k, int d) => int.tryParse(env[k] ?? '') ?? d;
    final prefixes = env['ALLOWED_PREFIXES'];
    return ProxyConfig(
      clientId: need('QF_CLIENT_ID'),
      clientSecret: need('QF_CLIENT_SECRET'),
      authUrl: env['QF_AUTH_URL'] ?? 'https://oauth2.quran.foundation',
      apiUrl: env['QF_API_URL'] ?? 'https://apis.quran.foundation',
      port: num('PORT', 8080),
      cacheTtl: Duration(seconds: num('CACHE_TTL_SECONDS', 86400)),
      cacheMaxEntries: num('CACHE_MAX_ENTRIES', 2000),
      cacheMaxBytes: num('CACHE_MAX_BYTES', 64 * 1024 * 1024),
      cacheMaxEntryBytes: num('CACHE_MAX_ENTRY_BYTES', 2 * 1024 * 1024),
      rateLimitPerMinute: num('RATE_LIMIT_PER_MINUTE', 120),
      rateLimitMaxClients: num('RATE_LIMIT_MAX_CLIENTS', 20000),
      upstreamPerMinute: num('UPSTREAM_PER_MINUTE', 600),
      trustedProxyHops: num('TRUSTED_PROXY_HOPS', 0),
      allowedPrefixes: prefixes == null || prefixes.isEmpty
          ? null
          : prefixes.split(',').map((s) => s.trim()).toList(),
    );
  }
}
