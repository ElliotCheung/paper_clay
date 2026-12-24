/// The drawings of an assistant's work, and the one clock that moves them.
///
/// Not public: `agent.dart` and `agent_now.dart` draw with it.
///
/// Every drawing is made the same way, so that they read as one hand:
///
/// * **On a square of 24 units**, scaled to the size it is given, in strokes
///   that stray and swell a little as a pen does.
/// * **A quiet subject, and ink that moves over it.** The lines of print are
///   there all the time, faint; what runs along them is in full ink. So the
///   shape says what the work is at any moment, and the ink says that it is
///   going on. No drawing is ever empty.
/// * **Still, it is all in full ink**: finished work, or a system that asks
///   for no motion.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/rendering.dart';

import '../agent_task.dart';

/// What is drawn, and how many drawings one round of it takes.
enum InkFigure {
  /// The assistant's own mark: one line written by hand.
  line(52),
  reading(64),
  looking(64),
  listening(60),
  writing(60),
  checking(60),
  arranging(40),
  building(64),

  /// It asks its owner something: a solid bubble, the only figure that is
  /// filled. It knocks and then rests; see [InkKnock].
  asking(70),

  /// Its owner has paused it, or a change of its is on hold.
  paused(1);

  final int round;
  const InkFigure(this.round);

  static InkFigure of(AgentTask task) => switch (task) {
    AgentTask.working => line,
    AgentTask.reading => reading,
    AgentTask.looking => looking,
    AgentTask.listening => listening,
    AgentTask.writing => writing,
    AgentTask.checking => checking,
    AgentTask.arranging => arranging,
    AgentTask.building => building,
  };
}

/// The unit the drawings are counted in. A round of [InkFigure.round] of them
/// takes that many times this long.
const inkTime = Duration(milliseconds: 40);

/// How many of them pass from one drawing to the next. Every second one is
/// drawn, twelve or thirteen a second: at the size of a mark the ink then
/// moves by a pixel at a time, and a window draws half as often.
const _inkStep = 2;

/// How many drawings one take of the hand lasts. The line is redrawn by hand
/// far more slowly than it moves: faster than this and it shivers.
const _takeLasts = 5;

/// Whether what an assistant's work moves may move here: not off stage, and
/// not where the system asks for no motion.
bool inkMoves(BuildContext context) =>
    TickerMode.valuesOf(context).enabled &&
    !MediaQuery.disableAnimationsOf(context);

/// One clock for every drawing that moves. However many a page shows at work,
/// a list of forty rows say, there is one timer, and each tick only asks the
/// drawings to be painted again: no widget is built. It runs while something
/// moves and stops with the last one.
///
/// It also stands still while the window is not the one in use: minimised, or
/// behind another that has the focus. Nobody looks at a pen there, and each
/// drawing would make the whole window draw a frame. What is shown stays as it
/// was last drawn, beside words that say what goes on.
class InkClock extends ChangeNotifier with WidgetsBindingObserver {
  InkClock._();
  static final instance = InkClock._();

  // A timer, not a ticker: a page that shows a moving mark still comes to
  // rest between two drawings.
  Timer? _timer;

  /// How far the round is, in [inkTime], since the first mark began to move.
  var tick = 0;

  /// What a mark shows that comes while the clock stands still: well into its
  /// round, with ink on its way.
  static const _midway = 22;

  @override
  void addListener(VoidCallback listener) {
    final first = !hasListeners;
    super.addListener(listener);
    if (!first) return;
    final binding = WidgetsBinding.instance..addObserver(this);
    didChangeAppLifecycleState(
      // Null until the system has said something, as in most tests.
      binding.lifecycleState ?? AppLifecycleState.resumed,
    );
    tick = _timer == null ? _midway : 0;
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (hasListeners) return;
    WidgetsBinding.instance.removeObserver(this);
    _stop();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return _stop();
    _timer ??= Timer.periodic(inkTime * _inkStep, (_) {
      tick += _inkStep;
      notifyListeners();
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }
}

/// One drawing, at the size it is given. It keeps to its own layer, so that
/// a page is not painted again with it.
class InkMark extends StatelessWidget {
  final InkFigure figure;
  final double size;
  final Color color;

  /// What a solid figure shows through its fill: the question in the bubble.
  final Color? through;
  final bool moving;
  const InkMark(
    this.figure, {
    super.key,
    required this.size,
    required this.color,
    this.through,
    this.moving = false,
  });

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: RepaintBoundary(
      child: CustomPaint(
        painter: InkPainter(
          figure,
          color,
          through: through,
          clock: moving && figure.round > 1 && inkMoves(context)
              ? InkClock.instance
              : null,
        ),
      ),
    ),
  );
}

/// The bubble that asks: it knocks a few times when it appears, and is then
/// still. It may stand there for hours, and what waits patiently does not
/// tug at a sleeve.
class InkKnock extends StatefulWidget {
  final double size;
  final Color color;
  final Color? through;

  /// Whether it knocks at all. In a line that already shows one that does,
  /// it does not.
  final bool knocks;
  const InkKnock({
    super.key,
    required this.size,
    required this.color,
    this.through,
    this.knocks = true,
  });

  /// How often it knocks.
  static const times = 3;

  @override
  State<InkKnock> createState() => _InkKnockState();
}

class _InkKnockState extends State<InkKnock> {
  Timer? _rest;
  late var _knocking = widget.knocks;

  @override
  void initState() {
    super.initState();
    if (_knocking) {
      _rest = Timer(inkTime * (InkFigure.asking.round * InkKnock.times), () {
        setState(() => _knocking = false);
      });
    }
  }

  @override
  void dispose() {
    _rest?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InkMark(
    InkFigure.asking,
    size: widget.size,
    color: widget.color,
    through: widget.through,
    moving: _knocking,
  );
}

/// Words for something that is going on: a light goes over them, from the
/// first to the last, again and again. They keep their own ink under it and
/// read the same at every moment.
class InkGleam extends StatelessWidget {
  /// The ink of the words where the light is.
  final Color light;
  final bool moving;
  final Widget child;
  const InkGleam({
    super.key,
    required this.light,
    this.moving = true,
    required this.child,
  });

  /// How many drawings one pass takes, and the rest after it.
  static const round = 58;

  @override
  Widget build(BuildContext context) => moving && inkMoves(context)
      ? RepaintBoundary(child: _Gleam(light, child: child))
      : child;
}

class _Gleam extends SingleChildRenderObjectWidget {
  final Color light;
  const _Gleam(this.light, {required super.child});
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGleam(light);
  @override
  void updateRenderObject(BuildContext context, _RenderGleam renderObject) =>
      renderObject.light = light;
}

/// Painted again on each tick of the clock, with no widget built.
///
/// A [ShaderMask] does nearly the same, but its layer ends where the words
/// do. Letters are set down on whole pixels and can reach one further than
/// that, so with Windows at 150 % or 175 % the foot of a g was cut off in
/// some places. This layer has room round the words.
class _RenderGleam extends RenderProxyBox {
  _RenderGleam(this._light);
  Color _light;
  set light(Color value) {
    if (value == _light) return;
    _light = value;
    markNeedsPaint();
  }

  static const _room = 4.0;

  @override
  void paint(PaintingContext context, Offset offset) {
    final words = offset & size, room = words.inflate(_room);
    final p = InkClock.instance.tick % InkGleam.round / InkGleam.round;
    final band = math.max(64.0, words.width * .5);
    final x = _mix(words.left - band, words.right, _ease(_span(p, 0, .84)));
    final none = _light.withValues(alpha: 0);
    final canvas = context.canvas..saveLayer(room, Paint());
    super.paint(context, offset);
    // Words are painted straight onto the page's canvas. A child with a
    // layer of its own would be painted onto another.
    assert(identical(canvas, context.canvas), 'The light goes over words.');
    canvas
      ..drawRect(
        room,
        Paint()
          ..blendMode = BlendMode.srcATop
          ..shader = ui.Gradient.linear(
            Offset(x, 0),
            Offset(x + band, 0),
            [none, _light, _light, none],
            const [0, .4, .6, 1],
          ),
      )
      ..restore();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    InkClock.instance.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    InkClock.instance.removeListener(markNeedsPaint);
    super.detach();
  }
}

// ---------------------------------------------------------------------
// The hand.
/// One take of a stroke by hand: how far it strays from its path, how its
/// weight swells, and the shape of a dab. Each is a few sine waves, as
/// (size, turns, start).
typedef _Take = ({
  List<(double, double, double)> line,
  List<(double, double, double)> weight,
  List<(double, double, double)> tip,
});

/// Four takes. A still drawing is made in the first; a moving one in each in
/// turn, so its lines breathe as lines redrawn by hand do.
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

/// From 0 to 1, slow at both ends.
double _ease(double t) => .5 - .5 * math.cos(math.pi * t);

/// How far [p] is on its way from [a] to [b], from 0 to 1.
double _span(double p, double a, double b) =>
    ((p - a) / (b - a)).clamp(0.0, 1.0);

double _mix(double a, double b, double t) => a + (b - a) * t;

typedef _Path = Offset Function(double u);

_Path _straight(Offset a, Offset b) =>
    (u) => Offset(_mix(a.dx, b.dx, u), _mix(a.dy, b.dy, u));

/// From each of [points] to the next, at one speed.
_Path _through(List<Offset> points) {
  final far = [0.0];
  for (var i = 1; i < points.length; i++) {
    far.add(far.last + (points[i] - points[i - 1]).distance);
  }
  return (u) {
    final at = u * far.last;
    var i = 1;
    while (i < points.length - 1 && far[i] < at) {
      i++;
    }
    return Offset.lerp(
      points[i - 1],
      points[i],
      _span(at, far[i - 1], far[i]),
    )!;
  };
}

/// Once round a rectangle with round corners, from the top left.
_Path _around(Rect r, double radius) {
  final w = r.width - 2 * radius, h = r.height - 2 * radius;
  final arc = math.pi / 2 * radius;
  final whole = 2 * (w + h) + 4 * arc;
  Offset corner(double x, double y, double from, double t) {
    final a = from + math.pi / 2 * t;
    return Offset(x + radius * math.cos(a), y + radius * math.sin(a));
  }

  return (u) {
    var at = (u % 1) * whole;
    if (at < w) return Offset(r.left + radius + at, r.top);
    if ((at -= w) < arc) {
      return corner(r.right - radius, r.top + radius, -math.pi / 2, at / arc);
    }
    if ((at -= arc) < h) return Offset(r.right, r.top + radius + at);
    if ((at -= h) < arc) {
      return corner(r.right - radius, r.bottom - radius, 0, at / arc);
    }
    if ((at -= arc) < w) return Offset(r.right - radius - at, r.bottom);
    if ((at -= w) < arc) {
      return corner(r.left + radius, r.bottom - radius, math.pi / 2, at / arc);
    }
    if ((at -= arc) < h) return Offset(r.left, r.bottom - radius - at);
    return corner(r.left + radius, r.top + radius, math.pi, (at - h) / arc);
  };
}

/// Once round [r], whose corners may each be of a size of their own, from
/// the end of the top left one. Also how long the way is, and where on it
/// (from 0 to 1) the foot begins and ends: the straight part of the bottom
/// edge, which the way goes along from right to left.
({_Path path, double length, double footFrom, double footTo}) _aroundEach(
  RRect r,
) {
  const quarter = math.pi / 2;
  final tl = r.tlRadiusX, tr = r.trRadiusX, br = r.brRadiusX, bl = r.blRadiusX;
  _Path arc(Offset centre, double radius, double from) =>
      (t) =>
          centre +
          Offset(math.cos(from + quarter * t), math.sin(from + quarter * t)) *
              radius;
  final parts = <(double, _Path)>[
    (
      r.width - tl - tr,
      _straight(Offset(r.left + tl, r.top), Offset(r.right - tr, r.top)),
    ),
    (quarter * tr, arc(Offset(r.right - tr, r.top + tr), tr, -quarter)),
    (
      r.height - tr - br,
      _straight(Offset(r.right, r.top + tr), Offset(r.right, r.bottom - br)),
    ),
    (quarter * br, arc(Offset(r.right - br, r.bottom - br), br, 0)),
    (
      r.width - br - bl,
      _straight(Offset(r.right - br, r.bottom), Offset(r.left + bl, r.bottom)),
    ),
    (quarter * bl, arc(Offset(r.left + bl, r.bottom - bl), bl, quarter)),
    (
      r.height - bl - tl,
      _straight(Offset(r.left, r.bottom - bl), Offset(r.left, r.top + tl)),
    ),
    (quarter * tl, arc(Offset(r.left + tl, r.top + tl), tl, math.pi)),
  ];
  final ends = <double>[];
  var whole = 0.0;
  for (final (length, _) in parts) {
    ends.add(whole += math.max(0.0, length));
  }
  Offset path(double u) {
    final at = (u == 1 ? 1.0 : u % 1) * whole;
    var i = 0;
    while (i < parts.length - 1 && ends[i] < at) {
      i++;
    }
    final from = i == 0 ? 0.0 : ends[i - 1];
    return parts[i].$2(_span(at, from, ends[i]));
  }

  return (
    path: path,
    length: whole,
    footFrom: whole == 0 ? 0 : ends[3] / whole,
    footTo: whole == 0 ? 0 : ends[4] / whole,
  );
}

/// How much ink the subject of a drawing is in while ink moves over it.
const _quiet = .32;

/// The length of the assistant's own line, which the hand's waves are for.
const _whole = 27.0;

/// A pen in one take of the hand.
class _Pen {
  final Canvas canvas;
  final Color color;
  final _Take hand;

  /// How much heavier than drawn: a small mark needs more ink to be seen.
  final double weight;
  const _Pen(this.canvas, this.color, this.hand, this.weight);

  Paint _fill(double ink) => Paint()
    ..color = ink == 1 ? color : color.withValues(alpha: color.a * ink)
    ..isAntiAlias = true;

  /// A stroke along [path], as one shape: its two edges and a round end on
  /// each side, so that faint ink does not darken where it overlaps. Returns
  /// where the pen stopped.
  ///
  /// It strays by where it is on the whole path, so a piece of a stroke lies
  /// exactly on the whole one, and by how far that is, so a short stroke does
  /// not wave as often as a long one. [seed] sets strokes side by side apart.
  Offset stroke(
    _Path path, {
    required double length,
    double from = 0,
    double to = 1,
    double width = 2.3,
    double ink = 1,
    double stray = .4,
    double seed = 0,
  }) {
    final steps = math.max(3, (length * (to - from) * 1.2).ceil());
    // Once round for a stroke as long as the assistant's own line, and for
    // everything that closes on itself, whose ends have to meet.
    final round = 2 * math.pi * math.min(1, length / _whole);
    final on = [
      for (var i = 0; i <= steps; i++) path(_mix(from, to, i / steps)),
    ];
    final left = <Offset>[], right = <Offset>[];
    late Offset last;
    for (var i = 0; i <= steps; i++) {
      final along = on[math.min(steps, i + 1)] - on[math.max(0, i - 1)];
      final far = along.distance;
      final aside = far == 0
          ? const Offset(0, -1)
          : Offset(along.dy / far, -along.dx / far);
      final at = round * _mix(from, to, i / steps) + seed;
      last = on[i] + aside * (_waves(hand.line, at) * stray);
      final half = width * weight / 2 * (1 + .10 * _waves(hand.weight, at));
      left.add(last + aside * half);
      right.add(last - aside * half);
    }
    if (to - from < .004) {
      dab(last, width * weight / 2, ink: ink);
      return last;
    }
    Radius end(int i) => Radius.circular((left[i] - right[i]).distance / 2);
    final shape = Path()..moveTo(left.first.dx, left.first.dy);
    for (final p in left.skip(1)) {
      shape.lineTo(p.dx, p.dy);
    }
    shape.arcToPoint(right.last, radius: end(steps));
    for (final p in right.reversed.skip(1)) {
      shape.lineTo(p.dx, p.dy);
    }
    shape
      ..arcToPoint(left.first, radius: end(0))
      ..close();
    canvas.drawPath(shape, _fill(ink));
    return last;
  }

  /// A dab that is nearly round, never quite.
  void dab(Offset at, double r, {double ink = 1}) {
    if (r <= 0) return;
    const points = 24;
    final shape = Path();
    for (var k = 0; k < points; k++) {
      final a = 2 * math.pi * k / points;
      final p =
          at +
          Offset(math.cos(a), math.sin(a)) *
              (r * (1 + .12 * _waves(hand.tip, a)));
      k == 0 ? shape.moveTo(p.dx, p.dy) : shape.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(shape..close(), _fill(ink));
  }

  /// A filled block with round corners, none quite where it should be.
  void block(Rect r, {double radius = 1.5, double ink = 1, double seed = 0}) {
    canvas.drawPath(blockShape(r, radius: radius, seed: seed), _fill(ink));
  }

  Path blockShape(Rect r, {required double radius, double seed = 0}) {
    final corners = [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];
    for (var i = 0; i < 4; i++) {
      final at = i * math.pi / 2 + seed;
      corners[i] += Offset(
        .3 * _waves(hand.tip, at),
        .3 * _waves(hand.line, at),
      );
    }
    Offset near(Offset a, Offset b) => a + (b - a) / (b - a).distance * radius;
    final shape = Path();
    for (var i = 0; i < 4; i++) {
      final c = corners[i];
      final before = near(c, corners[(i + 3) % 4]);
      final after = near(c, corners[(i + 1) % 4]);
      i == 0
          ? shape.moveTo(before.dx, before.dy)
          : shape.lineTo(before.dx, before.dy);
      shape.quadraticBezierTo(c.dx, c.dy, after.dx, after.dy);
    }
    return shape..close();
  }
}

// ---------------------------------------------------------------------
// The figures. Each is given how far it is through its round, from 0 to 1,
// or null for the still drawing.

/// The assistant's own mark: a line that is written in, held a moment and
/// taken up from its start, with the pen's tip where the pen is.
void _line(_Pen pen, double? p) {
  Offset path(double u) => Offset(
    3.4 + 17.2 * u,
    12.6 + 3.9 * math.sin(2 * math.pi * 1.25 * u + .4) * (1 - .25 * u),
  );
  const length = _whole;
  if (p == null) {
    pen.dab(pen.stroke(path, length: length), 2.15 * pen.weight);
    return;
  }
  pen.stroke(path, length: length, width: 2.1, ink: _quiet);
  final tip = pen.stroke(
    path,
    length: length,
    from: _ease(_span(p, .56, 1)),
    to: _ease(_span(p, 0, .5)),
  );
  final there = math.min(_span(p, 0, .07), 1 - _span(p, .93, 1));
  pen.dab(tip, 2.15 * pen.weight * _ease(there));
}

/// Three lines of print, the last one short, and an eye that runs along
/// them.
void _reading(_Pen pen, double? p) {
  const rows = [
    (y: 6.0, end: 20.7, from: .00, to: .38),
    (y: 12.0, end: 20.7, from: .30, to: .68),
    (y: 18.0, end: 13.6, from: .60, to: .92),
  ];
  for (final (i, row) in rows.indexed) {
    final path = _straight(Offset(3.3, row.y), Offset(row.end, row.y));
    final length = row.end - 3.3;
    pen.stroke(
      path,
      length: length,
      width: 2.2,
      ink: p == null ? 1 : _quiet,
      seed: i * 1.7,
    );
    if (p == null || p <= row.from || p >= row.to) continue;
    final t = _span(p, row.from, row.to);
    pen.stroke(
      path,
      length: length,
      from: _ease(_span(t, .32, 1)),
      to: _ease(_span(t, 0, .78)),
      width: 2.6,
      seed: i * 1.7,
    );
  }
}

/// A picture, and an eye that goes over what is in it: along the hill, and
/// then up to the sun.
void _looking(_Pen pen, double? p) {
  final quiet = p == null ? 1.0 : _quiet;
  pen.stroke(
    _around(const Rect.fromLTRB(2.4, 4, 21.6, 20), 2.8),
    length: 64,
    width: 2,
    ink: p == null ? 1 : _quiet + .1,
    stray: .3,
  );
  const hill = [
    Offset(5.8, 16.3),
    Offset(9.6, 11.6),
    Offset(12.9, 15.1),
    Offset(15.1, 13.1),
    Offset(18.3, 16.3),
  ];
  const sun = Offset(15.7, 8.6);
  final path = _through(hill);
  pen
    ..stroke(path, length: 18, width: 2, ink: quiet, stray: .15)
    ..dab(sun, 1.35 * pen.weight, ink: quiet);
  if (p == null) return;
  pen.stroke(
    path,
    length: 18,
    from: _ease(_span(p, .52, .86)),
    to: _ease(_span(p, 0, .42)),
    width: 2.4,
    stray: .15,
  );
  final up = math.min(_span(p, .36, .5), 1 - _span(p, .86, 1));
  pen.dab(sun, 1.7 * pen.weight * _ease(up));
}

/// Five strokes that rise and fall as sound does.
void _listening(_Pen pen, double? p) {
  const bars = [
    (still: 2.6, low: 1.6, high: 5.0, turns: 2, start: .0),
    (still: 6.2, low: 2.2, high: 8.2, turns: 3, start: 1.9),
    (still: 9.0, low: 3.0, high: 9.4, turns: 2, start: 3.6),
    (still: 4.8, low: 2.0, high: 7.6, turns: 3, start: 5.0),
    (still: 3.0, low: 1.4, high: 4.8, turns: 2, start: 2.6),
  ];
  for (final (i, bar) in bars.indexed) {
    final x = 3.4 + 4.3 * i;
    final half = p == null
        ? bar.still
        : _mix(
            bar.low,
            bar.high,
            .5 + .5 * math.sin(2 * math.pi * bar.turns * p + bar.start),
          );
    pen.stroke(
      _straight(Offset(x, 12 - half), Offset(x, 12 + half)),
      length: 2 * half,
      // Five side by side need the room between them more than the weight.
      width: 2.4 / pen.weight,
      stray: .2,
      seed: i * 1.3,
    );
  }
}

/// A pen, and the line it leaves. At the end of the line it lifts and goes
/// back, and what it wrote dries.
void _writing(_Pen pen, double? p) {
  const left = 3.2, right = 20.8, reach = 13.0, base = 20.0;
  Offset path(double u) => Offset(
    _mix(left, right, u),
    base + .75 * math.sin(2 * math.pi * 3.2 * u),
  );
  const length = right - left;
  Offset nib;
  if (p == null) {
    pen.stroke(path, length: length, width: 2.1);
    nib = Offset(10.4, base - .6);
  } else {
    pen.stroke(path, length: length, width: 2, ink: _quiet);
    final on = _ease(_span(p, 0, .62)) * (reach - left) / length;
    final dry = 1 - _span(p, .66, .92);
    if (dry > 0) pen.stroke(path, length: length, to: on, ink: dry);
    final back = _ease(_span(p, .64, .96));
    final lift = 2.6 * math.sin(math.pi * back);
    // While it writes, the hand goes up and down a little faster than the
    // line does.
    final busy = p < .62 ? .5 * math.sin(2 * math.pi * 9 * p) : 0.0;
    nib = Offset(
      _mix(path(on).dx, left, back),
      _mix(path(on).dy, path(0).dy, back) - lift - .5 + busy,
    );
  }
  const lean = Offset(.555, -.832);
  const side = Offset(.832, .555);
  final w = 1.95 * pen.weight;
  final shoulder = nib + lean * 3.6, end = nib + lean * 16.2;
  final body = Path()..moveTo(nib.dx, nib.dy);
  for (final point in [
    shoulder - side * w,
    end - side * w,
    end + lean * .9,
    end + side * w,
    shoulder + side * w,
  ]) {
    body.lineTo(point.dx, point.dy);
  }
  pen.canvas.drawPath(body..close(), pen._fill(1));
}

/// A glass that circles over something.
void _checking(_Pen pen, double? p) {
  final a = p == null ? 0.0 : 2 * math.pi * p;
  final at = p == null
      ? const Offset(10, 9.8)
      : Offset(10 + 2.3 * math.cos(a), 9.8 + 1.9 * math.sin(a));
  const r = 6.0;
  if (p != null) {
    // What it goes over: two lines, seen where the glass is not.
    pen.canvas
      ..save()
      ..clipPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRect(const Rect.fromLTWH(0, 0, 24, 24)),
          Path()..addOval(Rect.fromCircle(center: at, radius: r + 1.9)),
        ),
      );
    for (final (i, y) in const [6.4, 13.2].indexed) {
      pen.stroke(
        _straight(Offset(1.6, y), Offset(22.4, y)),
        length: 21,
        width: 2,
        ink: _quiet,
        seed: i * 2.1,
      );
    }
    pen.canvas.restore();
  }
  pen.stroke(
    (u) =>
        at + Offset(math.cos(2 * math.pi * u), math.sin(2 * math.pi * u)) * r,
    length: 2 * math.pi * r,
    width: 2.2,
    stray: .3,
  );
  const way = Offset(.707, .707);
  pen.stroke(
    _straight(at + way * (r + .9), at + way * (r + 6)),
    length: 5,
    width: 3.1,
    stray: .15,
  );
}

/// Three blocks in a row. The first hops over the others to the end, and
/// they close up.
void _arranging(_Pen pen, double? p) {
  const side = 6.0, floor = 17.0;
  const slots = [4.4, 12.0, 19.6];
  void block(double x, double y, double ink, double seed) => pen.block(
    Rect.fromCenter(center: Offset(x, y), width: side, height: side),
    ink: ink,
    seed: seed,
  );
  if (p == null) {
    block(slots[0], floor, 1, 0);
    block(slots[2], floor, 1, 1);
    block(slots[1], floor - 9, 1, 2);
    return;
  }
  final t = _ease(_span(p, .08, .72));
  // At the end of a round the next one in line takes the ink, so the round
  // begins where the last one ended.
  final swap = _ease(_span(p, .8, 1));
  block(_mix(slots[1], slots[0], t), floor, _mix(_quiet, 1, swap), 1);
  block(_mix(slots[2], slots[1], t), floor, _quiet, 2);
  block(
    _mix(slots[0], slots[2], t),
    floor - 10.5 * math.sin(math.pi * t),
    _mix(1, _quiet, swap),
    0,
  );
}

/// Bricks laid one on another.
void _building(_Pen pen, double? p) {
  const bricks = [
    Rect.fromLTRB(2.4, 14.4, 11.3, 20.8),
    Rect.fromLTRB(12.7, 14.4, 21.6, 20.8),
    Rect.fromLTRB(7.5, 6.4, 16.5, 12.9),
  ];
  for (final (i, brick) in bricks.indexed) {
    if (p == null) {
      pen.block(brick, seed: i * 1.1);
      continue;
    }
    pen.block(brick, ink: _quiet - .04, seed: i * 1.1);
    final t = _span(p, .03 + .2 * i, .21 + .2 * i);
    if (t == 0) continue;
    final gone = _ease(_span(p, .82, 1));
    pen.block(
      brick.translate(0, -6.4 * (1 - t * t)),
      ink: math.min(1, t * 2.5) * (1 - gone),
      seed: i * 1.1,
    );
  }
}

/// A bubble with a question in it, solid where every other figure is drawn
/// in line.
void _asking(_Pen pen, double? p, Color? through) {
  final canvas = pen.canvas..save();
  if (p != null) {
    // A knock: it rocks on its corner, less each time.
    final t = _span(p, 0, .34);
    canvas
      ..translate(8, 21)
      ..rotate(.17 * math.sin(2 * math.pi * 2.5 * t) * (1 - t))
      ..scale(1 + .07 * math.sin(math.pi * t))
      ..translate(-8, -21);
  }
  final bubble = Path.combine(
    PathOperation.union,
    pen.blockShape(const Rect.fromLTRB(1.8, 2.2, 22.2, 18.2), radius: 5.4),
    Path()
      ..moveTo(5.6, 15.6)
      ..quadraticBezierTo(6.6, 20, 4.8, 22.6)
      ..quadraticBezierTo(10.6, 21.8, 13.2, 16.6)
      ..close(),
  );
  canvas.drawPath(bubble, pen._fill(1));
  if (through != null) {
    final inner = _Pen(canvas, through, pen.hand, pen.weight);
    // The hook of the question, and its stem.
    Offset hook(double u) {
      if (u < .74) {
        final a = _mix(math.pi * 1.02, math.pi * 2.38, u / .74);
        return Offset(12 + 2.75 * math.cos(a), 7.7 + 2.55 * math.sin(a));
      }
      final from = Offset(
        12 + 2.75 * math.cos(math.pi * 2.38),
        7.7 + 2.55 * math.sin(math.pi * 2.38),
      );
      return Offset.lerp(from, const Offset(12, 12.0), (u - .74) / .26)!;
    }

    inner
      ..stroke(hook, length: 14, width: 2, stray: .12)
      ..dab(const Offset(12, 15.1), 1.3 * pen.weight);
  }
  canvas.restore();
}

/// Two short strokes, side by side.
void _paused(_Pen pen) {
  for (final (i, x) in const [8.2, 15.8].indexed) {
    pen.stroke(
      _straight(Offset(x, 6), Offset(x, 18)),
      length: 12,
      width: 3.4,
      stray: .3,
      seed: i * 2.4,
    );
  }
}

/// Paints one figure. While it moves it is painted again on each tick of the
/// clock, with no widget built.
class InkPainter extends CustomPainter {
  final InkFigure figure;
  final Color color;
  final Color? through;

  /// What moves it; null at rest.
  final InkClock? clock;
  const InkPainter(this.figure, this.color, {this.through, this.clock})
    : super(repaint: clock);

  /// How far through its round, from 0 to 1; null at rest.
  double? get phase =>
      clock == null ? null : (clock!.tick % figure.round) / figure.round;

  /// Which hand it is drawn in now.
  int get take =>
      clock == null ? 0 : (clock!.tick ~/ _takeLasts) % _takes.length;

  @override
  void paint(Canvas canvas, Size size) {
    final px = size.shortestSide;
    canvas
      ..save()
      ..scale(px / 24);
    final pen = _Pen(
      canvas,
      color,
      _takes[take],
      // At 12 a stroke of 2.3 units is one pixel wide, which is thin beside
      // words; at 20 and more it is right as it is drawn.
      1 + .16 * ((20 - px) / 8).clamp(0.0, 1.0),
    );
    final p = phase;
    switch (figure) {
      case InkFigure.line:
        _line(pen, p);
      case InkFigure.reading:
        _reading(pen, p);
      case InkFigure.looking:
        _looking(pen, p);
      case InkFigure.listening:
        _listening(pen, p);
      case InkFigure.writing:
        _writing(pen, p);
      case InkFigure.checking:
        _checking(pen, p);
      case InkFigure.arranging:
        _arranging(pen, p);
      case InkFigure.building:
        _building(pen, p);
      case InkFigure.asking:
        _asking(pen, p, through);
      case InkFigure.paused:
        _paused(pen);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(InkPainter old) =>
      old.figure != figure ||
      old.color != color ||
      old.through != through ||
      old.clock != clock;
}

// ---------------------------------------------------------------------
// Work on a part of a page.

/// How work shows on the thing it is about.
enum InkPass {
  /// A soft light goes over it, as an eye goes over a page: down a tall
  /// part, across a line.
  read(76),

  /// Its edges glow and dim again, as if held in the light: a scan, a cover.
  look(72),

  /// Its edge is written by hand, from the top to the foot.
  write(64);

  final int round;
  const InkPass(this.round);

  static InkPass of(AgentTask? task) => switch (task) {
    AgentTask.looking => look,
    AgentTask.writing || AgentTask.arranging || AgentTask.building => write,
    _ => read,
  };
}

/// The light that goes over a page: the brighter of the two golds, in both
/// themes. The ink of the light theme would lie on it like a shadow.
const _glow = Color(0xffe3b657);

/// Paints work on a part of a page, under what is written there. [edge] is
/// the width of the bar down its left side.
class InkPassPainter extends CustomPainter {
  final InkPass pass;
  final Color color;
  final double edge;

  /// How far the work is, where that is known: a line written along the foot
  /// as far as that, and nothing passes over.
  final double? progress;

  /// Whether the page is dark, where the same light looks twice as bright.
  final bool dark;
  final InkClock? clock;
  const InkPassPainter(
    this.pass,
    this.color, {
    required this.edge,
    this.progress,
    this.dark = false,
    this.clock,
  }) : super(repaint: clock);

  Color _light(double alpha) =>
      _glow.withValues(alpha: dark ? alpha * .55 : alpha);

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset(edge, 0) & Size(size.width - edge, size.height);
    if (area.width <= 0 || area.height <= 0) return;
    if (progress case final far?) {
      final pen = _Pen(canvas, color, _takes.first, 1);
      final y = area.bottom - 3.5;
      final path = _straight(
        Offset(area.left + 8, y),
        Offset(area.right - 8, y),
      );
      final length = math.max(1.0, area.width - 16);
      pen
        ..stroke(path, length: length, width: 2.2, ink: .22, stray: .3)
        ..stroke(
          path,
          length: length,
          to: far.clamp(0.0, 1.0),
          width: 2.6,
          stray: .3,
        );
      return;
    }
    if (clock == null) return;
    final p = (clock!.tick % pass.round) / pass.round;
    // Cut on whole pixels, as the light is: rows that touch would show a
    // seam where each of them covers half of one.
    canvas
      ..save()
      ..clipRect(Offset.zero & size, doAntiAlias: false);
    switch (pass) {
      case InkPass.read:
        final t = _ease(_span(p, 0, .84));
        if (area.height > 72) {
          final band = (area.height * .4).clamp(48.0, 160.0);
          final y = _mix(-band, area.height, t);
          _down(canvas, area, y, y + band, .3);
        } else {
          final band = (area.width * .4).clamp(48.0, 200.0);
          final x = _mix(area.left - band, area.right, t);
          _across(canvas, area, x, x + band, .3);
        }
      case InkPass.look:
        final breath = .5 - .5 * math.cos(2 * math.pi * p);
        _edges(canvas, area, .08 + .3 * breath);
      case InkPass.write:
        final x = edge / 2;
        final height = size.height;
        final to = _ease(_span(p, 0, .56)), from = _ease(_span(p, .62, 1));
        final pen = _Pen(
          canvas,
          color,
          _takes[(clock!.tick ~/ _takeLasts) % _takes.length],
          1,
        );
        final tip = pen.stroke(
          _straight(Offset(x, edge / 2), Offset(x, height - edge / 2)),
          length: height,
          from: from,
          to: to,
          width: edge,
          stray: .25,
        );
        final there = math.min(_span(p, 0, .06), 1 - _span(p, .94, 1));
        pen.dab(tip, edge * .95 * there);
    }
    canvas.restore();
  }

  /// A band of light across the whole width, from [a] to [b] down the page.
  void _down(Canvas canvas, Rect area, double a, double b, double ink) =>
      canvas.drawRect(
        Rect.fromLTRB(area.left, a, area.right, b),
        Paint()
          ..isAntiAlias = false
          ..shader = _band(Offset(0, a), Offset(0, b), ink),
      );

  /// A band of light over the whole height, from [a] to [b] along the line.
  void _across(Canvas canvas, Rect area, double a, double b, double ink) =>
      canvas.drawRect(
        Rect.fromLTRB(math.max(a, area.left), area.top, b, area.bottom),
        Paint()
          ..isAntiAlias = false
          ..shader = _band(Offset(a, 0), Offset(b, 0), ink),
      );

  ui.Gradient _band(Offset a, Offset b, double ink) => ui.Gradient.linear(
    a,
    b,
    [_light(0), _light(ink), _light(0)],
    const [0, .7, 1],
  );

  /// Light along the edges of [area] that is gone a little way inside them,
  /// round at the corners: thin rings, each fainter than the one outside it.
  void _edges(Canvas canvas, Rect area, double ink) {
    const ring = 1.5;
    final deep = math.min(28.0, area.shortestSide / 2);
    RRect at(double d) =>
        RRect.fromRectAndRadius(area.deflate(d), Radius.circular(d * .8));
    for (var d = 0.0; d + ring <= deep; d += ring) {
      final left = 1 - d / deep;
      canvas.drawDRRect(
        at(d),
        at(d + ring),
        Paint()..color = _light(ink * left * left),
      );
    }
  }

  @override
  bool shouldRepaint(InkPassPainter old) =>
      old.pass != pass ||
      old.color != color ||
      old.edge != edge ||
      old.progress != progress ||
      old.dark != dark ||
      old.clock != clock;
}

/// Paints work on a card: something with a surface, an edge and round
/// corners of its own. Nothing is laid under it or set beside it. The card's
/// own edge is gone over in the assistant's ink, by hand, and that one line
/// says all of it:
///
/// * at rest it is whole, in full ink: the assistant was here;
/// * while it works the line is faint, and what the work is shows on it or
///   within it, by its [pass]: a light goes over the card, its edges glow, or
///   the line is written round it;
/// * with [progress] the foot of the line is in full ink as far as the work
///   is.
///
/// It is painted over the card, and keeps within the card's own bounds.
class InkEdgePainter extends CustomPainter {
  final InkPass pass;
  final Color color;

  /// The corners of the card.
  final BorderRadius corners;

  /// Whether the assistant is on it now. The line is then faint, under what
  /// moves or under the [progress].
  final bool works;
  final double? progress;
  final bool dark;
  final InkClock? clock;
  const InkEdgePainter(
    this.pass,
    this.color, {
    required this.corners,
    this.works = false,
    this.progress,
    this.dark = false,
    this.clock,
  }) : super(repaint: clock);

  /// The line, as wide as the tip of the pen that writes a mark.
  static const line = 1.5;

  /// The hairline a card has round it, which the line leaves to the card.
  static const hairline = 1.0;

  /// How much ink the line is in while something else says more.
  static const faint = .34;

  Color _light(double alpha) =>
      _glow.withValues(alpha: dark ? alpha * .55 : alpha);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide <= 2 * (hairline + line)) return;
    final card = corners.toRRect(Offset.zero & size);
    // The line lies just inside the hairline a card has round it, and
    // touches it: the two read as one line. Where the card's own edge says
    // something, such as that its owner is on it, that is still seen.
    final way = _aroundEach(card.deflate(hairline + line / 2));
    final p = clock == null ? null : (clock!.tick % pass.round) / pass.round;
    final pen = _Pen(
      canvas,
      color,
      // One take while the line only lies there: redrawn by hand twelve
      // times a second, a line this long would shiver round the whole card.
      _takes.first,
      1,
    );
    void round({double ink = 1}) {
      pen.stroke(
        way.path,
        length: way.length,
        width: line,
        ink: ink,
        stray: .3,
      );
    }

    if (!works) return round();
    if (progress case final far?) {
      round(ink: faint);
      // Along the foot from left to right, which the way round goes the
      // other way.
      final tip = pen.stroke(
        (u) => way.path(_mix(way.footTo, way.footFrom, u)),
        length: (way.footTo - way.footFrom) * way.length,
        to: far.clamp(0.0, 1.0),
        width: line + .75,
        stray: .3,
      );
      pen.dab(tip, line + .4);
      return;
    }
    if (p == null) return round();
    switch (pass) {
      case InkPass.read:
        round(ink: faint);
        canvas
          ..save()
          ..clipRRect(card);
        final area = Offset.zero & size;
        final t = _ease(_span(p, 0, .84));
        final shader = Paint();
        if (area.height > 72) {
          final band = (area.height * .4).clamp(48.0, 160.0);
          final y = _mix(-band, area.height, t);
          shader.shader = ui.Gradient.linear(
            Offset(0, y),
            Offset(0, y + band),
            [_light(0), _light(.3), _light(0)],
            const [0, .7, 1],
          );
        } else {
          final band = (area.width * .4).clamp(48.0, 200.0);
          final x = _mix(-band, area.width, t);
          shader.shader = ui.Gradient.linear(
            Offset(x, 0),
            Offset(x + band, 0),
            [_light(0), _light(.3), _light(0)],
            const [0, .7, 1],
          );
        }
        canvas
          ..drawRect(area, shader)
          ..restore();
      case InkPass.look:
        final breath = .5 - .5 * math.cos(2 * math.pi * p);
        round(ink: _mix(faint, 1, breath));
        const ring = 1.5;
        final deep = math.min(20.0, size.shortestSide / 2);
        for (var d = 0.0; d + ring <= deep; d += ring) {
          final left = 1 - d / deep;
          canvas.drawDRRect(
            card.deflate(d),
            card.deflate(d + ring),
            Paint()..color = _light((.04 + .22 * breath) * left * left),
          );
        }
      case InkPass.write:
        round(ink: faint);
        final to = _ease(_span(p, 0, .56)), from = _ease(_span(p, .62, 1));
        if (to - from <= 0) return;
        final tip = pen.stroke(
          way.path,
          length: way.length,
          from: from,
          to: to,
          width: line + .5,
          stray: .3,
        );
        final there = math.min(_span(p, 0, .06), 1 - _span(p, .94, 1));
        pen.dab(tip, (line + .9) * there);
    }
  }

  @override
  bool shouldRepaint(InkEdgePainter old) =>
      old.pass != pass ||
      old.color != color ||
      old.corners != corners ||
      old.works != works ||
      old.progress != progress ||
      old.dark != dark ||
      old.clock != clock;
}
