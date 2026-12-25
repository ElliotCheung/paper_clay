import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'common.dart';
import 'glass.dart';
import 'theme.dart';

/// The pieces the apps are laid out with: a named sidebar, a start box,
/// the evidence panel beside the work, one search over everything, settings
/// as a dialog and a short message with Undo. It names no icon of any app
/// and takes them all as arguments; the few glyphs below are its own.

const _phosphor = iconFont;
const _plus = IconData(0xe3d4, fontFamily: _phosphor);
const _search = IconData(0xe30c, fontFamily: _phosphor);
const _close = IconData(0xe4f6, fontFamily: _phosphor);
const _panel = IconData(0xec24, fontFamily: _phosphor);
const _check = IconData(0xe182, fontFamily: _phosphor);
const _warning = IconData(0xe4e0, fontFamily: _phosphor);
const _chevronDown = IconData(0xe136, fontFamily: _phosphor);
const _chevronRight = IconData(0xe13a, fontFamily: _phosphor);

const sidebarWidth = 272.0;

/// The key for the sidebar, as this system writes it.
String get _sidebarKey =>
    defaultTargetPlatform == TargetPlatform.macOS ? '⌘B' : 'Ctrl+B';

/// A text box with no box of its own, for a field that sits inside a
/// surface that already has one. (A null border keeps fluent's default.)
const _bare = WidgetStatePropertyAll(
  BoxDecoration(
    color: Color(0x00000000),
    border: Border.fromBorderSide(
      BorderSide(color: Color(0x00000000), width: 0),
    ),
  ),
);

extension KitTokens on BuildContext {
  /// The content layer the work sits on.
  Color get pageFill => res.layerFillColorDefault;

  /// A step below the chrome: wells, the bed under a scan, selected rows.
  Color get sunken => res.solidBackgroundFillColorSecondary;

  /// The serif the headings use, at a size of the caller's choosing.
  TextStyle serif(double size) =>
      titleStyle.copyWith(fontSize: size, height: 1.25);
}

/// How long a small change of state takes: none at all when the system asks
/// for no motion.
Duration _quick(BuildContext context) => MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 140);

/// Window-wide shortcuts that still work when nothing has the focus. When
/// a focused control leaves the tree, the focus falls to the route, where no
/// shortcut hears a key; this takes it back.
class ShortcutScope extends StatefulWidget {
  const ShortcutScope({super.key, required this.bindings, required this.child});

  final Map<ShortcutActivator, VoidCallback> bindings;
  final Widget child;

  @override
  State<ShortcutScope> createState() => _ShortcutScopeState();
}

/// One stop for a screen reader. The role and the state come from here, the
/// label and the tap from the control inside, and the two are read together,
/// not as a nameless button followed by its own text.
class _Role extends StatelessWidget {
  final bool? selected, enabled;
  final VoidCallback? onTap;
  final Widget child;
  const _Role({this.selected, this.enabled, this.onTap, required this.child});
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      onTap: onTap,
      child: child,
    ),
  );
}

class _ShortcutScopeState extends State<ShortcutScope> {
  final _node = FocusNode(debugLabel: 'window shortcuts');

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_reclaim);
    // Shown when the focus was already at rest on nothing: no change of
    // focus follows to hear of, so look once after the first frame, when
    // whatever asks for the focus inside has had it.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => scheduleMicrotask(_reclaim),
    );
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_reclaim);
    _node.dispose();
    super.dispose();
  }

  // Only when nothing has the focus: it is on this scope's own route and on
  // no control in it. A text field that has the focus, or asks for it as it
  // appears, keeps it; so does a dialog over the page, which is another
  // scope, and another window, whose scope is not this one.
  void _reclaim() {
    if (!mounted || !_node.canRequestFocus) return;
    final focus = FocusManager.instance.primaryFocus;
    if (focus != null && focus == _node.enclosingScope) _node.requestFocus();
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: widget.bindings,
    // No `autofocus` here: it would be asked for before any field inside
    // asks, and the field's own `autofocus` would then be passed over.
    // `_reclaim` takes the focus once it has come to rest on nothing.
    child: Focus(focusNode: _node, child: widget.child),
  );
}

/// A key cap, for the shortcut beside a command.
class Kbd extends StatelessWidget {
  final String keys;
  const Kbd(this.keys, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      color: context.plate,
      border: Border.all(color: context.stroke),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Text(
      keys,
      style: context.caption.copyWith(fontSize: 11, color: context.text3),
    ),
  );
}

/// A count beside a destination: what is left to do there.
class CountBadge extends StatelessWidget {
  final int count;
  const CountBadge(this.count, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 20),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      color: context.accentSoft,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      '$count',
      textAlign: TextAlign.center,
      style: context.caption.copyWith(
        fontSize: 11.5,
        color: context.accent,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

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
            message: 'Hide the sidebar ($_sidebarKey)',
            child: IconButton(
              icon: Icon(_panel, size: 18, color: context.text2),
              onPressed: onCollapse,
            ),
          );
    final glass = context.glass;
    // The window's own buttons are in this row, and it moves the window.
    if (glass.floats) {
      // It lies behind the button, not around it: a handle waits for a second
      // click, and the button would wait with it.
      return Container(
        height: GlassFrame.head - _inset,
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
    message: 'Show the sidebar ($_sidebarKey)',
    child: IconButton(
      icon: Icon(_panel, size: 18, color: context.text2),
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
    final row = _Role(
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
      child: Icon(_plus, size: 12, color: context.onAccent),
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
  Widget build(BuildContext context) => _Role(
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

/// A small dot: something here is waiting.
class Dot extends StatelessWidget {
  final Color color;
  final double size;
  const Dot(this.color, {super.key, this.size = 7});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// Views of one list, as a segmented control.
class Segmented<T> extends StatelessWidget {
  final List<(T, String)> items;
  final T selected;
  final ValueChanged<T>? onChanged;

  /// Keys items as `ValueKey('$keyPrefix-$value')` when given.
  final String? keyPrefix;
  const Segmented({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.keyPrefix,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.onGlassBar ? 4 : 2),
    // On the round pane of a bar, the pane is its bed.
    decoration: context.onGlassBar
        ? null
        : BoxDecoration(
            color: context.well,
            borderRadius: BorderRadius.circular(8),
          ),
    child: Row(
      children: [
        for (final (value, label) in items)
          Expanded(
            child: _Role(
              selected: value == selected,
              child: HoverButton(
                key: keyPrefix == null ? null : ValueKey('$keyPrefix-$value'),
                onPressed: onChanged == null ? null : () => onChanged!(value),
                builder: (context, states) {
                  final on = value == selected;
                  return FocusBorder(
                    focused: states.isFocused,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 26),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: on ? context.plate : null,
                        borderRadius: BorderRadius.circular(
                          context.onGlassBar ? 999 : 6,
                        ),
                        border: on ? Border.all(color: context.stroke) : null,
                      ),
                      // As tall as its text and no shorter than the control.
                      child: Center(
                        heightFactor: 1,
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.caption.copyWith(
                            fontSize: 12.5,
                            color: on
                                ? context.res.textFillColorPrimary
                                : context.text2,
                            fontWeight: on ? FontWeight.w600 : null,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    ),
  );
}

/// The start box: one field for what you bring, its tools under it, and
/// the button that goes.
///
/// Enter goes. With [maxLines] above one the field grows as lines are added
/// and Shift+Enter starts a new line. The button is off while the field is
/// empty, unless [submitWhenEmpty] says an empty box still means something
/// (opening a picker, say).
class AskBox extends StatefulWidget {
  final TextEditingController controller;
  final String placeholder;
  final List<Widget> tools;
  final VoidCallback? onSubmit;
  final String submitTooltip;
  final IconData submitIcon;

  /// What has been chosen so far, shown between the field and the tools.
  final Widget? chosen;

  /// The field's focus, when the page moves it (a shortcut that jumps to
  /// the box). The box keeps its own otherwise.
  final FocusNode? focusNode;
  final bool autofocus;

  /// The field is [minLines] tall and grows to [maxLines] before it scrolls.
  /// One line (the default) is a box for a path or a short question.
  final int minLines, maxLines;

  /// Whether [onSubmit] also runs on an empty field.
  final bool submitWhenEmpty;
  const AskBox({
    super.key,
    required this.controller,
    required this.placeholder,
    required this.submitIcon,
    this.tools = const [],
    this.onSubmit,
    this.submitTooltip = 'Go',
    this.chosen,
    this.focusNode,
    this.autofocus = false,
    this.minLines = 1,
    this.maxLines = 1,
    this.submitWhenEmpty = false,
  }) : assert(minLines >= 1 && maxLines >= minLines);

  @override
  State<AskBox> createState() => _AskBoxState();
}

class _AskBoxState extends State<AskBox> {
  FocusNode? _own;
  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
  }

  @override
  void didUpdateWidget(AskBox old) {
    super.didUpdateWidget(old);
    if (old.focusNode == widget.focusNode) return;
    (old.focusNode ?? _own)?.removeListener(_focusChanged);
    _focus.addListener(_focusChanged);
  }

  @override
  void dispose() {
    (widget.focusNode ?? _own)?.removeListener(_focusChanged);
    _own?.dispose();
    super.dispose();
  }

  void _focusChanged() => setState(() {});

  bool get _ready =>
      widget.onSubmit != null &&
      (widget.submitWhenEmpty || widget.controller.text.trim().isNotEmpty);

  void _submit() {
    if (_ready) widget.onSubmit!();
  }

  /// In a field of several lines Enter still goes; Shift+Enter (or any
  /// other modifier) is left to the field, which starts a new line.
  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (widget.maxLines == 1 || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey != LogicalKeyboardKey.enter &&
        event.logicalKey != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    final keys = HardwareKeyboard.instance;
    if (keys.isShiftPressed ||
        keys.isControlPressed ||
        keys.isAltPressed ||
        keys.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    // An input method is still composing: this Enter picks its candidate.
    if (widget.controller.value.composing.isValid) {
      return KeyEventResult.ignored;
    }
    _submit();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: _quick(context),
    curve: Curves.easeOut,
    decoration: BoxDecoration(
      color: context.card,
      // The box's own edge says where typing goes; the field inside it
      // has no box to say it with.
      border: Border.all(
        color: _focus.hasFocus
            ? context.res.controlStrongStrokeColorDefault
            : context.stroke,
      ),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: const Color(
            0xff1f1e1b,
          ).withValues(alpha: context.dark ? 0 : .06),
          blurRadius: 18,
          offset: const Offset(0, 6),
          spreadRadius: -8,
        ),
      ],
    ),
    padding: const EdgeInsets.fromLTRB(8, 8, 12, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: _key,
          child: TextBox(
            controller: widget.controller,
            focusNode: _focus,
            autofocus: widget.autofocus,
            minLines: widget.minLines,
            maxLines: widget.maxLines,
            placeholder: widget.placeholder,
            style: context.bodyLarge,
            placeholderStyle: context.bodyLarge.copyWith(color: context.text3),
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
            decoration: _bare,
            foregroundDecoration: _bare,
            highlightColor: const Color(0x00000000),
            unfocusedColor: const Color(0x00000000),
            onSubmitted: widget.maxLines == 1 ? (_) => _submit() : null,
          ),
        ),
        if (widget.chosen != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 0, 10),
            child: widget.chosen,
          ),
        Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Wrap(spacing: 8, runSpacing: 8, children: widget.tools),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: widget.submitTooltip,
                // The button follows the text: off while there is nothing
                // to go with.
                child: ListenableBuilder(
                  listenable: widget.controller,
                  builder: (context, _) => _SendButton(
                    icon: widget.submitIcon,
                    label: widget.submitTooltip,
                    onPressed: _ready ? widget.onSubmit : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SendButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  const _SendButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });
  @override
  Widget build(BuildContext context) => _Role(
    enabled: onPressed != null,
    child: HoverButton(
      onPressed: onPressed,
      semanticLabel: label,
      builder: (context, states) => FocusBorder(
        focused: states.isFocused,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: onPressed == null
                ? context.well
                : states.isPressed
                ? context.accent.withValues(alpha: .76)
                : states.isHovered
                ? context.accent.withValues(alpha: .88)
                : context.accent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 17,
            color: onPressed == null ? context.text3 : context.onAccent,
          ),
        ),
      ),
    ),
  );
}

/// A row on the start page: something to pick up, and its one action.
class ResumeRow extends StatelessWidget {
  final String title, note;
  final Widget action;
  final VoidCallback? onPressed;
  final Widget? trailing;
  const ResumeRow({
    super.key,
    required this.title,
    required this.note,
    required this.action,
    this.onPressed,
    this.trailing,
  });
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(height: 1, color: context.divider),
      HoverButton(
        onPressed: onPressed,
        builder: (context, states) => Container(
          color: states.isHovered ? context.subtle : null,
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 12),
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
                      style: context.serif(17),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.caption.copyWith(color: context.text3),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              action,
              ?trailing,
            ],
          ),
        ),
      ),
    ],
  );
}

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
                      icon: Icon(_close, size: 16, color: context.text2),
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
                        duration: _quick(context),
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

// ---------------------------------------------------------------------------
// Search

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
                    Icon(_search, size: 18, color: context.text3),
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
                        decoration: _bare,
                        foregroundDecoration: _bare,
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
  Widget build(BuildContext context) => _Role(
    selected: on,
    onTap: onRun,
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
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

// ---------------------------------------------------------------------------
// Settings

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
        icon: Icon(_close, size: 16, color: context.text2),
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
  Widget build(BuildContext context) => _Role(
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

// ---------------------------------------------------------------------------
// Messages

// One message at a time: a new one takes the place of the last, so quick
// edits never pile messages on top of each other. One slot for each overlay:
// an app with a second window, or a second overlay in its one window, keeps
// a message in each, and a message in one never takes another's away.
final _messageEntries = <OverlayState, OverlayEntry>{};

void _dismissIn(OverlayState overlay) => _messageEntries.remove(overlay)
  ?..remove()
  ..dispose();

/// Takes away the message that is showing, if there is one: a toast, a
/// problem, or whatever [showMessage] put up. For a page that makes its
/// message stale (the thing it spoke of is gone), and for tests.
///
/// With a [context], only the message of the window that context is in;
/// without, every message there is.
void dismissMessage([BuildContext? context]) {
  if (context != null) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay != null) _dismissIn(overlay);
    return;
  }
  for (final overlay in _messageEntries.keys.toList()) {
    _dismissIn(overlay);
  }
}

/// Shows [builder]'s widget at the bottom of the window for [duration].
/// `close` takes it away sooner.
///
/// The clock waits while the pointer rests on the message, and while a
/// [PlainError] in it has its details open, so nothing leaves while it is
/// being read. With [stays] there is no clock: the message is there until
/// `close` is called, [dismissMessage] is, or another message takes its place.
void showMessage(
  BuildContext context, {
  required Widget Function(BuildContext context, VoidCallback close) builder,
  Duration duration = const Duration(seconds: 5),
  bool stays = false,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _dismissIn(overlay);
  late final OverlayEntry entry;
  void close() {
    if (_messageEntries[overlay] == entry) _dismissIn(overlay);
  }

  entry = OverlayEntry(
    builder: (context) => SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          child: _MessageHost(
            duration: stays ? null : duration,
            close: close,
            // The window closed with the message up: nothing left to show.
            onGone: () {
              if (_messageEntries[overlay] != entry) return;
              _messageEntries.remove(overlay);
              entry
                ..remove()
                ..dispose();
            },
            builder: builder,
          ),
        ),
      ),
    ),
  );
  _messageEntries[overlay] = entry;
  overlay.insert(entry);
}

/// Lets what is inside a message stop its clock while it is being read.
class _MessageScope extends InheritedWidget {
  final ValueChanged<bool> hold;
  const _MessageScope({required this.hold, required super.child});

  static void holdIn(BuildContext context, bool held) =>
      context.getInheritedWidgetOfExactType<_MessageScope>()?.hold(held);

  @override
  bool updateShouldNotify(_MessageScope oldWidget) => false;
}

/// One message on screen: it fades in, counts its time down, and waits
/// while it is being read.
class _MessageHost extends StatefulWidget {
  /// Null for a message that stays until it is closed.
  final Duration? duration;
  final VoidCallback close, onGone;
  final Widget Function(BuildContext context, VoidCallback close) builder;
  const _MessageHost({
    required this.duration,
    required this.close,
    required this.onGone,
    required this.builder,
  });
  @override
  State<_MessageHost> createState() => _MessageHostState();
}

class _MessageHostState extends State<_MessageHost>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  var _hovered = false, _held = false;

  // The message comes in by fading and rising a little. An animation the
  // compositor follows, not an `Opacity` built again on every frame.
  late final _arrive = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );
  late final _fade = CurvedAnimation(parent: _arrive, curve: Curves.easeOut);
  late final _rise = Tween(
    begin: const Offset(0, 8),
    end: Offset.zero,
  ).animate(_fade);
  var _started = false;

  @override
  void initState() {
    super.initState();
    _wind();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _arrive.value = 1;
    } else {
      _arrive.forward();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fade.dispose();
    _arrive.dispose();
    widget.onGone();
    super.dispose();
  }

  /// Starts the time over, or stops it while the message is being read.
  void _wind() {
    _timer?.cancel();
    final duration = widget.duration;
    _timer = _hovered || _held || duration == null
        ? null
        : Timer(duration, widget.close);
  }

  void _hover(bool hovered) {
    _hovered = hovered;
    _wind();
  }

  void _hold(bool held) {
    _held = held;
    _wind();
  }

  @override
  Widget build(BuildContext context) => _MessageScope(
    hold: _hold,
    child: MouseRegion(
      onEnter: (_) => _hover(true),
      onExit: (_) => _hover(false),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: FadeTransition(
          opacity: _fade,
          child: AnimatedBuilder(
            animation: _rise,
            builder: (context, child) =>
                Transform.translate(offset: _rise.value, child: child),
            child: widget.builder(context, widget.close),
          ),
        ),
      ),
    ),
  );
}

/// A short message at the bottom of the window, with one way back when the
/// step can be undone.
void showToast(
  BuildContext context,
  String text, {
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(seconds: 5),
}) => showMessage(
  context,
  duration: duration,
  builder: (context, close) => Toast(
    text,
    actionLabel: actionLabel,
    onAction: onAction == null
        ? null
        : () {
            close();
            onAction();
          },
  ),
);

class Toast extends StatelessWidget {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  const Toast(this.text, {super.key, this.actionLabel, this.onAction});
  @override
  Widget build(BuildContext context) {
    // Ink on paper, inverted: the one dark surface in a light window. The
    // theme's ink is the fill, under the text a filled button carries.
    final bg = context.res.textFillColorPrimary;
    final fg = context.onAccent;
    return Container(
      constraints: const BoxConstraints(maxWidth: 560),
      padding: EdgeInsets.fromLTRB(14, 9, onAction == null ? 14 : 8, 9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_check, size: 16, color: fg),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.body.copyWith(color: fg),
            ),
          ),
          if (onAction != null) ...[
            const SizedBox(width: 16),
            _Role(
              child: HoverButton(
                onPressed: onAction,
                builder: (context, states) => FocusBorder(
                  focused: states.isFocused,
                  // The ring is drawn on the toast's ink, so it takes the
                  // toast's own text colour.
                  style: FocusThemeData(
                    primaryBorder: BorderSide(color: fg, width: 2),
                    secondaryBorder: BorderSide(color: bg),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: fg.withValues(
                        alpha: states.isPressed
                            ? .34
                            : states.isHovered
                            ? .26
                            : .16,
                      ),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      actionLabel ?? 'Undo',
                      style: context.bodyStrong.copyWith(color: fg),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Something went wrong, in plain words: what happened, what still works
/// and what to do. The raw message folds away under Details, and a message
/// showing it stays up while they are open.
class PlainError extends StatefulWidget {
  final String title;
  final String? help, details;
  final List<Widget> actions;
  final bool critical;
  final VoidCallback? onClose;
  const PlainError({
    super.key,
    required this.title,
    this.help,
    this.details,
    this.actions = const [],
    this.critical = false,
    this.onClose,
  });
  @override
  State<PlainError> createState() => _PlainErrorState();
}

class _PlainErrorState extends State<PlainError> {
  var _open = false;
  @override
  Widget build(BuildContext context) {
    final fg = widget.critical ? context.bad : context.warn;
    final details = widget.details?.trim();
    return Container(
      constraints: const BoxConstraints(maxWidth: 640),
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: widget.critical ? context.badSoft : context.warnSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(_warning, size: 16, color: fg),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.title, style: context.bodyStrong),
                    if (widget.help != null)
                      Text(widget.help!, style: context.bodySecondary),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ...widget.actions,
              if (details != null && details.isNotEmpty)
                HyperlinkButton(
                  onPressed: () {
                    setState(() => _open = !_open);
                    // As a message, it stays for as long as the details
                    // are open.
                    _MessageScope.holdIn(context, _open);
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Details'),
                      const SizedBox(width: 4),
                      Icon(_open ? _chevronDown : _chevronRight, size: 12),
                    ],
                  ),
                ),
              if (widget.onClose != null)
                IconButton(
                  icon: Icon(_close, size: 14, color: context.text2),
                  onPressed: widget.onClose,
                ),
            ],
          ),
          if (_open && details != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 8, 8, 2),
              child: SelectableText(
                details,
                style: context.mono.copyWith(
                  fontSize: 12,
                  color: context.text2,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A message that needs reading: a warning or a failure, at the bottom of
/// the window, in plain words with the raw text folded away. It leaves by
/// itself after a while, but not while its details are open or the pointer
/// rests on it. With [stays] it does not leave by itself at all: for a
/// problem that still holds, which the person closes when they have read it.
void showProblem(
  BuildContext context,
  String title, {
  String? help,
  String? details,
  bool critical = false,
  bool stays = false,
}) => showMessage(
  context,
  stays: stays,
  duration: Duration(seconds: critical ? 12 : 8),
  builder: (context, close) => PlainError(
    title: title,
    help: help,
    details: details,
    critical: critical,
    onClose: close,
  ),
);
