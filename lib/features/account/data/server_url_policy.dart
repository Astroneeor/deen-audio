/// How the connection to a sync server address is protected. The sign-in
/// code, the session tokens and every synced row travel over it.
enum ServerTransport {
  /// `https://`: encrypted.
  encrypted,

  /// `http://` to this computer (localhost, 127.x.x.x, ::1): never leaves it.
  thisDevice,

  /// `http://` to a private-network address or name (192.168.x.x, 10.x.x.x,
  /// 172.16–31.x.x, link-local, `.local`, `.lan`…): readable by anyone on
  /// that network, so the user has to say it is their own.
  ownNetwork,

  /// `http://` to anything else: readable along the whole route. Refused.
  open,

  /// Not a full http(s) address.
  invalid,
}

const _lanSuffixes = ['.local', '.lan', '.internal', '.home.arpa', '.home'];

/// Classifies [url]. Only literal addresses and the usual home-network name
/// endings count as private; `127.0.0.1.example.org` is a public name.
ServerTransport classifyServerUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || !uri.hasAuthority || uri.host.isEmpty) {
    return ServerTransport.invalid;
  }
  if (uri.isScheme('https')) return ServerTransport.encrypted;
  if (!uri.isScheme('http')) return ServerTransport.invalid;

  final host = uri.host.toLowerCase();
  if (host == 'localhost' || host.endsWith('.localhost') || host == '::1') {
    return ServerTransport.thisDevice;
  }
  final v4 = _ipv4(host);
  if (v4 != null) {
    final a = v4[0], b = v4[1];
    if (a == 127) return ServerTransport.thisDevice;
    final private = a == 10 ||
        (a == 172 && b >= 16 && b <= 31) ||
        (a == 192 && b == 168) ||
        (a == 169 && b == 254) ||
        (a == 100 && b >= 64 && b <= 127); // carrier-grade NAT / VPN meshes
    return private ? ServerTransport.ownNetwork : ServerTransport.open;
  }
  if (host.contains(':')) {
    // IPv6: unique-local fc00::/7 and link-local fe80::/10.
    final private = host.startsWith('fc') ||
        host.startsWith('fd') ||
        RegExp(r'^fe[89ab]').hasMatch(host);
    return private ? ServerTransport.ownNetwork : ServerTransport.open;
  }
  if (_lanSuffixes.any(host.endsWith)) return ServerTransport.ownNetwork;
  return ServerTransport.open;
}

List<int>? _ipv4(String host) {
  final m = RegExp(r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$')
      .firstMatch(host);
  if (m == null) return null;
  final parts = [for (var i = 1; i <= 4; i++) int.parse(m.group(i)!)];
  return parts.any((p) => p > 255) ? null : parts;
}

/// Null if the app may talk to [url], otherwise why not, in words for the
/// user. [lanConfirmed]: the user said a private-network http address is a
/// server on their own network.
String? serverUrlProblem(String url, {bool lanConfirmed = false}) =>
    switch (classifyServerUrl(url)) {
      ServerTransport.encrypted || ServerTransport.thisDevice => null,
      ServerTransport.ownNetwork => lanConfirmed
          ? null
          : 'This address is not encrypted (http). Confirm that the server '
              'is on your own network, or use an https:// address.',
      ServerTransport.open =>
        'Use an https:// address. Without it your sign-in code and data '
            'would travel unencrypted; http:// is only allowed for a server '
            'on your own network.',
      ServerTransport.invalid =>
        'Enter the full address, for example https://sync.example.org',
    };
