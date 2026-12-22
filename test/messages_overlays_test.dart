// A message belongs to the window it was shown in. With more than one
// overlay (a second window, or an app that nests one), each keeps its own.
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/paper_clay.dart';

void main() {
  const second = Duration(seconds: 1);

  /// Two apps side by side, each with its own navigator and overlay, as two
  /// windows of one program have.
  Future<(BuildContext, BuildContext)> twoWindows(WidgetTester tester) async {
    Widget window(String name) => Expanded(
      child: FluentApp(
        theme: buildTheme(Brightness.light),
        home: ScaffoldPage(
          padding: EdgeInsets.zero,
          content: SizedBox.expand(key: ValueKey(name)),
        ),
      ),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(children: [window('left'), window('right')]),
      ),
    );
    return (
      tester.element(find.byKey(const ValueKey('left'))),
      tester.element(find.byKey(const ValueKey('right'))),
    );
  }

  testWidgets('a message in one window leaves the other window\'s alone', (
    tester,
  ) async {
    final (left, right) = await twoWindows(tester);
    showToast(left, 'Left');
    await tester.pump();
    await tester.pump(second * 3);
    showToast(right, 'Right');
    await tester.pumpAndSettle();
    expect(find.text('Left'), findsOneWidget);
    expect(find.text('Right'), findsOneWidget);

    // Each leaves on its own clock.
    await tester.pump(second * 3);
    expect(find.text('Left'), findsNothing);
    expect(find.text('Right'), findsOneWidget);
    await tester.pump(second * 3);
    expect(find.text('Right'), findsNothing);
  });

  testWidgets('a new message replaces only its own window\'s', (tester) async {
    final (left, right) = await twoWindows(tester);
    showToast(left, 'Left');
    showToast(right, 'Right');
    showToast(left, 'Left again');
    await tester.pumpAndSettle();
    expect(find.text('Left'), findsNothing);
    expect(find.text('Left again'), findsOneWidget);
    expect(find.text('Right'), findsOneWidget);

    // With a context, only that window's goes; without, all of them.
    dismissMessage(left);
    await tester.pump();
    expect(find.text('Left again'), findsNothing);
    expect(find.text('Right'), findsOneWidget);
    showToast(left, 'Left once more');
    await tester.pump();
    dismissMessage();
    await tester.pump();
    expect(find.text('Left once more'), findsNothing);
    expect(find.text('Right'), findsNothing);
    dismissMessage();
  });

  testWidgets('a problem that stays is there until it is closed', (
    tester,
  ) async {
    final (left, _) = await twoWindows(tester);
    showProblem(
      left,
      'The fans are still held',
      help: 'The controller did not answer.',
      stays: true,
    );
    await tester.pumpAndSettle();
    await tester.pump(second * 600);
    expect(find.text('The fans are still held'), findsOneWidget);

    // Its X closes it.
    await tester.tap(find.byType(IconButton));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('The fans are still held'), findsNothing);

    // One that does not stay leaves as it always did.
    showProblem(left, 'Could not save');
    await tester.pumpAndSettle();
    await tester.pump(second * 9);
    expect(find.text('Could not save'), findsNothing);

    // A message that stays gives way to the next one.
    showMessage(left, stays: true, builder: (_, _) => const Text('Staying'));
    await tester.pump(second * 60);
    expect(find.text('Staying'), findsOneWidget);
    showToast(left, 'Next');
    await tester.pump();
    expect(find.text('Staying'), findsNothing);
    dismissMessage();
    await tester.pump();
  });

  testWidgets('a message comes in without motion when none is asked for', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final (left, _) = await twoWindows(tester);
    showToast(left, 'Saved');
    await tester.pump();
    final fade = tester.widget<FadeTransition>(
      find.ancestor(
        of: find.text('Saved'),
        matching: find.byType(FadeTransition),
      ),
    );
    expect(fade.opacity.value, 1);
    dismissMessage();
    await tester.pump();
  });

  testWidgets('a message fades in with an animation, not a rebuilt Opacity', (
    tester,
  ) async {
    final (left, _) = await twoWindows(tester);
    showToast(left, 'Saved');
    await tester.pump();
    FadeTransition fade() => tester.widget<FadeTransition>(
      find.ancestor(
        of: find.text('Saved'),
        matching: find.byType(FadeTransition),
      ),
    );
    expect(fade().opacity.value, 0);
    await tester.pump(const Duration(milliseconds: 80));
    expect(fade().opacity.value, inExclusiveRange(0, 1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(fade().opacity.value, 1);
    expect(
      find.ancestor(of: find.text('Saved'), matching: find.byType(Opacity)),
      findsNothing,
    );
    dismissMessage();
    await tester.pump();
  });
}
