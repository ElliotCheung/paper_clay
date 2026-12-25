import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';

import '../../theme.dart';
import '../glass/glass.dart';
import 'base.dart';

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
    duration: quick(context),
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
            decoration: bareField,
            foregroundDecoration: bareField,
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
  Widget build(BuildContext context) => Role(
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
