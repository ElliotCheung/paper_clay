import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/paper_clay.dart';

/// A glyph from the package's own font, for the icons the kit asks for.
const glyph = IconData(0xe3d4, fontFamily: iconFont);

/// One page of an app in the package's theme.
Widget app(Widget child, {Brightness brightness = Brightness.light}) =>
    FluentApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(brightness),
      home: ScaffoldPage(padding: EdgeInsets.zero, content: child),
    );

/// Sizes the test window, and puts it back when the test ends.
Future<void> windowSize(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

/// A context under the app, for the functions that open something over it.
BuildContext pageContext(WidgetTester tester) =>
    tester.element(find.byType(ScaffoldPage));

/// Taps, then waits out the moment a fluent button stays pressed for (it
/// times that with a timer the test would otherwise end on).
Future<void> press(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 150));
}
