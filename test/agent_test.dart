import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/agent.dart';
import 'package:paper_clay/paper_clay.dart';

import 'support/app.dart';

/// The contrast of [ink] on [fill], as WCAG counts it.
double _contrast(Color ink, Color fill) {
  final a = ink.computeLuminance(), b = fill.computeLuminance();
  final (light, dark) = a > b ? (a, b) : (b, a);
  return (light + .05) / (dark + .05);
}

Color? _fillAround(WidgetTester tester, Finder inside) {
  final box = tester.widget<Container>(
    find.ancestor(of: inside, matching: find.byType(Container)).first,
  );
  return (box.decoration as BoxDecoration?)?.color;
}

Color? _ink(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

/// The written lines on the page, as they are painted now.
List<CustomPainter> _lines(WidgetTester tester) => [
  for (final paint in tester.widgetList<CustomPaint>(
    find.descendant(
      of: find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_WrittenLine',
      ),
      matching: find.byType(CustomPaint),
    ),
  ))
    paint.painter!,
];

/// The colour a written line is drawn in.
Color _inkOf(CustomPainter line) => (line as dynamic).color as Color;

void main() {
  test('every state has its own words, and two of them are open', () {
    expect(
      {for (final s in AgentWork.values) s.label},
      {'Working', 'Done', 'Waiting for you', 'Refused', 'Failed', 'Ended'},
    );
    expect(
      [
        for (final s in AgentWork.values)
          if (s.active) s,
      ],
      [AgentWork.working, AgentWork.waiting],
    );
  });

  for (final brightness in Brightness.values) {
    testWidgets('a state is gold, or the app\'s warning (${brightness.name})', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          Column(
            children: [for (final s in AgentWork.values) AgentWorkChip(s)],
          ),
          brightness: brightness,
        ),
      );
      final c = pageContext(tester);
      final expected = {
        AgentWork.working: (c.agentSoft, c.agentMark),
        AgentWork.done: (c.agentSoft, c.agentMark),
        AgentWork.waiting: (c.warnSoft, c.warn),
        AgentWork.refused: (c.badSoft, c.bad),
        AgentWork.failed: (c.badSoft, c.bad),
        AgentWork.ended: (c.subtle, c.text2),
      };
      for (final MapEntry(key: state, value: (fill, ink)) in expected.entries) {
        expect(_ink(tester, state.label), ink, reason: state.name);
        expect(
          _fillAround(tester, find.text(state.label)),
          fill,
          reason: state.name,
        );
      }
      // Finished work is never the green an app keeps for "you accepted it".
      expect(_ink(tester, 'Done'), isNot(c.ok));
    });

    testWidgets('gold words can be read on their gold (${brightness.name})', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(const SizedBox.expand(), brightness: brightness),
      );
      final c = pageContext(tester);
      // The soft gold is see-through in the dark theme: it lies on whatever
      // surface the app gives it.
      for (final under in [c.chrome, c.sunken]) {
        final fill = Color.alphaBlend(c.agentSoft, under);
        expect(_contrast(c.agentMark, fill), greaterThan(4.5));
      }
    });
  }

  testWidgets('a chip takes the app\'s words for a state', (tester) async {
    await tester.pumpWidget(
      app(const AgentWorkChip(AgentWork.done, label: 'Done in app')),
    );
    expect(find.text('Done in app'), findsOneWidget);
    expect(find.text('Done'), findsNothing);
  });

  testWidgets('finished work is quiet, anything else says where it stands', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const Column(
          children: [
            AgentWorkRow('Read the open album', time: '14:05'),
            AgentWorkRow(
              'Proposed track titles',
              state: AgentWork.waiting,
              detail: 'Twelve titles differ from the print.',
            ),
            AgentWorkRow('Renamed a file', state: AgentWork.refused),
            AgentWorkRow('Drafted the credits', stateLabel: 'Done in app'),
          ],
        ),
      ),
    );
    expect(find.text('14:05'), findsOneWidget);
    expect(find.text('Done'), findsNothing);
    expect(find.text('Waiting for you'), findsOneWidget);
    expect(find.text('Twelve titles differ from the print.'), findsOneWidget);
    expect(find.text('Refused'), findsOneWidget);
    expect(find.text('Done in app'), findsOneWidget);
    expect(find.byType(AgentWorkChip), findsNWidgets(3));
  });

  testWidgets('a line with details opens and closes on a press', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const Column(
          children: [
            AgentWorkRow(
              'Proposed track titles',
              details: Text('Tracks 3, 4 and 9'),
            ),
          ],
        ),
      ),
    );
    final handle = tester.ensureSemantics();
    expect(find.text('Tracks 3, 4 and 9'), findsNothing);
    expect(
      tester.getSemantics(find.text('Proposed track titles')),
      isSemantics(
        isButton: true,
        hasTapAction: true,
        hasExpandedState: true,
        isExpanded: false,
      ),
    );
    await press(tester, find.text('Proposed track titles'));
    await tester.pump();
    expect(find.text('Tracks 3, 4 and 9'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Proposed track titles')),
      isSemantics(
        isButton: true,
        hasTapAction: true,
        hasExpandedState: true,
        isExpanded: true,
      ),
    );
    await press(tester, find.text('Proposed track titles'));
    await tester.pump();
    expect(find.text('Tracks 3, 4 and 9'), findsNothing);
    handle.dispose();
  });

  testWidgets('a line without details is not a button', (tester) async {
    await tester.pumpWidget(app(const AgentWorkRow('Read the open album')));
    expect(find.byType(HoverButton), findsNothing);
  });

  testWidgets('a line can start open', (tester) async {
    await tester.pumpWidget(
      app(
        const AgentWorkRow(
          'Proposed track titles',
          initiallyOpen: true,
          details: Text('Tracks 3, 4 and 9'),
        ),
      ),
    );
    expect(find.text('Tracks 3, 4 and 9'), findsOneWidget);
  });

  testWidgets('the mark on touched content moves nothing', (tester) async {
    Widget page(bool active) => app(
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 300,
          child: AgentTouched(
            active: active,
            label: 'Claude Code proposes a new title',
            child: const Text('Track 3'),
          ),
        ),
      ),
    );
    await tester.pumpWidget(page(false));
    final before = tester.getRect(find.text('Track 3'));
    final whole = tester.getSize(find.byType(AgentTouched));
    expect(find.byType(AgentMark), findsNothing);
    expect(find.bySemanticsLabel(RegExp('proposes')), findsNothing);

    await tester.pumpWidget(page(true));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Track 3')), before);
    expect(tester.getSize(find.byType(AgentTouched)), whole);
    expect(find.byType(AgentMark), findsOneWidget);
    // The glyph's tooltip is for a pointer; a screen reader has the label.
    expect(
      find.byWidgetPredicate(
        (w) => w is Tooltip && w.message == 'Claude Code proposes a new title',
      ),
      findsOneWidget,
    );
    final handle = tester.ensureSemantics();
    expect(
      find.bySemanticsLabel(RegExp('Claude Code proposes a new title')),
      findsWidgets,
    );
    handle.dispose();
    final c = pageContext(tester);
    final box = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(AgentTouched),
        matching: find.byType(AnimatedContainer),
      ),
    );
    final decoration = box.decoration! as BoxDecoration;
    expect(decoration.color, c.agentSoft);
    expect((decoration.border! as Border).left.color, c.agentMark);
  });

  testWidgets('a tag says an assistant had a hand in it', (tester) async {
    await tester.pumpWidget(
      app(
        const Column(
          children: [
            AgentTag('Added by assistant'),
            AgentTag('Assistant drafted', compact: true),
            AgentTag('Assistant, conflict', compact: true, problem: true),
          ],
        ),
      ),
    );
    final c = pageContext(tester);
    expect(_ink(tester, 'Added by assistant'), c.agentMark);
    // The small one keeps its words for a pointer and for a screen reader.
    expect(find.text('Assistant drafted'), findsNothing);
    expect(find.byTooltip('Assistant drafted'), findsOneWidget);
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Assistant drafted'), findsOneWidget);
    handle.dispose();
    expect(
      tester.getSize(find.byTooltip('Assistant drafted')),
      const Size(20, 20),
    );
    // The mark is the written line, not a glyph from the font.
    expect(find.byType(Icon), findsNothing);
    final marks = tester.widgetList<AgentMark>(find.byType(AgentMark));
    expect(marks.map((m) => m.problem), [false, false, true]);
    expect(_lines(tester).map(_inkOf), [c.agentMark, c.agentMark, c.bad]);
  });

  testWidgets('the mark is a still line until the assistant works', (
    tester,
  ) async {
    await tester.pumpWidget(app(const Center(child: AgentMark(size: 17))));
    expect(tester.getSize(find.byType(AgentMark)), const Size(17, 17));
    final still = _lines(tester).single;
    await tester.pump(const Duration(seconds: 1));
    expect(_lines(tester).single.shouldRepaint(still), isFalse);

    await tester.pumpWidget(
      app(const Center(child: AgentMark(size: 17, working: true))),
    );
    expect(tester.getSize(find.byType(AgentMark)), const Size(17, 17));
    final moving = _lines(tester).single;
    expect(moving.shouldRepaint(still), isTrue);
    var drawings = 0;
    void drawn() => drawings++;
    // The painter asks to be painted again; no widget is built for it.
    moving.addListener(drawn);
    // Two seconds are one whole round of writing: every drawing is drawn.
    for (var i = 0; i < 16; i++) {
      await tester.pump(const Duration(milliseconds: 125));
      expect(_lines(tester).single, same(moving));
    }
    moving.removeListener(drawn);
    expect(drawings, 16);
    expect(tester.takeException(), isNull);

    // It goes back to the still line when the work is over.
    await tester.pumpWidget(app(const Center(child: AgentMark(size: 17))));
    final rested = _lines(tester).single;
    expect(rested.shouldRepaint(still), isFalse);
    await tester.pump(const Duration(seconds: 1));
    expect(_lines(tester).single.shouldRepaint(rested), isFalse);
  });

  testWidgets('a page with a working mark still comes to rest', (tester) async {
    await tester.pumpWidget(
      app(
        const Column(
          children: [
            AgentPresenceChip('Claude Code, reading', working: true),
            AgentTag('Assistant at work', working: true),
            AgentTag('Assistant at work', compact: true, working: true),
            AgentWorkChip(AgentWork.working),
            AgentWorkRow('Reading the album', state: AgentWork.working),
          ],
        ),
      ),
    );
    expect(find.byType(Icon), findsNothing);
    // The line of a list has two: the one that moves, and a still one in
    // its "Working" pill.
    expect(_lines(tester), hasLength(6));
    // A test that waits for the page to settle is not held up by the mark.
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('only work under way moves', (tester) async {
    await tester.pumpWidget(
      app(
        Column(
          children: [
            for (final state in AgentWork.values) AgentWorkChip(state),
            const AgentWorkChip(AgentWork.working, icon: glyph),
          ],
        ),
      ),
    );
    // One line for the work under way; a glyph for every other state, and
    // for an app that brings its own.
    expect(_lines(tester), hasLength(1));
    expect(find.byType(Icon), findsNWidgets(AgentWork.values.length));
  });

  testWidgets('the mark takes an app\'s own glyph', (tester) async {
    await tester.pumpWidget(app(const AgentMark(icon: glyph, size: 17)));
    final icon = tester.widget<Icon>(find.byType(Icon));
    expect(icon.icon, glyph);
    expect(icon.size, 17);
  });

  testWidgets('the presence chip is one button with its words', (tester) async {
    var opened = 0;
    await tester.pumpWidget(
      app(
        Align(
          child: AgentPresenceChip(
            'Claude Code, reading the open album',
            tooltip: 'What the assistant did',
            onPressed: () => opened++,
          ),
        ),
      ),
    );
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.text('Claude Code, reading the open album')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    handle.dispose();
    expect(find.byTooltip('What the assistant did'), findsOneWidget);
    await press(tester, find.byType(AgentPresenceChip));
    expect(opened, 1);
  });

  testWidgets('a long presence line is cut, not overflowed', (tester) async {
    await tester.pumpWidget(
      app(
        Align(
          child: SizedBox(
            width: 160,
            child: AgentPresenceChip(
              'Claude Code, paused, asks you, 3 queued, reading the album',
              presence: AgentPresence.paused,
              onPressed: () {},
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(AgentPresenceChip)).width, 160);
  });

  testWidgets('the dot says whether an assistant is there', (tester) async {
    await tester.pumpWidget(
      app(
        Column(
          children: [for (final p in AgentPresence.values) AgentPresenceDot(p)],
        ),
      ),
    );
    final c = pageContext(tester);
    final dots = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(AgentPresenceDot),
            matching: find.byType(Container),
          ),
        )
        .map((d) => (d.decoration! as BoxDecoration).color);
    expect(dots, [c.text3, c.warn, c.ok, c.warn]);
  });

  testWidgets('a proposal keeps its buttons beside it while there is room', (
    tester,
  ) async {
    var accepted = 0;
    Widget page(double width) => app(
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: AgentProposal(
            title: 'Claude Code suggests: join these two paragraphs',
            reason: 'The sentence runs over the page break.',
            actions: [
              Button(onPressed: () => accepted++, child: const Text('Accept')),
              Button(onPressed: () {}, child: const Text('Dismiss')),
            ],
            child: const Text('before and after'),
          ),
        ),
      ),
    );
    await tester.pumpWidget(page(760));
    final title = find.textContaining('suggests');
    expect(
      tester.getTopLeft(find.text('Accept')).dy,
      lessThan(tester.getBottomLeft(title).dy),
    );
    expect(find.text('before and after'), findsOneWidget);
    expect(find.text('The sentence runs over the page break.'), findsOneWidget);
    final c = pageContext(tester);
    expect(
      _ink(tester, 'Claude Code suggests: join these two paragraphs'),
      c.agentMark,
    );
    await press(tester, find.text('Accept'));
    expect(accepted, 1);

    // Narrow: the buttons go under the words, and nothing spills.
    await tester.pumpWidget(page(300));
    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(find.text('Accept')).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(title).dy),
    );
    expect(
      tester.getTopLeft(find.text('before and after')).dy,
      greaterThan(tester.getBottomLeft(find.text('Accept')).dy),
    );
  });

  testWidgets('a proposal with nothing to press is its words', (tester) async {
    await tester.pumpWidget(
      app(const AgentProposal(title: 'Claude Code suggests a new title')),
    );
    expect(find.byType(SideOrBelow), findsNothing);
    expect(find.byType(AgentMark), findsOneWidget);
  });

  testWidgets('an ask is announced, with what a yes means', (tester) async {
    var allowed = 0;
    await tester.pumpWidget(
      app(
        Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 320,
            child: AgentAsk(
              title: 'Claude Code asks to work on your books',
              description:
                  'It can read the open book and propose changes. '
                  'It cannot write anywhere else.',
              actions: [
                FilledButton(
                  onPressed: () => allowed++,
                  child: const Text('Allow this time'),
                ),
                Button(onPressed: () {}, child: const Text('Decline')),
              ],
              child: const Text('more'),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.byType(AgentAsk)),
      isSemantics(isLiveRegion: true),
    );
    handle.dispose();
    expect(find.textContaining('cannot write anywhere else'), findsOneWidget);
    expect(find.text('more'), findsOneWidget);
    await press(tester, find.text('Allow this time'));
    expect(allowed, 1);
    final c = pageContext(tester);
    expect(_fillAround(tester, find.text('more')), c.agentSoft);
  });

  testWidgets('nothing moves when the system asks for no motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: app(AgentTouched(active: true, child: const Text('Track 3'))),
      ),
    );
    final box = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(AgentTouched),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(box.duration, Duration.zero);
  });

  testWidgets('the working mark stands still when asked for no motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: app(const AgentMark(working: true)),
      ),
    );
    final still = _lines(tester).single;
    await tester.pump(const Duration(seconds: 1));
    expect(_lines(tester).single.shouldRepaint(still), isFalse);
  });

  testWidgets('a mark that is off stage does not run', (tester) async {
    Widget page(bool enabled) => app(
      TickerMode(enabled: enabled, child: const AgentMark(working: true)),
    );
    await tester.pumpWidget(page(false));
    final still = _lines(tester).single;
    await tester.pump(const Duration(seconds: 1));
    expect(_lines(tester).single.shouldRepaint(still), isFalse);
    await tester.pumpWidget(page(true));
    await tester.pump(const Duration(milliseconds: 130));
    expect(_lines(tester).single.shouldRepaint(still), isTrue);
  });
}
