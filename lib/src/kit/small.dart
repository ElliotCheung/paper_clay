import 'package:fluent_ui/fluent_ui.dart';

import '../../theme.dart';
import '../glass/glass.dart';
import 'base.dart';

/// A count beside a destination: what is left to do there.
class CountBadge extends StatelessWidget {
  final int count;
  const CountBadge(this.count, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 20),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      color: context.accentSoft,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      '$count',
      textAlign: TextAlign.center,
      style: context.caption.copyWith(
        fontSize: 11.5,
        color: context.accent,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// A small dot: something here is waiting.
class Dot extends StatelessWidget {
  final Color color;
  final double size;
  const Dot(this.color, {super.key, this.size = 7});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// Views of one list, as a segmented control.
class Segmented<T> extends StatelessWidget {
  final List<(T, String)> items;
  final T selected;
  final ValueChanged<T>? onChanged;

  /// Keys items as `ValueKey('$keyPrefix-$value')` when given.
  final String? keyPrefix;
  const Segmented({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.keyPrefix,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.onGlassBar ? 4 : 2),
    // On the round pane of a bar, the pane is its bed.
    decoration: context.onGlassBar
        ? null
        : BoxDecoration(
            color: context.well,
            borderRadius: BorderRadius.circular(8),
          ),
    child: Row(
      children: [
        for (final (value, label) in items)
          Expanded(
            child: Role(
              selected: value == selected,
              child: HoverButton(
                key: keyPrefix == null ? null : ValueKey('$keyPrefix-$value'),
                onPressed: onChanged == null ? null : () => onChanged!(value),
                builder: (context, states) {
                  final on = value == selected;
                  return FocusBorder(
                    focused: states.isFocused,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 26),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: on ? context.plate : null,
                        borderRadius: BorderRadius.circular(
                          context.onGlassBar ? 999 : 6,
                        ),
                        border: on ? Border.all(color: context.stroke) : null,
                      ),
                      // As tall as its text and no shorter than the control.
                      child: Center(
                        heightFactor: 1,
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.caption.copyWith(
                            fontSize: 12.5,
                            color: on
                                ? context.res.textFillColorPrimary
                                : context.text2,
                            fontWeight: on ? FontWeight.w600 : null,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    ),
  );
}
