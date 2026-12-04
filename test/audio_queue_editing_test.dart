// Queue editing used by the queue panel and "Play next" / "Add to queue".
import 'package:deen_audio/core/audio/queue_manager.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:flutter_test/flutter_test.dart';

Track _track(int id) => Track()
  ..id = id
  ..title = 'Track $id'
  ..type = TrackType.nasheed
  ..filePath = '/music/$id.mp3';

List<Track> _tracks(int n) => List.generate(n, (i) => _track(i + 1));

List<int> _ids(QueueState s) => s.queue.map((t) => t.id).toList();

void main() {
  late QueueManager q;

  setUp(() => q = QueueManager());
  tearDown(() => q.dispose());

  group('insertNext', () {
    test('puts the track right after the current one', () {
      q.setQueue(_tracks(3), startIndex: 1);
      q.insertNext(_track(9));
      expect(_ids(q.state), [1, 2, 9, 3]);
      expect(q.state.currentIndex, 1);
      expect(q.next(), 2);
      expect(q.state.currentTrack!.id, 9);
    });

    test('into an empty queue makes it the only track', () {
      q.insertNext(_track(9));
      expect(_ids(q.state), [9]);
      expect(q.state.currentIndex, 0);
    });

    test('survives turning shuffle off (stays after the current track)', () {
      q.setQueue(_tracks(4), startIndex: 0);
      q.setShuffleEnabled(true);
      final current = q.state.currentTrack!.id;
      q.insertNext(_track(9));
      q.setShuffleEnabled(false);
      final ids = _ids(q.state);
      expect(ids.indexOf(9), ids.indexOf(current) + 1);
      expect(q.state.currentTrack!.id, current);
    });
  });

  group('removeAt', () {
    test('removes an upcoming track', () {
      q.setQueue(_tracks(4), startIndex: 1);
      q.removeAt(3);
      expect(_ids(q.state), [1, 2, 3]);
      expect(q.state.currentIndex, 1);
    });

    test('removing an earlier track keeps the current track current', () {
      q.setQueue(_tracks(4), startIndex: 2);
      q.removeAt(0);
      expect(_ids(q.state), [2, 3, 4]);
      expect(q.state.currentTrack!.id, 3);
    });

    test('never removes the current track, ignores bad indices', () {
      q.setQueue(_tracks(3), startIndex: 1);
      q.removeAt(1);
      q.removeAt(7);
      q.removeAt(-1);
      expect(_ids(q.state), [1, 2, 3]);
    });

    test('also leaves the unshuffled order', () {
      q.setQueue(_tracks(4), startIndex: 0);
      q.setShuffleEnabled(true);
      final victim = q.state.queue[2].id;
      q.removeAt(2);
      q.setShuffleEnabled(false);
      expect(_ids(q.state), isNot(contains(victim)));
      expect(q.state.queue.length, 3);
    });
  });

  group('move', () {
    test('reorders upcoming tracks', () {
      q.setQueue(_tracks(5), startIndex: 0);
      q.move(4, 1);
      expect(_ids(q.state), [1, 5, 2, 3, 4]);
      expect(q.state.currentIndex, 0);
    });

    test('the current track keeps playing when moved or passed', () {
      q.setQueue(_tracks(4), startIndex: 1);
      q.move(1, 3);
      expect(_ids(q.state), [1, 3, 4, 2]);
      expect(q.state.currentTrack!.id, 2);
      q.move(0, 3);
      expect(_ids(q.state), [3, 4, 2, 1]);
      expect(q.state.currentTrack!.id, 2);
    });

    test('unshuffled, the new order is kept when shuffle toggles', () {
      q.setQueue(_tracks(3), startIndex: 0);
      q.move(2, 1);
      q.setShuffleEnabled(true);
      q.setShuffleEnabled(false);
      expect(_ids(q.state), [1, 3, 2]);
    });

    test('ignores out-of-range indices', () {
      q.setQueue(_tracks(3));
      q.move(0, 5);
      q.move(-1, 0);
      expect(_ids(q.state), [1, 2, 3]);
    });
  });

  group('the same track queued twice', () {
    test('is two entries that are told apart', () {
      final a = _track(1);
      q.setQueue([a, _track(2), _track(3)]);
      q.addTrack(a);
      expect(_ids(q.state), [1, 2, 3, 1]);
      expect(identical(q.state.queue[3], a), isFalse);
      expect(identical(q.state.queue[0], a), isTrue);
    });

    test('a reorder keeps the playing copy current', () {
      final a = _track(1);
      q.setQueue([a, _track(2), _track(3)]);
      q.addTrack(a);
      q.jumpTo(3); // the second copy is playing
      q.move(1, 2);
      expect(_ids(q.state), [1, 3, 2, 1]);
      expect(q.state.currentIndex, 3, reason: 'did not snap to the first copy');
      expect(q.state.hasNext, isFalse);
    });

    test('turning shuffle off finds the playing copy', () {
      final a = _track(1);
      q.setQueue([a, _track(2), _track(3)]);
      q.addTrack(a);
      q.jumpTo(3);
      q.setShuffleEnabled(true);
      q.setShuffleEnabled(false);
      expect(q.state.currentIndex, 3);
    });

    test('play next of the playing track adds a copy after it', () {
      final a = _track(1);
      q.setQueue([a, _track(2)]);
      q.insertNext(a);
      expect(_ids(q.state), [1, 1, 2]);
      expect(q.next(), 1);
      expect(identical(q.state.currentTrack, a), isFalse);
    });

    test('a list that holds one track twice is queued as two', () {
      final a = _track(1);
      q.setQueue([a, _track(2), a], startIndex: 2);
      expect(q.state.currentIndex, 2);
      expect(identical(q.state.queue[0], q.state.queue[2]), isFalse);
      expect(q.playedOrder, isNull);
      q.setShuffleEnabled(true);
      expect(q.playedOrder!.toSet(), {0, 1, 2});
    });
  });

  group('indexAfterMove', () {
    test('follows the moved entry itself', () {
      expect(indexAfterMove(2, 2, 0), 0);
      expect(indexAfterMove(0, 0, 3), 3);
    });

    test('shifts by one when the move crosses it', () {
      expect(indexAfterMove(2, 0, 2), 1, reason: 'from before to its place');
      expect(indexAfterMove(2, 0, 3), 1, reason: 'from before to after');
      expect(indexAfterMove(2, 3, 2), 3, reason: 'from after to its place');
      expect(indexAfterMove(2, 3, 0), 3, reason: 'from after to before');
    });

    test('stays when the move is all on one side', () {
      expect(indexAfterMove(2, 0, 1), 2);
      expect(indexAfterMove(2, 3, 4), 2);
    });

    test('agrees with moving a real list, for every case', () {
      for (var n = 1; n <= 5; n++) {
        for (var cur = 0; cur < n; cur++) {
          for (var from = 0; from < n; from++) {
            for (var to = 0; to < n; to++) {
              final list = List.generate(n, (i) => i);
              list.insert(to, list.removeAt(from));
              expect(indexAfterMove(cur, from, to), list.indexOf(cur));
            }
          }
        }
      }
    });
  });
}
