import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/paper_clay.dart';

void main() {
  test('the base is solid, and the page sits a step above the chrome', () {
    for (final brightness in Brightness.values) {
      final theme = buildTheme(brightness);
      expect(theme.micaBackgroundColor, chromeColor(brightness));
      expect(theme.micaBackgroundColor.a, 1);
      expect(theme.scaffoldBackgroundColor.a, 1);
      expect(theme.scaffoldBackgroundColor, isNot(theme.micaBackgroundColor));
    }
  });

  test('the accent is the same clay in both themes', () {
    expect(buildTheme(Brightness.light).accentColor, clay);
    expect(buildTheme(Brightness.dark).accentColor, clay);
  });

  test('one theme for each brightness, however often it is asked for', () {
    for (final brightness in Brightness.values) {
      expect(buildTheme(brightness), same(buildTheme(brightness)));
    }
    expect(
      buildTheme(Brightness.light),
      isNot(same(buildTheme(Brightness.dark))),
    );
  });

  testWidgets('an app built again with its theme is not restyled', (
    tester,
  ) async {
    // What every app does when a setting changes: the FluentApp is built
    // again around `buildTheme`. With a new theme each time, fluent_ui faded
    // to it for a fifth of a second and built every reader of the theme on
    // each frame of that.
    final setting = ValueNotifier(0);
    addTearDown(setting.dispose);
    var built = 0;
    await tester.pumpWidget(
      ListenableBuilder(
        listenable: setting,
        builder: (context, _) => FluentApp(
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          home: Builder(
            builder: (context) {
              built++;
              return Text('${setting.value}', style: context.body);
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final before = built;
    setting.value++;
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(built - before, lessThanOrEqualTo(1));
    expect(find.text('1'), findsOneWidget);
  });

  test('iconFont is the family Flutter gives this package\'s font', () {
    // What `fontPackage:` would produce, so the two spellings are one font.
    const viaPackage = TextStyle(
      fontFamily: iconFontFamily,
      package: iconFontPackage,
    );
    expect(iconFont, viaPackage.fontFamily);
    expect(iconFont, 'packages/paper_clay/Phosphor');
  });

  testWidgets('an icon is drawn in the package font', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Icon(IconData(0xe3d4, fontFamily: iconFont)),
      ),
    );
    final text = tester.widget<RichText>(find.byType(RichText));
    expect(text.text.style?.fontFamily, iconFont);
  });
}
