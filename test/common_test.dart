import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/paper_clay.dart';

const _glyph = IconData(0xe3d4, fontFamily: iconFont);

Widget _page(Brightness brightness, Widget child, {double width = 1000}) =>
    FluentApp(
      theme: buildTheme(brightness),
      home: ScaffoldPage(
        content: Center(
          child: SizedBox(
            width: width,
            child: SingleChildScrollView(child: child),
          ),
        ),
      ),
    );

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('the shared page widgets build in ${brightness.name} mode', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          brightness,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageTitle('Inbox', description: [Text('Albums to review')]),
              const SettingsSection('Library', first: true),
              const SettingsCard(
                icon: _glyph,
                header: 'Library folder',
                description: 'Where filed albums go.',
                trailing: Text('F:\\Music'),
              ),
              const PlainSettings(
                child: SettingsCard(header: 'Plain', child: Text('child')),
              ),
              const Panel(child: Text('panel')),
              for (final tone in ChipTone.values)
                Hint('hint ${tone.name}', icon: _glyph, tone: tone),
              const FieldLabel('Work', 'WORK'),
              iconLabel(_glyph, 'with an icon'),
              const Prose(child: Text('prose')),
              const SizedBox(
                height: 300,
                child: EmptyState(icon: _glyph, title: 'Nothing here'),
              ),
            ],
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Library folder'), findsOneWidget);
      expect(find.text('hint bad'), findsOneWidget);
    });
  }

  testWidgets('SideOrBelow puts the second child beside when it fits', (
    tester,
  ) async {
    Future<Offset> place(double width) async {
      await tester.pumpWidget(
        _page(
          Brightness.light,
          const SideOrBelow(
            indent: 40,
            children: [
              SizedBox(width: 200, height: 20, child: Text('text')),
              SizedBox(width: 120, height: 20, child: Text('trailing')),
            ],
          ),
          width: width,
        ),
      );
      return tester.getTopLeft(find.text('trailing')) -
          tester.getTopLeft(find.text('text'));
    }

    final wide = await place(800);
    expect(wide.dy, 0);
    expect(wide.dx, greaterThan(0));
    final narrow = await place(250);
    expect(narrow.dy, greaterThan(0));
  });

  test('pages keep their gutter and stay within the measure', () {
    final narrow = pagePadding(600);
    expect(narrow.left, Metrics.pageGutter);
    final wide = pagePadding(4000);
    expect(4000 - wide.left - wide.right, Metrics.pageMaxWidth);
    expect(wide.left, wide.right);
  });
}
