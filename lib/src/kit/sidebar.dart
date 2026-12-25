import 'package:fluent_ui/fluent_ui.dart';

import '../../theme.dart';
import '../glass/glass.dart';
import 'base.dart';
import 'keys.dart';

const sidebarWidth = 272.0;

/// The sidebar: the app's mark and name, its rows, and a foot.
class AppSidebar extends StatelessWidget {
  final String name;
  final ImageProvider? mark;
  final VoidCallback? onCollapse;
  final List<Widget> top;

  /// Fills the height between [top] and [foot].
  final Widget? body;
  final List<Widget> foot;
  const AppSidebar({
    super.key,
    required this.name,
    this.mark,
    this.onCollapse,
    this.top = const [],
    this.body,
    this.foot = const [],
  });

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    if (!glass.floats) {
      return Container(
        width: sidebarWidth,
        decoration: BoxDecoration(
          color: context.chrome,
          border: Border(right: BorderSide(color: context.divider)),
        ),
        child: _rows(context),
      );
    }
    // Over the work, just inside the window's own round corner.
    return SizedBox(
      width: sidebarWidth,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(_inset, _inset, 0, _inset),
        child: GlassPane(
          radius: glass.material == GlassMaterial.liquid
              ? 18
              : Metrics.control + 2,
          child: _rows(context),
        ),
      ),
    );
  }

  /// How far the floating sidebar stands off the edge of the window.
  static const _inset = 8.0;

  Widget _head(BuildContext context) {
    final collapse = onCollapse == null
        ? null
        : Tooltip(
            message: AppKeys.name('Hide the sidebar (Ctrl+B)'),
            child: IconButton(
              icon: Icon(glyphPanel, size: 18, color: context.text2),
              onPressed: onCollapse,
            ),
          );
    final glass = context.glass;
    // The window's own buttons are in this row, and it moves the window.
    if (glass.floats) {
      // It lies behind the button, not around it: a handle waits for a second
      // click, and the button would wait with it.
      return Container(
        height: PaperFrame.head - _inset,
        margin: const EdgeInsets.only(bottom: 4),
        child: Stack(
          children: [
            const Positioned.fill(child: WindowHandle()),
            Padding(
              padding: EdgeInsets.fromLTRB(
                glass.lights > 0 ? glass.lights - _inset + 14 : 18,
                0,
                8,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: IgnorePointer(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.fade,
                        softWrap: false,
                        style: context.serif(17),
                      ),
                    ),
                  ),
                  ?collapse,
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 8, 8),
      child: Row(
        children: [
          if (mark != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image(
                image: mark!,
                width: 24,
                height: 24,
                filterQuality: FilterQuality.medium,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(child: Text(name, style: context.serif(19))),
          ?collapse,
        ],
      ),
    );
  }

  Widget _rows(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _head(context),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: top,
        ),
      ),
      Expanded(child: body ?? const SizedBox.shrink()),
      if (foot.isNotEmpty) ...[
        Container(
          height: 1,
          margin: const EdgeInsets.symmetric(horizontal: 10),
          color: context.divider,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: foot,
          ),
        ),
      ],
    ],
  );
}

/// The button that brings a hidden sidebar back.
class SidebarToggle extends StatelessWidget {
  final VoidCallback onPressed;
  const SidebarToggle({super.key, required this.onPressed});
  @override
  Widget build(BuildContext context) => Tooltip(
    message: AppKeys.name('Show the sidebar (Ctrl+B)'),
    child: IconButton(
      icon: Icon(glyphPanel, size: 18, color: context.text2),
      onPressed: onPressed,
    ),
  );
}

/// One row of the sidebar: a glyph, a label, and what is waiting there.
class SideRow extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Widget? leading, trailing;
  final bool selected;
  final Color? color;
  final String? tooltip;
  final VoidCallback? onPressed;
  const SideRow(
    this.label, {
    super.key,
    this.icon,
    this.leading,
    this.trailing,
    this.selected = false,
    this.color,
    this.tooltip,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final row = Role(
      selected: selected,
      child: HoverButton(
        onPressed: onPressed,
        builder: (context, states) => FocusBorder(
          focused: states.isFocused,
          child: Container(
            // At least this tall: the row grows with the text when Windows
            // is set to show larger text.
            constraints: const BoxConstraints(minHeight: 34),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: selected
                  ? context.well
                  : states.isHovered && onPressed != null
                  ? context.subtle
                  : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                if (leading != null || icon != null) ...[
                  SizedBox(
                    width: 20,
                    child: Center(
                      child:
                          leading ??
                          Icon(icon, size: 17, color: color ?? context.text2),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.body.copyWith(
                      color: color,
                      fontWeight: selected ? FontWeight.w600 : null,
                    ),
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 8), trailing!],
              ],
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? row : Tooltip(message: tooltip!, child: row);
  }
}

/// The row that starts something new: the one clay mark in the sidebar.
class NewRow extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Widget? trailing;
  const NewRow(this.label, {super.key, this.onPressed, this.trailing});
  @override
  Widget build(BuildContext context) => SideRow(
    label,
    color: context.accent,
    onPressed: onPressed,
    trailing: trailing,
    leading: Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(color: context.accent, shape: BoxShape.circle),
      child: Icon(glyphPlus, size: 12, color: context.onAccent),
    ),
  );
}

/// A small heading over a group of rows.
class SideLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SideLabel(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 16, 8, 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.caption.copyWith(color: context.text3),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// A two-line row: a thing you can open and where it stands.
class SideItem extends StatelessWidget {
  final String title;
  final String? note;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onPressed;
  final void Function(Offset position)? onSecondary;
  const SideItem(
    this.title, {
    super.key,
    this.note,
    this.trailing,
    this.selected = false,
    this.onPressed,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context) => Role(
    selected: selected,
    child: GestureDetector(
      onSecondaryTapUp: onSecondary == null
          ? null
          : (d) => onSecondary!(d.globalPosition),
      child: HoverButton(
        onPressed: onPressed,
        builder: (context, states) => FocusBorder(
          focused: states.isFocused,
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
            decoration: BoxDecoration(
              color: selected
                  ? context.well
                  : states.isHovered
                  ? context.subtle
                  : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.body.copyWith(
                          fontWeight: selected ? FontWeight.w600 : null,
                        ),
                      ),
                      if (note != null)
                        Text(
                          note!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.caption.copyWith(color: context.text3),
                        ),
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 8), trailing!],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
