import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/paper_clay.dart';

import 'support/app.dart';

class _Counter extends StatefulWidget {
  const _Counter();
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  var _count = 0;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text('count $_count')),
      Button(onPressed: () => setState(() => _count++), child: const Text('+')),
    ],
  );
}

void main() {
  Widget split({bool open = true}) => app(
    SplitWithPanel(
      panel: open
          ? const EvidencePanel(title: 'Scan', child: Text('the scan'))
          : null,
      child: const _Counter(),
    ),
  );

  testWidgets('nothing overflows, down to a window too narrow for both', (
    tester,
  ) async {
    for (final width in [1400.0, 900.0, 640.0, 420.0, 400.0, 300.0, 180.0]) {
      await windowSize(tester, Size(width, 600));
      await tester.pumpWidget(split());
      expect(tester.takeException(), isNull, reason: 'at $width px');
      final panel = tester.getSize(find.byKey(const ValueKey('split-panel')));
      if (width < 410) {
        // The panel covers the work, which is kept but not shown.
        expect(panel.width, width, reason: 'at $width px');
        expect(find.text('count 0'), findsNothing);
        expect(find.text('count 0', skipOffstage: false), findsOneWidget);
      } else {
        expect(panel.width, greaterThanOrEqualTo(240), reason: 'at $width px');
        expect(
          tester.getSize(find.byType(_Counter)).width,
          greaterThanOrEqualTo(160),
          reason: 'at $width px',
        );
      }
    }
  });

  testWidgets('the work keeps its state when the panel comes and goes', (
    tester,
  ) async {
    await windowSize(tester, const Size(1200, 600));
    await tester.pumpWidget(split(open: false));
    await press(tester, find.text('+'));
    expect(find.text('count 1'), findsOneWidget);

    await tester.pumpWidget(split());
    expect(find.text('count 1'), findsOneWidget);
    await windowSize(tester, const Size(300, 600));
    await tester.pumpWidget(split());
    await windowSize(tester, const Size(1200, 600));
    await tester.pumpWidget(split(open: false));
    expect(find.text('count 1'), findsOneWidget);
  });

  testWidgets('the handle drags the panel between its least and its most', (
    tester,
  ) async {
    await windowSize(tester, const Size(1200, 600));
    await tester.pumpWidget(split());
    final panel = find.byKey(const ValueKey('split-panel'));
    expect(tester.getSize(panel).width, 460);

    final handle = tester.getTopLeft(panel) + const Offset(-5, 300);
    await tester.dragFrom(handle, const Offset(-100, 0));
    await tester.pumpAndSettle();
    expect(tester.getSize(panel).width, greaterThan(500));

    // Far to the left: the work still keeps its 380 px.
    await tester.dragFrom(
      tester.getTopLeft(panel) + const Offset(-5, 300),
      const Offset(-2000, 0),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(panel).width, 1200 - 380);

    // Far to the right: the panel keeps its least width.
    await tester.dragFrom(
      tester.getTopLeft(panel) + const Offset(-5, 300),
      const Offset(2000, 0),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(panel).width, 320);
  });
}
