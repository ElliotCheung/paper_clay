import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';

import '../../theme.dart';
import '../glass/glass.dart';
import 'base.dart';
import 'shortcuts.dart';

/// One thing Ctrl+K can find: a place to go or an action to run.
class PaletteItem {
  final String group, label;
  final String? detail;
  final IconData? icon;

  /// More words the query may match.
  final String keywords;
  final VoidCallback onRun;
  const PaletteItem({
    required this.group,
    required this.label,
    required this.onRun,
    this.detail,
    this.icon,
    this.keywords = '',
  });

  bool matches(List<String> words) {
    final hay = '$label $keywords ${detail ?? ''}'.toLowerCase();
    return words.every(hay.contains);
  }
}

/// Opens the search over everything. [items] is asked once, when it opens.
///
/// At most [most] of the items that match are listed. Only the rows in view
/// are built, so [most] can be as large as an app's list is long: a
/// thousand albums, every page of a book.
Future<void> showCommandPalette(
  BuildContext context, {
  required List<PaletteItem> items,
  String placeholder = 'Search',
  int most = 40,
}) async {
  final run = await showDialog<VoidCallback>(
    context: context,
    barrierDismissible: true,
    barrierColor: const Color(0x33000000),
    builder: (_) =>
        _Palette(items: items, placeholder: placeholder, most: most),
  );
  run?.call();
}

class _Palette extends StatefulWidget {
  final List<PaletteItem> items;
  final String placeholder;
  final int most;
  const _Palette({
    required this.items,
    required this.placeholder,
    required this.most,
  });
  @override
  State<_Palette> createState() => _PaletteState();
}

class _PaletteState extends State<_Palette> {
  final _query = TextEditingController();
  final _scroll = ScrollController();
  var _at = 0;

  static const _edge = 6.0;

  /// What each item is searched by, worked out once and not on every key.
  late final _hay = [
    for (final item in widget.items)
      '${item.label} ${item.keywords} ${item.detail ?? ''}'.toLowerCase(),
  ];

  /// What the query finds now. Kept, so that moving the selection does not
  /// search again.
  late List<PaletteItem> _found = _find();

  /// The list as it is shown: a group's name (a `String`), then its rows
  /// (each the place of its item in [_found]).
  late List<Object> _lines = _layOut(_found);

  List<PaletteItem> _find() {
    final words = _query.text
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final found = <PaletteItem>[];
    for (var i = 0; i < widget.items.length; i++) {
      if (found.length >= widget.most) break;
      if (words.every(_hay[i].contains)) found.add(widget.items[i]);
    }
    // Groups stay together, in the order they first appear.
    final order = <String, int>{};
    for (final f in found) {
      order.putIfAbsent(f.group, () => order.length);
    }
    final placed = [for (final (i, f) in found.indexed) (order[f.group]!, i, f)]
      ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    return [for (final p in placed) p.$3];
  }

  static List<Object> _layOut(List<PaletteItem> found) {
    final lines = <Object>[];
    String? group;
    for (final (i, item) in found.indexed) {
      if (item.group != group) lines.add(group = item.group);
      lines.add(i);
    }
    return lines;
  }

  @override
  void dispose() {
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// How tall a line of the list is. Every height is known without laying
  /// the line out, which is what lets the list build only the rows in view
  /// and still scroll to any of them.
  double _extent(int line, TextScaler scaler) {
    if (_lines[line] is String) {
      return (line == 0 ? 4 : 10) + scaler.scale(12) * 16 / 12 + 4;
    }
    final text = scaler.scale(14) * 20 / 14;
    final keyCap = scaler.scale(11) * 16 / 12 + 4;
    return 16 + (text > keyCap ? text : keyCap);
  }

  void _move(int by) {
    if (_found.isEmpty) return;
    final to = (_at + by).clamp(0, _found.length - 1);
    setState(() => _at = to);
    if (!_scroll.hasClients) return;
    if (to == 0) {
      // Back to the very top, so the first group's heading shows too.
      _scroll.jumpTo(0);
      return;
    }
    final scaler = MediaQuery.textScalerOf(context);
    var top = _edge;
    for (var line = 0; line < _lines.length; line++) {
      final extent = _extent(line, scaler);
      if (_lines[line] == to) {
        final position = _scroll.position;
        final bottom = top + extent;
        if (top < position.pixels) {
          _scroll.jumpTo(top - _edge);
        } else if (bottom > position.pixels + position.viewportDimension) {
          _scroll.jumpTo(bottom + _edge - position.viewportDimension);
        }
        return;
      }
      top += extent;
    }
  }

  void _queryChanged() {
    setState(() {
      _found = _find();
      _lines = _layOut(_found);
      _at = 0;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final found = _found;
    final at = found.isEmpty ? 0 : _at.clamp(0, found.length - 1);
    final asked = _query.text.trim();
    final scaler = MediaQuery.textScalerOf(context);
    return Align(
      alignment: const Alignment(0, -.6),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1),
          const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1),
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.pop(context),
        },
        child: FloatBox(
          width: 600,
          constraints: const BoxConstraints(maxHeight: 460),
          margin: const EdgeInsets.symmetric(horizontal: 24),
          paper: BoxDecoration(
            color: context.card,
            border: Border.all(color: context.stroke),
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(
                color: Color(0x401f1e1b),
                blurRadius: 40,
                offset: Offset(0, 16),
                spreadRadius: -12,
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 14, 8),
                child: Row(
                  children: [
                    Icon(glyphSearch, size: 18, color: context.text3),
                    Expanded(
                      child: TextBox(
                        key: const ValueKey('palette-query'),
                        controller: _query,
                        autofocus: true,
                        placeholder: widget.placeholder,
                        style: context.bodyLarge,
                        placeholderStyle: context.bodyLarge.copyWith(
                          color: context.text3,
                        ),
                        decoration: bareField,
                        foregroundDecoration: bareField,
                        highlightColor: const Color(0x00000000),
                        unfocusedColor: const Color(0x00000000),
                        onChanged: (_) => _queryChanged(),
                        onSubmitted: (_) {
                          if (found.isEmpty) return;
                          Navigator.pop(context, found[at].onRun);
                        },
                      ),
                    ),
                    const Kbd('Esc'),
                  ],
                ),
              ),
              Container(height: 1, color: context.divider),
              Flexible(
                child: found.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          asked.isEmpty
                              ? 'Nothing to search yet.'
                              : 'Nothing matches “$asked”. Try a shorter '
                                    'word.',
                          style: context.bodySecondary,
                        ),
                      )
                    // Only the rows in view are built. Each line's height
                    // is known beforehand, so the list can still scroll to
                    // the one selected, built or not.
                    : ListView.builder(
                        key: const ValueKey('palette-results'),
                        controller: _scroll,
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(_edge),
                        itemCount: _lines.length,
                        itemExtentBuilder: (line, _) =>
                            line < _lines.length ? _extent(line, scaler) : null,
                        itemBuilder: (context, line) {
                          final it = _lines[line];
                          if (it is String) {
                            return Padding(
                              padding: EdgeInsets.fromLTRB(
                                10,
                                line == 0 ? 4 : 10,
                                10,
                                4,
                              ),
                              child: Text(
                                it,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.caption.copyWith(
                                  color: context.text3,
                                ),
                              ),
                            );
                          }
                          final i = it as int;
                          final item = found[i];
                          return _PaletteRow(
                            item: item,
                            on: i == at,
                            onHover: () {
                              if (_at != i) setState(() => _at = i);
                            },
                            onRun: () => Navigator.pop(context, item.onRun),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaletteRow extends StatelessWidget {
  final PaletteItem item;
  final bool on;
  final VoidCallback onHover, onRun;
  const _PaletteRow({
    required this.item,
    required this.on,
    required this.onHover,
    required this.onRun,
  });
  @override
  Widget build(BuildContext context) => Role(
    selected: on,
    onTap: onRun,
    child: MouseRegion(
      // An arrow, as over any list: the hand is for links.
      cursor: SystemMouseCursors.basic,
      // A pointer that moved, not one the list scrolled under: arrow keys
      // keep the selection while the mouse rests on the list.
      onHover: (_) => onHover(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onRun,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: on ? context.well : null,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 20,
                child: item.icon == null
                    ? null
                    : Icon(item.icon, size: 16, color: context.text2),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (item.detail != null) ...[
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    item.detail!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.caption.copyWith(color: context.text3),
                  ),
                ),
              ],
              if (on) ...[const SizedBox(width: 10), const Kbd('Enter')],
            ],
          ),
        ),
      ),
    ),
  );
}
