import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';

import '../../theme.dart';
import '../glass/glass.dart';
import 'keys.dart';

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
      AppKeys.name(keys),
      style: context.caption.copyWith(fontSize: 11, color: context.text3),
    ),
  );
}
