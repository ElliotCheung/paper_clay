import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/agent_rules.dart';

void main() {
  group('names that stay', () {
    test('a thing keeps its name whatever is opened or added', () {
      final albums = AgentHandles<String>('a');
      expect(albums.of('Kind of Blue'), 'a0');
      expect(albums.of('Blue Train'), 'a1');
      expect(albums.of('Kind of Blue'), 'a0');
      expect(albums.find('a1'), 'Blue Train');
      expect(albums.find('a7'), isNull);
      expect(albums.find('k0'), isNull);
    });

    test('a name is never given to a second thing', () {
      final albums = AgentHandles<String>('a');
      albums.of('Kind of Blue');
      albums.of('Blue Train');
      albums.forget('Kind of Blue');
      expect(albums.find('a0'), isNull);
      expect(albums.retired('a0'), isTrue);
      expect(albums.retired('a1'), isFalse, reason: 'it is still there');
      expect(albums.retired('a2'), isFalse, reason: 'it never was a name');
      expect(albums.retired('k0'), isFalse);
      expect(albums.retired('a-1'), isFalse);
      expect(albums.of('Giant Steps'), 'a2');
      // The same thing, back again, is a new arrival.
      expect(albums.of('Kind of Blue'), 'a3');
      expect(albums.find('a0'), isNull);
      // Forgetting what was never named is nothing.
      albums.forget('Never seen');
    });
  });

  group('a count for each thing', () {
    test('a change to one thing leaves the others current', () {
      final pages = AgentRevisions<int>();
      expect(pages.of(3), 0);
      expect(pages.current(3, 0), isTrue);
      expect(pages.bump(3), 1);
      expect(pages.bump(3), 2);
      expect(pages.current(3, 1), isFalse);
      expect(pages.current(3, 2), isTrue);
      expect(pages.current(4, 0), isTrue);
    });

    test('a count never goes back', () {
      final albums = AgentRevisions<String>();
      expect(albums.raise('a', 5), 5);
      expect(albums.raise('a', 2), 5);
      expect(albums.of('a'), 5);
      expect(albums.bump('a'), 6);
    });
  });

  group('a place to wait', () {
    test('work waits in order until it can be done', () {
      final queue = AgentQueue<String>();
      expect(queue.isEmpty, isTrue);
      queue.add('first');
      queue.add('second');
      queue.add('third');
      expect(queue, ['first', 'second', 'third']);
      expect(queue.length, 3);

      final seen = <String>[];
      // The second one must wait longer; it keeps its place.
      final left = queue.settle((item) {
        seen.add(item);
        return item != 'second';
      });
      expect(seen, ['first', 'second', 'third']);
      expect(left, 2);
      expect(queue, ['second']);
      expect(queue.settle((_) => true), 1);
      expect(queue.isEmpty, isTrue);
    });

    test('work done from inside a pass does not start a second pass', () {
      final queue = AgentQueue<int>()
        ..add(1)
        ..add(2);
      var passes = 0;
      queue.settle((item) {
        passes++;
        expect(queue.settle((_) => true), 0);
        return true;
      });
      expect(passes, 2);
      expect(queue.isEmpty, isTrue);
    });

    test('what is added or taken out during a pass is handled once', () {
      final queue = AgentQueue<int>()
        ..add(1)
        ..add(2)
        ..add(3);
      final seen = <int>[];
      queue.settle((item) {
        seen.add(item);
        if (item == 1) {
          queue.remove(2);
          queue.add(4);
        }
        return false;
      });
      expect(seen, [1, 3], reason: 'the one taken out is not looked at');
      expect(queue, [1, 3, 4], reason: 'the new one waits for the next pass');
    });

    test('a pass that fails leaves the queue usable', () {
      final queue = AgentQueue<int>()..add(1);
      expect(
        () => queue.settle((_) => throw StateError('x')),
        throwsStateError,
      );
      expect(queue, [1]);
      expect(queue.settle((_) => true), 1);
    });

    test('it can be emptied and taken apart', () {
      final queue = AgentQueue<int>()
        ..add(1)
        ..add(2);
      expect(queue.remove(1), isTrue);
      expect(queue.remove(1), isFalse);
      expect(queue.clear(), [2]);
      expect(queue.isEmpty, isTrue);
    });
  });
}
