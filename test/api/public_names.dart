/// Reads the package's public surface out of its source: every public name
/// in `lib/`, one to a line, as `library  Name` or `library  Name.member`.
///
/// What a library exports from `lib/src/` counts as its own. What it passes on
/// from another library is listed there: here stands only that it does.
///
/// It reads text, not the analyzer's model, so it leans on `dart format`
/// (which CI enforces): declarations start in column 0, members in column 2.
library;

import 'dart:io';

/// The five libraries of 0.2.0, and the barrel that exports them.
const libraries = [
  'common.dart',
  'icon_font.dart',
  'kit.dart',
  'theme.dart',
  'window_frame.dart',
];
const barrel = 'paper_clay.dart';

/// The libraries added since, which an app imports by name. The barrel does
/// not export them (see "Stability" in the README).
const byName = [
  'agent.dart',
  'agent_now.dart',
  'agent_rules.dart',
  'agent_setup.dart',
  'agent_task.dart',
  'agent_work.dart',
  'dialogs.dart',
  'glass.dart',
  'lists.dart',
  'surfaces.dart',
  'tokens.dart',
];

/// The four ways in, by what a part of an app needs. They hold the libraries
/// above, and what is new since 0.8.0 is in them alone. They may get more
/// names in any version (see "Stability").
const doors = ['assistant.dart', 'look.dart', 'pieces.dart', 'window.dart'];

final _export = RegExp(
  r"^export\s+'([^']+)'\s*(?:(show|hide)\s+([^;]+))?;",
  multiLine: true,
);

/// Every public name of [library], with what it exports.
List<String> _published(String root, String library) {
  final source = File('$root/$library').readAsStringSync();
  final found = <String>{...namesIn(library, source)};
  for (final export in _export.allMatches(source)) {
    final path = export.group(1)!, kind = export.group(2);
    final named = {...?export.group(3)?.split(',').map((name) => name.trim())};
    if (!path.startsWith('src/')) {
      if (kind == 'show') {
        found.addAll(named.map((name) => '$library  $name'));
      } else {
        found.add("$library  export '$path';");
      }
      continue;
    }
    for (final line in namesIn(
      library,
      File('$root/$path').readAsStringSync(),
    )) {
      final owner = line.split('  ').last.split('.').first;
      if (kind == null || named.contains(owner) == (kind == 'show')) {
        found.add(line);
      }
    }
  }
  return found.toList()..sort();
}

final _container = RegExp(
  r'^(?:abstract |final |base |sealed |interface )*'
  r'(class|mixin|enum|extension|typedef) (\w+)',
);
final _variable = RegExp(
  r'^(?:const|final|var|late final) ([^=;]*?)(?: =.*|;)$',
);
final _function = RegExp(r'^[\w<>?,. ]+ (\w+)(?:<[^>]*>)?\(');
final _lastNames = RegExp(r'((?:\w+, )*\w+)$');
final _field = RegExp(
  r'^  (?:static )?(?:const|final|late final|var) ([^=;]*?)(?: =.*|;)$',
);
final _getter = RegExp(r'^  (?:static )?[\w<>?,. ]+ get (\w+)');
final _method = RegExp(
  r'^  (?:static )?[\w<>?,. ()]+? (?!Function\b)(\w+)(?:<[^>]*>)?\(',
);
final _enumValue = RegExp(r'^  (\w+)[,;(]?');
final _givenValue = RegExp(r'^  \w+\(.*\)[,;]$');

bool _public(String name) => !name.startsWith('_');

/// Every public name in one library's [source].
List<String> namesIn(String library, String source) {
  final found = <String>{};
  void add(String name) => found.add('$library  $name');

  String? owner; // the class, enum or extension the lines belong to
  var kind = '';
  var overriding = false;
  for (final line in source.split('\n')) {
    if (owner == null) {
      final c = _container.firstMatch(line);
      if (c != null) {
        final name = c.group(2)!;
        if (_public(name)) add(name);
        if (c.group(1) == 'typedef') continue;
        // `enum Tone { a, b }` on one line.
        final inline = RegExp(r'\{(.*)\}\s*$').firstMatch(line);
        if (inline != null) {
          if (c.group(1) == 'enum' && _public(name)) {
            for (final v in inline.group(1)!.split(',')) {
              if (v.trim().isNotEmpty) add('$name.${v.trim()}');
            }
          }
          continue;
        }
        if (line.trimRight().endsWith('{')) {
          owner = _public(name) ? name : '';
          kind = c.group(1)!;
        }
        continue;
      }
      if (line.startsWith(
        RegExp(r'(import|export|library|part|//|@|\}|\)| )'),
      )) {
        continue;
      }
      final v = _variable.firstMatch(line);
      if (v != null) {
        for (final n
            in _lastNames.firstMatch(v.group(1)!)!.group(1)!.split(', ')) {
          if (_public(n)) add(n);
        }
        continue;
      }
      final f = _function.firstMatch(line);
      if (f != null && _public(f.group(1)!)) add(f.group(1)!);
      continue;
    }

    if (line == '}') {
      owner = null;
      continue;
    }
    if (owner.isEmpty) continue; // a private class
    if (line.trim() == '@override') {
      overriding = true;
      continue;
    }
    final inherited = overriding;
    overriding = false;
    if (!line.startsWith('  ') || line.startsWith('   ')) continue;
    if (line.startsWith('  //') || line.startsWith('  @')) continue;

    // Constructors: the plain one is the class's own name, a named one is
    // a name of its own.
    final ctor = RegExp(
      '^  (?:const |factory )*${RegExp.escape(owner)}(?:\\.(\\w+))?\\(',
    ).firstMatch(line);
    if (ctor != null) {
      final named = ctor.group(1);
      if (named != null && _public(named)) add('$owner.$named');
      continue;
    }
    if (kind == 'enum') {
      final v = _enumValue.firstMatch(line);
      // A value alone, or one given something: claude('Claude Code'),.
      if (v != null && (!line.contains(' ', 2) || _givenValue.hasMatch(line))) {
        add('$owner.${v.group(1)}');
      }
    }
    final field = _field.firstMatch(line);
    if (field != null) {
      for (final n
          in _lastNames.firstMatch(field.group(1)!)!.group(1)!.split(', ')) {
        if (_public(n)) add('$owner.$n');
      }
      continue;
    }
    final getter = _getter.firstMatch(line);
    if (getter != null) {
      if (!inherited && _public(getter.group(1)!)) {
        add('$owner.${getter.group(1)}');
      }
      continue;
    }
    final method = _method.firstMatch(line);
    if (method != null && !inherited && _public(method.group(1)!)) {
      add('$owner.${method.group(1)}');
    }
  }
  return found.toList()..sort();
}

/// The whole surface: what the barrel exports, then each library's names.
List<String> publicNames({String root = 'lib'}) => [
  for (final line in File('$root/$barrel').readAsLinesSync())
    if (line.startsWith('export ')) '$barrel  $line',
  for (final library in [...libraries, ...byName, ...doors]..sort())
    ..._published(root, library),
];
