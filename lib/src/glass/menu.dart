import 'package:fluent_ui/fluent_ui.dart';

import '../../theme.dart';
import 'look.dart';
import 'pane.dart';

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
