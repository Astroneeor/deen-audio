// What a tab may assume lies under its entry in the browser's history.
import 'package:deen_audio/shared/widgets/history_trail.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late HistoryTrail trail;

  /// One frame in which the tab adds an entry for [url].
  void push(String url) => trail
    ..pushing(url)
    ..reported(url);

  setUp(() => trail = HistoryTrail()..reported('/quran'));

  test('an entry the tab added lies over the one it was at', () {
    push('/quran/2');
    expect(trail.stepsBackTo('/quran', from: '/quran/2'), 1);
    push('/quran/3');
    expect(trail.stepsBackTo('/quran/2', from: '/quran/3'), 1);
    expect(trail.stepsBackTo('/quran', from: '/quran/3'), 2);
    expect(trail.stepsBackTo('/quran/9', from: '/quran/3'), isNull);
  });

  test('nothing is known of a URL the browser has yet to be told', () {
    trail.pushing('/quran/2');
    expect(trail.stepsBackTo('/quran', from: '/quran/2'), isNull);
  });

  test('going back as asked leaves what is under that entry', () {
    push('/quran/2');
    push('/quran/3');
    trail.arrived('/quran/2');
    expect(trail.stepsBackTo('/quran', from: '/quran/2'), 1);
    trail.reported('/quran/2');
    expect(trail.stepsBackTo('/quran', from: '/quran/2'), 1);
  });

  test('browser back to a known entry keeps those under it; any other '
      'arrival forgets them all', () {
    push('/quran/2');
    push('/quran/3');
    trail.reported('/quran/2');
    expect(trail.stepsBackTo('/quran', from: '/quran/2'), 1);
    // Forward: what is under it is anyone's guess.
    trail.reported('/quran/3');
    expect(trail.stepsBackTo('/quran/2', from: '/quran/3'), isNull);
    expect(trail.stepsBackTo('/quran', from: '/quran/3'), isNull);
  });

  test('an entry opened from another tab has nothing of this tab under it', () {
    trail.reported(null);
    push('/quran/2');
    expect(trail.stepsBackTo('/quran', from: '/quran/2'), isNull);
  });

  test('a replaced entry has the same ones under it', () {
    push('/quran/2');
    trail
      ..replacing('/quran/3')
      ..reported('/quran/3');
    expect(trail.stepsBackTo('/quran', from: '/quran/3'), 1);
  });

  test('a frame that ends elsewhere than the tab meant is not its doing', () {
    push('/quran/2');
    push('/quran/3');
    // Browser back arrives in the frame of a replacement.
    trail
      ..replacing('/quran/bookmarks')
      ..reported('/quran/2');
    expect(trail.stepsBackTo('/quran', from: '/quran/2'), 1);
    expect(trail.stepsBackTo('/quran/2', from: '/quran/2'), isNull);
  });

  test('leaving the tab forgets everything', () {
    push('/quran/2');
    trail
      ..reported(null)
      ..reported('/quran/2');
    expect(trail.stepsBackTo('/quran', from: '/quran/2'), isNull);
  });
}
