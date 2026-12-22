/// Since 0.5.0, and imported by name. Long lists that build only the rows in
/// view.
///
/// ```dart
/// import 'package:paper_clay/lists.dart';
/// ```
///
/// `AppSidebar` lays its `top` and `foot` rows out all at once, which is
/// right for a handful of places. A sidebar that lists every album or every
/// book goes in its `body`, as a [SideList]. (The search, `showCommandPalette`
/// in `kit.dart`, builds only the rows in view by itself.)
library;

import 'package:fluent_ui/fluent_ui.dart';

/// The rows of a long sidebar, built as they scroll into view.
///
/// ```dart
/// AppSidebar(
///   name: 'Imprint',
///   top: [...],
///   body: SideList(
///     itemCount: albums.length,
///     itemBuilder: (context, i) => SideItem(albums[i].title),
///   ),
/// )
/// ```
///
/// It keeps the sidebar's own margin, so its rows line up with the rows of
/// `top` and `foot`. Give [itemExtent] when every row is the same height and
/// the list is very long: the list then knows where any row is without
/// building the ones before it. Leave it out when rows differ, or when they
/// should grow with the system's text size.
class SideList extends StatelessWidget {
  final int itemCount;
  final NullableIndexedWidgetBuilder itemBuilder;

  /// The height of every row, when they are all the same.
  final double? itemExtent;
  final ScrollController? controller;
  final EdgeInsetsGeometry padding;

  /// Finds a row's place again after the list has changed, by its key.
  final ChildIndexGetter? findChildIndexCallback;
  const SideList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.itemExtent,
    this.controller,
    this.padding = const EdgeInsets.fromLTRB(10, 0, 10, 10),
    this.findChildIndexCallback,
  });

  @override
  Widget build(BuildContext context) => ListView.builder(
    controller: controller,
    padding: padding,
    itemCount: itemCount,
    itemExtent: itemExtent,
    itemBuilder: itemBuilder,
    findChildIndexCallback: findChildIndexCallback,
  );
}
