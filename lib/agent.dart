/// One look for the work an assistant does in an app.
///
/// Every app in the family can be operated by an assistant over MCP. This
/// library is how that work is shown, so that it reads the same in each app:
///
/// * **One colour.** What an assistant did, proposes or touched is gold
///   (`context.agentMark` on `context.agentSoft`), under one mark: a line
///   written by hand. It stands still while an assistant is there, and is
///   written again and again while it works. Nothing else in an app is gold.
/// * **Gold is not approval.** An app's green says that its owner accepted
///   something. Finished assistant work stays gold until they do.
/// * **Plain words for where it stands.** [AgentWork] has six states, each
///   with words of its own, and none is told by colour alone.
/// * **Quiet when it is fine.** Finished work says nothing more than what
///   it was. Work that waits for its owner is the loudest thing here.
///
/// The widgets only draw. They know nothing of MCP or of any app's bridge:
/// the app decides what an assistant may do, and passes in the words.
///
/// Import it by name. `paper_clay.dart` does not export it:
///
/// ```dart
/// import 'package:paper_clay/agent.dart';
/// ```
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart';

import 'common.dart';
import 'theme.dart';

/// The glyph that was the mark of an assistant until 0.4.1 (Phosphor's
/// robot). [AgentMark] now draws a written line; an app that wants the
/// glyph back passes it as `icon`.
const agentGlyph = IconData(0xe762, fontFamily: iconFont);

const _working = IconData(0xe094, fontFamily: iconFont);
const _done = IconData(0xe182, fontFamily: iconFont);
const _waiting = IconData(0xe4c2, fontFamily: iconFont);
const _refused = IconData(0xe3de, fontFamily: iconFont);
const _failed = IconData(0xe4e2, fontFamily: iconFont);
const _ended = IconData(0xe3a0, fontFamily: iconFont);
const _chevronDown = IconData(0xe136, fontFamily: iconFont);
const _chevronRight = IconData(0xe13a, fontFamily: iconFont);

/// Where one piece of an assistant's work stands.
///
/// The values are final, as `ChipTone`'s are: an app may switch on them.
enum AgentWork {
  /// The app has the request and is on it.
  working,

  /// Finished in the app. Not the same as accepted by its owner.
  done,

  /// It cannot go on until its owner answers or decides.
  waiting,

  /// The app said no: the assistant asked for something it may not do.
  refused,

  /// It was tried and went wrong.
  failed,

  /// It stopped without finishing: withdrawn, or overtaken.
  ended;

  /// The words for this state, where the app has none of its own.
  String get label => switch (this) {
    working => 'Working',
    done => 'Done',
    waiting => 'Waiting for you',
    refused => 'Refused',
    failed => 'Failed',
    ended => 'Ended',
  };

  /// Whether the work is still open.
  bool get active => this == working || this == waiting;
}

/// Whether an assistant is there at all.
///
/// The values are final, as `ChipTone`'s are: an app may switch on them.
enum AgentPresence {
  /// Assistants are switched off, or none is connected.
  off,

  /// One asks to connect and waits for its owner's answer.
  asking,

  /// One is connected and may work.
  connected,

  /// One is connected, and its owner has paused it.
  paused,
}

IconData _glyphOf(AgentWork state) => switch (state) {
  AgentWork.working => _working,
  AgentWork.done => _done,
  AgentWork.waiting => _waiting,
  AgentWork.refused => _refused,
  AgentWork.failed => _failed,
  AgentWork.ended => _ended,
};

/// The small mark of a state. Work under way is the written line, moving;
/// every other state is a still glyph.
Widget _stateMark(
  AgentWork state,
  Color ink,
  IconData? icon, {
  bool moving = true,
}) => icon == null && state == AgentWork.working
    ? _WrittenLine(size: 12, color: ink, working: moving)
    : Icon(icon ?? _glyphOf(state), size: 12, color: ink);

/// The fill and the ink of a state. Working and done are the assistant's
/// own gold; what needs its owner, or went wrong, takes the app's own
/// warning colours so it cannot be missed; what is over goes quiet.
(Color, Color) _tones(BuildContext context, AgentWork state) => switch (state) {
  AgentWork.working || AgentWork.done => (context.agentSoft, context.agentMark),
  AgentWork.waiting => (context.warnSoft, context.warn),
  AgentWork.refused || AgentWork.failed => (context.badSoft, context.bad),
  AgentWork.ended => (context.subtle, context.text2),
};

Duration _quick(BuildContext context) => MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 140);

/// One stop for a screen reader: the role and the state from here, the
/// label and the tap from the control inside.
class _Role extends StatelessWidget {
  final bool? expanded;
  final Widget child;
  const _Role({this.expanded, required this.child});
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(button: true, expanded: expanded, child: child),
  );
}

/// The assistant's mark, in its gold: one line written by hand, with the
/// pen's tip at its end.
///
/// Put it wherever an app says "an assistant": beside its name, on a
/// sidebar row (`SideRow(leading: AgentMark(size: 17))`), in a heading.
/// With [working] the line is written again and again, which says that the
/// assistant is on something now. It stands still where the system asks for
/// no motion.
class AgentMark extends StatelessWidget {
  final double size;

  /// Draws the mark in the app's error colour: the assistant's work here
  /// collides with something.
  final bool problem;

  /// A glyph in place of the written line, where an app has its own for
  /// assistants. A glyph does not move.
  final IconData? icon;

  /// Whether the assistant is at work now. The line then moves.
  final bool working;
  const AgentMark({
    super.key,
    this.size = 14,
    this.problem = false,
    this.icon,
    this.working = false,
  });
  @override
  Widget build(BuildContext context) {
    final color = problem ? context.bad : context.agentMark;
    return icon == null
        ? _WrittenLine(size: size, color: color, working: working)
        : Icon(icon, size: size, color: color);
  }
}

/// A small dot for whether an assistant is there: green when connected,
/// amber when it asks or is paused, grey when off. Always beside words
/// that say the same.
class AgentPresenceDot extends StatelessWidget {
  final AgentPresence presence;
  final double size;
  const AgentPresenceDot(this.presence, {super.key, this.size = 7});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: switch (presence) {
        AgentPresence.connected => context.ok,
        AgentPresence.asking || AgentPresence.paused => context.warn,
        AgentPresence.off => context.text3,
      },
      shape: BoxShape.circle,
    ),
  );
}

/// One line for a status bar: the assistant's glyph, whether it is there,
/// and what it is doing. A press opens whatever the app keeps behind it.
class AgentPresenceChip extends StatelessWidget {
  /// Who is connected and what it is doing, in the app's words: "Claude
  /// Code, reading the open album", "Assistant off".
  final String label;
  final AgentPresence presence;
  final String? tooltip;
  final IconData? icon;
  final VoidCallback? onPressed;

  /// Whether the assistant is at work now: the mark then moves.
  final bool working;
  const AgentPresenceChip(
    this.label, {
    super.key,
    this.presence = AgentPresence.connected,
    this.tooltip,
    this.icon,
    this.onPressed,
    this.working = false,
  });

  @override
  Widget build(BuildContext context) {
    final chip = _Role(
      child: HoverButton(
        onPressed: onPressed,
        builder: (context, states) => FocusBorder(
          focused: states.isFocused,
          child: AnimatedContainer(
            duration: _quick(context),
            constraints: const BoxConstraints(minHeight: 34),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: states.isHovered && onPressed != null
                  ? context.subtle
                  : const Color(0x00000000),
              borderRadius: Metrics.controlRadius,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AgentMark(size: 12, icon: icon, working: working),
                const SizedBox(width: 6),
                AgentPresenceDot(presence),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.caption,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? chip : Tooltip(message: tooltip!, child: chip);
  }
}

/// Says that an assistant had a hand in something: "Added by assistant",
/// "Assistant drafted".
///
/// The full tag is a gold pill with the words in it. [compact] is the
/// glyph alone in a small gold circle, for a crowded row; the words are
/// then its tooltip and what a screen reader says.
class AgentTag extends StatelessWidget {
  final String label;
  final bool compact;

  /// The assistant's work here collides with something: the glyph and the
  /// words turn to the app's error colour.
  final bool problem;
  final IconData? icon;

  /// Whether the assistant is at work on this now: the mark then moves.
  final bool working;
  const AgentTag(
    this.label, {
    super.key,
    this.compact = false,
    this.problem = false,
    this.icon,
    this.working = false,
  });

  @override
  Widget build(BuildContext context) {
    final ink = problem ? context.bad : context.agentMark;
    if (compact) {
      // The tooltip is also what a screen reader says.
      return Tooltip(
        message: label,
        child: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: context.agentSoft,
            shape: BoxShape.circle,
          ),
          child: AgentMark(
            size: 12,
            problem: problem,
            icon: icon,
            working: working,
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: context.agentSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AgentMark(size: 12, problem: problem, icon: icon, working: working),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.caption.copyWith(color: ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Where a piece of assistant work stands, as a pill: a glyph and the
/// words, in the colours of the state.
class AgentWorkChip extends StatelessWidget {
  final AgentWork state;

  /// The words, where the app's fit better than [AgentWork.label]: "Done
  /// in app", "Asks you".
  final String? label;
  final IconData? icon;
  const AgentWorkChip(this.state, {super.key, this.label, this.icon});

  @override
  Widget build(BuildContext context) {
    final (fill, ink) = _tones(context, state);
    // In a line that already moves, this mark stands still: one thing
    // moves at a time.
    final moving =
        context.dependOnInheritedWidgetOfExactType<_MovesAlready>() == null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _stateMark(state, ink, icon, moving: moving),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label ?? state.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.caption.copyWith(color: ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Says that the line around a chip shows the moving mark itself.
class _MovesAlready extends InheritedWidget {
  const _MovesAlready({required super.child});
  @override
  bool updateShouldNotify(_MovesAlready old) => false;
}

/// One thing an assistant did or asked for, as a line of a list.
///
/// Finished work is quiet: its glyph and what it was. Any other state adds
/// its words as a chip, so a list is read by its exceptions. With [details]
/// the line opens on a press to show them.
class AgentWorkRow extends StatefulWidget {
  /// What it was, in the app's words: "Proposed track titles".
  final String title;
  final AgentWork state;

  /// The words for the state, where the app's fit better. Given for
  /// [AgentWork.done] too, they are shown.
  final String? stateLabel;

  /// When, already formatted: "14:05".
  final String? time;

  /// One more line under the title.
  final String? detail;

  /// The whole account, shown when the line is opened.
  final Widget? details;
  final bool initiallyOpen;
  final Widget? trailing;
  const AgentWorkRow(
    this.title, {
    super.key,
    this.state = AgentWork.done,
    this.stateLabel,
    this.time,
    this.detail,
    this.details,
    this.initiallyOpen = false,
    this.trailing,
  });

  @override
  State<AgentWorkRow> createState() => _AgentWorkRowState();
}

class _AgentWorkRowState extends State<AgentWorkRow> {
  late var _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final (_, ink) = _tones(context, w.state);
    final spoken = w.stateLabel != null || w.state != AgentWork.done;
    Widget line(bool hovered) => AnimatedContainer(
      duration: _quick(context),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      decoration: BoxDecoration(
        color: hovered ? context.subtle : const Color(0x00000000),
        borderRadius: Metrics.controlRadius,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (w.time != null)
            SizedBox(width: 44, child: Text(w.time!, style: context.caption)),
          Padding(
            padding: const EdgeInsets.only(top: 3, right: 8),
            child: _stateMark(w.state, ink, null),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(w.title),
                if (w.detail != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(w.detail!, style: context.caption),
                  ),
                if (spoken)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: _MovesAlready(
                      child: AgentWorkChip(w.state, label: w.stateLabel),
                    ),
                  ),
              ],
            ),
          ),
          if (w.trailing != null) ...[const SizedBox(width: 8), w.trailing!],
          if (w.details != null)
            Padding(
              padding: const EdgeInsets.only(left: 8, top: 3),
              child: Icon(
                _open ? _chevronDown : _chevronRight,
                size: 12,
                color: context.text3,
              ),
            ),
        ],
      ),
    );
    if (w.details == null) return line(false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Role(
          expanded: _open,
          child: HoverButton(
            onPressed: () => setState(() => _open = !_open),
            builder: (context, states) => FocusBorder(
              focused: states.isFocused,
              child: line(states.isHovered),
            ),
          ),
        ),
        if (_open)
          Padding(
            padding: EdgeInsets.fromLTRB(
              (w.time == null ? 0 : 44) + 26,
              2,
              6,
              8,
            ),
            child: w.details,
          ),
      ],
    );
  }
}

/// Marks what an assistant's work touches: a gold wash, a gold bar down
/// the left edge and the glyph in the corner.
///
/// It only decorates. The child keeps its size and its place whether
/// [active] or not, so a mark coming or going moves nothing, and the focus
/// stays where it was.
class AgentTouched extends StatelessWidget {
  final bool active;

  /// What the assistant is doing here: the glyph's tooltip, and what a
  /// screen reader says while the mark is on.
  final String? label;
  final IconData? icon;
  final Widget child;
  const AgentTouched({
    super.key,
    required this.active,
    this.label,
    this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    const clear = Color(0x00000000);
    final glyph = ExcludeSemantics(child: AgentMark(size: 12, icon: icon));
    return Semantics(
      label: active ? label : null,
      child: AnimatedContainer(
        duration: _quick(context),
        decoration: BoxDecoration(
          color: active ? context.agentSoft : clear,
          border: Border(
            left: BorderSide(
              width: 3,
              color: active ? context.agentMark : clear,
            ),
          ),
        ),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 6, right: 14),
              child: child,
            ),
            if (active)
              Positioned(
                top: 2,
                right: 1,
                child: label == null
                    ? glyph
                    : Tooltip(
                        message: label!,
                        excludeFromSemantics: true,
                        child: glyph,
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A change an assistant suggests, waiting for its owner: what it is, the
/// buttons that decide it, and under them the change itself and the reason
/// the assistant gave.
///
/// It is gold, and stays gold: accepting it is the app's to show, in the
/// app's own way, once its owner has pressed the button.
class AgentProposal extends StatelessWidget {
  /// Who suggests what: "Claude Code suggests: join these two paragraphs".
  final String title;

  /// The buttons that decide it, the one that accepts first.
  final List<Widget> actions;

  /// The change itself: a before and after, the new values.
  final Widget? child;

  /// Why, in the assistant's words. Shown as its claim, under the change.
  final String? reason;
  final IconData? icon;
  const AgentProposal({
    super.key,
    required this.title,
    this.actions = const [],
    this.child,
    this.reason,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final head = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: AgentMark(size: 15, icon: icon),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: context.body.copyWith(
              fontSize: 13,
              color: context.agentMark,
            ),
          ),
        ),
      ],
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: context.agentSoft,
        borderRadius: Metrics.controlRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (actions.isEmpty)
            head
          else
            SideOrBelow(
              indent: 23,
              children: [
                head,
                Wrap(spacing: 6, runSpacing: 6, children: actions),
              ],
            ),
          if (child != null)
            Padding(padding: const EdgeInsets.only(top: 6), child: child),
          if (reason != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(reason!, style: context.caption),
            ),
        ],
      ),
    );
  }
}

/// An assistant wants something from its owner before it can go on: to
/// connect, or an answer. A banner with what it asks, what a yes means, and
/// the buttons.
///
/// It is announced to a screen reader when it appears. Say in [description]
/// what the assistant will and will not be able to do, so the yes is an
/// informed one.
class AgentAsk extends StatelessWidget {
  /// Who asks for what: "Claude Code asks to work on your books".
  final String title;

  /// What a yes allows, and what it does not.
  final String? description;

  /// The buttons, the one that says yes first, a way to decline always.
  final List<Widget> actions;

  /// Anything more the ask needs: a field for the answer.
  final Widget? child;
  final IconData? icon;
  const AgentAsk({
    super.key,
    required this.title,
    this.description,
    this.actions = const [],
    this.child,
    this.icon,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: context.agentSoft,
        border: Border.all(color: context.agentMark.withValues(alpha: .35)),
        borderRadius: Metrics.cardRadius,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: AgentMark(size: 16, icon: icon),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.bodyStrong),
                if (description != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(description!, style: context.bodySecondary),
                  ),
                if (child != null)
                  Padding(padding: const EdgeInsets.only(top: 8), child: child),
                if (actions.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Wrap(spacing: 8, runSpacing: 8, children: actions),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

// ---------------------------------------------------------------------
// The written line.

/// Drawings in one round of writing, and how long each stays.
const _drawings = 16;
const _drawingTime = Duration(milliseconds: 125);

/// One take of the line by hand: how far it strays from its path, how its
/// weight swells, and the shape of the tip. Each is a few sine waves, as
/// (size, turns, start).
typedef _Take = ({
  List<(double, double, double)> line,
  List<(double, double, double)> weight,
  List<(double, double, double)> tip,
});

/// Four takes. A still mark is the first; a moving one is drawn from each
/// in turn, so the line breathes as a line redrawn by hand does.
const List<_Take> _takes = [
  (
    line: [(0.6952, 1, 2.3244), (0.3926, 2, 3.8050), (0.2878, 4, 1.6295)],
    weight: [(0.7990, 2, 2.2876), (0.4461, 3, 4.8184)],
    tip: [(0.9824, 1, 0.5754), (0.3473, 2, 4.6241), (0.2592, 4, 1.5807)],
  ),
  (
    line: [(0.9623, 1, 1.6325), (0.3985, 2, 5.4796), (0.2476, 3, 0.1695)],
    weight: [(0.6974, 1, 1.5461), (0.4653, 3, 5.8203)],
    tip: [(0.7295, 1, 2.4807), (0.2889, 2, 2.2976), (0.1861, 3, 0.2356)],
  ),
  (
    line: [(0.8728, 1, 5.8766), (0.4041, 2, 3.9648), (0.2233, 3, 6.1731)],
    weight: [(0.9913, 1, 5.5292), (0.3756, 3, 2.5563)],
    tip: [(0.7898, 2, 0.8960), (0.2819, 3, 3.0318), (0.2561, 4, 4.3390)],
  ),
  (
    line: [(0.9655, 1, 2.7578), (0.3355, 3, 2.3900), (0.2325, 4, 5.5058)],
    weight: [(0.8469, 1, 2.8681), (0.4127, 3, 4.6107)],
    tip: [(0.8088, 2, 6.0348), (0.3340, 3, 0.6921), (0.1824, 4, 5.1218)],
  ),
];

double _waves(List<(double, double, double)> waves, double at) {
  var sum = 0.0;
  for (final (size, turns, start) in waves) {
    sum += size * math.sin(turns * at + start);
  }
  return sum;
}

double _ease(double t) => .5 - .5 * math.cos(math.pi * t);

/// One clock for every mark that moves. However many assistants' marks a
/// page shows at work, a list of forty rows say, there is one timer, and
/// each tick only asks the marks to be painted again: no widget is built.
/// It runs while a moving mark is on a page and stops with the last one.
class _MarkClock extends ChangeNotifier {
  _MarkClock._();
  static final instance = _MarkClock._();

  // A timer, not a ticker: the mark changes eight times a second, and a
  // page that shows it still comes to rest between two drawings.
  Timer? _timer;

  /// Which drawing of the round is showing.
  var drawing = 0;

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    if (_timer != null) return;
    drawing = 0;
    _timer = Timer.periodic(_drawingTime, (_) {
      drawing = (drawing + 1) % _drawings;
      notifyListeners();
    });
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (hasListeners) return;
    _timer?.cancel();
    _timer = null;
  }
}

/// The assistant's mark: a line written by hand. At rest it is the whole
/// line; at work it is written in, held a moment and taken up from its
/// start, eight drawings a second.
class _WrittenLine extends StatelessWidget {
  final double size;
  final Color color;
  final bool working;
  const _WrittenLine({
    required this.size,
    required this.color,
    required this.working,
  });

  @override
  Widget build(BuildContext context) {
    final moves =
        working &&
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    return SizedBox.square(
      dimension: size,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _WrittenLinePainter(
            color,
            clock: moves ? _MarkClock.instance : null,
          ),
        ),
      ),
    );
  }
}

/// Draws the line on a square of 24 units, scaled to the size it is given.
class _WrittenLinePainter extends CustomPainter {
  final Color color;

  /// What moves the line; null at rest. The painter is painted again on
  /// each of its ticks, with no widget built.
  final _MarkClock? clock;
  const _WrittenLinePainter(this.color, {required this.clock})
    : super(repaint: clock);

  /// How far through one round of writing, from 0 to 1; null at rest.
  double? get phase => clock == null ? null : clock!.drawing / _drawings;

  /// Which hand the line is drawn in now.
  int get take => clock == null ? 0 : (clock!.drawing ~/ 2) % _takes.length;

  static Offset _path(double u) => Offset(
    3.4 + 17.2 * u,
    12.6 + 3.9 * math.sin(2 * math.pi * 1.25 * u + .4) * (1 - .25 * u),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 24;
    final hand = _takes[take];
    var from = 0.0, to = 1.0;
    if (phase case final phase?) {
      if (phase < .55) {
        to = _ease(phase / .55);
      } else if (phase >= .7) {
        from = _ease((phase - .7) / .3);
      }
    }
    final steps = math.max(2, (60 * (to - from)).floor());
    final us = [
      for (var k = 0; k <= steps; k++) from + (to - from) * k / steps,
    ];
    final on = [for (final u in us) _path(u)];
    // Each point strays a little to the side of the path, by where it is
    // on the whole line, so a piece of the line strays as the whole does.
    final points = <Offset>[];
    for (var i = 0; i <= steps; i++) {
      final along = on[math.min(steps, i + 1)] - on[math.max(0, i - 1)];
      final length = along.distance == 0 ? 1.0 : along.distance;
      final aside = Offset(along.dy / length, -along.dx / length);
      points.add(
        (on[i] + aside * (_waves(hand.line, 2 * math.pi * us[i]) * .4)) * s,
      );
    }
    final pen = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;
    for (var i = 0; i < steps; i++) {
      final swell =
          1 + .10 * _waves(hand.weight, 2 * math.pi * i / (steps + 1));
      pen.strokeWidth = 2.3 * swell * s;
      canvas.drawLine(points[i], points[i + 1], pen);
    }
    // The pen's tip: a dab that is nearly round, never quite.
    final tip = Path();
    for (var k = 0; k < 40; k++) {
      final a = 2 * math.pi * k / 40;
      final r = 2.15 * (1 + .15 * _waves(hand.tip, a)) * s;
      final at = points.last + Offset(math.cos(a), math.sin(a)) * r;
      k == 0 ? tip.moveTo(at.dx, at.dy) : tip.lineTo(at.dx, at.dy);
    }
    canvas.drawPath(
      tip..close(),
      Paint()
        ..color = color
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_WrittenLinePainter old) =>
      old.color != color || old.clock != clock;
}
