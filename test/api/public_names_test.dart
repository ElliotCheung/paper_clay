// The frozen surface, by name.
//
//   names_0.2.txt  what 0.2.0 published. Never edited: every line in it must
//                  still be in the package, so a removal or a rename fails.
//   names_0.3.txt  the same for 0.3.0, which added agent.dart. Each version
//                  that adds names leaves such a list behind.
//   names_0.4.txt  the same for 0.4.0, which added surfaces.dart.
//   names_0.4.1.txt  the same for 0.4.1, which added agent_rules.dart.
//   names_0.5.txt  the same for 0.5.0, which added lists.dart and tokens.dart.
//   names_0.6.txt  the same for 0.6.0, which added agent_now.dart and
//                  agent_task.dart.
//   names_0.6.1.txt  the same for 0.6.1, which added dialogs.dart.
//   names_0.6.2.txt  the same for 0.6.2, which added agent_setup.dart.
//   names_0.7.txt  the same for 0.7.0, which added the corners of a card to
//                  AgentTouched.
//   names_0.8.txt  the same for 0.8.0, which added the four ways in (look,
//                  pieces, window, assistant), agent_work.dart, glass.dart
//                  and the sheet by night.
//   names.txt      what the package publishes today. A new name fails until
//                  this file is regenerated, so nothing is added by accident:
//
//                      PAPER_CLAY_NAMES=write flutter test test/api
//
// Arguments and types are held by api_lock_test.dart beside this file.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'public_names.dart';

List<String> _lines(String path) => [
  for (final line in File(path).readAsLinesSync())
    if (line.trim().isNotEmpty) line,
];

void main() {
  final now = publicNames();

  test('the reader finds members, not only classes', () {
    final names = namesIn('x.dart', '''
enum Tone { calm, loud }
enum Size {
  small,
  large;

  bool get big => this == large;
}
const width = 2.0;
final Thing thing = Thing(
  1,
);
Future<void> open(
  int a,
) async {}
extension Reads on Thing {
  int get twice => 2;
  String say(int n) => '';
}
class Thing extends Base {
  final String title, note;
  final void Function(int at)? onPick;
  static const gap = 8.0;
  final int _hidden;
  const Thing(this.title);
  const Thing.plain() : this('');
  static Thing of(int context) => const Thing('');
  @override
  Widget build(int context) => this;
  bool get ready => true;
}
class _Private {
  final int shown;
}
typedef Pick = void Function(int);
''');
    expect(names, [
      'x.dart  Pick',
      'x.dart  Reads',
      'x.dart  Reads.say',
      'x.dart  Reads.twice',
      'x.dart  Size',
      'x.dart  Size.big',
      'x.dart  Size.large',
      'x.dart  Size.small',
      'x.dart  Thing',
      'x.dart  Thing.gap',
      'x.dart  Thing.note',
      'x.dart  Thing.of',
      'x.dart  Thing.onPick',
      'x.dart  Thing.plain',
      'x.dart  Thing.ready',
      'x.dart  Thing.title',
      'x.dart  Tone',
      'x.dart  Tone.calm',
      'x.dart  Tone.loud',
      'x.dart  open',
      'x.dart  thing',
      'x.dart  width',
    ]);
  });

  final frozen = [
    for (final file in Directory('test/api').listSync().whereType<File>())
      if (RegExp(r'names_\d+(\.\d+)+\.txt$').hasMatch(file.path))
        // Windows lists them with its own separator.
        file.path.replaceAll(r'\', '/'),
  ]..sort((a, b) => _compareVersions(_version(a), _version(b)));

  test('a list is kept for each version that published names', () {
    expect(frozen, [
      'test/api/names_0.2.txt',
      'test/api/names_0.3.txt',
      'test/api/names_0.4.txt',
      'test/api/names_0.4.1.txt',
      'test/api/names_0.5.txt',
      'test/api/names_0.6.txt',
      'test/api/names_0.6.1.txt',
      'test/api/names_0.6.2.txt',
      'test/api/names_0.7.txt',
      'test/api/names_0.8.txt',
    ]);
  });

  for (final list in frozen) {
    final version = RegExp(r'names_(.*)\.txt$').firstMatch(list)!.group(1);
    test('nothing $version published has gone', () {
      final gone = _lines(list).where((name) => !now.contains(name)).toList();
      expect(
        gone,
        isEmpty,
        reason:
            'These names were published in $version and apps build on them. '
            'A name is not removed or renamed before 1.0: keep it, and mark '
            'it @Deprecated if something better replaces it.',
      );
    });
  }

  test('a later list holds everything an earlier one did', () {
    for (var i = 1; i < frozen.length; i++) {
      final later = _lines(frozen[i]);
      expect(
        _lines(frozen[i - 1]).where((name) => !later.contains(name)),
        isEmpty,
        reason: '${frozen[i]} against ${frozen[i - 1]}',
      );
    }
  });

  test('nothing is published by accident', () {
    if (Platform.environment['PAPER_CLAY_NAMES'] == 'write') {
      File('test/api/names.txt').writeAsStringSync('${now.join('\n')}\n');
    }
    final listed = _lines('test/api/names.txt');
    expect(
      now.where((name) => !listed.contains(name)),
      isEmpty,
      reason:
          'New public names. If they are meant, add them to CHANGELOG.md '
          'and run: PAPER_CLAY_NAMES=write flutter test test/api',
    );
    expect(
      listed.where((name) => !now.contains(name)),
      isEmpty,
      reason: 'names.txt lists names the package no longer has.',
    );
  });

  test('the barrel exports the five libraries and nothing else', () {
    // An app may declare a widget of its own with any name. A new export
    // here could collide with it, so what is new is in the four ways in.
    expect(now.where((name) => name.startsWith('$barrel  ')), [
      for (final library in libraries) "$barrel  export '$library';",
    ]);
  });

  test('the four ways in hold every library between them', () {
    final held = {
      for (final name in now)
        if (doors.any((door) => name.startsWith("$door  export '")))
          name.split("'")[1],
    };
    // The plain look is in each of the three that draw.
    expect(held, containsAll(['look.dart', 'pieces.dart', 'kit.dart']));
    expect(
      [...libraries, ...byName].where((library) => !held.contains(library)),
      isEmpty,
    );
  });
}

/// The version in a list's file name: `names_0.4.1.txt` is `[0, 4, 1]`.
List<int> _version(String path) => [
  for (final part in RegExp(
    r'names_(.*)\.txt$',
  ).firstMatch(path)!.group(1)!.split('.'))
    int.parse(part),
];

/// Oldest first, by number: 0.4 comes before 0.4.1, and 0.9 before 0.10.
int _compareVersions(List<int> a, List<int> b) {
  for (var i = 0; i < a.length || i < b.length; i++) {
    final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}
