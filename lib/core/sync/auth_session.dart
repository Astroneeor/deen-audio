/// Who is using the app on this installation.
abstract class AuthSession {
  /// UUID of this installation; stamped on every user-data write.
  String get deviceId;

  /// Account id once one is attached; null for the local user.
  String? get userId;
}

/// A local user that never signs in ([userId] is always null). Used by
/// tests; the app uses [AccountAuthSession]. [deviceId] comes from
/// `DeviceSettingsRepository.deviceId()`.
class LocalAuthSession implements AuthSession {
  const LocalAuthSession({required this.deviceId});

  @override
  final String deviceId;

  @override
  String? get userId => null;
}

/// The session once accounts exist: the device id is fixed, the user id is
/// the signed-in account (null while signed out). The account controller
/// sets [userId]; `SyncStamper` reads it on every write, so new rows are
/// stamped with the account without rebuilding any repository.
class AccountAuthSession implements AuthSession {
  AccountAuthSession({required this.deviceId, this.userId});

  @override
  final String deviceId;

  @override
  String? userId;
}
