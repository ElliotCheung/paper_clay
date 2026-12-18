// The frozen surface, by name.
//
//   names_0.2.txt  what 0.2.0 published. Never edited: every line in it must
//                  still be in the package, so a removal or a rename fails.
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

  test('nothing 0.2.0 published has gone', () {
    final gone = _lines(
      'test/api/names_0.2.txt',
    ).where((name) => !now.contains(name)).toList();
    expect(
      gone,
      isEmpty,
      reason:
          'These names were published in 0.2.0 and apps build on them. '
          'A name is not removed or renamed before 1.0: keep it, and mark '
          'it @Deprecated if something better replaces it.',
    );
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
    // here could collide with it, so new libraries are imported on purpose.
    expect(now.where((name) => name.startsWith('$barrel  ')), [
      for (final library in libraries) "$barrel  export '$library';",
    ]);
  });
}
