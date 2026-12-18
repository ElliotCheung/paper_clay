/// Three small rules that let an assistant keep working while its owner
/// moves about the app.
///
/// An app's owner opens another album, turns a page, opens a dialog. None
/// of that should break what an assistant is doing. Each app found the same
/// three answers, and they are here once:
///
/// * **A name that stays.** [AgentHandles] gives each thing an assistant
///   works on a short name that never moves to another thing, whatever is
///   opened, added or taken away.
/// * **A count for each thing.** [AgentRevisions] counts the changes to one
///   thing. An assistant sends back the count it last saw; if the thing has
///   changed since, the app says so in place of writing over its owner's
///   work. A change to one thing never makes work on another one stale.
/// * **A place to wait.** [AgentQueue] holds work that cannot be done at
///   this moment (a dialog is open, a job is running) and looks at it again
///   when the app is free.
///
/// These are plain Dart and draw nothing. What an assistant may do, what
/// counts as a conflict and what is said about it stay with each app.
///
/// Import it by name. `paper_clay.dart` does not export it:
///
/// ```dart
/// import 'package:paper_clay/agent_rules.dart';
/// ```
library;

import 'dart:collection';

/// Short names for the things an assistant works on: `a0`, `a1`, …
///
/// A thing gets its name the first time it is asked for and keeps it for as
/// long as this object lives. A name is never given to a second thing, even
/// after the first is forgotten, so an assistant that holds an old name can
/// be told that the thing is gone and can never reach another by mistake.
class AgentHandles<T extends Object> {
  /// What every name starts with: `a` for albums, `p` for pages.
  final String prefix;
  AgentHandles(this.prefix);

  final _names = <T, String>{};
  final _things = <String, T>{};
  var _next = 0;

  /// The name of [thing], made now if it has none.
  String of(T thing) => _names[thing] ??= _name(thing);

  String _name(T thing) {
    final name = '$prefix${_next++}';
    _things[name] = thing;
    return name;
  }

  /// The thing called [name], or null if there is none, or it was
  /// forgotten.
  T? find(String name) => _things[name];

  /// Whether [name] was once the name of something that is now forgotten.
  bool retired(String name) {
    if (_things.containsKey(name) || !name.startsWith(prefix)) return false;
    final number = int.tryParse(name.substring(prefix.length));
    return number != null && number >= 0 && number < _next;
  }

  /// Lets go of [thing]. Its name is not used again; if the thing comes
  /// back it gets a new one.
  void forget(T thing) {
    final name = _names.remove(thing);
    if (name != null) _things.remove(name);
  }
}

/// How many times each thing has changed. A count only goes up.
class AgentRevisions<T extends Object> {
  final _counts = <T, int>{};

  /// The count for [thing]: 0 until it first changes.
  int of(T thing) => _counts[thing] ?? 0;

  /// Notes one change to [thing] and returns its new count.
  int bump(T thing) => _counts[thing] = of(thing) + 1;

  /// Makes the count for [thing] at least [count], and returns it. For a
  /// thing that keeps a count of its own and is read again from scratch:
  /// the new count must not fall back to one an assistant still holds.
  int raise(T thing, int count) {
    final now = of(thing);
    return count > now ? _counts[thing] = count : now;
  }

  /// Whether [thing] still stands at [seen], the count an assistant sent.
  bool current(T thing, int seen) => of(thing) == seen;
}

/// Work that waits until the app is free, oldest first.
///
/// An app adds what it cannot do now and calls [settle] whenever something
/// changed that might let it go on. It can be read like a list.
class AgentQueue<T> extends IterableBase<T> {
  final _items = <T>[];
  var _settling = false;

  @override
  Iterator<T> get iterator => List<T>.of(_items).iterator;

  @override
  int get length => _items.length;

  @override
  bool get isEmpty => _items.isEmpty;

  /// Puts [item] at the end.
  void add(T item) => _items.add(item);

  /// Takes [item] out. Returns whether it was there.
  bool remove(T item) => _items.remove(item);

  /// Empties the queue and returns what was in it, oldest first.
  List<T> clear() {
    final items = List<T>.of(_items);
    _items.clear();
    return items;
  }

  /// Looks at each waiting item, oldest first. [finished] does the work if
  /// it can now be done, or gives it up, and returns true; it returns false
  /// for an item that must wait longer, which keeps its place.
  ///
  /// Returns how many items left the queue. A call made while another is
  /// still going through the queue does nothing, so work done from inside
  /// [finished] cannot start a second pass.
  int settle(bool Function(T item) finished) {
    if (_settling) return 0;
    _settling = true;
    var left = 0;
    try {
      for (final item in List<T>.of(_items)) {
        if (!_items.contains(item)) continue;
        if (finished(item)) {
          _items.remove(item);
          left++;
        }
      }
    } finally {
      _settling = false;
    }
    return left;
  }
}
