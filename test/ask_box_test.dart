import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/paper_clay.dart';

import 'support/app.dart';

void main() {
  late TextEditingController text;
  late int went;

  setUp(() {
    text = TextEditingController();
    went = 0;
  });
  tearDown(() => text.dispose());

  Widget box({
    int maxLines = 1,
    bool submitWhenEmpty = false,
    FocusNode? focusNode,
  }) => app(
    Center(
      child: SizedBox(
        width: 520,
        child: AskBox(
          controller: text,
          placeholder: 'Paste a folder path',
          submitIcon: glyph,
          submitTooltip: 'Add the folder',
          onSubmit: () => went++,
          maxLines: maxLines,
          submitWhenEmpty: submitWhenEmpty,
          focusNode: focusNode,
        ),
      ),
    ),
  );

  testWidgets('the go button is off until there is something to go with', (
    tester,
  ) async {
    await tester.pumpWidget(box());
    await press(tester, find.byIcon(glyph));
    expect(went, 0);

    await tester.enterText(find.byType(TextBox), r'F:\Music');
    await tester.pump();
    await press(tester, find.byIcon(glyph));
    expect(went, 1);

    // Blank is still nothing.
    await tester.enterText(find.byType(TextBox), '   ');
    await tester.pump();
    await press(tester, find.byIcon(glyph));
    expect(went, 1);
  });

  testWidgets('Enter goes, and not on an empty box', (tester) async {
    await tester.pumpWidget(box());
    await tester.showKeyboard(find.byType(TextBox));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(went, 0);

    await tester.enterText(find.byType(TextBox), r'F:\Music');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(went, 1);
  });

  testWidgets('an app can let an empty box go', (tester) async {
    await tester.pumpWidget(box(submitWhenEmpty: true));
    await press(tester, find.byIcon(glyph));
    expect(went, 1);
  });

  testWidgets('with several lines, Enter goes and Shift+Enter does not', (
    tester,
  ) async {
    await tester.pumpWidget(box(maxLines: 6));
    await tester.enterText(find.byType(TextBox), 'a longer question');
    await tester.pump();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(went, 0);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(went, 1);
  });

  testWidgets('Enter that picks an input method candidate does not go', (
    tester,
  ) async {
    await tester.pumpWidget(box(maxLines: 6));
    await tester.showKeyboard(find.byType(TextBox));
    text.value = const TextEditingValue(
      text: 'yin',
      selection: TextSelection.collapsed(offset: 3),
      composing: TextRange(start: 0, end: 3),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(went, 0);
  });

  testWidgets('the box shows where typing goes, and names its button', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(box(focusNode: focus));
    final context = tester.element(find.byType(TextBox));
    Color edge() {
      final box = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: find.byType(AskBox),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      return ((box.decoration! as BoxDecoration).border! as Border).top.color;
    }

    expect(edge(), context.stroke);
    focus.requestFocus();
    await tester.pumpAndSettle();
    expect(edge(), context.res.controlStrongStrokeColorDefault);

    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Add the folder'), findsWidgets);
    handle.dispose();
  });
}
