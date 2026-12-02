import 'package:deen_audio/core/database/device_settings_repository.dart';
import 'package:deen_audio/core/sync/auth_session.dart';
import 'package:deen_audio/features/account/data/account_controller.dart';
import 'package:deen_audio/features/account/data/account_state.dart';

class _NoDevice implements DeviceSettingsRepository {
  @override
  Future<String?> read(String key) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// An AccountController that shows a fixed [preview] state and does no IO,
/// for rendering the Account tile without a database or server.
class PreviewAccountController extends AccountController {
  PreviewAccountController(AccountState preview)
      : super(
          device: _NoDevice(),
          session: const LocalAuthSession(deviceId: 'preview'),
          backendFactory: (_) => throw UnimplementedError(),
          serviceFactory: (_) => throw UnimplementedError(),
          localChanges: const Stream.empty(),
        ) {
    loaded.then((_) {
      if (mounted) state = preview;
    });
  }
}
