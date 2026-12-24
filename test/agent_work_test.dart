// What an assistant hands its owner: suggestions to go through, and what it
// took out of a document.
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/agent_work.dart';

import 'support/app.dart';

const _rows = [
  ['Monday', 'The baker at the bridge', '12', '48.00'],
  ['Tuesday', 'Widow Farrow', '3', '12.00'],
  ['Wednesday', '', '0', '\u2212'],
];

void main() {
  group('a review', () {
    Widget bar({
      int at = 2,
      int of = 5,
      VoidCallback? onBack,
      VoidCallback? onNext,
      List<String>? pressed,
    }) => app(
      Align(
        alignment: Alignment.bottomCenter,
        child: AgentReview(
          title: 'Change “teh” to “the”',
          at: at,
          of: of,
          where: 'Page 4',
          reason: 'A slip of the hand',
          onBack: onBack,
          onNext: onNext,
          onClose: () => pressed?.add('later'),
          actions: [
            Button(
              onPressed: () => pressed?.add('dismiss'),
              child: const Text('Dismiss'),
            ),
            FilledButton(
              onPressed: () => pressed?.add('accept'),
              child: const Text('Accept'),
            ),
          ],
        ),
      ),
    );

    testWidgets('says which it is, where, and why', (tester) async {
      await tester.pumpWidget(bar());
      expect(find.text('Change “teh” to “the”'), findsOneWidget);
      expect(find.text('2 of 5'), findsOneWidget);
      expect(find.text('Page 4 · A slip of the hand'), findsOneWidget);
    });

    testWidgets('one alone has no way back or on', (tester) async {
      await tester.pumpWidget(bar(at: 1, of: 1));
      expect(find.text('1 of 1'), findsNothing);
      expect(find.byTooltip('The next one'), findsNothing);
    });

    testWidgets('every button does what it says, also in a narrow window', (
      tester,
    ) async {
      for (final size in const [Size(1000, 600), Size(360, 600)]) {
        await windowSize(tester, size);
        final pressed = <String>[];
        await tester.pumpWidget(
          bar(
            onBack: () => pressed.add('back'),
            onNext: () => pressed.add('next'),
            pressed: pressed,
          ),
        );
        for (final what in ['The one before', 'The next one']) {
          await tester.tap(find.byTooltip(what));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text('Dismiss'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Accept'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Look at them later'));
        await tester.pumpAndSettle();
        expect(pressed, ['back', 'next', 'dismiss', 'accept', 'later']);
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('a finding', () {
    testWidgets('opens on a press, and its buttons are its own', (
      tester,
    ) async {
      final pressed = <String>[];
      await tester.pumpWidget(
        app(
          AgentFinding(
            title: 'Orders of the week',
            detail: '3 rows · page 1',
            caution: '1 row was not found on the page it names',
            onOpen: () => pressed.add('open'),
            actions: [
              Button(
                onPressed: () => pressed.add('copy'),
                child: const Text('Copy'),
              ),
            ],
            child: const FindingTable(rows: _rows, most: 2),
          ),
        ),
      );
      expect(find.textContaining('and 1 more row'), findsOneWidget);
      expect(find.textContaining('was not found'), findsOneWidget);
      await tester.tap(find.text('Orders of the week'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();
      expect(pressed, ['open', 'copy']);
    });
  });

  group('a table', () {
    testWidgets('sets figures to the right and words to the left', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const FindingTable(
            columns: ['Day', 'Buyer', 'Sacks', 'Price'],
            rows: _rows,
          ),
        ),
      );
      TextAlign? align(String text) =>
          tester.widget<Text>(find.text(text)).textAlign;
      expect(align('Monday'), TextAlign.left);
      expect(align('48.00'), TextAlign.right);
      expect(align('Price'), TextAlign.right);
      expect(align('Sacks'), TextAlign.right);
    });

    testWidgets('a row goes to where it was read, and says when it is not '
        'there', (tester) async {
      final asked = <int>[];
      await tester.pumpWidget(
        app(
          FindingTable(
            columns: const ['Day', 'Buyer', 'Sacks', 'Price'],
            rows: _rows,
            sources: const ['Page 1', 'Page 2', null],
            doubtful: const {1},
            onSource: asked.add,
          ),
        ),
      );
      await tester.tap(find.text('Page 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Page 2'));
      await tester.pumpAndSettle();
      expect(asked, [0, 1]);
      expect(find.byTooltip('Not found on page 2'), findsOneWidget);
      expect(find.byTooltip('Show it on page 1'), findsOneWidget);
    });

    testWidgets('a long one builds only what is in view, and a wide one '
        'scrolls', (tester) async {
      await tester.pumpWidget(
        app(
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 300,
              height: 300,
              child: FindingTable(
                columns: [for (var i = 0; i < 12; i++) 'Column $i'],
                rows: [
                  for (var i = 0; i < 500; i++)
                    [for (var k = 0; k < 12; k++) 'Row $i, $k'],
                ],
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Row 0, 0'), findsOneWidget);
      expect(find.text('Row 400, 0'), findsNothing);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });

    testWidgets('gives each column its longest word before it scrolls', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 390,
              child: FindingTable(
                columns: ['Buyer', 'Day', 'Sacks', 'Price'],
                rows: [
                  ['The baker at the bridge', 'Thursday', '12', '48.00'],
                ],
                sources: ['Page 1'],
              ),
            ),
          ),
        ),
      );
      expect(find.byType(SingleChildScrollView), findsNothing);
      double wide(String text) => tester.getSize(find.text(text)).width;
      expect(wide('Thursday'), greaterThanOrEqualTo(60));
      expect(wide('48.00'), greaterThanOrEqualTo(37));
    });

    testWidgets('a look at one shows the columns there is room for', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 200,
              child: FindingTable(
                columns: ['Buyer', 'Day', 'Sacks', 'Price'],
                rows: [
                  ['The baker at the bridge', 'Thursday', '12', '48.00'],
                ],
                most: 3,
              ),
            ),
          ),
        ),
      );
      expect(find.text('Buyer'), findsOneWidget);
      expect(find.text('Price'), findsNothing);
      expect(find.textContaining('more column'), findsOneWidget);
    });
  });
}
