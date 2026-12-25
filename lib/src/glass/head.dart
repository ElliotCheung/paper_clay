import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/rendering.dart';

import '../../theme.dart';
import 'look.dart';
import 'pane.dart';

/// One thing in a [PaperBar].
class BarItem {
  /// What it is.
  final Widget child;

  /// Whether it stands on a pane of its own. Words that only say something,
  /// such as the name of the file, do without.
  final bool pane;

  /// Takes the room the others leave.
  final bool fills;

  /// A colour for the one button that matters most.
  final Color? tint;
  const BarItem(this.child, {this.tint}) : pane = true, fills = false;

  /// Buttons that belong together.
  BarItem.buttons(List<Widget> buttons)
    : child = _Together(buttons),
      pane = true,
      fills = false,
      tint = null;

  /// Words on the page itself, in the room the others leave.
  const BarItem.words(this.child) : pane = false, fills = true, tint = null;

  /// What the page is called.
  BarItem.title(String title) : this.words(_Title(title));
}

class _Together extends StatelessWidget {
  final List<Widget> buttons;
  const _Together(this.buttons);

  @override
  Widget build(BuildContext context) => Padding(
    // Round ends need a little room.
    padding: EdgeInsets.symmetric(horizontal: context.glass.floats ? 4 : 0),
    child: Row(mainAxisSize: MainAxisSize.min, children: buttons),
  );
}

class _Title extends StatelessWidget {
  final String title;
  const _Title(this.title);

  @override
  Widget build(BuildContext context) => Text(
    title,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: context.bodyStrong,
  );
}

/// The controls at the head of a page, in groups of what is used together,
/// and words between them.
///
/// On paper it is a strip, one thing beside the other. Over a page on a Mac it
/// is a few round panes of glass, one for each group. Buttons on them are
/// bare; the pane is their plate.
class PaperBar extends StatelessWidget {
  final List<BarItem> items;
  const PaperBar({super.key, required this.items});

  /// How high the panes are, and how far apart.
  static const height = 36.0, gap = 8.0;

  @override
  Widget build(BuildContext context) =>
      context.glass.floats ? _panes(context) : _strip(context);

  Widget _strip(BuildContext context) => SizedBox(
    height: 44,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          for (final (i, item) in items.indexed) ...[
            // Words end where they end: what follows them needs no room more.
            if (i > 0 && !items[i - 1].fills) const SizedBox(width: gap),
            if (item.fills) Expanded(child: item.child) else item.child,
          ],
        ],
      ),
    ),
  );

  Widget _panes(BuildContext context) => _BarRow(
    children: [
      for (final item in items) ...[
        if (item.pane)
          GlassSheet(
            radius: height / 2,
            weight: GlassWeight.thin,
            tint: item.tint,
          )
        else
          const SizedBox.shrink(),
        _BarSlot(
          fills: item.fills,
          child: item.pane
              ? OnPane(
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
    const height = PaperBar.height, room = GlassSheet.room;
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
    taken += PaperBar.gap * math.max(0, count - 1);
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
      x += on.size.width + PaperBar.gap;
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
