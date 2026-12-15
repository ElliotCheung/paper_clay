import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/rendering.dart';

import 'theme.dart';

/// The page furniture the apps share: titles, prose width, hints, empty
/// states, settings cards and sections, a side-or-below layout and chip
/// tones. App-specific widgets (status chips that know an app's states,
/// selector bars styled per app) stay in the apps.

enum ChipTone { neutral, accent, ok, warn, bad }

/// A bordered layer card, used only where a group must read as one object.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: context.card,
      border: Border.all(color: context.stroke),
      borderRadius: Metrics.cardRadius,
    ),
    child: child,
  );
}

/// Small explanatory line under a control.
class Hint extends StatelessWidget {
  final String text;
  final IconData? icon;
  final ChipTone tone;
  const Hint(this.text, {super.key, this.icon, this.tone = ChipTone.neutral});
  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      ChipTone.ok => context.ok,
      ChipTone.warn => context.warn,
      ChipTone.bad => context.bad,
      ChipTone.accent => context.accent,
      ChipTone.neutral => context.text2,
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 12, color: color),
          ),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(text, style: context.caption.copyWith(color: color)),
        ),
      ],
    );
  }
}

/// Label over a field with its storage key, e.g. "Work · WORK".
class FieldLabel extends StatelessWidget {
  final String label, field;
  const FieldLabel(this.label, this.field, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      children: [
        Expanded(child: Text(label, style: context.caption)),
        Text(field, style: context.tagKey),
      ],
    ),
  );
}

/// A button's glyph and label, side by side.
Widget iconLabel(IconData icon, String text, {double size = 14}) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Icon(icon, size: size),
    const SizedBox(width: 8),
    Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis)),
  ],
);

/// Comfortable line length for explanatory prose (about 100 characters).
const proseMaxWidth = 720.0;

/// Page insets: the page gutter, with content kept to
/// [Metrics.pageMaxWidth] and centred on wide windows while the scrollbar
/// stays at the window edge.
EdgeInsets pagePadding(
  double width, {
  double top = 28,
  double bottom = 36,
  double max = Metrics.pageMaxWidth,
}) {
  const gutter = Metrics.pageGutter;
  final side = width - max > 2 * gutter ? (width - max) / 2 : gutter;
  return EdgeInsets.fromLTRB(side, top, side, bottom);
}

/// A page's header: Title, an optional description and the page commands,
/// as on WinUI Gallery and Windows Settings pages.
class PageTitle extends StatelessWidget {
  final String title;
  final Widget? leading;
  final List<Widget> commands;
  final List<Widget> description;
  const PageTitle(
    this.title, {
    super.key,
    this.leading,
    this.commands = const [],
    this.description = const [],
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 12,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 8)],
                Flexible(child: Text(title, style: context.titleStyle)),
              ],
            ),
            if (commands.isNotEmpty)
              Wrap(spacing: 8, runSpacing: 8, children: commands),
          ],
        ),
        for (final line in description) ...[
          const SizedBox(height: 4),
          Prose(child: line),
        ],
      ],
    ),
  );
}

/// A group heading above cards (Windows Settings: Body Strong).
class SettingsSection extends StatelessWidget {
  final String text;
  final String? description;
  final bool first;
  const SettingsSection(
    this.text, {
    super.key,
    this.description,
    this.first = false,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: first ? 0 : Metrics.groupGap, bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text, style: context.bodyStrong),
        if (description != null) ...[
          const SizedBox(height: 2),
          Prose(child: Text(description!, style: context.caption)),
        ],
      ],
    ),
  );
}

/// Under this, a [SettingsCard] is a plain row with a rule below it, as in
/// the settings dialog, where a card inside a dialog would be a box in a box.
class PlainSettings extends InheritedWidget {
  const PlainSettings({super.key, required super.child});
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PlainSettings>() != null;
  @override
  bool updateShouldNotify(PlainSettings oldWidget) => false;
}

/// A Windows Settings card: icon, header, description and its control.
class SettingsCard extends StatelessWidget {
  final IconData? icon;
  final String header;
  final String? description;
  final Widget? trailing;

  /// Optional content under the header row, indented to the text.
  final Widget? child;
  const SettingsCard({
    super.key,
    this.icon,
    required this.header,
    this.description,
    this.trailing,
    this.child,
  });
  @override
  Widget build(BuildContext context) {
    final plain = PlainSettings.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: plain ? 0 : Metrics.cardGap),
      child: Container(
        constraints: BoxConstraints(minHeight: plain ? 0 : 68),
        padding: plain
            ? const EdgeInsets.symmetric(vertical: 14)
            : const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: plain
            ? BoxDecoration(
                border: Border(bottom: BorderSide(color: context.divider)),
              )
            : BoxDecoration(
                color: context.card,
                border: Border.all(color: context.stroke),
                borderRadius: Metrics.cardRadius,
              ),
        child: Builder(
          builder: (context) {
            final icon = plain ? null : this.icon;
            final indent = icon == null ? 0.0 : 40.0;
            final text = Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20),
                  const SizedBox(width: 20),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(header, style: context.body),
                      if (description != null)
                        Prose(
                          child: Text(description!, style: context.caption),
                        ),
                    ],
                  ),
                ),
              ],
            );
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (trailing == null)
                  text
                else
                  SideOrBelow(indent: indent, children: [text, trailing!]),
                if (child != null)
                  Padding(
                    padding: EdgeInsets.only(left: indent, top: 12),
                    child: child,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A card's text and its control: side by side while the control takes at
/// most half the width, otherwise the control goes under the text (as
/// Windows Settings cards wrap in narrow windows or with large text).
class SideOrBelow extends MultiChildRenderObjectWidget {
  final double indent;
  const SideOrBelow({super.key, required this.indent, required super.children});
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSideOrBelow(indent);
  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderSideOrBelow).indent = indent;
}

class _SideParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderSideOrBelow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SideParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SideParentData> {
  _RenderSideOrBelow(this._indent);
  static const _gap = 16.0, _below = 12.0;
  double _indent;
  set indent(double value) {
    if (value == _indent) return;
    _indent = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SideParentData) {
      child.parentData = _SideParentData();
    }
  }

  @override
  void performLayout() {
    final text = firstChild!, control = childAfter(text)!;
    final width = constraints.maxWidth;
    control.layout(
      BoxConstraints(maxWidth: (width - _indent).clamp(0, width)),
      parentUsesSize: true,
    );
    final textData = text.parentData! as _SideParentData;
    final controlData = control.parentData! as _SideParentData;
    if (control.size.width + _gap <= width / 2) {
      final textWidth = width - control.size.width - _gap;
      text.layout(
        BoxConstraints.tightFor(width: textWidth),
        parentUsesSize: true,
      );
      final height = text.size.height > control.size.height
          ? text.size.height
          : control.size.height;
      textData.offset = Offset(0, (height - text.size.height) / 2);
      controlData.offset = Offset(
        width - control.size.width,
        (height - control.size.height) / 2,
      );
      size = constraints.constrain(Size(width, height));
    } else {
      text.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
      textData.offset = Offset.zero;
      controlData.offset = Offset(_indent, text.size.height + _below);
      size = constraints.constrain(
        Size(width, text.size.height + _below + control.size.height),
      );
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// A centred empty state: glyph, title, text and actions.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? text;
  final List<Widget> actions;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.text,
    this.actions = const [],
  });
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(Metrics.pageGutter),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: context.text2),
            const SizedBox(height: 16),
            Text(title, style: context.subtitle, textAlign: TextAlign.center),
            if (text != null) ...[
              const SizedBox(height: 8),
              Text(
                text!,
                style: context.bodySecondary,
                textAlign: TextAlign.center,
              ),
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: actions,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Keeps a block of prose to [maxWidth], start-aligned, in any parent.
class Prose extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const Prose({super.key, required this.child, this.maxWidth = proseMaxWidth});
  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}
