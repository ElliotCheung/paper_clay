import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fluent_ui/fluent_ui.dart';

import '../../theme.dart';
import 'head.dart';
import 'look.dart';
import 'pane.dart';

/// The sidebar and the work, for `PaperWindow`.
///
/// On paper they stand side by side. On glass the work fills the window and
/// the sidebar floats over it; how much of the work it covers is the `padding`
/// of the `MediaQuery` in [child], as it is for a phone's notch, so a list or
/// a `SafeArea` there keeps clear by itself.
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

/// What stands at the foot of a [PaperFrame]. On paper it is [child] as it is,
/// a band across the page with a surface of its own; on glass a pane as wide as
/// its words need. Leave it out while there is nothing to say: it would be an
/// empty pane.
class PaperFoot extends StatelessWidget {
  final Widget child;
  const PaperFoot({super.key, required this.child});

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

enum _Part { work, fade, handle, bar, notice, under, foot }

/// A page with a bar at its head and, at times, something at its foot.
///
/// On paper they are bands one under the other, each with the surface it
/// brings. On glass the page goes from edge to edge and the rest floats over
/// it. How much of it is covered is then the `padding` of the `MediaQuery` in
/// [child]: a list with that padding starts clear and scrolls on under the
/// glass, and a `SafeArea` ends where the glass begins.
class PaperFrame extends StatelessWidget {
  /// The controls at the head, a [PaperBar]. Without them there is nothing on
  /// paper, and on glass only the strip that moves the window.
  final Widget? bar;

  /// Under the bar, and read before the page: it takes its room from the page,
  /// which then starts below it.
  final Widget? notice;

  /// Under the bar for a while, such as a field to search with. On glass it
  /// lies over the page, which does not move for it.
  final Widget? under;

  /// At the foot: what can be done with the thing in hand. It covers the
  /// work, which can be scrolled clear of it.
  final Widget? foot;

  /// What the work stands on, if it is not `context.chrome`: what scrolls up
  /// under the head fades into it.
  final Color? ground;
  final Widget child;
  const PaperFrame({
    super.key,
    this.bar,
    this.notice,
    this.under,
    this.foot,
    this.ground,
    required this.child,
  });

  /// How high the head is on glass, whether or not the window's buttons are in
  /// it.
  static const head = 52.0;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    if (!glass.floats) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?bar,
          ?notice,
          ?under,
          Expanded(child: child),
          ?foot,
        ],
      );
    }
    final media = MediaQuery.of(context);
    final height = math.max(head, glass.bar);
    // Clear of the sidebar, or of the window's own buttons without one.
    final left = math.max(media.padding.left, glass.lights) + PaperBar.gap;
    const right = PaperBar.gap;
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
        if (notice != null) LayoutId(id: _Part.notice, child: notice!),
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
  final seen = at(thing).inflate(PaperBar.gap), all = at(room);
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
      if (foot.height > 0) bottom = foot.height + PaperBar.gap;
      positionChild(
        _Part.foot,
        Offset(left + (wide - foot.width) / 2, size.height - bottom),
      );
    }
    var top = head;
    if (hasChild(_Part.notice)) {
      final notice = layoutChild(
        _Part.notice,
        BoxConstraints(
          minWidth: wide,
          maxWidth: wide,
          maxHeight: math.max(0, size.height - head),
        ),
      );
      positionChild(_Part.notice, Offset(left, head));
      top += notice.height;
    }
    layoutChild(_Part.work, _Covered(size, top: top, bottom: bottom));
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
          maxHeight: math.max(0, size.height - top),
        ),
      );
      positionChild(_Part.under, Offset(left, top));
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
