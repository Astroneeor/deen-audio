import 'package:deen_audio/core/audio/ayah_loop.dart';
import 'package:flutter_test/flutter_test.dart';

Duration _s(num seconds) => Duration(milliseconds: (seconds * 1000).round());

void main() {
  test('restarts at the end of the span until played N times', () {
    final loop = AyahLoop(start: _s(10), end: _s(15), times: 3);
    expect(loop.onPosition(_s(3)), LoopStep.none, reason: 'not there yet');
    expect(loop.onPosition(_s(10.2)), LoopStep.none);
    expect(loop.onPosition(_s(14.9)), LoopStep.restart);
    // Stale positions right after the seek are ignored.
    expect(loop.onPosition(_s(15.1)), LoopStep.none);
    expect(loop.onPosition(_s(10.1)), LoopStep.none);
    expect(loop.onPosition(_s(14.95)), LoopStep.restart);
    expect(loop.onPosition(_s(10)), LoopStep.none);
    expect(loop.onPosition(_s(15)), LoopStep.done);
    expect(loop.completed, 3);
  });

  test('loops forever without a count', () {
    final loop = AyahLoop(start: _s(0), end: _s(4));
    for (var i = 0; i < 20; i++) {
      loop.onPosition(_s(1));
      expect(loop.onPosition(_s(4)), LoopStep.restart);
    }
  });

  test('seeking away from the span ends the loop', () {
    final loop = AyahLoop(start: _s(10), end: _s(20));
    loop.onPosition(_s(12));
    expect(loop.onPosition(_s(60)), LoopStep.left);
    final again = AyahLoop(start: _s(10), end: _s(20));
    again.onPosition(_s(12));
    expect(again.onPosition(_s(2)), LoopStep.left);
  });

  group('a span that runs to the end of the recording', () {
    // The surah's last ayah, 30-35 s, in a file 35 s long: position updates
    // 200 ms apart (in real time) that straddle the default margin.
    final ticks = [for (var ms = 30020; ms < 35000; ms += 200) ms];

    test('with the default margin the end can fall between two updates', () {
      final loop = AyahLoop(start: _s(30), end: _s(35));
      final steps = ticks.map((ms) => loop.onPosition(_s(ms / 1000)));
      expect(steps, everyElement(LoopStep.none), reason: 'the track ends');
    });

    test('its wider margin always catches the end', () {
      for (final speed in [0.5, 1.0, 1.5, 2.0]) {
        final margin = AyahLoop.marginAtTrackEnd(speed);
        for (var offset = 0; offset < 400; offset += 20) {
          final loop = AyahLoop(start: _s(30), end: _s(35), endMargin: margin);
          final step = (200 * speed).round();
          var restarted = false;
          for (var ms = 30000 + offset; ms < 35000; ms += step) {
            if (loop.onPosition(_s(ms / 1000)) == LoopStep.restart) {
              restarted = true;
              break;
            }
          }
          expect(restarted, isTrue, reason: 'speed $speed, offset $offset');
        }
      }
    });
  });
}
