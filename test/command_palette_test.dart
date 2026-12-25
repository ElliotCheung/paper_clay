import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/paper_clay.dart';

import 'support/app.dart';

void main() {
  late List<String> ran;
  setUp(() => ran = []);

  List<PaletteItem> items(int count) => [
    for (var i = 0; i < count; i++)
      PaletteItem(
        group: i < count ~/ 2 ? 'Albums' : 'Actions',
        label: 'Item $i',
        icon: glyph,
        onRun: () => ran.add('Item $i'),
      ),
  ];

  Future<void> open(WidgetTester tester, List<PaletteItem> items) async {
    await tester.pumpWidget(app(const SizedBox.expand()));
    showCommandPalette(pageContext(tester), items: items);
    await tester.pumpAndSettle();
  }

  /// The row that is selected carries the Enter key cap.
  String selected(WidgetTester tester) {
    final row = find.ancestor(
      of: find.text('Enter'),
      matching: find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.selected == true,
      ),
    );
    return tester
        .widget<Text>(
          find.descendant(of: row, matching: find.textContaining('Item ')),
        )
        .data!;
  }

  testWidgets('the list follows the selection down and back up', (
    tester,
  ) async {
    await open(tester, items(30));
    final list = find.byKey(const ValueKey('palette-results'));
    for (var i = 1; i <= 29; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(selected(tester), 'Item $i');
      final row = tester.getRect(find.text('Item $i'));
      final view = tester.getRect(list);
      expect(row.top, greaterThanOrEqualTo(view.top), reason: 'Item $i');
      expect(row.bottom, lessThanOrEqualTo(view.bottom), reason: 'Item $i');
    }
    // One more is still the last.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(selected(tester), 'Item 29');

    for (var i = 28; i >= 0; i--) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      final row = tester.getRect(find.text('Item $i'));
      expect(row.top, greaterThanOrEqualTo(tester.getRect(list).top));
    }
    // Back at the top, the first group's heading is in view again.
    expect(
      tester.getRect(find.text('Albums')).top,
      greaterThanOrEqualTo(tester.getRect(list).top),
    );
  });

  testWidgets('Enter runs the selected row, after the search closes', (
    tester,
  ) async {
    await open(tester, items(6));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(ran, ['Item 2']);
    expect(find.byKey(const ValueKey('palette-query')), findsNothing);
  });

  testWidgets('typing narrows the list and starts again at the top', (
    tester,
  ) async {
    await open(tester, items(30));
    for (var i = 0; i < 20; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    }
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('palette-query')),
      'item 2',
    );
    await tester.pumpAndSettle();
    expect(selected(tester), 'Item 2');
    expect(find.text('Item 3'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Escape closes it and runs nothing', (tester) async {
    await open(tester, items(6));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(ran, isEmpty);
    expect(find.byKey(const ValueKey('palette-query')), findsNothing);
  });

  testWidgets('it says so plainly when nothing matches, or nothing is there', (
    tester,
  ) async {
    await open(tester, const []);
    expect(find.text('Nothing to search yet.'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    await open(tester, items(6));
    await tester.enterText(
      find.byKey(const ValueKey('palette-query')),
      '  zzz ',
    );
    await tester.pump();
    expect(
      find.text('Nothing matches “zzz”. Try a shorter word.'),
      findsOneWidget,
    );
  });

  testWidgets('its rows show the arrow of a list, and not the hand of a link', (
    tester,
  ) async {
    await open(tester, items(4));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(find.text('Item 1')));
    addTearDown(mouse.removePointer);
    await tester.pump();
    expect(
      RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
      SystemMouseCursors.basic,
    );
  });

  testWidgets('a row is a button: the pointer picks it, a click runs it', (
    tester,
  ) async {
    await open(tester, items(6));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('Item 4')));
    await tester.pump();
    expect(selected(tester), 'Item 4');

    // Arrow keys keep the selection while the pointer rests on the list.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(selected(tester), 'Item 3');

    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.text('Item 3')),
      isSemantics(isButton: true, hasTapAction: true, isSelected: true),
    );
    handle.dispose();

    await tester.tap(find.text('Item 5'));
    await tester.pumpAndSettle();
    expect(ran, ['Item 5']);
  });
}
