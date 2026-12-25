/// The quiet surfaces the apps had each drawn for themselves.
///
/// A status in a pill, the name of a part of a page, a notice, a thin meter,
/// a card that can be chosen, a dialog that is a sheet of paper, a field
/// with one hairline round it and the page shown when an app cannot start.
/// A piece moves in here once two apps have built it, so that it looks and
/// reads the same in each. The rules they share:
///
/// * **State is in the words.** A colour and a glyph go with the words and
///   never stand in for them.
/// * **Quiet when it is fine.** A notice with one sentence is set in plain
///   weight. Only a notice with more to read under it gets a strong line.
/// * **One thing to do.** A notice has room for one action, and a dialog
///   puts the main button last.
/// * **No motion that is not asked for.** What moves here moves briefly, and
///   not at all when the system asks for no motion.
///
/// The widgets only draw. The app passes in the words: see "Voice" in the
/// README for how they should read.
///
/// Import it by name. `paper_clay.dart` does not export it:
///
/// ```dart
/// import 'package:paper_clay/surfaces.dart';
/// ```
library;

import 'package:fluent_ui/fluent_ui.dart';

import 'common.dart';
import 'kit.dart';
import 'src/glass/glass.dart';
import 'theme.dart';

const _check = IconData(0xe182, fontFamily: iconFont);
const _checkCircle = IconData(0xe184, fontFamily: iconFont);
const _info = IconData(0xe2ce, fontFamily: iconFont);
const _warning = IconData(0xe4e0, fontFamily: iconFont);
const _close = IconData(0xe4f6, fontFamily: iconFont);

const _clear = Color(0x00000000);

/// How long a small change of state takes: none at all when the system asks
/// for no motion.
Duration _quick(BuildContext context) => MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 140);

/// The soft fill and the ink of a tone.
(Color, Color) _tint(BuildContext context, ChipTone tone) => switch (tone) {
  ChipTone.neutral => (context.subtle, context.text2),
  ChipTone.accent => (context.accentSoft, context.accent),
  ChipTone.ok => (context.okSoft, context.ok),
  ChipTone.warn => (context.warnSoft, context.warn),
  ChipTone.bad => (context.badSoft, context.bad),
};

/// Where something stands, as a pill: a tinted fill with the words, and a
/// glyph when one helps. The state is in the words, not in the colour alone.
class StatusChip extends StatelessWidget {
  final String label;
  final ChipTone tone;
  final IconData? icon;
  const StatusChip(
    this.label, {
    super.key,
    this.tone = ChipTone.neutral,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final (fill, ink) = _tint(context, tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: ink),
            const SizedBox(width: 4),
          ],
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

/// The name of a part of a page, with room above it.
///
/// Plain, it is a strong line with an optional [note] under it, for a page
/// of cards. With [serif] it is set in the heading face, for a page that is
/// read top to bottom. [aside] is a word at its end on where the part
/// stands, and [trailing] is anything else that belongs there.
class SectionTitle extends StatelessWidget {
  final String text;
  final String? note, aside;
  final Widget? trailing;
  final bool serif;
  const SectionTitle(
    this.text, {
    super.key,
    this.note,
    this.aside,
    this.trailing,
    this.serif = false,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: serif ? 28 : Metrics.groupGap, bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  text,
                  style: serif ? context.serif(17) : context.bodyStrong,
                ),
              ),
              if (note != null) ...[
                const SizedBox(height: 2),
                Text(note!, style: context.caption),
              ],
            ],
          ),
        ),
        if (aside != null)
          Padding(
            padding: const EdgeInsets.only(left: 12, right: 10),
            child: Text(aside!, style: context.caption),
          ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ],
    ),
  );
}

/// Something to know before going on: a soft block of colour with one
/// glyph, the point in a sentence and at most one thing to do about it.
///
/// A [title] by itself is one plain sentence. With [content] under it, the
/// title is the strong line and the content is what there is to read. The
/// glyph follows the [tone] unless [icon] names another. [onClose] adds a
/// way to put the notice away.
class Notice extends StatelessWidget {
  final Widget title;
  final Widget? content;
  final ChipTone tone;
  final IconData? icon;
  final Widget? action;
  final VoidCallback? onClose;
  const Notice({
    super.key,
    required this.title,
    this.content,
    this.tone = ChipTone.neutral,
    this.icon,
    this.action,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final (tint, ink) = _tint(context, tone);
    final fill = tone == ChipTone.neutral ? context.sunken : tint;
    final glyph =
        icon ??
        switch (tone) {
          ChipTone.neutral || ChipTone.accent => _info,
          ChipTone.ok => _checkCircle,
          ChipTone.warn || ChipTone.bad => _warning,
        };
    final more = content != null;
    return Container(
      padding: EdgeInsets.fromLTRB(14, 10, onClose == null ? 12 : 6, 10),
      decoration: BoxDecoration(color: fill, borderRadius: Metrics.cardRadius),
      child: Row(
        crossAxisAlignment: more
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: more ? 2 : 0),
            child: Icon(glyph, size: 16, color: ink),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DefaultTextStyle.merge(
                  style: more
                      ? context.body.copyWith(fontWeight: FontWeight.w600)
                      : context.body,
                  child: title,
                ),
                if (more)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: DefaultTextStyle.merge(
                      style: context.body.copyWith(color: context.text2),
                      child: content!,
                    ),
                  ),
              ],
            ),
          ),
          if (action != null) ...[const SizedBox(width: 10), action!],
          if (onClose != null) ...[
            const SizedBox(width: 2),
            Semantics(
              label: 'Close',
              child: IconButton(
                icon: Icon(_close, size: 14, color: context.text2),
                onPressed: onClose,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A share of a whole, as a thin rounded bar. [value] runs from 0 to 1.
///
/// It fills the width it is given unless [width] sets one. The filled part
/// is the accent unless [color] says otherwise: a meter does not decide by
/// itself that full is good.
class Meter extends StatelessWidget {
  final double value;
  final double? width;
  final double height;
  final Color? color;
  const Meter(this.value, {super.key, this.width, this.height = 4, this.color});

  @override
  Widget build(BuildContext context) {
    final share = value.isNaN ? 0.0 : value.clamp(0.0, 1.0).toDouble();
    final radius = BorderRadius.circular(height / 2);
    return Semantics(
      value: '${(share * 100).round()}%',
      child: Container(
        width: width ?? double.infinity,
        height: height,
        alignment: AlignmentDirectional.centerStart,
        decoration: BoxDecoration(color: context.sunken, borderRadius: radius),
        child: FractionallySizedBox(
          widthFactor: share,
          heightFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color ?? context.accent,
              borderRadius: radius,
            ),
          ),
        ),
      ),
    );
  }
}

/// One of a few choices, as a card: its name, a line about it, and chips
/// for where it stands. The chosen one sits a step down with a check at its
/// end, so the choice does not rest on a colour.
///
/// [icon] leads the name; [leading] takes its place for a card that leads
/// with a picture of its own. A card with no [onPressed] cannot be chosen
/// and is set back, unless it is the chosen one.
class ChoiceCard extends StatelessWidget {
  final String title;
  final String? note;
  final IconData? icon;
  final Widget? leading;
  final bool selected;
  final List<Widget> chips;
  final VoidCallback? onPressed;
  const ChoiceCard({
    super.key,
    required this.title,
    this.note,
    this.icon,
    this.leading,
    this.selected = false,
    this.chips = const [],
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final off = onPressed == null && !selected;
    final lead =
        leading ??
        (icon == null
            ? null
            : Icon(
                icon,
                size: 18,
                color: selected ? context.accent : context.text2,
              ));
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        enabled: onPressed != null,
        inMutuallyExclusiveGroup: true,
        child: HoverButton(
          onPressed: onPressed,
          builder: (context, states) => FocusBorder(
            focused: states.isFocused,
            child: Opacity(
              opacity: off ? .55 : 1,
              child: AnimatedContainer(
                duration: _quick(context),
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                decoration: BoxDecoration(
                  color: selected
                      ? context.sunken
                      : states.isHovered && onPressed != null
                      ? context.subtle
                      : context.card,
                  borderRadius: Metrics.cardRadius,
                  border: Border.all(
                    color: selected ? context.text3 : context.stroke,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (lead != null) ...[lead, const SizedBox(width: 8)],
                        Expanded(child: Text(title, style: context.bodyStrong)),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: selected
                              ? Icon(_check, size: 16, color: context.accent)
                              : null,
                        ),
                      ],
                    ),
                    if (note != null) ...[
                      SizedBox(height: lead == null ? 2 : 6),
                      Text(note!, style: context.caption),
                    ],
                    if (chips.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(spacing: 6, runSpacing: 4, children: chips),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The dim behind a [PaperDialog]: warm, and light enough that the page
/// stays in sight. Pass it as the barrier colour when showing one.
const dialogScrim = Color(0x521f1e1b);

/// A dialog that is a sheet of paper: a title in the heading serif, what
/// there is to read, and the buttons at their own width on the lower right,
/// the main one last.
///
/// Show it with `showDialog`, with [dialogScrim] as the barrier colour.
///
/// It is as wide as [constraints] allow and as tall as what is in it, up to
/// 760, or up to the height [constraints] name for a dialog that holds a
/// tool. Either way it never grows past the window.
class PaperDialog extends StatelessWidget {
  final Widget? title;
  final Widget? content;
  final List<Widget> actions;
  final BoxConstraints constraints;
  const PaperDialog({
    super.key,
    this.title,
    this.content,
    this.actions = const [],
    this.constraints = const BoxConstraints(maxWidth: 440),
  });

  @override
  Widget build(BuildContext context) {
    // What the window has room for, inside the margin.
    final room = MediaQuery.sizeOf(context).height - 48;
    return Align(
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        child: FloatBox(
          constraints: BoxConstraints(
            minWidth: constraints.minWidth,
            maxWidth: constraints.maxWidth,
            minHeight: constraints.minHeight,
            maxHeight: constraints.maxHeight.isFinite
                ? constraints.maxHeight.clamp(
                    constraints.minHeight,
                    room < constraints.minHeight ? constraints.minHeight : room,
                  )
                : room.clamp(200, 760).toDouble(),
          ),
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 22),
          radius: 20,
          paper: BoxDecoration(
            color: context.card,
            border: Border.all(color: context.stroke),
            borderRadius: Metrics.overlayRadius,
            boxShadow: const [
              BoxShadow(
                color: Color(0x331f1e1b),
                blurRadius: 48,
                offset: Offset(0, 20),
                spreadRadius: -16,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Semantics(
                    header: true,
                    child: DefaultTextStyle.merge(
                      style: context.serif(21),
                      child: title!,
                    ),
                  ),
                ),
              if (content != null)
                Flexible(
                  child: DefaultTextStyle.merge(
                    style: context.body,
                    child: content!,
                  ),
                ),
              if (actions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 22),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final action in actions)
                        ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 84),
                          child: action,
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The box of a text field: one hairline all the way round and a rounder
/// corner, a shade darker while it has the focus.
///
/// Pass it as a text box's `decoration`, together with [fieldEdge] as its
/// `foregroundDecoration`, which takes away the underline the control would
/// draw.
WidgetStateProperty<BoxDecoration> fieldBox(BuildContext context) {
  final fill = context.plate;
  final idle = context.stroke;
  final focus = context.text3;
  return WidgetStateProperty.resolveWith(
    (states) => BoxDecoration(
      color: fill,
      borderRadius: Metrics.controlRadius,
      border: Border.all(
        color: states.contains(WidgetState.focused) ? focus : idle,
      ),
    ),
  );
}

/// No underline on a text field. (A null border keeps the control's own.)
const fieldEdge = WidgetStatePropertyAll(
  BoxDecoration(
    border: Border.fromBorderSide(BorderSide(color: _clear, width: 0)),
  ),
);

/// Shown in place of an app that could not start: what happened in a line,
/// what to do about it in plain words, and the detail for whoever is asked
/// to help, which can be selected and copied.
class StartupProblem extends StatelessWidget {
  final String title, text;
  final String? details;
  final IconData? icon;
  const StartupProblem({
    super.key,
    required this.title,
    required this.text,
    this.details,
    this.icon,
  });

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.pageFill,
    child: Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon ?? _warning, size: 28, color: context.warn),
                const SizedBox(height: 12),
                Semantics(
                  header: true,
                  child: Text(title, style: context.serif(24)),
                ),
                const SizedBox(height: 8),
                Text(text, style: context.body),
                if (details != null && details!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  SelectableText(details!, style: context.mono),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
