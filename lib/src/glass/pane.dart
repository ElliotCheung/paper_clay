import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../theme.dart';
import 'look.dart';

/// The paper in the glass. White glass is cold beside these apps; a little of
/// their own paper in it keeps them one family, and keeps ink readable
/// whatever scrolls by underneath.
Color _paper(BuildContext context, GlassWeight weight) {
  final alpha = switch (weight) {
    GlassWeight.thin => .20,
    GlassWeight.regular => .28,
    GlassWeight.thick => .45,
  };
  final color = switch (weight) {
    GlassWeight.regular => context.chrome,
    _ => context.card,
  };
  return color.withValues(alpha: context.glass.contrast ? .9 : alpha);
}

/// How much paper it takes where Flutter draws the pane: a blur alone holds
/// back far less than the system's glass.
double _drawnPaper(GlassWeight weight) => switch (weight) {
  GlassWeight.thin => .70,
  GlassWeight.regular => .74,
  GlassWeight.thick => .84,
};

/// A pane that floats over the work, and [child] on it.
///
/// Use it for controls and for the way about the app, never for the work
/// itself, and never one on another.
class GlassPane extends StatelessWidget {
  final double radius;
  final GlassWeight weight;

  /// A colour for the one thing that stands out, in place of the paper.
  final Color? tint;
  final Widget child;
  const GlassPane({
    super.key,
    this.radius = Metrics.overlay,
    this.weight = GlassWeight.regular,
    this.tint,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => context.onGlass
      ? child
      : Stack(
          clipBehavior: Clip.none,
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              left: -GlassSheet.room,
              top: -GlassSheet.room,
              right: -GlassSheet.room,
              bottom: -GlassSheet.room,
              child: GlassSheet(radius: radius, weight: weight, tint: tint),
            ),
            OnPane(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: child,
              ),
            ),
          ],
        );
}

/// A card that lies over the work: a dialog, the search, a small tool bar.
/// It is [paper] as it always was, and a pane where things float.
class FloatBox extends StatelessWidget {
  final BoxDecoration paper;

  /// Of the pane; the paper brings its own.
  final double radius;
  final GlassWeight weight;
  final double? width;
  final BoxConstraints? constraints;
  final EdgeInsetsGeometry? margin, padding;
  final Clip clipBehavior;
  final Widget child;
  const FloatBox({
    super.key,
    required this.paper,
    this.radius = Metrics.overlay,
    this.weight = GlassWeight.thick,
    this.width,
    this.constraints,
    this.margin,
    this.padding,
    this.clipBehavior = Clip.none,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => context.glass.floats
      ? Container(
          width: width,
          constraints: constraints,
          margin: margin,
          child: GlassPane(
            radius: radius,
            weight: weight,
            child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
          ),
        )
      : Container(
          width: width,
          constraints: constraints,
          margin: margin,
          padding: padding,
          decoration: paper,
          clipBehavior: clipBehavior,
          child: child,
        );
}

/// The glass of a pane, without what is on it: as large as the pane and
/// [room] more on each side, where its shadow falls.
class GlassSheet extends StatefulWidget {
  final double radius;
  final GlassWeight weight;
  final Color? tint;
  const GlassSheet({
    super.key,
    required this.radius,
    required this.weight,
    this.tint,
  });

  static const room = 40.0;

  @override
  State<GlassSheet> createState() => _GlassSheetState();
}

class _GlassSheetState extends State<GlassSheet> {
  int? _id;
  Map<String, Object?>? _said;

  Map<String, Object?> _look(BuildContext context) => {
    'radius': widget.radius,
    'margin': GlassSheet.room,
    'dark': context.dark,
    'tint': (widget.tint ?? _paper(context, widget.weight)).toARGB32(),
  };

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: context.glass.material == GlassMaterial.liquid
          ? _liquid(context)
          : Padding(
              padding: const EdgeInsets.all(GlassSheet.room),
              child: _drawn(context),
            ),
    ),
  );

  Widget _liquid(BuildContext context) {
    final look = _look(context);
    final id = _id;
    if (id != null && !mapEquals(look, _said)) {
      _said = look;
      unawaited(
        glassSays
            .invokeMethod<void>('set', {'id': id, ...look})
            .catchError((Object _) {}),
      );
    }
    return AppKitView(
      viewType: glassChannel,
      hitTestBehavior: PlatformViewHitTestBehavior.transparent,
      creationParams: look,
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: (id) {
        _id = id;
        _said = look;
        // What changed while it was made.
        if (mounted) setState(() {});
      },
    );
  }

  /// The pane where there is no Liquid Glass.
  Widget _drawn(BuildContext context) {
    final glass = context.glass, dark = context.dark;
    final corners = BorderRadius.circular(widget.radius);
    final frosted = glass.material == GlassMaterial.frosted;
    final paper = widget.tint ?? _paper(context, widget.weight);
    final Widget sheet = DecoratedBox(
      decoration: BoxDecoration(
        color: frosted
            ? paper.withValues(
                alpha: math.max(paper.a, _drawnPaper(widget.weight)),
              )
            : Color.alphaBlend(paper.withValues(alpha: 1), context.card),
        borderRadius: corners,
        border: Border.all(
          color: glass.contrast
              ? context.text3
              : dark
              ? const Color(0x26fffaf0)
              : const Color(0x1f1f1e1b),
        ),
      ),
    );
    return CustomPaint(
      painter: _Shadow(
        radius: widget.radius,
        color: Color(dark ? 0x59000000 : 0x241f1e1b),
      ),
      child: frosted
          ? ClipRRect(
              borderRadius: corners,
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(
                  sigmaX: 22,
                  sigmaY: 22,
                  tileMode: TileMode.mirror,
                ),
                child: sheet,
              ),
            )
          : sheet,
    );
  }
}

/// The shadow of a pane, around it only: under it, it would grey what shows
/// through.
class _Shadow extends CustomPainter {
  final double radius;
  final Color color;
  const _Shadow({required this.radius, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final pane = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect((Offset.zero & size).inflate(GlassSheet.room))
          ..addRRect(pane),
      )
      ..drawRRect(
        pane.shift(const Offset(0, 2)),
        Paint()
          ..color = color
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.5),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_Shadow old) => old.radius != radius || old.color != color;
}
