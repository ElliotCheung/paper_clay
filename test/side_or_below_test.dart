import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/paper_clay.dart';

import 'support/app.dart';

const _text = SizedBox(key: ValueKey('text'), width: 200, height: 20);
const _control = SizedBox(key: ValueKey('control'), width: 120, height: 32);

Widget _pair({double indent = 40}) =>
    SideOrBelow(indent: indent, children: const [_text, _control]);

void main() {
  testWidgets('it can be measured: a row of cards can share one height', (
    tester,
  ) async {
    // IntrinsicHeight asks a child how tall it would be. A render object
    // that cannot answer throws here.
    await tester.pumpWidget(
      app(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 800,
            child: IntrinsicHeight(key: const ValueKey('row'), child: _pair()),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    // Side by side: as tall as the taller of the two.
    expect(tester.getSize(find.byKey(const ValueKey('row'))).height, 32);

    await tester.pumpWidget(
      app(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 250,
            child: IntrinsicHeight(key: const ValueKey('row'), child: _pair()),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    // Stacked: text, the gap, then the control.
    final stacked = tester.getSize(find.byKey(const ValueKey('row'))).height;
    expect(stacked, greaterThan(20 + 32));
    final control = tester.getTopLeft(find.byKey(const ValueKey('control')));
    final text = tester.getTopLeft(find.byKey(const ValueKey('text')));
    expect(control.dy, greaterThan(text.dy));
    expect(control.dx - text.dx, 40, reason: 'the control sits at the indent');
  });

  testWidgets('with no width to fill it is as wide as both, side by side', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        Align(
          alignment: Alignment.topLeft,
          child: IntrinsicWidth(key: const ValueKey('row'), child: _pair()),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final size = tester.getSize(find.byKey(const ValueKey('row')));
    expect(size.width, greaterThanOrEqualTo(200 + 120));
    expect(size.height, 32);

    // Inside a row that scrolls sideways there is no width at all.
    await tester.pumpWidget(
      app(
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: _pair()),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('control'))).dy,
      lessThanOrEqualTo(
        tester.getBottomLeft(find.byKey(const ValueKey('text'))).dy,
      ),
      reason: 'side by side',
    );
  });

  testWidgets('the wrong number of children is named, not a null check', (
    tester,
  ) async {
    // The box that failed to lay out makes every box above it complain too,
    // so the errors are collected and the first is the one that matters.
    final errors = <Object>[];
    final report = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details.exception);
    await tester.pumpWidget(
      app(const SideOrBelow(indent: 40, children: [_text])),
    );
    FlutterError.onError = report;
    expect(errors, isNotEmpty);
    expect(errors.first, isAssertionError);
    expect('${errors.first}', contains('exactly two children'));
    expect('${errors.first}', contains('given 1'));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a new indent moves the control', (tester) async {
    Future<double> at(double indent) async {
      await tester.pumpWidget(
        app(
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 250, child: _pair(indent: indent)),
          ),
        ),
      );
      return tester.getTopLeft(find.byKey(const ValueKey('control'))).dx;
    }

    expect(await at(40), 40);
    expect(await at(12), 12);
  });
}
