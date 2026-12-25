import 'package:fluent_ui/fluent_ui.dart';

import '../../theme.dart';
import '../glass/glass.dart';
import 'base.dart';

/// The evidence beside the work: the scan or the print, in a panel that
/// can be closed and dragged wider.
class EvidencePanel extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget child;
  final VoidCallback? onClose;
  final String closeTooltip;
  const EvidencePanel({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    required this.child,
    this.onClose,
    this.closeTooltip = 'Close (F6)',
  });

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(0, 10, 10, 10),
    decoration: BoxDecoration(
      color: context.card,
      border: Border.all(color: context.stroke),
      borderRadius: BorderRadius.circular(14),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.bodyStrong,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.caption.copyWith(
                              color: context.text3,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                ...actions,
                if (onClose != null)
                  Tooltip(
                    message: closeTooltip,
                    child: IconButton(
                      icon: Icon(glyphClose, size: 16, color: context.text2),
                      onPressed: onClose,
                    ),
                  ),
              ],
            ),
          ),
        ),
        Container(height: 1, color: context.divider),
        Expanded(
          child: ColoredBox(color: context.sunken, child: child),
        ),
      ],
    ),
  );
}

/// The work on the left, a panel on the right, and a handle between them
/// that drags the panel wider or narrower.
///
/// The work keeps its state when the panel opens and closes. In a window
/// too narrow for both, the panel covers the work until it is closed.
class SplitWithPanel extends StatefulWidget {
  final Widget child;
  final Widget? panel;
  final double initial, min, max;
  const SplitWithPanel({
    super.key,
    required this.child,
    required this.panel,
    this.initial = 460,
    this.min = 320,
    this.max = 900,
  });
  @override
  State<SplitWithPanel> createState() => _SplitWithPanelState();
}

class _SplitWithPanelState extends State<SplitWithPanel> {
  // The work moves in the tree when the panel comes and goes; the key
  // carries its state across.
  final _workKey = GlobalKey(debugLabel: 'split work');
  late double _width = widget.initial;
  var _hot = false, _dragging = false;

  static const _handle = 10.0;

  /// The work keeps this much while there is room for it, and never less
  /// than [_workLeast]; the panel is never narrower than [_panelLeast].
  static const _work = 380.0, _workLeast = 160.0, _panelLeast = 240.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final work = KeyedSubtree(key: _workKey, child: widget.child);
      final panel = widget.panel;
      if (panel == null) return work;
      // What a floating sidebar covers is no room to work in.
      final under = context.glass.floats
          ? MediaQuery.paddingOf(context).left
          : 0.0;
      final all = constraints.maxWidth - under;
      final room = all - _handle;
      final cover = room < _panelLeast + _workLeast;
      var most = (all - _work).clamp(
        _panelLeast,
        widget.max < _panelLeast ? _panelLeast : widget.max,
      );
      if (most > room - _workLeast) most = room - _workLeast;
      if (most < _panelLeast) most = _panelLeast;
      final width = _width.clamp(widget.min.clamp(_panelLeast, most), most);
      final strong = _hot || _dragging;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            // Covered, the work is laid out at a width it can live with
            // and not painted.
            child: Offstage(
              offstage: cover,
              child: OverflowBox(
                alignment: AlignmentDirectional.centerStart,
                minWidth: cover ? _work : null,
                maxWidth: cover ? _work : null,
                child: work,
              ),
            ),
          ),
          if (!cover)
            Semantics(
              label: 'Resize the panel',
              child: MouseRegion(
                cursor: SystemMouseCursors.resizeLeftRight,
                onEnter: (_) => setState(() => _hot = true),
                onExit: (_) => setState(() => _hot = false),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (_) =>
                      setState(() => _dragging = true),
                  onHorizontalDragUpdate: (d) =>
                      setState(() => _width = width - d.delta.dx),
                  onHorizontalDragEnd: (_) => setState(() => _dragging = false),
                  onHorizontalDragCancel: () =>
                      setState(() => _dragging = false),
                  child: SizedBox(
                    width: _handle,
                    child: Center(
                      // The grab mark: faint at rest, ink under the pointer.
                      child: AnimatedContainer(
                        duration: quick(context),
                        curve: Curves.easeOut,
                        width: 3,
                        height: strong ? 44 : 32,
                        decoration: BoxDecoration(
                          color: strong ? context.text3 : context.stroke,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          SizedBox(
            key: const ValueKey('split-panel'),
            width: cover ? constraints.maxWidth : width,
            child: panel,
          ),
        ],
      );
    },
  );
}

/// A tool bar that floats over the work: the actions for the thing in
/// focus, and nothing for the rest.
class FloatingBar extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  const FloatingBar({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.all(4),
  });
  @override
  Widget build(BuildContext context) => FloatBox(
    padding: padding,
    radius: Metrics.card,
    weight: GlassWeight.regular,
    paper: BoxDecoration(
      color: context.card,
      border: Border.all(color: context.stroke),
      borderRadius: BorderRadius.circular(10),
      boxShadow: [
        BoxShadow(
          color: const Color(
            0xff1f1e1b,
          ).withValues(alpha: context.dark ? .4 : .14),
          blurRadius: 16,
          offset: const Offset(0, 5),
          spreadRadius: -6,
        ),
      ],
    ),
    child: Wrap(
      spacing: 4,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    ),
  );
}
