import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';

import '../../theme.dart';
import 'base.dart';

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
          Icon(glyphCheck, size: 16, color: fg),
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
            Role(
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
                child: Icon(glyphWarning, size: 16, color: fg),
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
                      Icon(_open ? glyphDown : glyphRight, size: 12),
                    ],
                  ),
                ),
              if (widget.onClose != null)
                IconButton(
                  icon: Icon(glyphClose, size: 14, color: context.text2),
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
