import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';

import '../../common.dart';
import '../../theme.dart';
import '../glass/glass.dart';
import 'base.dart';
import 'sidebar.dart';

/// One section of the settings dialog.
class SettingsPane {
  final String label;
  final IconData icon;
  final String? description;
  final WidgetBuilder builder;
  const SettingsPane({
    required this.label,
    required this.icon,
    required this.builder,
    this.description,
  });
}

/// Settings over whatever you were doing: sections on the left, plain rows
/// on the right. Each pane is built under [PlainSettings], so a
/// [SettingsCard] in it is a plain row and never a box in a box. In a
/// narrow window the sections go across the top.
///
/// [panes] holds at least one pane.
Future<void> showSettingsDialog(
  BuildContext context, {
  required List<SettingsPane> panes,
  int initial = 0,
}) {
  assert(panes.isNotEmpty, 'showSettingsDialog needs at least one pane.');
  if (panes.isEmpty) return Future.value();
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => _SettingsDialog(panes: panes, initial: initial),
  );
}

class _SettingsDialog extends StatefulWidget {
  final List<SettingsPane> panes;
  final int initial;
  const _SettingsDialog({required this.panes, required this.initial});
  @override
  State<_SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<_SettingsDialog> {
  // The pane keeps what was typed in it when the window is dragged across
  // the narrow layout's width.
  final _bodyKey = GlobalKey(debugLabel: 'settings pane');
  late var _at = widget.initial;

  /// Under this the dialog has no room for a rail beside the pane.
  static const _narrow = 520.0;

  @override
  Widget build(BuildContext context) {
    final at = _at.clamp(0, widget.panes.length - 1);
    final pane = widget.panes[at];
    final close = Tooltip(
      message: 'Close (Esc)',
      child: IconButton(
        icon: Icon(glyphClose, size: 16, color: context.text2),
        onPressed: () => Navigator.pop(context),
      ),
    );
    final description = pane.description == null
        ? null
        : Padding(
            padding: const EdgeInsets.fromLTRB(24, 2, 24, 0),
            child: Text(
              pane.description!,
              style: context.caption.copyWith(color: context.text3),
            ),
          );
    final body = Expanded(
      child: KeyedSubtree(
        key: _bodyKey,
        child: SingleChildScrollView(
          key: ValueKey('settings-pane-$at'),
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          child: PlainSettings(child: Builder(builder: pane.builder)),
        ),
      ),
    );
    return Center(
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.pop(context),
        },
        child: Focus(
          autofocus: true,
          child: FloatBox(
            constraints: const BoxConstraints(maxWidth: 860, maxHeight: 640),
            margin: const EdgeInsets.all(24),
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
            child: LayoutBuilder(
              builder: (context, constraints) => constraints.maxWidth < _narrow
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 10, 10, 0),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Settings',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.serif(19),
                                ),
                              ),
                              close,
                            ],
                          ),
                        ),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
                          child: Row(
                            children: [
                              for (final (i, p) in widget.panes.indexed)
                                _PaneTab(
                                  key: ValueKey('settings-${p.label}'),
                                  pane: p,
                                  selected: i == at,
                                  onPressed: () => setState(() => _at = i),
                                ),
                            ],
                          ),
                        ),
                        Container(height: 1, color: context.divider),
                        ?description,
                        body,
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          width: 196,
                          // Half a step down: the chosen row on it is
                          // the whole one.
                          color: context.onGlass
                              ? context.well.withValues(
                                  alpha: context.well.a * .5,
                                )
                              : context.chrome,
                          padding: const EdgeInsets.fromLTRB(10, 18, 0, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  8,
                                  0,
                                  18,
                                  12,
                                ),
                                child: Text(
                                  'Settings',
                                  style: context.serif(19),
                                ),
                              ),
                              // More sections than the dialog is tall: the
                              // rail scrolls.
                              Expanded(
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.only(
                                    right: 10,
                                    bottom: 10,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (final (i, p) in widget.panes.indexed)
                                        SideRow(
                                          p.label,
                                          key: ValueKey('settings-${p.label}'),
                                          icon: p.icon,
                                          selected: i == at,
                                          onPressed: () =>
                                              setState(() => _at = i),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  14,
                                  10,
                                  0,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        pane.label,
                                        style: context.serif(19),
                                      ),
                                    ),
                                    close,
                                  ],
                                ),
                              ),
                              ?description,
                              body,
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One section of the settings dialog, as a tab across the top of a narrow
/// window.
class _PaneTab extends StatelessWidget {
  final SettingsPane pane;
  final bool selected;
  final VoidCallback onPressed;
  const _PaneTab({
    super.key,
    required this.pane,
    required this.selected,
    required this.onPressed,
  });
  @override
  Widget build(BuildContext context) => Role(
    selected: selected,
    child: HoverButton(
      onPressed: onPressed,
      builder: (context, states) => FocusBorder(
        focused: states.isFocused,
        child: Container(
          constraints: const BoxConstraints(minHeight: 32),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: selected
                ? context.well
                : states.isHovered
                ? context.subtle
                : null,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(pane.icon, size: 16, color: context.text2),
              const SizedBox(width: 6),
              Text(
                pane.label,
                style: context.body.copyWith(
                  fontWeight: selected ? FontWeight.w600 : null,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// One plain row of settings: what it is, a line about it, and its control.
class SettingRow extends StatelessWidget {
  final String title;
  final String? description;
  final Widget? control;

  /// Content under the row, full width.
  final Widget? child;
  final bool last;
  const SettingRow({
    super.key,
    required this.title,
    this.description,
    this.control,
    this.child,
    this.last = false,
  });
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      border: last ? null : Border(bottom: BorderSide(color: context.divider)),
    ),
    padding: const EdgeInsets.symmetric(vertical: 13),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.body),
                  if (description != null)
                    Text(
                      description!,
                      style: context.caption.copyWith(color: context.text3),
                    ),
                ],
              ),
            ),
            if (control != null) ...[const SizedBox(width: 16), control!],
          ],
        ),
        if (child != null)
          Padding(padding: const EdgeInsets.only(top: 10), child: child),
      ],
    ),
  );
}
