import 'dart:io';

import 'package:qf_proxy/config.dart';
import 'package:qf_proxy/limits.dart';
import 'package:qf_proxy/qf_proxy.dart';

/// Serves the proxy on PORT (default 8080). Configuration: README.md.
Future<void> main() async {
  final config = ProxyConfig.fromEnvironment(Platform.environment);
  final proxy = QfProxy(config);
  final server = await HttpServer.bind(InternetAddress.anyIPv4, config.port);
  stdout.writeln('qf-proxy listening on :${config.port}');

  ProcessSignal.sigterm.watch().listen((_) async {
    await server.close();
    proxy.close();
    exit(0);
  });

  await for (final req in server) {
    try {
      // X-Forwarded-For is believed only as far as TRUSTED_PROXY_HOPS says.
      final client = clientIdentity(
        remoteAddress: req.connectionInfo?.remoteAddress.address,
        forwardedFor: req.headers['x-forwarded-for']?.join(','),
        trustedHops: config.trustedProxyHops,
      );
      final res = await proxy.handle(req.method, req.uri, client: client);
      req.response.statusCode = res.status;
      res.headers.forEach(req.response.headers.set);
      if (req.method != 'HEAD') req.response.add(res.body);
    } catch (e) {
      req.response.statusCode = HttpStatus.internalServerError;
    } finally {
      await req.response.close();
    }
  }
}
