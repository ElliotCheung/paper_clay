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
