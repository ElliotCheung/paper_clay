import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart';

/// Lays children out in equal columns, as many as fit, and at most [most] if
/// that is given. No row is left with a lonely one where one column less
/// avoids it: four are two and two, not three and one.
class TileGrid extends StatelessWidget {
  final List<Widget> children;
  final double minWidth;
  final int? most;
  const TileGrid({
    super.key,
    required this.children,
    this.minWidth = 220,
    this.most,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = 12.0;
      // Larger text needs wider tiles, so fewer of them fit a row.
      final minWidth =
          this.minWidth * MediaQuery.textScalerOf(context).scale(14) / 14;
      var columns = ((box.maxWidth + gap) / (minWidth + gap)).floor().clamp(
        1,
        math.max<int>(
          1,
          math.min<int>(children.length, most ?? children.length),
        ),
      );
      if (columns > 2 &&
          children.length % columns == 1 &&
          children.length % (columns - 1) != 1) {
        columns--;
      }
      // Whole rows, so the tiles of a row share its height.
      return Column(
        children: [
          for (var start = 0; start < children.length; start += columns) ...[
            if (start > 0) const SizedBox(height: gap),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = start; i < start + columns; i++) ...[
                    if (i > start) const SizedBox(width: gap),
                    Expanded(
                      child: i < children.length
                          ? children[i]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}
