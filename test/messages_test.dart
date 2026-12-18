import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/paper_clay.dart';

import 'support/app.dart';

void main() {
  const second = Duration(seconds: 1);

  Future<BuildContext> page(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
  }) async {
    await tester.pumpWidget(
      app(const SizedBox.expand(), brightness: brightness),
    );
    return pageContext(tester);
  }

  testWidgets('a toast shows, and leaves by itself', (tester) async {
    showToast(await page(tester), 'Filed 3 albums');
    await tester.pumpAndSettle();
    expect(find.text('Filed 3 albums'), findsOneWidget);
    await tester.pump(second * 4);
    expect(find.text('Filed 3 albums'), findsOneWidget);
    await tester.pump(second * 2);
    expect(find.text('Filed 3 albums'), findsNothing);
  });

  testWidgets('Undo runs once and takes the toast with it', (tester) async {
    var undone = 0;
    showToast(await page(tester), 'Moved to Held', onAction: () => undone++);
    await tester.pumpAndSettle();
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.text('Undo')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    handle.dispose();
    await press(tester, find.text('Undo'));
    await tester.pump();
    expect(undone, 1);
    expect(find.text('Moved to Held'), findsNothing);
  });

  testWidgets('a new message takes the place of the last', (tester) async {
    final context = await page(tester);
    showToast(context, 'First');
    await tester.pump(second * 3);
    showToast(context, 'Second');
    await tester.pumpAndSettle();
    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);
    // The second has its own five seconds, not what was left of the first.
    await tester.pump(second * 3);
    expect(find.text('Second'), findsOneWidget);
    await tester.pump(second * 3);
    expect(find.text('Second'), findsNothing);
  });

  testWidgets('dismissMessage takes it away at once, and is safe twice', (
    tester,
  ) async {
    dismissMessage();
    showToast(await page(tester), 'Filed');
    await tester.pumpAndSettle();
    dismissMessage();
    dismissMessage();
    await tester.pump();
    expect(find.text('Filed'), findsNothing);
  });

  testWidgets('a message does not leave while the pointer rests on it', (
    tester,
  ) async {
    showToast(await page(tester), 'Filed');
    await tester.pumpAndSettle();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('Filed')));
    await tester.pump(second * 30);
    expect(find.text('Filed'), findsOneWidget);
    await mouse.moveTo(Offset.zero);
    await tester.pump(second * 4);
    expect(find.text('Filed'), findsOneWidget);
    await tester.pump(second * 2);
    expect(find.text('Filed'), findsNothing);
  });

  testWidgets('a problem stays for as long as its details are open', (
    tester,
  ) async {
    showProblem(
      await page(tester),
      'The folder could not be read',
      help: 'The rest of the inbox is fine.',
      details: 'FileSystemException: access denied',
    );
    await tester.pumpAndSettle();
    await tester.pump(second * 6);
    await press(tester, find.text('Details'));
    await tester.pump();
    expect(find.textContaining('FileSystemException'), findsOneWidget);
    await tester.pump(second * 60);
    expect(find.text('The folder could not be read'), findsOneWidget);

    // Folded away again, it has its eight seconds from then.
    await press(tester, find.text('Details'));
    await tester.pump(second * 7);
    expect(find.text('The folder could not be read'), findsOneWidget);
    await tester.pump(second * 2);
    expect(find.text('The folder could not be read'), findsNothing);
  });

  testWidgets('a problem left alone leaves by itself, and its X closes it', (
    tester,
  ) async {
    final context = await page(tester);
    showProblem(context, 'No screen found');
    await tester.pumpAndSettle();
    await tester.pump(second * 9);
    expect(find.text('No screen found'), findsNothing);

    showProblem(context, 'No screen found', critical: true);
    await tester.pumpAndSettle();
    await tester.pump(second * 9);
    expect(find.text('No screen found'), findsOneWidget);
    await press(tester, find.byType(IconButton));
    await tester.pump();
    expect(find.text('No screen found'), findsNothing);
  });

  testWidgets('a page that goes away with a message up leaves nothing behind', (
    tester,
  ) async {
    showToast(await page(tester), 'Filed');
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    // The slot is free again: the next message shows.
    showToast(await page(tester), 'Again');
    await tester.pumpAndSettle();
    expect(find.text('Again'), findsOneWidget);
    dismissMessage();
    await tester.pump();
  });

  for (final brightness in Brightness.values) {
    testWidgets('a toast is the theme\'s ink, inverted (${brightness.name})', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const Center(child: Toast('Filed', actionLabel: 'Undo')),
          brightness: brightness,
        ),
      );
      final light = brightness == Brightness.light;
      final box = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(Toast),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (box.decoration! as BoxDecoration).color,
        light ? const Color(0xff1f1e1b) : const Color(0xfff3f1ea),
      );
      expect(
        tester.widget<Text>(find.text('Filed')).style!.color,
        light ? const Color(0xffffffff) : const Color(0xff1c1b19),
      );
    });
  }
}
