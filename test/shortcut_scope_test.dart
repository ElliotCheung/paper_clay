import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/kit.dart';

void main() {
  testWidgets(
    'a window shortcut still runs after a control gives up the focus',
    (tester) async {
      var runs = 0;
      final field = FocusNode();
      addTearDown(field.dispose);
      await tester.pumpWidget(
        FluentApp(
          home: ShortcutScope(
            bindings: {
              const SingleActivator(
                LogicalKeyboardKey.keyK,
                control: true,
              ): () =>
                  runs++,
            },
            child: TextBox(focusNode: field),
          ),
        ),
      );
      field.requestFocus();
      await tester.pump();
      expect(field.hasPrimaryFocus, isTrue);

      // An edit that ends gives its focus up, and the focus falls to the route.
      field.unfocus();
      await tester.pumpAndSettle();
      expect(field.hasFocus, isFalse);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
      expect(runs, 1);
    },
  );
}
