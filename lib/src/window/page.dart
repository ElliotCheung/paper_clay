import 'package:fluent_ui/fluent_ui.dart';

import '../../common.dart';
import '../../theme.dart';
import '../glass/look.dart';
import '../kit/base.dart';

/// A page: a serif title, one line under it, then its sections, in a centred
/// column that scrolls. How far it was scrolled is kept for when it is come
/// back to.
///
/// It keeps clear of what floats over it, so a [PaperWindow] around it can
/// have `edge: true`.
class PaperPage extends StatelessWidget {
  /// The heading. A page that opens with something else, such as a picture,
  /// has none and says in [name] what it is.
  final String? title;

  /// One line under it.
  final String? lead;

  /// Beside the heading, at its foot, while there is room for both: at least
  /// [beside]. In a narrow window, or with the text set large, under it.
  final List<Widget> actions;
  final double beside;

  /// Under which name the place it was scrolled to is kept, if not [title].
  final String? name;
  final List<Widget> children;
  const PaperPage({
    super.key,
    this.title,
    this.lead,
    this.actions = const [],
    this.beside = 620,
    this.name,
    required this.children,
  });

  @override
  Widget build(BuildContext context) => PageScroll(
    key: PageStorageKey<String>('page-${name ?? title}'),
    padding: EdgeInsets.fromLTRB(
      Metrics.pageGutter,
      // On a Mac the head of the window gives it air already.
      context.glass.floats ? 8 : 28,
      Metrics.pageGutter,
      40,
    ),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Metrics.pageMaxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              _heading(context),
              const SizedBox(height: 24),
            ],
            ...children,
          ],
        ),
      ),
    ),
  );

  Widget _heading(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final heading = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title!, style: context.serif(28)),
          ),
          if (lead != null) ...[
            const SizedBox(height: 4),
            Prose(child: Text(lead!, style: context.bodySecondary)),
          ],
        ],
      );
      if (actions.isEmpty) return heading;
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final row = Wrap(spacing: 8, runSpacing: 8, children: actions);
      return box.maxWidth >= beside * scale
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: heading),
                const SizedBox(width: 24),
                row,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [heading, const SizedBox(height: 14), row],
            );
    },
  );
}

/// What a page scrolls in. On a Mac it stands clear of what floats over the
/// page, so that whatever is brought into view is seen, and what is scrolled
/// out of it goes on under the head of the window.
class PageScroll extends StatelessWidget {
  final EdgeInsetsGeometry padding;
  final Widget child;
  const PageScroll({
    super.key,
    this.padding = EdgeInsets.zero,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: padding,
      clipBehavior: context.glass.floats ? Clip.none : Clip.hardEdge,
      child: child,
    ),
  );
}
