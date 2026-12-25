/// One look for the work an assistant does in an app.
///
/// Every app in the family can be operated by an assistant over MCP. This
/// library is how that work is shown, so that it reads the same in each app:
///
/// * **Gold is the assistant's hand.** What it did, proposes or touched is
///   gold (`context.agentMark` on `context.agentSoft`), under one mark: a
///   line written by hand. While it works, the mark is drawn for the kind of
///   work it is on ([AgentTask]) and moves, and a light goes over the words.
///   Nothing else in an app is gold.
/// * **Clay is its owner's turn.** What waits for them is on plain paper
///   with a hairline round it, under a clay bubble with a question in it: the
///   app's one accent, as on the button that answers. It stands still, so it
///   is never mistaken for work that goes on by itself.
/// * **Gold is not approval.** An app's green says that its owner accepted
///   something. Finished assistant work stays gold until they do.
/// * **Plain words for where it stands.** [AgentWork] has six states, each
///   with words of its own, and none is told by colour alone.
/// * **Quiet when it is fine.** Finished work says nothing more than what
///   it was.
///
/// What the assistant is on now, and what waits for its owner, in one piece
/// for a sidebar: `AgentNow` in `agent_now.dart`.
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

import 'package:fluent_ui/fluent_ui.dart';

import 'agent_task.dart';
import 'common.dart';
import 'src/agent_ink.dart';
import 'src/glass/glass.dart';
import 'theme.dart';

/// The glyph that was the mark of an assistant until 0.4.1 (Phosphor's
/// robot). [AgentMark] now draws a written line; an app that wants the
/// glyph back passes it as `icon`.
const agentGlyph = IconData(0xe762, fontFamily: iconFont);

const _done = IconData(0xe182, fontFamily: iconFont);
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

/// The mark of a state. Work under way is drawn for its kind, and moves.
/// What waits for its owner is the bubble that asks, which knocks when it
/// appears. Every other state is a still glyph, and finished work of a kind
/// the still drawing of it.
Widget _stateMark(
  AgentWork state,
  Color ink, {
  required double size,
  Color? through,
  IconData? icon,
  AgentTask? task,
  bool moving = true,
}) {
  if (icon != null) return Icon(icon, size: 12, color: ink);
  final glyph = switch (state) {
    AgentWork.working || AgentWork.waiting => null,
    AgentWork.done => task == null ? _done : null,
    AgentWork.refused => _refused,
    AgentWork.failed => _failed,
    AgentWork.ended => _ended,
  };
  if (glyph != null) return Icon(glyph, size: 12, color: ink);
  if (state == AgentWork.waiting) {
    return InkKnock(size: size, color: ink, through: through, knocks: moving);
  }
  return InkMark(
    InkFigure.of(task ?? AgentTask.working),
    size: size,
    color: ink,
    moving: moving && state == AgentWork.working,
  );
}

/// The fill, the ink and the edge of a state. Working and done are the
/// assistant's own gold. What waits for its owner is clay on plain paper with
/// a hairline round it: the only one of them with an edge, so it is told from
/// work by its shape as well. What went wrong takes the app's error colour,
/// and what is over goes quiet.
({Color fill, Color ink, Color? edge}) _tones(
  BuildContext context,
  AgentWork state,
) => switch (state) {
  AgentWork.working || AgentWork.done => (
    fill: context.agentSoft,
    ink: context.agentMark,
    edge: null,
  ),
  AgentWork.waiting => (
    fill: context.card,
    ink: context.accent,
    edge: context.accent.withValues(alpha: .45),
  ),
  AgentWork.refused ||
  AgentWork.failed => (fill: context.badSoft, ink: context.bad, edge: null),
  AgentWork.ended => (fill: context.subtle, ink: context.text2, edge: null),
};

/// A mark and a few words in a pill.
class _Pill extends StatelessWidget {
  final ({Color fill, Color ink, Color? edge}) tones;
  final Widget mark;
  final String label;
  const _Pill(this.tones, {required this.mark, required this.label});
  @override
  Widget build(BuildContext context) => Container(
    // An edge takes its line out of the room inside, so every pill is as
    // tall as the next.
    padding: tones.edge == null
        ? const EdgeInsets.symmetric(horizontal: 8, vertical: 2)
        : const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
    decoration: BoxDecoration(
      color: tones.fill,
      border: tones.edge == null ? null : Border.all(color: tones.edge!),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.caption.copyWith(color: tones.ink),
          ),
        ),
      ],
    ),
  );
}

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
/// assistant is on something now; with a [task] as well, the drawing says
/// what. It stands still where the system asks for no motion.
class AgentMark extends StatelessWidget {
  final double size;

  /// Draws the mark in the app's error colour: the assistant's work here
  /// collides with something.
  final bool problem;

  /// A glyph in place of the drawing, where an app has its own for
  /// assistants. A glyph does not move.
  final IconData? icon;

  /// Whether the assistant is at work now. The drawing then moves.
  final bool working;

  /// The kind of work, which decides what is drawn: lines being read, a pen
  /// that writes. Without it, the assistant's own line.
  final AgentTask? task;

  /// The assistant asks its owner something: the bubble with a question in
  /// it, in the app's accent. It knocks when it appears and is then still.
  final bool waiting;

  /// What the assistant wants to do is on hold: it goes on by itself once
  /// the app is free, and its owner need not do anything. Two still strokes.
  final bool held;
  const AgentMark({
    super.key,
    this.size = 14,
    this.problem = false,
    this.icon,
    this.working = false,
    this.task,
    this.waiting = false,
    this.held = false,
  });
  @override
  Widget build(BuildContext context) {
    final color = problem
        ? context.bad
        : waiting
        ? context.accent
        : context.agentMark;
    if (icon != null) return Icon(icon, size: size, color: color);
    if (waiting) {
      return InkKnock(size: size, color: color, through: context.onAccent);
    }
    return InkMark(
      held ? InkFigure.paused : InkFigure.of(task ?? AgentTask.working),
      size: size,
      color: color,
      moving: working,
    );
  }
}

/// A small dot for whether an assistant is there: green when connected, clay
/// when it asks to be let in, amber when paused, grey when off. Always beside
/// words that say the same.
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
        AgentPresence.asking => context.accent,
        AgentPresence.paused => context.warn,
        AgentPresence.off => context.text3,
      },
      shape: BoxShape.circle,
    ),
  );
}

/// One line for a status bar: the assistant's glyph, whether it is there,
/// and what it is doing. A press opens whatever the app keeps behind it.
///
/// One line is little: who, what and on what do not fit it. A sidebar has
/// room for `AgentNow` (`agent_now.dart`), which also says what waits.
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

  /// The kind of work, which decides what the mark draws.
  final AgentTask? task;
  const AgentPresenceChip(
    this.label, {
    super.key,
    this.presence = AgentPresence.connected,
    this.tooltip,
    this.icon,
    this.onPressed,
    this.working = false,
    this.task,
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
                AgentMark(size: 14, icon: icon, working: working, task: task),
                const SizedBox(width: 6),
                AgentPresenceDot(presence),
                const SizedBox(width: 6),
                Flexible(
                  child: InkGleam(
                    light: context.agentMark,
                    moving: working,
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.caption,
                    ),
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
/// drawing alone in a small gold circle, for a crowded row; the words are
/// then its tooltip and what a screen reader says.
///
/// With [waiting] it says that the assistant asks its owner something about
/// this: clay on plain paper, or the bubble by itself.
class AgentTag extends StatelessWidget {
  final String label;
  final bool compact;

  /// The assistant's work here collides with something: the tag turns to the
  /// app's error colour.
  final bool problem;
  final IconData? icon;

  /// Whether the assistant is at work on this now: the mark then moves.
  final bool working;

  /// What it does or did here, which decides what the mark draws.
  final AgentTask? task;

  /// Whether this waits for its owner.
  final bool waiting;

  /// Whether what the assistant wants to do here is on hold, and goes on by
  /// itself.
  final bool held;

  /// Whether nothing shows through a [compact] tag, for one that lies on a
  /// picture: the gold of the dark theme is lost on white paper.
  final bool solid;
  const AgentTag(
    this.label, {
    super.key,
    this.compact = false,
    this.problem = false,
    this.icon,
    this.working = false,
    this.task,
    this.waiting = false,
    this.held = false,
    this.solid = false,
  });

  @override
  Widget build(BuildContext context) {
    final asks = waiting && !problem;
    final tones = _tones(
      context,
      problem
          ? AgentWork.failed
          : asks
          ? AgentWork.waiting
          : AgentWork.done,
    );
    if (compact) {
      final fill = asks ? context.accentSoft : tones.fill;
      // The tooltip is also what a screen reader says.
      return Tooltip(
        message: label,
        child: Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          // A bubble is a shape of its own and fills the place. Every other
          // mark lies on the assistant's gold.
          decoration: asks && icon == null
              ? null
              : BoxDecoration(
                  color: solid ? Color.alphaBlend(fill, context.card) : fill,
                  shape: BoxShape.circle,
                ),
          child: AgentMark(
            size: asks && icon == null ? 19 : 14,
            problem: problem,
            icon: icon,
            working: working,
            task: task,
            waiting: asks,
            held: held,
          ),
        ),
      );
    }
    return _Pill(
      tones,
      label: label,
      mark: AgentMark(
        size: icon == null ? 14 : 12,
        problem: problem,
        icon: icon,
        working: working,
        task: task,
        waiting: asks,
        held: held,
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

  /// The kind of work, which decides what the mark draws while it goes on
  /// and when it is done.
  final AgentTask? task;
  const AgentWorkChip(
    this.state, {
    super.key,
    this.label,
    this.icon,
    this.task,
  });

  @override
  Widget build(BuildContext context) {
    final tones = _tones(context, state);
    // In a line that already moves, this mark stands still: one thing
    // moves at a time.
    final moving =
        context.dependOnInheritedWidgetOfExactType<_MovesAlready>() == null;
    return _Pill(
      tones,
      label: label ?? state.label,
      mark: _stateMark(
        state,
        tones.ink,
        size: 14,
        through: context.onAccent,
        icon: icon,
        task: task,
        moving: moving,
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

  /// The kind of work. The line then begins with the drawing of it, so that
  /// a list says at a glance what was read, what was looked at and what was
  /// written.
  final AgentTask? task;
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
    this.task,
  });

  @override
  State<AgentWorkRow> createState() => _AgentWorkRowState();
}

/// The mark at the start of a line.
const _rowMark = 16.0;

class _AgentWorkRowState extends State<AgentWorkRow> {
  late var _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final ink = _tones(context, w.state).ink;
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
            padding: const EdgeInsets.only(top: 2, right: 8),
            // A glyph is smaller than a drawing. Both have the same place.
            child: SizedBox.square(
              dimension: _rowMark,
              child: Center(
                child: _stateMark(
                  w.state,
                  ink,
                  size: _rowMark,
                  through: context.onAccent,
                  task: w.task,
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkGleam(
                  light: context.agentMark,
                  moving: w.state == AgentWork.working,
                  child: Text(w.title),
                ),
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
              (w.time == null ? 0 : 44) + 6 + _rowMark + 8,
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
/// the left edge and the mark in the corner.
///
/// By itself it is still: the assistant was here. With [working] it is at
/// work here now, and how that looks depends on the [task]: a soft light goes
/// over what it reads, the edges of what it looks at glow and dim, and the bar
/// is written by hand while it writes. With [progress] a line is written along
/// the foot as far as the work is. With [waiting] the assistant asks something
/// about this, and it is clay and still.
///
/// Reading is the lightest of them, a light on a faint wash and no more: it
/// is what an assistant does most, over whole pages at a time, and it changes
/// nothing. So let the mark go once it has read on, and keep it on what it
/// wrote, where its owner will look for it.
///
/// A [picture] is left as it is, with a line round its edge and the light
/// within: a scan, or the part of one that is looked at.
///
/// A card is left as it is too. Give its [corners], and its own edge is gone
/// over in gold by hand, in place of the wash and the bar: they are drawn for
/// a row or a paragraph, and round a card that has a surface, a hairline and
/// round corners of its own they are the wrong shape.
///
/// It only decorates. The child keeps its size and its place whether
/// [active] or not, so a mark coming or going moves nothing, and the focus
/// stays where it was.
class AgentTouched extends StatelessWidget {
  final bool active;

  /// What the assistant is doing here: the mark's tooltip, and what a
  /// screen reader says while the mark is on.
  final String? label;
  final IconData? icon;

  /// Whether it is at work here now, not only just before.
  final bool working;

  /// The kind of work, which decides the mark and how the work shows.
  final AgentTask? task;

  /// How far it is, from 0 to 1, where that is known: a track being listened
  /// to.
  final double? progress;

  /// Whether this waits for its owner.
  final bool waiting;

  /// Whether [child] is a picture, such as a scan. Nothing is laid over it or
  /// set beside it then: there is a line round its edge, with a light within
  /// while the assistant is at it, and the mark lies on a disc in the corner,
  /// to be seen on any paper.
  ///
  /// Without a [label] there is no mark, for a picture that can be moved and
  /// enlarged under one that stays where it is, and for a part of a picture.
  final bool picture;

  /// The room kept free on either side of [child], [active] or not: on the
  /// left after the bar, on the right for the mark. A [picture] has none.
  ///
  /// Text with margins of its own needs none: it then loses only the 3 px of
  /// the bar, and its lines break where they would without an assistant.
  final EdgeInsetsGeometry padding;

  /// The corners of [child], where it is a card: something with a surface, a
  /// hairline round it and round corners of its own, such as a question to
  /// settle. `Metrics.cardRadius` for a card of the kit.
  ///
  /// A card is left as it is, as a [picture] is. No wash lies behind it and
  /// no bar stands beside it, which would both be the wrong shape. Its own
  /// edge is gone over in the assistant's gold instead, by hand, and the mark
  /// lies in its top right corner. While the assistant is at it the line is
  /// faint and the work shows on it: a light goes over the card, or the line
  /// is written round it. With [progress] the foot of the line is in full ink
  /// as far as the work is, and the mark moves. Still and whole, it says that
  /// the assistant was here. With [waiting] it is clay.
  ///
  /// It has no [padding]: the card keeps the whole width.
  final BorderRadius? corners;

  /// Whether the mark lies in the top right corner of a card ([corners]).
  ///
  /// Leave it out where that corner is not free, as over a paragraph of
  /// running text, whose first line may end there. The edge still says where
  /// the assistant is, and the app says elsewhere what the work is.
  final bool cornerMark;
  final Widget child;
  const AgentTouched({
    super.key,
    required this.active,
    this.label,
    this.icon,
    this.working = false,
    this.task,
    this.progress,
    this.waiting = false,
    this.picture = false,
    this.padding = const EdgeInsets.only(left: 6, right: 14),
    this.corners,
    this.cornerMark = true,
    required this.child,
  });

  /// The bar down the left edge.
  static const _bar = 3.0;

  /// How long it takes to come or to go. It comes at once and dries slowly,
  /// so the eye can still find what was touched a moment ago.
  Duration _takes(BuildContext context) =>
      active || MediaQuery.disableAnimationsOf(context)
      ? _quick(context)
      : const Duration(milliseconds: 600);

  Widget _onPicture(BuildContext context) {
    final ink = waiting ? context.accent : context.agentMark;
    final works = active && working && !waiting;
    return Semantics(
      label: active ? label : null,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          child,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: active ? 1 : 0,
                duration: _takes(context),
                child: RepaintBoundary(
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      border: Border.all(color: ink, width: 1.5),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: CustomPaint(
                      painter: works && inkMoves(context)
                          ? InkPassPainter(
                              InkPass.look,
                              ink,
                              edge: 0,
                              clock: InkClock.instance,
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (active && label != null)
            Positioned(
              top: 6,
              right: 6,
              child: ExcludeSemantics(
                child: AgentTag(
                  label!,
                  compact: true,
                  icon: icon,
                  working: works,
                  task: task,
                  waiting: waiting,
                  solid: true,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _onCard(BuildContext context, BorderRadius corners) {
    final ink = waiting ? context.accent : context.agentMark;
    final works = active && working && !waiting;
    final pass = InkPass.of(task);
    final moves = works && progress == null && inkMoves(context);
    final reads = moves && pass == InkPass.read;
    final mark = ExcludeSemantics(
      child: AgentMark(
        size: 14,
        icon: icon,
        task: task,
        waiting: waiting,
        // One thing moves at a time. The foot of the line goes on too slowly
        // to be seen moving, so the mark says that the work goes on.
        working: works && progress != null,
      ),
    );
    return Semantics(
      label: active ? label : null,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          child,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: active ? 1 : 0,
                duration: _takes(context),
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: InkEdgePainter(
                      pass,
                      ink,
                      corners: corners,
                      works: works && (moves || progress != null),
                      progress: works ? progress : null,
                      dark: context.dark,
                      clock: moves ? InkClock.instance : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // As on a row: while a light goes over it, that says enough.
          if (active && cornerMark && !reads)
            Positioned(
              top: 9,
              right: 11,
              child: label == null
                  ? mark
                  : Tooltip(
                      message: label!,
                      excludeFromSemantics: true,
                      child: mark,
                    ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (picture) return _onPicture(context);
    if (corners case final corners?) return _onCard(context, corners);
    const clear = Color(0x00000000);
    final (wash, ink) = waiting
        ? (context.accentSoft, context.accent)
        : (context.agentSoft, context.agentMark);
    final works = active && working && !waiting;
    final pass = InkPass.of(task);
    final moves = works && progress == null && inkMoves(context);
    final reads = works && progress == null && pass == InkPass.read;
    final mark = ExcludeSemantics(
      child: AgentMark(size: 12, icon: icon, task: task, waiting: waiting),
    );
    return Semantics(
      label: active ? label : null,
      child: AnimatedContainer(
        duration: _takes(context),
        decoration: BoxDecoration(
          color: !active
              ? clear
              : reads
              ? wash.withValues(alpha: wash.a * .4)
              : wash,
          border: Border(
            left: BorderSide(
              width: _bar,
              // While the bar is written, what is there before is faint.
              color: !active
                  ? clear
                  : reads || moves && pass == InkPass.write
                  ? ink.withValues(alpha: .28)
                  : ink,
            ),
          ),
        ),
        child: Stack(
          fit: StackFit.passthrough,
          // The work reaches out over the bar beside it.
          clipBehavior: Clip.none,
          children: [
            if (works && (moves || progress != null))
              Positioned(
                left: -_bar,
                top: 0,
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: InkPassPainter(
                        pass,
                        ink,
                        edge: _bar,
                        progress: progress,
                        dark: context.dark,
                        clock: moves ? InkClock.instance : null,
                      ),
                    ),
                  ),
                ),
              ),
            Padding(padding: padding, child: child),
            // While a light goes over it, that says enough. A drawing on each
            // of the lines it reads would be one too many.
            if (active && !(reads && moves))
              Positioned(
                top: 2,
                right: 1,
                child: label == null
                    ? mark
                    : Tooltip(
                        message: label!,
                        excludeFromSemantics: true,
                        child: mark,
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
/// connect, or an answer. A card with what it asks under the clay bubble,
/// what a yes means, and the buttons.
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
      decoration: context.onGlass
          ? null
          : BoxDecoration(
              color: context.card,
              border: Border.all(color: context.stroke),
              borderRadius: Metrics.cardRadius,
            ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: AgentMark(size: 20, icon: icon, waiting: true),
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
