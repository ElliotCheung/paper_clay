// What a key does in a question, and how long a failure stays.
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/dialogs.dart';
import 'package:paper_clay/paper_clay.dart';
import 'package:paper_clay/surfaces.dart';

import 'support/app.dart';

/// The contrast of [ink] on [fill], as WCAG counts it.
double _contrast(Color ink, Color fill) {
  final a = ink.computeLuminance(), b = fill.computeLuminance();
  final (light, dark) = a > b ? (a, b) : (b, a);
  return (light + .05) / (dark + .05);
}

void main() {
  /// Opens a question, types [keys], and returns the answer; null while it
  /// is still open.
  Future<bool?> ask(
    WidgetTester tester,
    List<LogicalKeyboardKey> keys, {
    bool destructive = false,
  }) async {
    bool? answer;
    await tester.pumpWidget(app(const SizedBox.expand()));
    showPaperConfirm(
      pageContext(tester),
      title: 'Delete 3 scans?',
      text: 'The pages on disk stay where they are.',
      action: 'Delete 3 scans',
      destructive: destructive,
    ).then((yes) => answer = yes);
    await tester.pumpAndSettle();
    for (final key in keys) {
      await tester.sendKeyEvent(key);
      await tester.pump(const Duration(milliseconds: 150));
    }
    await tester.pumpAndSettle();
    expect(find.byType(PaperConfirm), answer == null ? findsOne : findsNothing);
    return answer;
  }

  for (final destructive in [false, true]) {
    testWidgets('Enter, Space and Esc leave things as they are '
        '(${destructive ? 'destructive' : 'ordinary'})', (tester) async {
      for (final key in [
        LogicalKeyboardKey.enter,
        LogicalKeyboardKey.space,
        LogicalKeyboardKey.escape,
      ]) {
        expect(
          await ask(tester, [key], destructive: destructive),
          isFalse,
          reason: key.keyLabel,
        );
      }
      // The action is one step away for whoever uses no mouse.
      expect(
        await ask(tester, [
          LogicalKeyboardKey.tab,
          LogicalKeyboardKey.enter,
        ], destructive: destructive),
        isTrue,
      );
    });
  }

  testWidgets('a click on the action is a yes', (tester) async {
    bool? answer;
    await tester.pumpWidget(app(const SizedBox.expand()));
    showPaperConfirm(
      pageContext(tester),
      title: 'title',
      content: const Text('a list'),
      action: 'Do it',
      keep: 'Keep them',
    ).then((yes) => answer = yes);
    await tester.pumpAndSettle();
    expect(find.text('a list'), findsOne);
    expect(find.text('Keep them'), findsOne);
    await press(tester, find.text('Do it'));
    await tester.pumpAndSettle();
    expect(answer, isTrue);
  });

  for (final brightness in Brightness.values) {
    testWidgets('a red button can be read (${brightness.name})', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const PaperConfirm(title: 'title', action: 'Go', destructive: true),
          brightness: brightness,
        ),
      );
      await tester.pumpAndSettle();
      final c = pageContext(tester);
      expect(_contrast(c.onAccent, c.bad), greaterThanOrEqualTo(4.5));
      expect(find.byType(PaperDialog), findsOne);
    });
  }

  testWidgets('a step that failed stays until it is closed', (tester) async {
    await tester.pumpWidget(app(const SizedBox.expand()));
    showFailedStep(
      pageContext(tester),
      'Could not save the page',
      help: 'The one on disk is as it was.',
      details: 'code 5',
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 5));
    await tester.pumpAndSettle();
    expect(find.text('Could not save the page'), findsOne);
    expect(tester.widget<PlainError>(find.byType(PlainError)).critical, isTrue);
    // It is not in the way: no dialog, and the next message replaces it.
    expect(find.byType(PaperDialog), findsNothing);
    showToast(pageContext(tester), 'Saved');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Could not save the page'), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    dismissMessage(pageContext(tester));
    await tester.pumpAndSettle();
  });
}
