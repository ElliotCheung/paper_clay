// Small text has to be readable: 4.5 to 1 against what it lies on, as WCAG
// asks of text under 18 px. The quietest ink (`context.text3`) carries
// captions, key caps and group names at 11 and 12 px, so it is held to that
// on every surface such text is set on.
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/paper_clay.dart';
import 'package:paper_clay/tokens.dart';

import 'support/app.dart';

/// The contrast of [ink] on [fill], as WCAG counts it.
double _contrast(Color ink, Color fill) {
  final a = ink.computeLuminance(), b = fill.computeLuminance();
  final (light, dark) = a > b ? (a, b) : (b, a);
  return (light + .05) / (dark + .05);
}

/// A fill that lets some of the page through, as it is seen on it.
Color _over(Color fill, Color under) => Color.alphaBlend(fill, under);

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('every ink reads on the page, the chrome and a card '
        '(${brightness.name})', (tester) async {
      await tester.pumpWidget(
        app(const SizedBox.expand(), brightness: brightness),
      );
      final c = pageContext(tester);
      final surfaces = {'page': c.pageFill, 'chrome': c.chrome, 'card': c.card};
      final inks = {
        'text': c.res.textFillColorPrimary,
        'text2': c.text2,
        'text3': c.text3,
      };
      for (final MapEntry(key: ink, value: inkColor) in inks.entries) {
        for (final MapEntry(key: on, value: fill) in surfaces.entries) {
          expect(
            _contrast(inkColor, fill),
            greaterThanOrEqualTo(4.5),
            reason: '$ink on the $on, ${brightness.name}',
          );
        }
      }
      // The three inks are still three steps.
      expect(
        _contrast(c.text2, c.pageFill),
        greaterThan(_contrast(c.text3, c.pageFill) + 1),
      );
      // The colours that carry a state in words.
      for (final (name, ink, fill) in [
        ('accent', c.accent, c.pageFill),
        ('ok', c.ok, c.okSoft),
        ('warn', c.warn, c.warnSoft),
        ('bad', c.bad, c.badSoft),
        ('assistant', c.agentMark, c.pageFill),
        ('assistant on the chrome', c.agentMark, c.chrome),
        ('assistant on its gold', c.agentMark, _over(c.agentSoft, c.pageFill)),
        ('a page it touched', c.text2, _over(c.agentSoft, c.pageFill)),
        ('asks its owner', c.accent, c.card),
        ('the question in the bubble', c.onAccent, c.accent),
      ]) {
        expect(
          _contrast(ink, fill),
          greaterThanOrEqualTo(4.5),
          reason: '$name, ${brightness.name}',
        );
      }
    });

    testWidgets('ink on a sheet reads in both themes (${brightness.name})', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(const SizedBox.expand(), brightness: brightness),
      );
      final sheet = pageContext(tester).sheet;
      expect(_contrast(sheetInk, sheet), greaterThanOrEqualTo(7));
      expect(_contrast(sheetInk2, sheet), greaterThanOrEqualTo(4.5));
    });
  }

  test('the veils let the page show, the shadows are faint', () {
    expect(noColor.a, 0);
    expect(scrim.a, lessThan(scrimDeep.a));
    expect(scrimDeep.a, lessThan(.5));
    expect(sheetShadow.a, lessThan(liftShadow.a));
  });
}
