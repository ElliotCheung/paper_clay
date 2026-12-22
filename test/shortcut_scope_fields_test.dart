// Window shortcuts and text fields share the keyboard. The scope takes the
// focus only when nothing has it, so a field keeps what it has or asks for.
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/kit.dart';

Future<void> _ctrl(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
}

void main() {
  testWidgets('a field that asks for the focus as it appears gets it', (
    tester,
  ) async {
    var runs = 0;
    final field = FocusNode();
    addTearDown(field.dispose);
    await tester.pumpWidget(
      FluentApp(
        home: ShortcutScope(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
                runs++,
          },
          child: TextBox(focusNode: field, autofocus: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(field.hasPrimaryFocus, isTrue);

    // Typing goes to the field, and the window's shortcut still runs.
    await tester.enterText(find.byType(TextBox), 'kind of blue');
    expect(find.text('kind of blue'), findsOneWidget);
    await _ctrl(tester, LogicalKeyboardKey.keyK);
    expect(runs, 1);
    expect(field.hasPrimaryFocus, isTrue, reason: 'the field keeps the focus');
  });

  testWidgets('the focus moves from field to field without being taken', (
    tester,
  ) async {
    final first = FocusNode(), second = FocusNode();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    await tester.pumpWidget(
      FluentApp(
        home: ShortcutScope(
          bindings: const {},
          child: Column(
            children: [
              TextBox(focusNode: first),
              TextBox(focusNode: second),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    first.requestFocus();
    await tester.pumpAndSettle();
    expect(first.hasPrimaryFocus, isTrue);
    second.requestFocus();
    await tester.pumpAndSettle();
    expect(second.hasPrimaryFocus, isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(second.hasPrimaryFocus, isTrue);
  });

  testWidgets('shortcuts run with nothing focused, from the first frame', (
    tester,
  ) async {
    var runs = 0;
    await tester.pumpWidget(
      FluentApp(
        home: ShortcutScope(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
                runs++,
          },
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _ctrl(tester, LogicalKeyboardKey.keyK);
    expect(runs, 1);
  });

  testWidgets('a dialog over the page keeps the keyboard to itself', (
    tester,
  ) async {
    var runs = 0;
    final inDialog = FocusNode();
    addTearDown(inDialog.dispose);
    await tester.pumpWidget(
      FluentApp(
        home: ShortcutScope(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
                runs++,
          },
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    showDialog<void>(
      context: tester.element(find.byType(SizedBox).first),
      builder: (_) => Center(
        child: SizedBox(
          width: 200,
          child: TextBox(focusNode: inDialog, autofocus: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(inDialog.hasPrimaryFocus, isTrue);
    await _ctrl(tester, LogicalKeyboardKey.keyK);
    expect(runs, 0, reason: 'the page under a dialog hears no key');

    // The field in the dialog gives its focus up: it does not go to the page.
    inDialog.unfocus();
    await tester.pumpAndSettle();
    await _ctrl(tester, LogicalKeyboardKey.keyK);
    expect(runs, 0);
  });

  testWidgets('two scopes in one window do not fight over the focus', (
    tester,
  ) async {
    var outer = 0, inner = 0;
    await tester.pumpWidget(
      FluentApp(
        home: ShortcutScope(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
                outer++,
          },
          child: ShortcutScope(
            bindings: {
              const SingleActivator(
                LogicalKeyboardKey.keyB,
                control: true,
              ): () =>
                  inner++,
            },
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    // It comes to rest: neither asks for the focus again and again.
    await tester.pumpAndSettle();
    await _ctrl(tester, LogicalKeyboardKey.keyK);
    await _ctrl(tester, LogicalKeyboardKey.keyB);
    expect((outer, inner), (1, 1));
  });
}
