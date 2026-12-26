/// What the pieces of the kit share. Only [KitTokens] is for the apps.
library;

import 'package:fluent_ui/fluent_ui.dart';

import '../../theme.dart';
import '../../tokens.dart';

const glyphPlus = IconData(0xe3d4, fontFamily: iconFont);
const glyphSearch = IconData(0xe30c, fontFamily: iconFont);
const glyphClose = IconData(0xe4f6, fontFamily: iconFont);
const glyphPanel = IconData(0xec24, fontFamily: iconFont);
const glyphCheck = IconData(0xe182, fontFamily: iconFont);
const glyphWarning = IconData(0xe4e0, fontFamily: iconFont);
const glyphDown = IconData(0xe136, fontFamily: iconFont);
const glyphRight = IconData(0xe13a, fontFamily: iconFont);

/// A text box with no box of its own, for a field that sits inside a
/// surface that already has one. (A null border keeps fluent's default.)
const bareField = WidgetStatePropertyAll(
  BoxDecoration(
    color: noColor,
    border: Border.fromBorderSide(BorderSide(color: noColor, width: 0)),
  ),
);

/// The paper of a card that lies over the page by itself: the search, the
/// settings.
BoxDecoration raisedPaper(BuildContext context) => BoxDecoration(
  color: context.card,
  border: Border.all(color: context.stroke),
  borderRadius: BorderRadius.circular(14),
  boxShadow: const [
    BoxShadow(
      color: liftShadow,
      blurRadius: 40,
      offset: Offset(0, 16),
      spreadRadius: -12,
    ),
  ],
);

extension KitTokens on BuildContext {
  /// The content layer the work sits on.
  Color get pageFill => res.layerFillColorDefault;

  /// A step below the chrome: wells, the bed under a scan, selected rows.
  Color get sunken => res.solidBackgroundFillColorSecondary;

  /// The serif the headings use, at a size of the caller's choosing.
  TextStyle serif(double size) =>
      titleStyle.copyWith(fontSize: size, height: 1.25);
}

/// How long a small change of state takes: none at all when the system asks
/// for no motion.
Duration quick(BuildContext context) => MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 140);

/// One stop for a screen reader. The role and the state come from here, the
/// label and the tap from the control inside, and the two are read together,
/// not as a nameless button followed by its own text.
class Role extends StatelessWidget {
  final bool? selected, enabled, expanded;
  final VoidCallback? onTap;
  final Widget child;
  const Role({
    super.key,
    this.selected,
    this.enabled,
    this.expanded,
    this.onTap,
    required this.child,
  });
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      expanded: expanded,
      onTap: onTap,
      child: child,
    ),
  );
}
