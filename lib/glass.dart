/// Since 0.9.0, and imported by name. Liquid Glass for the Mac versions of
/// the apps: Apple's own glass under the paper's controls, on the few things
/// that float over the work.
///
/// ```dart
/// import 'package:paper_clay/glass.dart';
///
/// Future<void> main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   await Glass.prepare(); // does nothing but on a Mac
///   runApp(GlassScope(child: MyApp()));
/// }
/// ```
///
/// An app that does not put a [GlassScope] over itself looks as it did, and
/// so does one that does, on Windows and Linux. See "Glass on a Mac" in the
/// README for where glass belongs and where it does not.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

const _name = 'paper_clay/glass';
const _channel = MethodChannel(_name);

/// What the things that float are made of.
enum GlassMaterial {
  /// Nothing floats: the app is laid out as on Windows and Linux.
  none,

  /// They float as plain paper: the person asked the system for less
  /// transparency.
  solid,

  /// Paper one can nearly see through, drawn by Flutter: a Mac before
  /// macOS 26.
  frosted,

  /// Apple's Liquid Glass.
  liquid,
}

/// How much paper is in the glass: the more there is to read on it, the more
/// it holds back what lies under it.
enum GlassWeight {
  /// A few controls over the work.
  thin,

  /// A sidebar, a bar with words in it.
  regular,

  /// A menu, a dialog: what is read from top to bottom.
  thick,
}

/// What the system offers and the window needs.
@immutable
class GlassLook {
  final GlassMaterial material;

  /// The person asked the system for more contrast.
  final bool contrast;

  /// How high the strip at the head of the window is where its three buttons
  /// are, and how far from the left they reach. Both nought where the system
  /// keeps them out of the content: in full screen, and on every other
  /// system.
  final double bar, lights;

  const GlassLook(
    this.material, {
    this.contrast = false,
    this.bar = 0,
    this.lights = 0,
  });

  /// As it is without glass.
  static const none = GlassLook(GlassMaterial.none);

  /// Whether anything floats.
  bool get floats => material != GlassMaterial.none;

  @override
  bool operator ==(Object other) =>
      other is GlassLook &&
      other.material == material &&
      other.contrast == contrast &&
      other.bar == bar &&
      other.lights == lights;

  @override
  int get hashCode => Object.hash(material, contrast, bar, lights);
}

/// The Mac's side of it.
abstract final class Glass {
  /// What the system says now. It changes when the person changes their mind
  /// in System Settings, and when the window goes to full screen.
  static final ValueNotifier<GlassLook> look = ValueNotifier(GlassLook.none);

  /// Asks the system once, before the first frame. Off a Mac there is
  /// nothing to ask, and in a test there is no one.
  static Future<void> prepare() async {
    if (defaultTargetPlatform != TargetPlatform.macOS || kIsWeb) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'look') look.value = lookOf(call.arguments);
    });
    try {
      look.value = lookOf(await _channel.invokeMethod<Object?>('look'));
    } on MissingPluginException {
      // Built without the Mac half: paper, as everywhere else.
    }
  }

  @visibleForTesting
  static GlassLook lookOf(Object? said) {
    if (said is! Map) return GlassLook.none;
    double number(String key) => (said[key] as num?)?.toDouble() ?? 0;
    final material = said['liquid'] == true
        // It turns nearly solid by itself where the person wants that.
        ? GlassMaterial.liquid
        : said['solid'] == true
        ? GlassMaterial.solid
        : GlassMaterial.frosted;
    return GlassLook(
      material,
      contrast: said['contrast'] == true,
      bar: number('bar'),
      lights: number('lights'),
    );
  }

  /// Moves the window with the pointer that is down.
  static void drag() => _say('drag');

  /// What a double click on a title bar does.
  static void zoom() => _say('zoom');

  static void _say(String method) =>
      unawaited(_channel.invokeMethod<void>(method).catchError((Object _) {}));
}

/// Lets the paper_clay pieces under it float on glass where the system has
/// it. Put it over the whole app.
class GlassScope extends StatelessWidget {
  /// Another look than the system's: for a test, or a picture.
  final GlassLook? look;
  final Widget child;
  const GlassScope({super.key, this.look, required this.child});

  @override
  Widget build(BuildContext context) => look != null
      ? _GlassLook(look: look!, child: child)
      : ValueListenableBuilder(
          valueListenable: Glass.look,
          builder: (context, look, child) =>
              _GlassLook(look: look, child: child!),
          child: child,
        );
}

class _GlassLook extends InheritedWidget {
  final GlassLook look;
  const _GlassLook({required this.look, required super.child});
  @override
  bool updateShouldNotify(_GlassLook old) => old.look != look;
}

extension GlassTokens on BuildContext {
  /// The look in force here: [GlassLook.none] without a [GlassScope].
  GlassLook get glass =>
      dependOnInheritedWidgetOfExactType<_GlassLook>()?.look ?? GlassLook.none;

  /// Whether this stands on a pane: then it needs no surface of its own.
  bool get onGlass => dependOnInheritedWidgetOfExactType<_OnPane>() != null;

  /// Whether that pane is one of a [GlassBar], and round.
  bool get onGlassBar =>
      dependOnInheritedWidgetOfExactType<_OnPane>()?.bar ?? false;

  /// A step below what this stands on: a chosen row, the bed of a segmented
  /// control. Opaque on paper, a veil on glass.
  Color get well =>
      onGlass ? _veil(this) : res.solidBackgroundFillColorSecondary;

  /// A step above it: a key cap, the segment that is chosen.
  Color get plate => onGlass ? card.withValues(alpha: dark ? .5 : .72) : card;
}

Color _veil(BuildContext context) =>
    Color(context.dark ? 0x1ffffaf0 : 0x171f1e1b);

/// Says that what is under it stands on a pane.
class _OnPane extends InheritedWidget {
  final bool bar;
  const _OnPane({this.bar = false, required super.child});
  @override
  bool updateShouldNotify(_OnPane old) => old.bar != bar;
}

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
              left: -_Sheet.room,
              top: -_Sheet.room,
              right: -_Sheet.room,
              bottom: -_Sheet.room,
              child: _Sheet(radius: radius, weight: weight, tint: tint),
            ),
            _OnPane(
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
class _Sheet extends StatefulWidget {
  final double radius;
  final GlassWeight weight;
  final Color? tint;
  const _Sheet({required this.radius, required this.weight, this.tint});

  static const room = 40.0;

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  int? _id;
  Map<String, Object?>? _said;

  Map<String, Object?> _look(BuildContext context) => {
    'radius': widget.radius,
    'margin': _Sheet.room,
    'dark': context.dark,
    'tint': (widget.tint ?? _paper(context, widget.weight)).toARGB32(),
  };

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: context.glass.material == GlassMaterial.liquid
          ? _liquid(context)
          : Padding(
              padding: const EdgeInsets.all(_Sheet.room),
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
        _channel
            .invokeMethod<void>('set', {'id': id, ...look})
            .catchError((Object _) {}),
      );
    }
    return AppKitView(
      viewType: _name,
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
          ..addRect((Offset.zero & size).inflate(_Sheet.room))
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

/// One thing in a [GlassBar].
class BarItem {
  final Widget child;

  /// Whether it stands on a pane of its own. Words that only say something,
  /// such as the name of the file, do without.
  final bool pane;

  /// Takes the room the others leave.
  final bool fills;

  /// A colour for the one button that matters most.
  final Color? tint;
  const BarItem(this.child, {this.tint}) : pane = true, fills = false;

  /// Words on the page itself, in the room the others leave.
  const BarItem.words(this.child) : pane = false, fills = true, tint = null;
}

/// The controls at the head of the window: a few round panes side by side,
/// each with what belongs together on it. Buttons on them are bare; the pane
/// is their plate.
class GlassBar extends StatelessWidget {
  final List<BarItem> items;
  const GlassBar({super.key, required this.items});

  /// How high the panes are, and how far apart.
  static const height = 36.0, gap = 8.0;

  @override
  Widget build(BuildContext context) => _BarRow(
    children: [
      for (final item in items) ...[
        if (item.pane)
          _Sheet(radius: height / 2, weight: GlassWeight.thin, tint: item.tint)
        else
          const SizedBox.shrink(),
        _BarSlot(
          fills: item.fills,
          child: item.pane
              ? _OnPane(
                  bar: true,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(height / 2),
                    child: _BareButtons(
                      child: Center(widthFactor: 1, child: item.child),
                    ),
                  ),
                )
              : Align(child: item.child),
        ),
      ],
    ],
  );
}

/// Buttons that stand on a pane: no plate and no hairline of their own, and
/// round like the pane.
class _BareButtons extends StatelessWidget {
  final Widget child;
  const _BareButtons({required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = context.fluent, res = context.res;
    const round = WidgetStatePropertyAll<ShapeBorder>(StadiumBorder());
    final bare = ButtonStyle(
      shape: round,
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.isDisabled
            ? res.subtleFillColorTransparent
            : states.isPressed
            ? res.subtleFillColorTertiary
            : states.isHovered
            ? res.subtleFillColorSecondary
            : res.subtleFillColorTransparent,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.isDisabled
            ? res.textFillColorDisabled
            : res.textFillColorPrimary,
      ),
    );
    return FluentTheme(
      data: theme.copyWith(
        buttonTheme: ButtonThemeData(
          defaultButtonStyle: bare,
          iconButtonStyle: bare,
          filledButtonStyle: theme.buttonTheme.filledButtonStyle,
          hyperlinkButtonStyle: const ButtonStyle(shape: round),
        ),
      ),
      child: child,
    );
  }
}

class _SlotData extends ContainerBoxParentData<RenderBox> {
  bool fills = false;
}

class _BarSlot extends ParentDataWidget<_SlotData> {
  final bool fills;
  const _BarSlot({required this.fills, required super.child});

  @override
  void applyParentData(RenderObject box) {
    final data = box.parentData! as _SlotData;
    if (data.fills == fills) return;
    data.fills = fills;
    box.parent?.markNeedsLayout();
  }

  @override
  Type get debugTypicalAncestorWidgetClass => _BarRow;
}

/// A row in which every pane is painted before anything that stands on one.
///
/// Flutter keeps what it paints over a hosted view in a surface as large as
/// the window. Pane, buttons, pane, buttons would take one for each pane
/// whose shadow reaches the buttons beside it; panes first takes one.
class _BarRow extends MultiChildRenderObjectWidget {
  /// Two for each item: its glass, then what stands on it.
  const _BarRow({required super.children});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBarRow();
}

class _RenderBarRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SlotData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SlotData> {
  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SlotData) child.parentData = _SlotData();
  }

  /// The items, each with its glass.
  Iterable<(RenderBox, RenderBox)> get _pairs sync* {
    var sheet = firstChild;
    while (sheet != null) {
      final on = childAfter(sheet)!;
      yield (sheet, on);
      sheet = childAfter(on);
    }
  }

  static _SlotData _of(RenderBox box) => box.parentData! as _SlotData;

  @override
  void performLayout() {
    const height = GlassBar.height, room = _Sheet.room;
    final all = constraints.maxWidth;
    var taken = 0.0, filling = 0, count = 0;
    for (final (_, on) in _pairs) {
      count++;
      if (_of(on).fills) {
        filling++;
        continue;
      }
      on.layout(
        const BoxConstraints.tightFor(height: height),
        parentUsesSize: true,
      );
      taken += on.size.width;
    }
    taken += GlassBar.gap * math.max(0, count - 1);
    final left = math.max(0.0, all - taken);
    var x = 0.0;
    size = constraints.constrain(
      Size(all, math.max(height, constraints.minHeight)),
    );
    final top = (size.height - height) / 2;
    for (final (sheet, on) in _pairs) {
      if (_of(on).fills) {
        on.layout(
          BoxConstraints.tightFor(width: left / filling, height: height),
          parentUsesSize: true,
        );
      }
      final data = _of(on), under = _of(sheet);
      data.offset = Offset(x, top);
      under.offset = Offset(x - room, top - room);
      sheet.layout(
        BoxConstraints.tight(
          data.fills
              ? Size.zero
              : Size(on.size.width + 2 * room, height + 2 * room),
        ),
      );
      x += on.size.width + GlassBar.gap;
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final (sheet, _) in _pairs) {
      context.paintChild(sheet, offset + _of(sheet).offset);
    }
    for (final (_, on) in _pairs) {
      context.paintChild(on, offset + _of(on).offset);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final (_, on) in _pairs) {
      final at = _of(on).offset;
      if (result.addWithPaintOffset(
        offset: at,
        position: position,
        hitTest: (result, position) => on.hitTest(result, position: position),
      )) {
        return true;
      }
    }
    return false;
  }
}

/// An empty part of the head of the window: it moves the window, and a double
/// click does what the person chose for a title bar.
///
/// It goes behind the buttons there, never around them: it waits for a second
/// click, and a button in it would wait too.
class WindowHandle extends StatelessWidget {
  const WindowHandle({super.key});

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanStart: (_) => Glass.drag(),
    onDoubleTap: Glass.zoom,
  );
}

/// The window: a sidebar and the work.
///
/// Without glass they stand side by side. With it the work fills the window
/// and the sidebar floats over it; how much of the work it covers is the
/// `padding` of the `MediaQuery` in [child], as it is for a phone's notch, so
/// a list or a `SafeArea` there keeps clear by itself.
class GlassStage extends StatelessWidget {
  /// An `AppSidebar`, or null while it is hidden.
  final Widget? sidebar;

  /// How much room it takes.
  final double width;
  final Widget child;
  const GlassStage({
    super.key,
    required this.sidebar,
    required this.width,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final sidebar = this.sidebar;
    if (!context.glass.floats) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?sidebar,
          Expanded(child: child),
        ],
      );
    }
    final media = MediaQuery.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child: MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(
                left: sidebar == null ? 0 : width,
              ),
            ),
            child: child,
          ),
        ),
        if (sidebar != null)
          Positioned(left: 0, top: 0, bottom: 0, width: width, child: sidebar),
      ],
    );
  }
}

/// What a [GlassFrame] has at its foot: a pane as wide as its words need.
/// Without glass it is [child] as it is.
class GlassFoot extends StatelessWidget {
  final Widget child;
  const GlassFoot({super.key, required this.child});

  @override
  Widget build(BuildContext context) => context.glass.floats
      ? ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: GlassPane(radius: 18, child: child),
        )
      : child;
}

/// The room the work has, and how much of it the head and the foot cover.
class _Covered extends BoxConstraints {
  final double top, bottom;
  _Covered(Size size, {required this.top, required this.bottom})
    : super.tightFor(width: size.width, height: size.height);

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is _Covered &&
      other.top == top &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(super.hashCode, top, bottom);
}

enum _Part { work, fade, handle, bar, under, foot }

/// The work with controls that float over its head and its foot. For the
/// layout with glass; an app keeps its own bars for the one without.
///
/// What they cover is the `padding` of the `MediaQuery` in [child].
class GlassFrame extends StatelessWidget {
  /// The controls at the head, a [GlassBar]; without them there is only the
  /// strip that moves the window.
  final Widget? bar;

  /// Under the bar: a field to search with, a notice.
  final Widget? under;

  /// At the foot: what can be done with the thing in hand. It covers the
  /// work, which can be scrolled clear of it.
  final Widget? foot;

  /// What the work stands on, if it is not `context.chrome`: what scrolls up
  /// under the head fades into it.
  final Color? ground;
  final Widget child;
  const GlassFrame({
    super.key,
    this.bar,
    this.under,
    this.foot,
    this.ground,
    required this.child,
  });

  /// How high the head is, whether or not the window's buttons are in it.
  static const head = 52.0;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass, media = MediaQuery.of(context);
    final height = math.max(head, glass.bar);
    // Clear of the sidebar, or of the window's own buttons without one.
    final left = math.max(media.padding.left, glass.lights) + GlassBar.gap;
    const right = GlassBar.gap;
    return CustomMultiChildLayout(
      delegate: _FrameLayout(head: height, left: left, right: right),
      children: [
        LayoutId(
          id: _Part.work,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final covered = constraints is _Covered ? constraints : null;
              return MediaQuery(
                data: media.copyWith(
                  padding: media.padding.copyWith(
                    top: covered?.top ?? height,
                    bottom: covered?.bottom ?? 0,
                  ),
                ),
                child: FocusTraversalGroup(
                  policy: ReadingOrderTraversalPolicy(
                    requestFocusCallback: _reach,
                  ),
                  child: child,
                ),
              );
            },
          ),
        ),
        LayoutId(id: _Part.fade, child: _EdgeFade(ground ?? context.chrome)),
        LayoutId(id: _Part.handle, child: const WindowHandle()),
        if (bar != null) LayoutId(id: _Part.bar, child: bar!),
        if (under != null) LayoutId(id: _Part.under, child: under!),
        if (foot != null) LayoutId(id: _Part.foot, child: foot!),
      ],
    );
  }
}

/// Brings what the keyboard moves to into view, and clear of what floats over
/// it: Flutter alone stops at the edge of the list, which is under the glass.
void _reach(
  FocusNode node, {
  ScrollPositionAlignmentPolicy? alignmentPolicy,
  double? alignment,
  Duration? duration,
  Curve? curve,
}) {
  FocusTraversalPolicy.defaultTraversalRequestFocusCallback(
    node,
    alignmentPolicy: alignmentPolicy,
    alignment: alignment,
    duration: duration,
    curve: curve,
  );
  WidgetsBinding.instance
    ..addPostFrameCallback((_) => _clear(node.context))
    ..ensureVisualUpdate();
}

void _clear(BuildContext? context) {
  if (context == null || !context.mounted) return;
  final list = Scrollable.maybeOf(context);
  final thing = context.findRenderObject();
  final room = list?.context.findRenderObject();
  if (list == null || list.axisDirection != AxisDirection.down) return;
  if (thing is! RenderBox || room is! RenderBox) return;
  final media = MediaQuery.of(context), covered = media.padding;
  Rect at(RenderBox box) => box.localToGlobal(Offset.zero) & box.size;
  final seen = at(thing).inflate(GlassBar.gap), all = at(room);
  final head = math.max(covered.top, all.top);
  final foot = math.min(media.size.height - covered.bottom, all.bottom);
  final by = seen.top < head
      ? seen.top - head
      : math.max(0, math.min(seen.bottom - foot, seen.top - head));
  final position = list.position;
  final to = (position.pixels + by).clamp(
    position.minScrollExtent,
    position.maxScrollExtent,
  );
  if (to != position.pixels) position.jumpTo(to);
}

class _FrameLayout extends MultiChildLayoutDelegate {
  final double head, left, right;
  _FrameLayout({required this.head, required this.left, required this.right});

  @override
  void performLayout(Size size) {
    final wide = math.max(0.0, size.width - left - right);
    var bottom = 0.0;
    if (hasChild(_Part.foot)) {
      final foot = layoutChild(
        _Part.foot,
        BoxConstraints(maxWidth: wide, maxHeight: size.height * .6),
      );
      if (foot.height > 0) bottom = foot.height + GlassBar.gap;
      positionChild(
        _Part.foot,
        Offset(left + (wide - foot.width) / 2, size.height - bottom),
      );
    }
    layoutChild(_Part.work, _Covered(size, top: head, bottom: bottom));
    positionChild(_Part.work, Offset.zero);
    layoutChild(
      _Part.fade,
      BoxConstraints.tightFor(width: size.width, height: head + 12),
    );
    positionChild(_Part.fade, Offset.zero);
    layoutChild(
      _Part.handle,
      BoxConstraints.tightFor(width: size.width, height: head),
    );
    positionChild(_Part.handle, Offset.zero);
    if (hasChild(_Part.bar)) {
      layoutChild(
        _Part.bar,
        BoxConstraints.tightFor(width: wide, height: head),
      );
      positionChild(_Part.bar, Offset(left, 0));
    }
    if (hasChild(_Part.under)) {
      layoutChild(
        _Part.under,
        BoxConstraints(
          minWidth: wide,
          maxWidth: wide,
          maxHeight: math.max(0, size.height - head),
        ),
      );
      positionChild(_Part.under, Offset(left, head));
    }
  }

  @override
  bool shouldRelayout(_FrameLayout old) =>
      old.head != head || old.left != left || old.right != right;
}

/// Lets what scrolls up under the head of the window blur and fade before it
/// is under the controls, so they, and the words between them, are read
/// against something quiet.
class _EdgeFade extends StatelessWidget {
  final Color ground;
  const _EdgeFade(this.ground);

  @override
  Widget build(BuildContext context) {
    final solid = context.glass.material == GlassMaterial.solid;
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Each goes less far down than the one before and blurs more, so
          // there is no line where it begins. As a group they read what is
          // under them once.
          if (!solid)
            BackdropGroup(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  for (final (part, blur) in const [
                    (1.0, 2.0),
                    (.86, 3.5),
                    (.7, 5.0),
                    (.52, 6.0),
                  ])
                    Align(
                      alignment: Alignment.topCenter,
                      child: FractionallySizedBox(
                        heightFactor: part,
                        child: ClipRect(
                          child: BackdropFilter.grouped(
                            filter: ui.ImageFilter.blur(
                              sigmaX: blur,
                              sigmaY: blur,
                              tileMode: TileMode.mirror,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                // Where nothing is to show through, nothing does under the
                // words either.
                stops: solid ? const [0, .8, 1] : const [0, .6, 1],
                colors: [
                  for (final alpha
                      in solid ? const [1.0, 1.0, .0] : const [.86, .7, .0])
                    ground.withValues(alpha: alpha),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps the scroll bars in [child] clear of what floats over it. A list keeps
/// its rows clear by the `padding` of the `MediaQuery`; fluent_ui's scroll
/// bars look at their theme only. Without glass it is [child] as it is.
class GlassScroll extends StatelessWidget {
  final Widget child;
  const GlassScroll({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!context.glass.floats) return child;
    final covered = MediaQuery.paddingOf(context);
    final bars = ScrollbarTheme.of(context);
    EdgeInsetsGeometry clear(EdgeInsetsGeometry? padding) =>
        (padding ?? EdgeInsets.zero).add(covered);
    return ScrollbarTheme(
      data: bars.merge(
        ScrollbarThemeData(
          padding: clear(bars.padding),
          hoveringPadding: clear(bars.hoveringPadding),
        ),
      ),
      child: child,
    );
  }
}

/// A menu for [items]: on glass where there is some, and as fluent_ui draws
/// it where there is none. For the `builder` of a flyout.
Widget paperMenu(BuildContext context, List<MenuFlyoutItemBase> items) {
  if (!context.glass.floats) return MenuFlyout(items: items);
  const corners = Metrics.card;
  return GlassPane(
    radius: corners,
    weight: GlassWeight.thick,
    child: FluentTheme(
      data: context.fluent.copyWith(
        acrylicFallbackColor: const Color(0x00000000),
        // Flat as it is, fluent_ui lays two shadows under it, and with nothing
        // drawn over them they show through: in the paper's own colour.
        shadowColor: context.card,
      ),
      child: DisableAcrylic(
        child: MenuFlyout(
          items: items,
          color: const Color(0x00000000),
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(corners)),
          ),
        ),
      ),
    ),
  );
}

/// A button that opens a menu: fluent_ui's `DropDownButton`, whose menu is on
/// glass where there is some.
class MenuButton extends StatefulWidget {
  final Widget title;
  final List<MenuFlyoutItemBase> items;
  final bool disabled;
  final FlyoutPlacementMode placement;
  final VoidCallback? onClose;
  const MenuButton({
    super.key,
    required this.title,
    required this.items,
    this.disabled = false,
    this.placement = FlyoutPlacementMode.bottomCenter,
    this.onClose,
  });

  @override
  State<MenuButton> createState() => _MenuButtonState();
}

class _MenuButtonState extends State<MenuButton> {
  static const _chevron = IconData(0xe136, fontFamily: iconFont);
  final _menu = FlyoutController();

  @override
  void dispose() {
    _menu.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (_menu.isOpen) return;
    await _menu.showFlyout<void>(
      barrierColor: const Color(0x00000000),
      autoModeConfiguration: FlyoutAutoConfiguration(
        preferredMode: widget.placement,
      ),
      additionalOffset: 8,
      builder: (context) => paperMenu(context, widget.items),
    );
    widget.onClose?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (!context.glass.floats) {
      return DropDownButton(
        title: widget.title,
        items: widget.items,
        disabled: widget.disabled,
        placement: widget.placement,
        onClose: widget.onClose,
      );
    }
    return FlyoutTarget(
      controller: _menu,
      child: Button(
        onPressed: widget.disabled ? null : _open,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            widget.title,
            const SizedBox(width: 6),
            const Icon(_chevron, size: 10),
          ],
        ),
      ),
    );
  }
}
