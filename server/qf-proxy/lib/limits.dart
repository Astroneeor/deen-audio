import 'dart:collection';
import 'dart:io';

/// Who a request is from, for the rate limit.
///
/// A reverse proxy appends the address it saw to `X-Forwarded-For`, so only
/// the entries added by proxies we run can be believed: the left-most ones
/// are whatever the caller sent. With [trustedHops] proxies in front, the
/// caller is the entry that many places from the right. With none (the
/// default) the header is ignored and the socket address is used.
///
/// The result is a parsed address (IPv6 reduced to its /64, since one
/// subscriber usually owns the whole prefix), so a caller cannot make up
/// arbitrary or arbitrarily long identities. If the header is missing,
/// shorter than expected or not an address, the socket address is used.
String? clientIdentity({
  required String? remoteAddress,
  required String? forwardedFor,
  required int trustedHops,
}) {
  if (trustedHops > 0 && forwardedFor != null) {
    final hops = forwardedFor.split(',');
    if (hops.length >= trustedHops) {
      final id = _normalise(hops[hops.length - trustedHops]);
      if (id != null) return id;
    }
  }
  return remoteAddress == null ? null : _normalise(remoteAddress);
}

String? _normalise(String raw) {
  var s = raw.trim();
  if (s.length > 64) return null;
  if (s.startsWith('[')) {
    final end = s.indexOf(']');
    if (end < 0) return null;
    s = s.substring(1, end); // [v6]:port
  } else if (s.indexOf(':') == s.lastIndexOf(':') && s.contains('.')) {
    s = s.split(':').first; // v4:port
  }
  final ip = InternetAddress.tryParse(s);
  if (ip == null) return null;
  if (ip.type != InternetAddressType.IPv6) return ip.address;
  final b = ip.rawAddress;
  // An IPv4 address written as IPv6 (::ffff:a.b.c.d) is that IPv4 address.
  final mapped = b.take(10).every((x) => x == 0) && b[10] == 255 && b[11] == 255;
  if (mapped) return '${b[12]}.${b[13]}.${b[14]}.${b[15]}';
  final hex = b.take(8).map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return 'v6:$hex/64';
}

class _Window {
  _Window(this.start);
  final DateTime start;
  int count = 0;
}

/// Requests per minute per client, in fixed one-minute windows. Memory is
/// bounded: finished windows are swept once a minute, and at most
/// [maxClients] are remembered (the oldest are forgotten first).
class ClientRateLimiter {
  ClientRateLimiter({
    required this.perMinute,
    required this.maxClients,
    required DateTime Function() now,
  }) : _now = now;

  final int perMinute;
  final int maxClients;
  final DateTime Function() _now;
  final _windows = LinkedHashMap<String, _Window>();
  DateTime? _lastSweep;

  static const _minute = Duration(minutes: 1);

  /// Clients currently remembered (for tests and diagnostics).
  int get trackedClients => _windows.length;

  /// Counts one request from [client]; true if it is over the limit.
  bool limited(String client) {
    if (perMinute <= 0) return false;
    final now = _now();
    _sweep(now);
    var w = _windows[client];
    if (w == null || !now.isBefore(w.start.add(_minute))) {
      _windows.remove(client);
      w = _windows[client] = _Window(now); // newest last
      while (_windows.length > maxClients && maxClients > 0) {
        _windows.remove(_windows.keys.first);
      }
    }
    if (w.count >= perMinute) return true;
    w.count++;
    return false;
  }

  void _sweep(DateTime now) {
    final last = _lastSweep;
    if (last != null && now.isBefore(last.add(_minute))) return;
    _lastSweep = now;
    _windows.removeWhere((_, w) => !now.isBefore(w.start.add(_minute)));
  }
}

/// A budget of events per minute for the whole server (0 = no limit).
class MinuteBudget {
  MinuteBudget(this.perMinute, DateTime Function() now) : _now = now;

  final int perMinute;
  final DateTime Function() _now;
  DateTime? _start;
  int _used = 0;

  /// Takes one from the budget; false if this minute's budget is spent.
  bool take() {
    if (perMinute <= 0) return true;
    final now = _now();
    final start = _start;
    if (start == null || !now.isBefore(start.add(const Duration(minutes: 1)))) {
      _start = now;
      _used = 0;
    }
    if (_used >= perMinute) return false;
    _used++;
    return true;
  }
}
