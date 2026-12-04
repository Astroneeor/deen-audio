import 'package:rxdart/rxdart.dart';

/// The user's volume and a fade level on top of it (the sleep timer's
/// fade-out), so fading never changes the saved volume.
class VolumeMixer {
  VolumeMixer(this._apply);

  final Future<void> Function(double engineVolume) _apply;
  final _user = BehaviorSubject<double>.seeded(1.0);
  double _fade = 1.0;

  Stream<double> get stream => _user.stream;
  double get volume => _user.value;
  double get fade => _fade;

  Future<void> setVolume(double v) {
    _user.add(v.clamp(0.0, 1.0));
    return _apply(_user.value * _fade);
  }

  Future<void> setFade(double level) {
    _fade = level.clamp(0.0, 1.0);
    return _apply(_user.value * _fade);
  }

  Future<void> dispose() => _user.close();
}
