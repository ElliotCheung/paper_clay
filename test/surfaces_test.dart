import 'dart:ui' show Tristate;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/paper_clay.dart';
import 'package:paper_clay/surfaces.dart';

import 'support/app.dart';

/// The contrast of [ink] on [fill], as WCAG counts it.
double _contrast(Color ink, Color fill) {
  final a = ink.computeLuminance(), b = fill.computeLuminance();
  final (light, dark) = a > b ? (a, b) : (b, a);
  return (light + .05) / (dark + .05);
}

BoxDecoration _boxAround(WidgetTester tester, Finder inside) {
  final box = tester.widget<Container>(
    find.ancestor(of: inside, matching: find.byType(Container)).first,
  );
  return box.decoration! as BoxDecoration;
}

TextStyle _style(WidgetTester tester, String text) {
  final element = tester.element(find.text(text));
  return DefaultTextStyle.of(
    element,
  ).style.merge(tester.widget<Text>(find.text(text)).style);
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('a chip takes its tone from the theme (${brightness.name})', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          Column(
            children: [
              for (final tone in ChipTone.values)
                StatusChip(tone.name, tone: tone),
            ],
          ),
          brightness: brightness,
        ),
      );
      final c = pageContext(tester);
      final expected = {
        ChipTone.neutral: (c.subtle, c.text2),
        ChipTone.accent: (c.accentSoft, c.accent),
        ChipTone.ok: (c.okSoft, c.ok),
        ChipTone.warn: (c.warnSoft, c.warn),
        ChipTone.bad: (c.badSoft, c.bad),
      };
      for (final MapEntry(key: tone, value: (fill, ink)) in expected.entries) {
        expect(_boxAround(tester, find.text(tone.name)).color, fill);
        expect(tester.widget<Text>(find.text(tone.name)).style?.color, ink);
      }
    });
  }

  testWidgets('a long chip shortens, and its glyph takes its ink', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 90,
            child: StatusChip(
              'Waiting for the scanner to warm up',
              tone: ChipTone.warn,
              icon: glyph,
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final c = pageContext(tester);
    expect(tester.widget<Icon>(find.byIcon(glyph)).color, c.warn);
    expect(
      tester.getSize(find.byType(StatusChip)).width,
      lessThanOrEqualTo(90),
    );
  });

  testWidgets('a section title is a header, plain or in the serif', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(
              'Drives',
              note: 'What is plugged in',
              trailing: Text('Refresh'),
            ),
            SectionTitle('Where it goes', serif: true, aside: '2 of 3'),
          ],
        ),
      ),
    );
    final c = pageContext(tester);
    expect(
      tester.getSemantics(find.text('Drives')),
      matchesSemantics(label: 'Drives', isHeader: true),
    );
    expect(_style(tester, 'Drives').fontFamily, c.bodyStrong.fontFamily);
    expect(_style(tester, 'Where it goes').fontFamily, c.titleStyle.fontFamily);
    expect(find.text('What is plugged in'), findsOneWidget);
    expect(find.text('Refresh'), findsOneWidget);
    expect(find.text('2 of 3'), findsOneWidget);
    // Room above: the plain one a group's gap, the serif one a little less.
    expect(tester.getTopLeft(find.text('Drives')).dy, Metrics.groupGap);
    handle.dispose();
  });

  testWidgets('a notice with one sentence is plain, with more it leads', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const Column(
          children: [
            Notice(title: Text('Demo mode. Nothing here touches your files.')),
            Notice(
              title: Text('The draft has a problem'),
              content: Text('Line 4 has no closing quote.'),
              tone: ChipTone.bad,
            ),
          ],
        ),
      ),
    );
    final c = pageContext(tester);
    expect(
      _style(tester, 'Demo mode. Nothing here touches your files.').fontWeight,
      c.body.fontWeight,
    );
    expect(
      _style(tester, 'The draft has a problem').fontWeight,
      FontWeight.w600,
    );
    expect(_style(tester, 'Line 4 has no closing quote.').color, c.text2);
    expect(
      _boxAround(
        tester,
        find.text('Demo mode. Nothing here touches your files.'),
      ).color,
      c.sunken,
    );
    expect(
      _boxAround(tester, find.text('The draft has a problem')).color,
      c.badSoft,
    );
  });

  for (final brightness in Brightness.values) {
    testWidgets('a notice can be read on its fill (${brightness.name})', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          Column(
            children: [
              for (final tone in ChipTone.values)
                Notice(title: Text(tone.name), tone: tone),
            ],
          ),
          brightness: brightness,
        ),
      );
      for (final tone in ChipTone.values) {
        final fill = Color.alphaBlend(
          _boxAround(tester, find.text(tone.name)).color!,
          pageContext(tester).pageFill.withValues(alpha: 1),
        );
        final ink = _style(tester, tone.name).color!;
        expect(
          _contrast(Color.alphaBlend(ink, fill), fill),
          greaterThan(4.5),
          reason: '${tone.name} in ${brightness.name}',
        );
      }
    });
  }

  testWidgets('a notice has one action, a way to close, and its own glyph', (
    tester,
  ) async {
    var closed = 0, acted = 0;
    await tester.pumpWidget(
      app(
        Notice(
          title: const Text('Windows asks for an administrator'),
          tone: ChipTone.warn,
          icon: glyph,
          action: Button(
            onPressed: () => acted++,
            child: const Text('Restart as administrator'),
          ),
          onClose: () => closed++,
        ),
      ),
    );
    expect(find.byIcon(glyph), findsOneWidget);
    await press(tester, find.text('Restart as administrator'));
    expect(acted, 1);
    await press(tester, find.bySemanticsLabel('Close'));
    expect(closed, 1);
  });

  testWidgets('a meter shows a share, says it, and keeps within 0 and 1', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        const Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 200,
            child: Column(
              children: [
                Meter(.25, key: ValueKey('quarter')),
                Meter(7, key: ValueKey('over'), width: 72, height: 6),
                Meter(double.nan, key: ValueKey('nan')),
              ],
            ),
          ),
        ),
      ),
    );
    double filled(String key) => tester
        .getSize(
          find
              .descendant(
                of: find.byKey(ValueKey(key)),
                matching: find.byType(DecoratedBox),
              )
              .last,
        )
        .width;
    expect(
      tester.getSize(find.byKey(const ValueKey('quarter'))),
      const Size(200, 4),
    );
    expect(filled('quarter'), 50);
    expect(
      tester.getSize(find.byKey(const ValueKey('over'))),
      const Size(72, 6),
    );
    expect(filled('over'), 72);
    expect(filled('nan'), 0);
    expect(
      tester.getSemantics(find.byKey(const ValueKey('quarter'))),
      matchesSemantics(value: '25%'),
    );
    handle.dispose();
  });

  testWidgets('a meter is the accent unless told otherwise', (tester) async {
    const red = Color(0xffaa0000);
    await tester.pumpWidget(
      app(
        const Column(
          children: [
            Meter(1, key: ValueKey('plain')),
            Meter(.5, key: ValueKey('told'), color: red),
          ],
        ),
      ),
    );
    Color? ink(String key) =>
        (tester
                    .widget<DecoratedBox>(
                      find
                          .descendant(
                            of: find.byKey(ValueKey(key)),
                            matching: find.byType(DecoratedBox),
                          )
                          .last,
                    )
                    .decoration
                as BoxDecoration)
            .color;
    expect(ink('plain'), pageContext(tester).accent);
    expect(ink('told'), red);
  });

  testWidgets('the chosen card says so in more than a colour', (tester) async {
    final handle = tester.ensureSemantics();
    var picked = '';
    await tester.pumpWidget(
      app(
        Column(
          children: [
            ChoiceCard(
              key: const ValueKey('quiet'),
              title: 'Quiet',
              note: 'Fans stay low',
              icon: glyph,
              selected: true,
              chips: const [StatusChip('Running now', tone: ChipTone.ok)],
              onPressed: () => picked = 'quiet',
            ),
            ChoiceCard(
              key: const ValueKey('cool'),
              title: 'Cool',
              note: 'Fans start early',
              onPressed: () => picked = 'cool',
            ),
            const ChoiceCard(key: ValueKey('off'), title: 'Not offered here'),
          ],
        ),
      ),
    );
    final c = pageContext(tester);
    const check = IconData(0xe182, fontFamily: iconFont);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('quiet')),
        matching: find.byIcon(check),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cool')),
        matching: find.byIcon(check),
      ),
      findsNothing,
    );
    expect(_boxAround(tester, find.text('Quiet')).color, c.sunken);
    expect(_boxAround(tester, find.text('Cool')).color, c.card);
    expect(find.text('Running now'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(const ValueKey('quiet'))),
      matchesSemantics(
        label: 'Quiet\nFans stay low\nRunning now',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    expect(
      tester
          .getSemantics(find.byKey(const ValueKey('off')))
          .flagsCollection
          .isEnabled,
      isNot(Tristate.isTrue),
    );
    await press(tester, find.text('Cool'));
    expect(picked, 'cool');
    expect(
      tester
          .widget<Opacity>(
            find.descendant(
              of: find.byKey(const ValueKey('off')),
              matching: find.byType(Opacity),
            ),
          )
          .opacity,
      lessThan(1),
    );
    handle.dispose();
  });

  testWidgets('a paper dialog reads title, words, then the main button last', (
    tester,
  ) async {
    await windowSize(tester, const Size(900, 700));
    var answer = '';
    await tester.pumpWidget(app(const SizedBox.expand()));
    showDialog<void>(
      context: pageContext(tester),
      barrierColor: dialogScrim,
      builder: (context) => PaperDialog(
        title: const Text('Remove this page?'),
        content: const Text('The scan stays on disk. You can add it again.'),
        actions: [
          Button(
            onPressed: () => answer = 'keep',
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => answer = 'remove',
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final c = pageContext(tester);
    expect(
      _style(tester, 'Remove this page?').fontFamily,
      c.titleStyle.fontFamily,
    );
    final sheet = tester.getRect(find.byType(Container).last);
    expect(sheet.width, lessThanOrEqualTo(440 + 48));
    // The main button is the last one, at the right end.
    expect(
      tester.getCenter(find.text('Remove')).dx,
      greaterThan(tester.getCenter(find.text('Keep it')).dx),
    );
    expect(
      tester.getCenter(find.text('Remove')).dy,
      greaterThan(
        tester
            .getCenter(
              find.text('The scan stays on disk. You can add it again.'),
            )
            .dy,
      ),
    );
    // No button is narrower than a word needs to be found.
    expect(tester.getSize(find.byType(Button)).width, greaterThanOrEqualTo(84));
    await press(tester, find.text('Keep it'));
    expect(answer, 'keep');
  });

  testWidgets('a paper dialog fits a small window and a long text', (
    tester,
  ) async {
    await windowSize(tester, const Size(360, 320));
    await tester.pumpWidget(app(const SizedBox.expand()));
    showDialog<void>(
      context: pageContext(tester),
      barrierColor: dialogScrim,
      builder: (context) => PaperDialog(
        title: const Text('Before you file'),
        content: SingleChildScrollView(
          child: Text(List.filled(60, 'A line to read.').join(' ')),
        ),
        actions: [
          Button(onPressed: () {}, child: const Text('Not now')),
          FilledButton(onPressed: () {}, child: const Text('File the album')),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.text('File the album')).bottom,
      lessThanOrEqualTo(320),
    );
  });

  testWidgets('a paper dialog given a height still stays inside the window', (
    tester,
  ) async {
    Future<double> heightIn(Size window) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = window;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(const SizedBox.expand()));
      showDialog<void>(
        context: pageContext(tester),
        builder: (context) => const PaperDialog(
          constraints: BoxConstraints(maxWidth: 900, maxHeight: 900),
          content: SizedBox(height: 2000),
        ),
      );
      await tester.pumpAndSettle();
      final paper = tester.getSize(
        find
            .descendant(
              of: find.byType(PaperDialog),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      Navigator.of(tester.element(find.byType(PaperDialog))).pop();
      await tester.pumpAndSettle();
      return paper.height;
    }

    // A tall window gives the dialog the height it asked for.
    expect(await heightIn(const Size(1200, 1100)), 900);
    // A short one holds it to the window, less the margin round it.
    expect(await heightIn(const Size(1200, 600)), 600 - 48);
  });

  testWidgets('a field has one hairline, darker with the focus', (
    tester,
  ) async {
    late BuildContext inner;
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) {
            inner = context;
            return TextBox(
              decoration: fieldBox(context),
              foregroundDecoration: fieldEdge,
            );
          },
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final box = fieldBox(inner);
    final idle = box.resolve({});
    final focused = box.resolve({WidgetState.focused});
    expect((idle.border! as Border).top.color, inner.stroke);
    expect((focused.border! as Border).top.color, inner.text3);
    expect(idle.borderRadius, Metrics.controlRadius);
    expect(
      (fieldEdge.resolve({}).border! as Border).bottom.width,
      0,
      reason: 'the control draws no underline of its own',
    );
  });

  testWidgets('a startup problem says what to do, and its detail can be '
      'copied', (tester) async {
    final handle = tester.ensureSemantics();
    await windowSize(tester, const Size(420, 300));
    await tester.pumpWidget(
      app(
        StartupProblem(
          title: 'Ember could not start',
          text:
              'Keep ember.exe together with the files it came with, in the '
              'same folder, and start it again.',
          details: List.filled(30, 'ember_native.dll: not found').join('\n'),
        ),
      ),
    );
    expect(tester.takeException(), isNull, reason: 'a long detail scrolls');
    expect(
      tester.getSemantics(find.text('Ember could not start')),
      matchesSemantics(label: 'Ember could not start', isHeader: true),
    );
    expect(find.byType(SelectableText), findsOneWidget);
    await tester.pumpWidget(
      app(const StartupProblem(title: 'Could not start', text: 'Try again.')),
    );
    expect(find.byType(SelectableText), findsNothing);
    handle.dispose();
  });

  testWidgets('nothing here moves when the system asks for no motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: app(ChoiceCard(title: 'Quiet', onPressed: () {})),
      ),
    );
    expect(
      tester.widget<AnimatedContainer>(find.byType(AnimatedContainer)).duration,
      Duration.zero,
    );
  });
}
