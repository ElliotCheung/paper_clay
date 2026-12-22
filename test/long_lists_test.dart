// Long lists build only what is in view: the search over thousands of
// items, a sidebar of every album, and a page full of assistants at work.
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/agent.dart';
import 'package:paper_clay/lists.dart';
import 'package:paper_clay/paper_clay.dart';

import 'support/app.dart';

Finder get _rows =>
    find.byWidgetPredicate((w) => w.runtimeType.toString() == '_PaletteRow');

void main() {
  List<PaletteItem> items(int count, List<String> ran) => [
    for (var i = 0; i < count; i++)
      PaletteItem(
        group: i.isEven ? 'Albums' : 'Actions',
        label: 'Item $i',
        icon: glyph,
        onRun: () => ran.add('Item $i'),
      ),
  ];

  testWidgets('the search lists forty at most unless asked for more', (
    tester,
  ) async {
    final ran = <String>[];
    await tester.pumpWidget(app(const SizedBox.expand()));
    showCommandPalette(pageContext(tester), items: items(3000, ran));
    await tester.pumpAndSettle();
    // The last of the forty can be reached, and no further.
    for (var i = 0; i < 60; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    }
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    // Twenty albums (even numbers) and then twenty actions (odd ones).
    expect(ran, ['Item 39']);
  });

  testWidgets('three thousand items: only the rows in view are built, and '
      'the keys still reach the last', (tester) async {
    final ran = <String>[];
    await tester.pumpWidget(app(const SizedBox.expand()));
    showCommandPalette(
      pageContext(tester),
      items: items(3000, ran),
      most: 3000,
    );
    await tester.pumpAndSettle();
    expect(_rows.evaluate().length, lessThan(40));
    expect(find.text('Item 0'), findsOneWidget);
    expect(find.text('Albums'), findsOneWidget);

    // Down to the very last row: the list follows, building as it goes.
    for (var i = 0; i < 2999; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      if (i % 500 == 0) await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(_rows.evaluate().length, lessThan(40));
    final last = find.text('Item 2999');
    expect(last, findsOneWidget);
    final list = tester.getRect(find.byKey(const ValueKey('palette-results')));
    expect(tester.getRect(last).bottom, lessThanOrEqualTo(list.bottom));
    expect(tester.getRect(last).top, greaterThanOrEqualTo(list.top));

    // And back up one: it stays in view without the list jumping.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(find.text('Item 2997'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(ran, ['Item 2997']);
  });

  testWidgets('a query narrows a long list and keeps its groups together', (
    tester,
  ) async {
    final ran = <String>[];
    await tester.pumpWidget(app(const SizedBox.expand()));
    showCommandPalette(
      pageContext(tester),
      items: items(3000, ran),
      most: 3000,
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('palette-query')), '299');
    await tester.pumpAndSettle();
    // 299, 1299, 2299 and 2990 to 2999. The group met first comes first:
    // 299 is an action, so the actions lead, each group in its own order.
    expect(find.text('Item 2990'), findsOneWidget);
    expect(find.text('Item 0'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Actions')).dy,
      lessThan(tester.getTopLeft(find.text('Albums')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Item 2999')).dy,
      lessThan(tester.getTopLeft(find.text('Item 2990')).dy),
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(ran, ['Item 299']);
  });

  testWidgets('a long sidebar builds the rows in view and lines up', (
    tester,
  ) async {
    await windowSize(tester, const Size(900, 600));
    var built = 0;
    await tester.pumpWidget(
      app(
        Align(
          alignment: Alignment.topLeft,
          child: AppSidebar(
            name: 'Imprint',
            top: [SideRow('Inbox', icon: glyph, onPressed: () {})],
            body: SideList(
              itemCount: 5000,
              itemBuilder: (context, i) {
                built++;
                return SideItem('Album $i', note: 'Filed');
              },
            ),
            foot: [SideRow('Settings', icon: glyph, onPressed: () {})],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(built, lessThan(60));
    expect(find.text('Album 0'), findsOneWidget);
    expect(find.text('Album 4999'), findsNothing);
    // Its rows start where the rows above and below it start.
    expect(
      tester.getTopLeft(find.byType(SideItem).first).dx,
      tester.getTopLeft(find.byType(SideRow).first).dx,
    );
    await tester.drag(find.byType(SideList), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(find.text('Album 0'), findsNothing);
    expect(built, lessThan(400));
  });

  testWidgets('forty assistants at work share one clock and build nothing', (
    tester,
  ) async {
    var built = 0;
    await tester.pumpWidget(
      app(
        ListView(
          children: [
            for (var i = 0; i < 40; i++)
              Builder(
                builder: (context) {
                  built++;
                  return const SizedBox(
                    height: 12,
                    child: AgentMark(size: 12, working: true),
                  );
                },
              ),
          ],
        ),
      ),
    );
    final painters = [
      for (final paint in tester.widgetList<CustomPaint>(
        find.descendant(
          of: find.byType(AgentMark),
          matching: find.byType(CustomPaint),
        ),
      ))
        paint.painter!,
    ];
    expect(painters, hasLength(40));
    final clocks = {for (final p in painters) (p as dynamic).clock as Object};
    expect(clocks, hasLength(1), reason: 'one clock for all of them');

    final before = built;
    var drawn = 0;
    void count() => drawn++;
    painters.first.addListener(count);
    await tester.pump(const Duration(seconds: 1));
    painters.first.removeListener(count);
    // Twenty-five drawings in the second (the pump itself lands on the last).
    expect(drawn, inInclusiveRange(24, 25));
    expect(built, before, reason: 'a drawing builds no widget');

    // The page goes away: the clock stops, and nothing is left running.
    await tester.pumpWidget(app(const SizedBox.shrink()));
    expect(tester.binding.transientCallbackCount, 0);
  });
}
