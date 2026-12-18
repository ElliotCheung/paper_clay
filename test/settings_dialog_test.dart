import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/paper_clay.dart';

import 'support/app.dart';

void main() {
  List<SettingsPane> panes(int count) => [
    for (var i = 0; i < count; i++)
      SettingsPane(
        label: 'Pane $i',
        icon: glyph,
        description: 'About pane $i.',
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(PlainSettings.of(context) ? 'plain $i' : 'boxed $i'),
            SettingsCard(
              icon: glyph,
              header: 'Card $i',
              trailing: SizedBox(
                width: 160,
                child: TextBox(key: ValueKey('field-$i')),
              ),
            ),
          ],
        ),
      ),
  ];

  Future<void> open(
    WidgetTester tester,
    List<SettingsPane> panes, {
    int initial = 0,
  }) async {
    await tester.pumpWidget(app(const SizedBox.expand()));
    showSettingsDialog(pageContext(tester), panes: panes, initial: initial);
    await tester.pumpAndSettle();
  }

  testWidgets('a pane is plain rows: a settings card is no box in a box', (
    tester,
  ) async {
    await open(tester, panes(3));
    expect(find.text('plain 0'), findsOneWidget);
    // Plain, the card has no outline of its own and no icon.
    final card = find.byType(SettingsCard);
    final boxes = tester.widgetList<Container>(
      find.descendant(of: card, matching: find.byType(Container)),
    );
    expect(
      boxes.any((c) => (c.decoration as BoxDecoration?)?.borderRadius != null),
      isFalse,
    );
    expect(
      find.descendant(of: card, matching: find.byIcon(glyph)),
      findsNothing,
    );
  });

  testWidgets('the rows on the left choose the pane, and Escape closes', (
    tester,
  ) async {
    await open(tester, panes(3), initial: 1);
    expect(find.text('plain 1'), findsOneWidget);
    await press(tester, find.byKey(const ValueKey('settings-Pane 2')));
    await tester.pumpAndSettle();
    expect(find.text('plain 2'), findsOneWidget);
    expect(find.text('About pane 2.'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('plain 2'), findsNothing);
  });

  testWidgets('a first pane out of range opens the nearest one', (
    tester,
  ) async {
    await open(tester, panes(3), initial: 9);
    expect(find.text('plain 2'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await open(tester, panes(3), initial: -4);
    expect(find.text('plain 0'), findsOneWidget);
  });

  testWidgets('no panes is a mistake it names, not a crash in the dialog', (
    tester,
  ) async {
    await tester.pumpWidget(app(const SizedBox.expand()));
    expect(
      () => showSettingsDialog(pageContext(tester), panes: const []),
      throwsA(
        isA<AssertionError>().having(
          (e) => '${e.message}',
          'message',
          contains('at least one pane'),
        ),
      ),
    );
  });

  testWidgets('more sections than fit: the rail scrolls to the last', (
    tester,
  ) async {
    await open(tester, panes(40));
    expect(tester.takeException(), isNull);
    final last = find.byKey(const ValueKey('settings-Pane 39'));
    await tester.scrollUntilVisible(
      last,
      200,
      scrollable: find
          .ancestor(
            of: find.byKey(const ValueKey('settings-Pane 0')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await press(tester, last);
    await tester.pumpAndSettle();
    expect(find.text('plain 39'), findsOneWidget);
  });

  testWidgets('in a narrow window the sections go across the top', (
    tester,
  ) async {
    await windowSize(tester, const Size(420, 600));
    await open(tester, panes(8));
    expect(tester.takeException(), isNull);
    expect(find.text('plain 0'), findsOneWidget);
    final tab = find.byKey(const ValueKey('settings-Pane 7'));
    await tester.scrollUntilVisible(
      tab,
      120,
      scrollable: find
          .ancestor(
            of: find.byKey(const ValueKey('settings-Pane 0')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await press(tester, tab);
    await tester.pumpAndSettle();
    expect(find.text('plain 7'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('what was typed in a pane survives a change of layout', (
    tester,
  ) async {
    await windowSize(tester, const Size(1000, 700));
    await open(tester, panes(3));
    await tester.enterText(find.byKey(const ValueKey('field-0')), 'F:\\Music');
    for (final width in [420.0, 300.0, 1000.0]) {
      await windowSize(tester, Size(width, 700));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'at $width px');
      expect(find.text('F:\\Music'), findsOneWidget, reason: 'at $width px');
    }
  });
}
