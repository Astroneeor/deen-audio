// The desktop half of the platform seam. Importing main.dart here also makes
// `flutter test` compile the real entry point with its conditional import
// resolved for the Dart VM (the web half is compiled by tool/build_web.sh).
import 'package:deen_audio/core/platform/platform_io.dart';
import 'package:deen_audio/core/platform/web_host.dart';
import 'package:deen_audio/main.dart' as app;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('main.dart compiles for the desktop', () {
    expect(app.main, isA<Function>());
  });

  test('on desktop there is no web host and no browser storage to report', () {
    final host = platformWebHost();
    expect(host, same(WebHost.none));
    expect(host.safeArea.value, EdgeInsets.zero);
    expect(host.updateReady.value, isFalse);
    host.applyUpdate(); // does nothing
    expect(platformDatabaseStorage(), completion(isNull));
  });
}
