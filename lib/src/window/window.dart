import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';

import '../../theme.dart';
import '../../tokens.dart';
import '../glass/glass.dart';
import '../kit/base.dart';
import '../kit/keys.dart';
import '../kit/shortcuts.dart';
import '../kit/sidebar.dart';

/// Whether the sidebar of a [PaperWindow] is there. An app keeps one where
/// more than the window needs to know or to change it: its search, a menu.
class SidebarState extends ChangeNotifier {
  SidebarState({this._open = true});

  bool _open, _over = false, _narrow = false;

  /// Whether it can be seen now: beside the page, or over it in a narrow
  /// window, where it is away until it is asked for.
  bool get shown => _narrow ? _over : _open;
  set shown(bool shown) {
    if (shown == this.shown) return;
    _narrow ? _over = shown : _open = shown;
    notifyListeners();
  }

  void toggle() => shown = !shown;

  /// Takes it away where it lies over the page, as after a choice in it.
  /// Beside the page it stays.
  void putAway() {
    if (_narrow) shown = false;
  }
}

/// The window of an app: its sidebar, the strip over the page while that is
/// hidden, what has to be said before anything else, and the page.
///
/// The app says what is in it. How it is laid out is here, for every system:
/// flat, side by side on paper, on Windows and Linux, and on a Mac with the
/// page from edge to edge and the controls floating over it on glass. In a
/// narrow window the sidebar lies over the page, and a click beside it or Esc
/// takes it away. Ctrl B (⌘ B) hides and shows it.
///
/// ```dart
/// PaperWindow(
///   sidebar: (context, hide) => AppSidebar(name: 'Ember', onCollapse: hide, …),
///   title: 'Cooling',
///   onSearch: _search,
///   onSettings: _settings,
///   notices: [if (demo) const Notice(…)],
///   page: const CoolingPage(),
/// )
/// ```
class PaperWindow extends StatefulWidget {
  /// Builds the sidebar, an [AppSidebar]; `hide` is its `onCollapse`.
  final Widget Function(BuildContext context, VoidCallback hide) sidebar;

  /// Whether it is shown. Without one the window keeps that to itself.
  final SidebarState? state;

  /// What the page is called, for the strip over it while the sidebar is
  /// hidden. Without a title there is no strip, only the button that brings
  /// the sidebar back, in the corner of the page.
  final String? title;

  /// Buttons at the end of that strip, before the search.
  final List<Widget> actions;

  /// What has to be read before the page, one under the other: that this is a
  /// demo, that something did not finish.
  final List<Widget> notices;

  final Widget page;

  /// Whether [page] is a [PaperFrame] with a bar of its own, and brings the
  /// sidebar back itself.
  final bool framed;

  /// Whether [page] keeps itself clear of what floats over it, as a
  /// [PaperPage] and a [PageScroll] do. It then goes on under the head of the
  /// window on a Mac. Any other page ends where the head begins.
  final bool edge;

  /// Below this width the sidebar lies over the page. Nought keeps it beside
  /// the page always.
  final double narrow;

  /// The veil over the page while the sidebar lies over it.
  final Color veil;

  /// Keys that work anywhere in the window, beside the ones it has itself.
  final Map<ShortcutActivator, VoidCallback> shortcuts;

  /// Opens the search: Ctrl K, and a button in the strip.
  final VoidCallback? onSearch;

  /// Opens the settings: Ctrl and the comma.
  final VoidCallback? onSettings;
  const PaperWindow({
    super.key,
    required this.sidebar,
    this.state,
    this.title,
    this.actions = const [],
    this.notices = const [],
    required this.page,
    this.framed = false,
    this.edge = false,
    this.narrow = 900,
    this.veil = noColor,
    this.shortcuts = const {},
    this.onSearch,
    this.onSettings,
  });

  @override
  State<PaperWindow> createState() => _PaperWindowState();
}

class _PaperWindowState extends State<PaperWindow> {
  SidebarState? _own;
  SidebarState get _state => widget.state ?? (_own ??= SidebarState());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  void _hide() => _state.shown = false;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _state,
    builder: (context, _) {
      _state._narrow = MediaQuery.sizeOf(context).width < widget.narrow;
      final over = _state._narrow && _state._over;
      final beside = !_state._narrow && _state._open;
      final floats = context.glass.floats;
      return ShortcutScope(
        bindings: {
          AppKeys.command(LogicalKeyboardKey.keyB): _state.toggle,
          AppKeys.command(LogicalKeyboardKey.keyK): ?widget.onSearch,
          AppKeys.command(LogicalKeyboardKey.comma): ?widget.onSettings,
          ...widget.shortcuts,
          if (over) const SingleActivator(LogicalKeyboardKey.escape): _hide,
        },
        child: ColoredBox(
          color: context.chrome,
          child: Stack(
            children: [
              GlassStage(
                width: sidebarWidth,
                sidebar: beside
                    ? RepaintBoundary(child: widget.sidebar(context, _hide))
                    : null,
                child: RepaintBoundary(
                  child: ColoredBox(
                    color: context.pageFill,
                    child: floats
                        ? _floating(context, beside: beside, over: over)
                        : _flat(context, beside: beside),
                  ),
                ),
              ),
              if (over) ...[
                Positioned.fill(
                  child: GestureDetector(
                    onTap: _hide,
                    child: ColoredBox(color: widget.veil),
                  ),
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: floats
                      // It is a pane by itself.
                      ? widget.sidebar(context, _hide)
                      : _OverPage(child: widget.sidebar(context, _hide)),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );

  Widget get _toggle => SidebarToggle(
    key: const ValueKey('sidebar-toggle'),
    onPressed: _state.toggle,
  );

  List<Widget> get _ends => [
    ...widget.actions,
    if (widget.onSearch case final search?)
      Tooltip(
        message: AppKeys.name('Search (Ctrl+K)'),
        child: IconButton(
          icon: const Icon(glyphSearch, size: 16),
          onPressed: search,
        ),
      ),
  ];

  Widget _flat(BuildContext context, {required bool beside}) {
    final alone = !beside && !widget.framed;
    final title = widget.title;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (alone && title != null)
          PaperBar(
            items: [
              BarItem.buttons([_toggle]),
              BarItem.title(title),
              BarItem.buttons(_ends),
            ],
          ),
        ...widget.notices,
        Expanded(
          child: alone && title == null
              ? Stack(
                  children: [
                    Positioned.fill(child: widget.page),
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Row(children: [_toggle, ...widget.actions]),
                    ),
                  ],
                )
              : widget.page,
        ),
      ],
    );
  }

  Widget _floating(
    BuildContext context, {
    required bool beside,
    required bool over,
  }) {
    final notices = widget.notices.isEmpty
        ? null
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: widget.notices,
          );
    if (widget.framed) {
      return Builder(
        builder: (context) => Stack(
          children: [
            Positioned.fill(child: widget.page),
            if (notices != null)
              Positioned(
                top: PaperFrame.head,
                left: MediaQuery.paddingOf(context).left,
                right: 0,
                child: notices,
              ),
          ],
        ),
      );
    }
    final title = widget.title;
    return PaperFrame(
      ground: context.pageFill,
      notice: notices,
      bar: beside
          ? null
          : PaperBar(
              items: [
                // The sidebar lies over the start of the bar in a narrow
                // window.
                if (!over)
                  BarItem.buttons([
                    _toggle,
                    if (title == null) ...widget.actions,
                  ]),
                if (title != null) ...[
                  over
                      ? const BarItem.words(SizedBox.shrink())
                      : BarItem.title(title),
                  if (_ends.isNotEmpty) BarItem.buttons(_ends),
                ],
              ],
            ),
      child: widget.edge ? widget.page : SafeArea(child: widget.page),
    );
  }
}

/// The sidebar where it lies over the page on paper: a solid surface, a stroke
/// and the shadow of a flyout.
class _OverPage extends StatelessWidget {
  final Widget child;
  const _OverPage({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: context.res.solidBackgroundFillColorQuarternary,
      border: Border.all(color: context.res.surfaceStrokeColorFlyout),
      borderRadius: const BorderRadius.only(
        topRight: Radius.circular(Metrics.overlay),
        bottomRight: Radius.circular(Metrics.overlay),
      ),
      boxShadow: [
        BoxShadow(
          color: Color(context.dark ? 0x66000000 : 0x24000000),
          blurRadius: 32,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}
