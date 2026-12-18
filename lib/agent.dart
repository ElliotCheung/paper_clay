/// One look for the work an assistant does in an app.
///
/// Every app in the family can be operated by an assistant over MCP. This
/// library is how that work is shown, so that it reads the same in each app:
///
/// * **One colour.** What an assistant did, proposes or touched is gold
///   (`context.agentMark` on `context.agentSoft`), under one glyph. Nothing
///   else in an app is gold.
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

import 'package:fluent_ui/fluent_ui.dart';

import 'common.dart';
import 'theme.dart';

/// The mark of an assistant: one glyph in every app (Phosphor's robot).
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

/// The assistant's glyph, in its gold.
///
/// Put it wherever an app says "an assistant": beside its name, on a
/// sidebar row (`SideRow(leading: AgentMark(size: 17))`), in a heading.
class AgentMark extends StatelessWidget {
  final double size;

  /// Draws the glyph in the app's error colour: the assistant's work here
  /// collides with something.
  final bool problem;

  /// The glyph, where an app has its own for assistants.
  final IconData? icon;
  const AgentMark({super.key, this.size = 14, this.problem = false, this.icon});
  @override
  Widget build(BuildContext context) => Icon(
    icon ?? agentGlyph,
    size: size,
    color: problem ? context.bad : context.agentMark,
  );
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
  const AgentPresenceChip(
    this.label, {
    super.key,
    this.presence = AgentPresence.connected,
    this.tooltip,
    this.icon,
    this.onPressed,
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
            height: 34,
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
                AgentMark(size: 12, icon: icon),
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
  const AgentTag(
    this.label, {
    super.key,
    this.compact = false,
    this.problem = false,
    this.icon,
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
          child: AgentMark(size: 12, problem: problem, icon: icon),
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
          AgentMark(size: 12, problem: problem, icon: icon),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon ?? _glyphOf(state), size: 12, color: ink),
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
            child: Icon(_glyphOf(w.state), size: 12, color: ink),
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
                    child: AgentWorkChip(w.state, label: w.stateLabel),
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
