import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';

import '../../theme.dart';
import 'hand.dart';

/// A slider drawn by hand: an ink line, a marker stroke as far as the
/// value, and a knob. Drag it, click the line, or use the arrow keys.
class HandSlider extends StatefulWidget {
  final int value, min, max;

  /// A value worth finding again: a short stroke across the line.
  final int? mark;
  final ValueChanged<int>? onChanged;

  /// Called once when a change is over: the drag ends, the click is let
  /// go, the key comes up. For work that should not be done at every step
  /// on the way, such as writing to a file or to the firmware.
  final ValueChanged<int>? onChangeEnd;

  /// What a screen reader says for a value; the number alone without it.
  final String Function(int value)? say;
  const HandSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    this.mark,
    required this.onChanged,
    this.onChangeEnd,
    this.say,
  });

  @override
  State<HandSlider> createState() => _HandSliderState();
}

class _HandSliderState extends State<HandSlider> {
  static const _inset = 14.0, _height = 36.0;
  final _node = FocusNode(debugLabel: 'slider');

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  bool _focused = false;
  double _width = 0;
  Path? _track, _stroke;

  void _layout(double width) {
    if (width == _width && _track != null) return;
    _width = width;
    final hand = Hand(width.round(), 1.2);
    final line = Path()
      ..moveTo(_inset, _height / 2)
      ..lineTo(width - _inset, _height / 2);
    _track = hand.line(line, 2.2, taper: 0.5);
    _stroke = Hand(width.round() + 1, 1.2).line(line, 6.5, taper: 0.5);
  }

  /// The value as of the last change, which can be ahead of the widget's
  /// when two keys arrive between frames.
  late int _value = widget.value;

  @override
  void didUpdateWidget(HandSlider old) {
    super.didUpdateWidget(old);
    _value = widget.value;
  }

  void _set(int value) {
    final next = value.clamp(widget.min, widget.max);
    if (next == _value) return;
    _value = next;
    _moved = true;
    widget.onChanged?.call(next);
  }

  /// Whether the value moved since the last [HandSlider.onChangeEnd].
  bool _moved = false;

  void _end() {
    if (!_moved) return;
    _moved = false;
    widget.onChangeEnd?.call(_value);
  }

  String _say(int value) => widget.say?.call(value) ?? '$value';

  /// Where [value] is on a line in a box this wide.
  double _placeOf(int value, double width) =>
      _inset +
      (width - 2 * _inset) *
          (value - widget.min) /
          math.max(1, widget.max - widget.min);

  void _at(double x) {
    final span = _width - 2 * _inset;
    if (span <= 0) return;
    final t = ((x - _inset) / span).clamp(0.0, 1.0);
    _set((widget.min + t * (widget.max - widget.min)).round());
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (widget.onChanged == null) return KeyEventResult.ignored;
    if (event is KeyUpEvent) {
      _end();
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final step =
        key == LogicalKeyboardKey.arrowRight ||
            key == LogicalKeyboardKey.arrowUp
        ? 1
        : key == LogicalKeyboardKey.arrowLeft ||
              key == LogicalKeyboardKey.arrowDown
        ? -1
        : key == LogicalKeyboardKey.pageUp
        ? 10
        : key == LogicalKeyboardKey.pageDown
        ? -10
        : key == LogicalKeyboardKey.home
        ? widget.min - _value
        : key == LogicalKeyboardKey.end
        ? widget.max - _value
        : 0;
    if (step == 0) return KeyEventResult.ignored;
    _set(_value + step);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    return Semantics(
      slider: true,
      enabled: enabled,
      value: _say(widget.value),
      increasedValue: _say(math.min(widget.max, widget.value + 1)),
      decreasedValue: _say(math.max(widget.min, widget.value - 1)),
      onIncrease: enabled
          ? () {
              _set(_value + 1);
              _end();
            }
          : null,
      onDecrease: enabled
          ? () {
              _set(_value - 1);
              _end();
            }
          : null,
      child: Focus(
        focusNode: _node,
        canRequestFocus: enabled,
        onFocusChange: (focused) {
          if (!focused) _end();
          setState(() => _focused = focused);
        },
        onKeyEvent: _key,
        child: FocusBorder(
          focused: _focused,
          child: LayoutBuilder(
            builder: (context, box) {
              _layout(box.maxWidth);
              return MouseRegion(
                cursor: enabled
                    ? SystemMouseCursors.click
                    : SystemMouseCursors.basic,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: enabled
                      ? (d) {
                          _node.requestFocus();
                          _at(d.localPosition.dx);
                        }
                      : null,
                  onHorizontalDragStart: enabled
                      ? (d) {
                          _node.requestFocus();
                          _at(d.localPosition.dx);
                        }
                      : null,
                  onHorizontalDragUpdate: enabled
                      ? (d) => _at(d.localPosition.dx)
                      : null,
                  onTapUp: enabled ? (_) => _end() : null,
                  onTapCancel: enabled ? _end : null,
                  onHorizontalDragEnd: enabled ? (_) => _end() : null,
                  onHorizontalDragCancel: enabled ? _end : null,
                  child: Opacity(
                    opacity: enabled ? 1 : .5,
                    child: SizedBox(
                      height: _height,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _SliderPainter(
                          track: _track!,
                          stroke: _stroke!,
                          at: _placeOf(widget.value, box.maxWidth),
                          mark: switch (widget.mark) {
                            null => null,
                            final mark => _placeOf(mark, box.maxWidth),
                          },
                          ink: context.res.textFillColorPrimary,
                          accent: context.accent,
                          paper: context.card,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SliderPainter extends CustomPainter {
  final Path track, stroke;
  final double at;
  final double? mark;
  final Color ink, accent, paper;
  const _SliderPainter({
    required this.track,
    required this.stroke,
    required this.at,
    required this.mark,
    required this.ink,
    required this.accent,
    required this.paper,
  });

  static final _knob = Hand(
    91,
    0.7,
  ).line(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 9)), 1.9);
  static final _knobFill = Hand(
    92,
    0.6,
  ).shape(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 9)));
  static final _notch = Hand(94, 0.5).line(
    Path()
      ..moveTo(0.4, -7)
      ..lineTo(-0.4, 7),
    2,
    taper: 0.5,
  );
  static final _dot = Hand(93, 0.5).shape(
    Path()
      ..addOval(Rect.fromCircle(center: const Offset(0.8, -0.5), radius: 4.2)),
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(track, Paint()..color = ink.withValues(alpha: .55));
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, at, size.height));
    canvas.drawPath(stroke, Paint()..color = accent);
    canvas.restore();
    if (mark case final mark?) {
      canvas.drawPath(
        _notch.shift(Offset(mark, size.height / 2)),
        Paint()..color = ink,
      );
    }
    canvas.translate(at, size.height / 2);
    canvas.drawPath(_knobFill, Paint()..color = paper);
    canvas.drawPath(_dot, Paint()..color = accent);
    canvas.drawPath(_knob, Paint()..color = ink);
  }

  @override
  bool shouldRepaint(_SliderPainter old) =>
      old.at != at ||
      old.mark != mark ||
      old.track != track ||
      old.ink != ink ||
      old.accent != accent ||
      old.paper != paper;
}
