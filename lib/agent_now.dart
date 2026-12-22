/// What an assistant is on now, and what waits for its owner.
///
/// Two questions a person has when they look up from their own work, and
/// [AgentNow] answers each in a place of its own:
///
/// * **What is it doing?** A small drawing of the kind of work, the work in
///   words, and what it is about: "Reading the track titles", "Kind of
///   Blue". The drawing moves and a light goes over the words. When it is on
///   nothing, who is there and nothing more.
/// * **What does it need from me?** Under "Waiting for you", one line for
///   each thing, by name, that goes there when pressed. A card with the clay
///   bubble when the assistant cannot go on without an answer, and a plain
///   row when it only waits to be looked at.
///
/// What moves goes on by itself. What stands still in clay is its owner's.
/// They are never told in one line, where the second would be cut off by the
/// first.
///
/// The widgets only draw. The app says what is going on and what waits, in
/// its own words. See "Voice" in the README for how they should read.
///
/// Import it by name. `paper_clay.dart` does not export it:
///
/// ```dart
/// import 'package:paper_clay/agent_now.dart';
/// ```
library;

import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';

import 'agent.dart';
import 'agent_task.dart';
import 'kit.dart';
import 'src/agent_ink.dart';
import 'theme.dart';
import 'tokens.dart';

const _chevronRight = IconData(0xe13a, fontFamily: iconFont);

/// How long words take to give way to others: none at all when the system
/// asks for no motion.
Duration _swap(BuildContext context) => MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 180);

/// Something an assistant waits for its owner to do.
@immutable
class AgentNeed {
  /// What it is, by name, as a thing and not as an order, since a press only
  /// goes there: "Asks about Blue Train", "Drafts to approve".
  final String title;

  /// One more line: "2 questions about your print".
  final String? detail;

  /// How many there are, where that is a number to work down.
  final int? count;

  /// Whether the assistant cannot go on without it: a question it asked, a
  /// permission. Not for work that is finished and can be looked at any time.
  final bool blocking;

  /// Goes to it.
  final VoidCallback? onPressed;
  const AgentNeed(
    this.title, {
    this.detail,
    this.count,
    this.blocking = false,
    this.onPressed,
  });
}

/// The assistant in a sidebar: what it is on now, and over that what waits
/// for its owner.
///
/// ```dart
/// AgentNow(
///   'Claude Code',
///   doing: 'Reading the track titles',
///   on: 'Kind of Blue',
///   task: AgentTask.reading,
///   needs: [
///     AgentNeed('Asks about Blue Train', blocking: true, onPressed: open),
///     AgentNeed('Drafts to approve', count: 3, onPressed: openInbox),
///   ],
///   onPressed: showActivity,
/// )
/// ```
///
/// It is made for the foot of a sidebar. The assistant's own line keeps its
/// place and its height whether it works or not, and what waits comes up over
/// it, so nothing under a person's hand moves. Requests can follow each other
/// faster than words can be read, so each is shown for at least [dwell], and
/// then what is true by then.
class AgentNow extends StatefulWidget {
  /// Who it is: "Claude Code". With nobody there, what to say instead:
  /// "Assistant off".
  final String name;
  final AgentPresence presence;

  /// What it is on now, said as you would across a desk: "Reading the track
  /// titles". Null when it is on nothing.
  final String? doing;

  /// The kind of work, which decides what is drawn.
  final AgentTask task;

  /// What the work is about: an album, a page.
  final String? on;

  /// How far it is, from 0 to 1, where that is known.
  final double? progress;

  /// Under the name while it is on nothing: "Connected", "Paused by you".
  final String? note;

  /// What waits for its owner, the first thing first.
  final List<AgentNeed> needs;

  /// How many of [needs] are listed. The rest are counted in one more line.
  final int most;
  final String? tooltip;

  /// Opens what the app keeps behind it: the list of what it did.
  final VoidCallback? onPressed;
  const AgentNow(
    this.name, {
    super.key,
    this.presence = AgentPresence.connected,
    this.doing,
    this.task = AgentTask.working,
    this.on,
    this.progress,
    this.note,
    this.needs = const [],
    this.most = 3,
    this.tooltip,
    this.onPressed,
  });

  /// How long a piece of work is shown at least.
  static const dwell = Duration(milliseconds: 900);

  @override
  State<AgentNow> createState() => _AgentNowState();
}

typedef _Doing = ({String? doing, String? on, AgentTask task});

class _AgentNowState extends State<AgentNow> {
  _Doing get _now => (doing: widget.doing, on: widget.on, task: widget.task);
  late _Doing _shown = _now;
  Timer? _dwelling;

  @override
  void initState() {
    super.initState();
    _dwell();
  }

  @override
  void didUpdateWidget(AgentNow old) {
    super.didUpdateWidget(old);
    _catchUp();
  }

  @override
  void dispose() {
    _dwelling?.cancel();
    super.dispose();
  }

  void _dwell() {
    if (_shown.doing == null) return;
    _dwelling = Timer(AgentNow.dwell, () {
      _dwelling = null;
      if (_shown != _now) setState(_catchUp);
    });
  }

  /// Shows what is true now, unless what is shown has only just appeared.
  void _catchUp() {
    if (_dwelling != null || _shown == _now) return;
    _shown = _now;
    _dwell();
  }

  @override
  Widget build(BuildContext context) {
    // What cannot wait comes first, in the order the app gave.
    final needs = [
      ...widget.needs.where((n) => n.blocking),
      ...widget.needs.where((n) => !n.blocking),
    ];
    final more = needs.length - widget.most;
    final listed = more > 0 ? needs.take(widget.most) : needs;
    final all = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (needs.isNotEmpty) ...[
          SideLabel(AgentWork.waiting.label),
          for (final need in listed) AgentNeedRow(need),
          if (more > 0)
            SideRow(
              more == 1 ? 'And one more' : 'And $more more',
              leading: const SizedBox.shrink(),
              color: context.text2,
              onPressed: widget.onPressed,
            ),
          const SizedBox(height: 6),
        ],
        _Work(widget, _shown, live: _shown == _now),
      ],
    );
    // An AnimatedSize that takes no time marks itself for layout while it is
    // laid out, which Flutter refuses: without motion there is none.
    final time = _swap(context);
    return time == Duration.zero
        ? all
        : AnimatedSize(
            duration: time,
            curve: Curves.easeOut,
            alignment: Alignment.bottomCenter,
            child: all,
          );
  }
}

/// The assistant's own line: who is there, or what they are on.
class _Work extends StatelessWidget {
  final AgentNow now;
  final _Doing shown;

  /// Whether what is shown is still what is going on, so how far it is
  /// belongs to it.
  final bool live;
  const _Work(this.now, this.shown, {required this.live});

  @override
  Widget build(BuildContext context) {
    final doing = shown.doing;
    final works = doing != null;
    final title = doing ?? now.name;
    final under = works
        ? [?shown.on, now.name].join(' · ')
        : now.note ??
              switch (now.presence) {
                AgentPresence.off => null,
                AgentPresence.asking => 'Asks to connect',
                AgentPresence.connected => 'Connected',
                AgentPresence.paused => 'Paused',
              };
    final progress = works && live ? now.progress : null;
    final block = MergeSemantics(
      child: Semantics(
        button: now.onPressed != null,
        value: progress == null ? null : '${(progress * 100).round()}%',
        child: HoverButton(
          onPressed: now.onPressed,
          builder: (context, states) => FocusBorder(
            focused: states.isFocused,
            child: AnimatedContainer(
              duration: _swap(context),
              clipBehavior: Clip.antiAlias,
              constraints: BoxConstraints(minHeight: under == null ? 34 : 50),
              decoration: BoxDecoration(
                color: states.isHovered && now.onPressed != null
                    ? context.subtle
                    : noColor,
                borderRadius: Metrics.controlRadius,
              ),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  if (progress != null) _Progress(progress),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 20,
                          child: Center(child: _mark(context)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _Words(title, style: context.body, gleam: works),
                              if (under != null)
                                _Words(under, style: context.caption),
                            ],
                          ),
                        ),
                        if (!works) ...[
                          const SizedBox(width: 8),
                          AgentPresenceDot(now.presence),
                        ],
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
    return now.tooltip == null
        ? block
        : Tooltip(message: now.tooltip!, child: block);
  }

  Widget _mark(BuildContext context) {
    final works = shown.doing != null;
    final (figure, size, color) = switch (now.presence) {
      _ when works => (InkFigure.of(shown.task), 20.0, context.agentMark),
      AgentPresence.off => (InkFigure.line, 18.0, context.text3),
      AgentPresence.paused => (InkFigure.paused, 17.0, context.agentMark),
      _ => (InkFigure.line, 18.0, context.agentMark),
    };
    // One drawing gives way to the next without a gap.
    return AnimatedSwitcher(
      duration: _swap(context),
      child: InkMark(
        figure,
        key: ValueKey(figure),
        size: size,
        color: color,
        moving: works,
      ),
    );
  }
}

/// How far the work is: a line written under the words.
class _Progress extends StatelessWidget {
  final double value;
  const _Progress(this.value);
  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: value.clamp(0.0, 1.0)),
      duration: _swap(context),
      builder: (context, value, _) => CustomPaint(
        painter: InkPassPainter(
          InkPass.read,
          context.agentMark,
          // Under the words, not under the drawing.
          edge: 28,
          progress: value,
        ),
      ),
    ),
  );
}

/// A line of words that gives way to the next: the old line fades where it
/// stood, the new one comes up into its place.
class _Words extends StatelessWidget {
  final String text;
  final TextStyle style;

  /// Whether a light goes over them.
  final bool gleam;
  const _Words(this.text, {required this.style, this.gleam = false});

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: _swap(context),
    switchInCurve: Curves.easeOut,
    switchOutCurve: Curves.easeIn,
    layoutBuilder: (current, previous) => Stack(
      alignment: Alignment.centerLeft,
      children: [...previous, ?current],
    ),
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .3),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    ),
    // As wide as the line, so the old words fade where they stood; the light
    // goes only over the words.
    child: Align(
      key: ValueKey((text, gleam)),
      alignment: Alignment.centerLeft,
      heightFactor: 1,
      child: InkGleam(
        light: context.agentMark,
        moving: gleam,
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        ),
      ),
    ),
  );
}

/// One thing that waits for its owner, as a line of a sidebar.
///
/// When the assistant cannot go on without it, the line is a card of its own
/// with the clay bubble, which knocks when it appears, and a screen reader
/// says it then. Anything else is a plain row with a clay dot and how many
/// there are.
class AgentNeedRow extends StatelessWidget {
  final AgentNeed need;
  const AgentNeedRow(this.need, {super.key});
  @override
  Widget build(BuildContext context) {
    if (!need.blocking) {
      return SideRow(
        need.title,
        leading: Dot(context.accent, size: 8),
        trailing: need.count == null ? null : CountBadge(need.count!),
        tooltip: need.detail,
        onPressed: need.onPressed,
      );
    }
    return MergeSemantics(
      child: Semantics(
        button: need.onPressed != null,
        liveRegion: true,
        child: HoverButton(
          onPressed: need.onPressed,
          builder: (context, states) => FocusBorder(
            focused: states.isFocused,
            child: AnimatedContainer(
              duration: _swap(context),
              constraints: const BoxConstraints(minHeight: 40),
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
              decoration: BoxDecoration(
                color: states.isHovered && need.onPressed != null
                    ? Color.alphaBlend(context.subtle, context.card)
                    : context.card,
                border: Border.all(color: context.stroke),
                borderRadius: Metrics.controlRadius,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 20,
                    child: Center(
                      child: InkKnock(
                        size: 20,
                        color: context.accent,
                        through: context.onAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          need.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.bodyStrong,
                        ),
                        if (need.detail != null)
                          Text(
                            need.detail!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.caption,
                          ),
                      ],
                    ),
                  ),
                  if (need.onPressed != null) ...[
                    const SizedBox(width: 8),
                    Icon(_chevronRight, size: 12, color: context.text3),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
