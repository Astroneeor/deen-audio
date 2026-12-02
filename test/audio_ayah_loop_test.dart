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
}
