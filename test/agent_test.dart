import 'dart:ui' as ui;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/agent.dart';
import 'package:paper_clay/agent_task.dart';
import 'package:paper_clay/paper_clay.dart';
import 'package:paper_clay/src/agent_ink.dart';

import 'support/app.dart';

/// The contrast of [ink] on [fill], as WCAG counts it.
double _contrast(Color ink, Color fill) {
  final a = ink.computeLuminance(), b = fill.computeLuminance();
  final (light, dark) = a > b ? (a, b) : (b, a);
  return (light + .05) / (dark + .05);
}

BoxDecoration _boxAround(WidgetTester tester, Finder inside) =>
    tester
            .widget<Container>(
              find.ancestor(of: inside, matching: find.byType(Container)).first,
            )
            .decoration!
        as BoxDecoration;

Color? _ink(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

/// The drawings on the page, as they are painted now.
List<InkPainter> _lines(WidgetTester tester) => [
  for (final paint in tester.widgetList<CustomPaint>(
    find.descendant(
      of: find.byType(InkMark),
      matching: find.byType(CustomPaint),
    ),
  ))
    paint.painter! as InkPainter,
];

/// The work that passes over touched content, if any does.
List<InkPassPainter> _passes(WidgetTester tester) => [
  for (final paint in tester.widgetList<CustomPaint>(find.byType(CustomPaint)))
    if (paint.painter case final InkPassPainter painter) painter,
];

/// One moment of [painter], as bytes.
Future<Uint8List> _drawn(CustomPainter painter, Size size) async {
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), size);
  final image = await recorder.endRecording().toImage(
    size.width.ceil(),
    size.height.ceil(),
  );
  final bytes = (await image.toByteData())!.buffer.asUint8List();
  image.dispose();
  return bytes;
}

/// How much ink is on a picture: the sum of what covers it.
int _amount(Uint8List rgba) {
  var sum = 0;
  for (var i = 3; i < rgba.length; i += 4) {
    sum += rgba[i];
  }
  return sum;
}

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
    testWidgets('a state is gold, or its owner\'s clay (${brightness.name})', (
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
        AgentWork.waiting: (c.card, c.accent),
        AgentWork.refused: (c.badSoft, c.bad),
        AgentWork.failed: (c.badSoft, c.bad),
        AgentWork.ended: (c.subtle, c.text2),
      };
      for (final MapEntry(key: state, value: (fill, ink)) in expected.entries) {
        expect(_ink(tester, state.label), ink, reason: state.name);
        final pill = _boxAround(tester, find.text(state.label));
        expect(pill.color, fill, reason: state.name);
        // Not by colour alone: what waits is the only one with an edge.
        expect(
          pill.border,
          state == AgentWork.waiting ? isNotNull : isNull,
          reason: state.name,
        );
      }
      // The edge takes no room of its own: every pill is as tall as the next.
      expect({
        for (final chip in find.byType(AgentWorkChip).evaluate())
          chip.size!.height,
      }, hasLength(1));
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
      // Under the light that goes over them, words are in the gold itself, on
      // the plain surface. And what waits is written in clay on paper.
      for (final under in [c.chrome, c.pageFill, c.card]) {
        expect(_contrast(c.agentMark, under), greaterThan(4.5));
      }
      expect(_contrast(c.accent, c.card), greaterThan(4.5));
      expect(_contrast(c.onAccent, c.accent), greaterThan(4.5));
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

  testWidgets('text with margins of its own loses only the bar', (
    tester,
  ) async {
    const text = SizedBox(key: ValueKey('text'), height: 40);
    Future<double> width(Widget touched) async {
      await tester.pumpWidget(
        app(
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 300, child: touched),
          ),
        ),
      );
      return tester.getSize(find.byKey(const ValueKey('text'))).width;
    }

    expect(await width(const AgentTouched(active: false, child: text)), 277);
    for (final active in [false, true]) {
      expect(
        await width(
          AgentTouched(active: active, padding: EdgeInsets.zero, child: text),
        ),
        297,
      );
    }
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

  testWidgets('work on touched content shows by its kind, and moves nothing', (
    tester,
  ) async {
    Widget page({
      bool working = true,
      AgentTask? task,
      double? progress,
      bool waiting = false,
      bool still = false,
    }) => MediaQuery(
      data: MediaQueryData(disableAnimations: still),
      child: app(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 300,
            child: AgentTouched(
              active: true,
              working: working,
              task: task,
              progress: progress,
              waiting: waiting,
              child: const Text('Track 3'),
            ),
          ),
        ),
      ),
    );
    BoxDecoration box() =>
        tester
                .widget<AnimatedContainer>(
                  find.descendant(
                    of: find.byType(AgentTouched),
                    matching: find.byType(AnimatedContainer),
                  ),
                )
                .decoration!
            as BoxDecoration;
    await tester.pumpWidget(page(working: false));
    final place = tester.getRect(find.text('Track 3'));
    final c = pageContext(tester);
    expect(_passes(tester), isEmpty);
    expect(box().color, c.agentSoft);

    for (final (task, pass) in [
      (null, InkPass.read),
      (AgentTask.reading, InkPass.read),
      (AgentTask.checking, InkPass.read),
      (AgentTask.looking, InkPass.look),
      (AgentTask.writing, InkPass.write),
      (AgentTask.arranging, InkPass.write),
    ]) {
      await tester.pumpWidget(page(task: task));
      expect(_passes(tester).single.pass, pass, reason: '$task');
      expect(_passes(tester).single.clock, isNotNull);
      expect(tester.getRect(find.text('Track 3')), place);
      // Reading changes nothing: a light on a faint wash, and no more.
      final reads = pass == InkPass.read;
      expect(find.byType(AgentMark), reads ? findsNothing : findsOneWidget);
      expect(box().color!.a < c.agentSoft.a, reads, reason: '$task');
      // It comes to rest for a test that waits, as the mark does.
      await tester.pumpAndSettle();
    }

    // How far it is, where that is known, in place of the light.
    await tester.pumpWidget(page(task: AgentTask.listening, progress: .4));
    expect(_passes(tester).single.progress, .4);
    expect(_passes(tester).single.clock, isNull);

    // A question about it: clay, and nothing goes over it.
    await tester.pumpWidget(page(waiting: true));
    await tester.pumpAndSettle();
    expect(_passes(tester), isEmpty);
    expect(box().color, c.accentSoft);
    expect((box().border! as Border).left.color, c.accent);

    // No motion asked for: the mark and the bar say it, still.
    for (final task in [AgentTask.writing, AgentTask.reading]) {
      await tester.pumpWidget(page(task: task, still: true));
      expect(_passes(tester), isEmpty);
      expect(find.byType(AgentMark), findsOneWidget);
    }
  });

  for (final brightness in Brightness.values) {
    testWidgets('a mark on a picture can be seen (${brightness.name})', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const AgentTag('Looks at this', compact: true, solid: true),
          brightness: brightness,
        ),
      );
      final disc = _boxAround(tester, find.byType(AgentMark)).color!;
      expect(disc.a, 1);
      final ink = pageContext(tester).agentMark;
      expect(_contrast(ink, disc), greaterThan(3));
    });
  }

  testWidgets('a picture is left as it is, with a light round it', (
    tester,
  ) async {
    const words = 'The assistant is looking at this';
    var pressed = 0;
    Widget page({
      bool active = true,
      bool working = true,
      bool waiting = false,
      String? label,
      bool still = false,
    }) => MediaQuery(
      data: MediaQueryData(disableAnimations: still),
      child: app(
        Center(
          child: SizedBox(
            width: 300,
            height: 200,
            child: AgentTouched(
              active: active,
              working: working,
              task: AgentTask.looking,
              waiting: waiting,
              label: label,
              picture: true,
              child: GestureDetector(
                onTap: () => pressed++,
                child: const ColoredBox(
                  key: ValueKey('scan'),
                  color: Color(0xffffffff),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Color line() {
      final box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(AnimatedOpacity),
          matching: find.byType(DecoratedBox),
        ),
      );
      return ((box.decoration as BoxDecoration).border! as Border).top.color;
    }

    await tester.pumpWidget(page(active: false));
    final scan = find.byKey(const ValueKey('scan'));
    final place = tester.getRect(scan);
    expect(place.size, const Size(300, 200));
    expect(_passes(tester), isEmpty);
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
      0,
    );

    await tester.pumpWidget(page());
    final c = pageContext(tester);
    expect(tester.getRect(scan), place);
    expect(_passes(tester).single.pass, InkPass.look);
    expect(line(), c.agentMark);
    // A part of a page has no mark of its own.
    expect(find.byType(AgentTag), findsNothing);
    // What is under it can still be pressed, up to its edge.
    await tester.tapAt(place.topLeft + const Offset(3, 3));
    expect(pressed, 1);
    await tester.pumpAndSettle();

    await tester.pumpWidget(page(label: words));
    expect(tester.widget<AgentTag>(find.byType(AgentTag)).working, isTrue);
    expect(_boxAround(tester, find.byType(AgentMark)).color!.a, 1);
    expect(tester.getRect(scan), place);
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel(words), findsOneWidget);
    handle.dispose();

    // It was here: the line stays for as long as the app wants it to.
    await tester.pumpWidget(page(working: false));
    expect(_passes(tester), isEmpty);
    expect(line(), c.agentMark);
    await tester.pumpWidget(page(waiting: true));
    expect(_passes(tester), isEmpty);
    expect(line(), c.accent);
    await tester.pumpWidget(page(still: true));
    expect(_passes(tester), isEmpty);
    expect(line(), c.agentMark);
  });

  testWidgets('a card is left as it is, with its own edge gone over', (
    tester,
  ) async {
    const words = 'The assistant is listening to this';
    var pressed = 0;
    Widget page({
      bool active = true,
      bool working = false,
      AgentTask? task,
      double? progress,
      bool waiting = false,
      bool still = false,
    }) => MediaQuery(
      data: MediaQueryData(disableAnimations: still),
      child: app(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 300,
            height: 120,
            child: AgentTouched(
              active: active,
              working: working,
              task: task,
              progress: progress,
              waiting: waiting,
              label: words,
              corners: Metrics.cardRadius,
              child: GestureDetector(
                onTap: () => pressed++,
                child: const ColoredBox(
                  key: ValueKey('card'),
                  color: Color(0xffffffff),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    InkEdgePainter edge() =>
        tester
                .widget<CustomPaint>(
                  find.descendant(
                    of: find.byType(AnimatedOpacity),
                    matching: find.byType(CustomPaint),
                  ),
                )
                .painter!
            as InkEdgePainter;
    AgentMark mark() => tester.widget<AgentMark>(find.byType(AgentMark));

    await tester.pumpWidget(page(active: false));
    final card = find.byKey(const ValueKey('card'));
    final place = tester.getRect(card);
    // The card keeps the whole width: no room is taken for a bar or a mark.
    expect(place.size, const Size(300, 120));
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
      0,
    );
    expect(find.byType(AgentMark), findsNothing);

    // It was here: the whole line in full ink, and the mark, still.
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    final c = pageContext(tester);
    expect(tester.getRect(card), place);
    expect(edge().color, c.agentMark);
    expect(edge().corners, Metrics.cardRadius);
    expect(edge().works, isFalse);
    expect(edge().clock, isNull);
    expect(mark().working, isFalse);
    // No wash behind it, no bar beside it, and nothing passes under it.
    expect(
      find.descendant(
        of: find.byType(AgentTouched),
        matching: find.byType(AnimatedContainer),
      ),
      findsNothing,
    );
    expect(_passes(tester), isEmpty);
    // What is under the line can still be pressed, up to its edge.
    await tester.tapAt(place.topLeft + const Offset(3, 3));
    expect(pressed, 1);
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel(words), findsOneWidget);
    handle.dispose();

    // At work: the line is faint, and the work shows on it by its kind.
    for (final (task, pass) in [
      (AgentTask.reading, InkPass.read),
      (AgentTask.looking, InkPass.look),
      (AgentTask.writing, InkPass.write),
    ]) {
      await tester.pumpWidget(page(working: true, task: task));
      expect(edge().works, isTrue, reason: '$task');
      expect(edge().pass, pass);
      expect(edge().clock, isNotNull);
      expect(tester.getRect(card), place);
      // One thing moves at a time: a light says enough, and beside a line
      // that is written the mark stands still.
      if (pass == InkPass.read) {
        expect(find.byType(AgentMark), findsNothing);
      } else {
        expect(mark().working, isFalse);
      }
      await tester.pumpAndSettle();
    }

    // How far it is: the foot of the line, and now the mark moves.
    await tester.pumpWidget(
      page(working: true, task: AgentTask.listening, progress: .4),
    );
    expect(edge().progress, .4);
    expect(edge().works, isTrue);
    expect(edge().clock, isNull);
    expect(mark().working, isTrue);
    expect(mark().task, AgentTask.listening);
    await tester.pumpAndSettle();

    // A question about it: clay, whole and still.
    await tester.pumpWidget(page(waiting: true, working: true));
    expect(edge().color, c.accent);
    expect(edge().works, isFalse);
    expect(mark().waiting, isTrue);
    await tester.pumpAndSettle();

    // No motion asked for: the whole line and the mark say it.
    await tester.pumpWidget(
      page(working: true, task: AgentTask.writing, still: true),
    );
    expect(edge().works, isFalse);
    expect(edge().clock, isNull);
    expect(find.byType(AgentMark), findsOneWidget);
  });

  testWidgets('running text keeps its corner free, and still has the line', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 300,
            child: AgentTouched(
              active: true,
              label: 'The assistant suggests a change here',
              corners: Metrics.cardRadius,
              cornerMark: false,
              child: Text('A first line that runs to the end of its measure'),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(AgentMark), findsNothing);
    expect(
      tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .where((paint) => paint.painter is InkEdgePainter),
      hasLength(1),
    );
    // A screen reader is still told.
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel(RegExp('suggests a change')), findsOneWidget);
    handle.dispose();
  });

  test(
    'the line on a card keeps to its edge, and its foot says how far',
    () async {
      const size = Size(200, 100);
      const ink = Color(0xffe3b657);
      InkEdgePainter line({bool works = false, double? progress}) =>
          InkEdgePainter(
            InkPass.read,
            ink,
            corners: Metrics.cardRadius,
            works: works,
            progress: progress,
          );
      int at(Uint8List rgba, int x, int y) =>
          rgba[(y * size.width.ceil() + x) * 4 + 3];

      final whole = await _drawn(line(), size);
      // On the edge, and nowhere else: not in the middle of the card, and not
      // in the corner the card itself leaves free.
      expect(at(whole, 100, 1), greaterThan(128));
      expect(at(whole, 1, 50), greaterThan(128));
      expect(at(whole, 100, 50), 0);
      expect(at(whole, 100, 8), 0);
      expect(at(whole, 0, 0), 0);
      // The card's own hairline is left to the card.
      expect(at(whole, 100, 0), 0);

      // While something says more, the line is faint.
      final started = await _drawn(line(works: true, progress: 0), size);
      expect(_amount(started), lessThan(_amount(whole) * .6));
      // The foot goes from the left as far as the work is.
      final part = await _drawn(line(works: true, progress: .5), size);
      final most = await _drawn(line(works: true, progress: 1), size);
      expect(_amount(part), greaterThan(_amount(started)));
      expect(_amount(most), greaterThan(_amount(part)));
      expect(at(part, 50, 98), greaterThan(at(part, 150, 98)));
      expect(at(most, 150, 98), greaterThan(at(part, 150, 98)));
      // The top stays faint: only the foot fills.
      expect(at(most, 100, 1), at(started, 100, 1));

      // Too small to have an edge: nothing is drawn, and nothing goes wrong.
      expect(_amount(await _drawn(line(), const Size(4, 4))), 0);
    },
  );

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
    // The mark is drawn, not a glyph from the font.
    expect(find.byType(Icon), findsNothing);
    final marks = tester.widgetList<AgentMark>(find.byType(AgentMark));
    expect(marks.map((m) => m.problem), [false, false, true]);
    expect(_lines(tester).map((l) => l.color), [
      c.agentMark,
      c.agentMark,
      c.bad,
    ]);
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
    // One whole round of writing: every second drawing of it is drawn.
    for (var i = 0; i < InkFigure.line.round; i++) {
      await tester.pump(inkTime);
      expect(_lines(tester).single, same(moving));
    }
    moving.removeListener(drawn);
    expect(drawings, InkFigure.line.round ~/ 2);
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
    // A drawing for the work under way and one for what waits; a glyph for
    // every other state, and for an app that brings its own.
    expect(_lines(tester).map((l) => l.figure), [
      InkFigure.line,
      InkFigure.asking,
    ]);
    expect(find.byType(Icon), findsNWidgets(AgentWork.values.length - 1));
    // What waits has knocked. From then on only the work moves.
    await tester.pump(inkTime * InkFigure.asking.round * InkKnock.times);
    await tester.pump();
    expect(_lines(tester).map((l) => l.clock != null), [true, false]);
  });

  test('every kind of work has words and a drawing of its own', () {
    const kinds = AgentTask.values;
    expect({for (final t in kinds) t.label}, hasLength(kinds.length));
    expect({for (final t in kinds) InkFigure.of(t)}, hasLength(kinds.length));
  });

  testWidgets('no two drawings look alike, and none is ever empty', (
    tester,
  ) async {
    const size = Size.square(48);
    const ink = Color(0xff000000);
    final clock = InkClock.instance;
    addTearDown(() => clock.tick = 0);
    await tester.runAsync(() async {
      final still = <InkFigure, Uint8List>{
        for (final f in InkFigure.values)
          f: await _drawn(InkPainter(f, ink), size),
      };
      for (final a in InkFigure.values) {
        for (final b in InkFigure.values) {
          if (a.index >= b.index) continue;
          expect(listEquals(still[a], still[b]), isFalse, reason: '$a, $b');
        }
      }
      for (final f in InkFigure.values) {
        if (f.round == 1) continue;
        // Eight moments of a round. The quiet subject is always there, at a
        // quarter of the ink or more, so the shape can be seen.
        for (var i = 0; i < 8; i++) {
          clock.tick = f.round * i ~/ 8;
          final moment = await _drawn(InkPainter(f, ink, clock: clock), size);
          expect(
            _amount(moment),
            greaterThan(_amount(still[f]!) * .25),
            reason: '$f at $i of 8',
          );
        }
      }
    });
  });

  testWidgets('what waits for its owner knocks, and is then still', (
    tester,
  ) async {
    await tester.pumpWidget(app(const Center(child: AgentMark(waiting: true))));
    final c = pageContext(tester);
    expect(_lines(tester).single.figure, InkFigure.asking);
    expect(_lines(tester).single.color, c.accent);
    expect(_lines(tester).single.clock, isNotNull);
    await tester.pump(inkTime * InkFigure.asking.round * InkKnock.times);
    await tester.pump();
    expect(_lines(tester).single.clock, isNull);
    await tester.pump(const Duration(minutes: 1));
    expect(_lines(tester).single.clock, isNull);
  });

  testWidgets('a tag tells asking, on hold and conflict apart', (tester) async {
    await tester.pumpWidget(
      app(
        const Column(
          children: [
            AgentTag('Reads it', compact: true, task: AgentTask.reading),
            AgentTag('Asks you', compact: true, waiting: true),
            AgentTag('On hold', compact: true, held: true),
            AgentTag('Conflict', compact: true, problem: true, waiting: true),
            AgentTag('Asks you too', waiting: true),
          ],
        ),
      ),
    );
    final c = pageContext(tester);
    expect(_lines(tester).map((l) => (l.figure, l.color)), [
      (InkFigure.reading, c.agentMark),
      (InkFigure.asking, c.accent),
      (InkFigure.paused, c.agentMark),
      // A conflict comes before a question about it.
      (InkFigure.line, c.bad),
      (InkFigure.asking, c.accent),
    ]);
    expect(_ink(tester, 'Asks you too'), c.accent);
    for (final words in ['Reads it', 'Asks you', 'On hold', 'Conflict']) {
      expect(tester.getSize(find.byTooltip(words)), const Size(20, 20));
    }
  });

  testWidgets('a light goes over the words of the work under way', (
    tester,
  ) async {
    Widget page(AgentWork state) => app(
      Align(
        alignment: Alignment.topLeft,
        child: AgentWorkRow('Reading the track titles', state: state),
      ),
    );
    Finder over() => find.descendant(
      of: find.byType(InkGleam),
      matching: find.byType(RepaintBoundary),
    );
    Future<Uint8List> words() async {
      final box = tester.renderObject<RenderRepaintBoundary>(over());
      return (await tester.runAsync(() async {
        final image = await box.toImage();
        final bytes = await image.toByteData();
        image.dispose();
        return bytes!.buffer.asUint8List();
      }))!;
    }

    await tester.pumpWidget(page(AgentWork.done));
    final place = tester.getRect(find.text('Reading the track titles'));
    expect(over(), findsNothing);

    await tester.pumpWidget(page(AgentWork.working));
    // It moves nothing, and no widget is built for it.
    expect(tester.getRect(find.text('Reading the track titles')), place);
    // Letters can reach a pixel past their line, and are not cut off there.
    expect(
      tester.renderObject(over()),
      paints..something(
        (method, arguments) =>
            method == #saveLayer &&
            (arguments.first as Rect).height > place.height + 2,
      ),
    );
    final first = tester.widget(find.text('Reading the track titles'));
    final before = await words();
    await tester.pump(const Duration(milliseconds: 800));
    expect(listEquals(await words(), before), isFalse);
    expect(tester.widget(find.text('Reading the track titles')), same(first));

    await tester.pumpWidget(page(AgentWork.waiting));
    expect(over(), findsNothing);
  });

  testWidgets('finished work of a kind keeps the drawing of it', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const Column(
          children: [
            AgentWorkRow('Read the album', task: AgentTask.reading),
            AgentWorkRow('Looked at the cover', task: AgentTask.looking),
            AgentWorkRow('Did something'),
          ],
        ),
      ),
    );
    expect(_lines(tester).map((l) => l.figure), [
      InkFigure.reading,
      InkFigure.looking,
    ]);
    expect(_lines(tester).map((l) => l.clock), [null, null]);
    expect(find.byType(Icon), findsOneWidget);
    // Glyph or drawing, the words start at one place.
    expect({
      for (final words in ['Read the album', 'Did something'])
        tester.getTopLeft(find.text(words)).dx,
    }, hasLength(1));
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
    expect(dots, [c.text3, c.accent, c.ok, c.warn]);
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
    // A card of plain paper, under the clay bubble.
    final card = _boxAround(tester, find.text('more'));
    expect(card.color, c.card);
    expect((card.border! as Border).top.color, c.stroke);
    expect(_lines(tester).single.figure, InkFigure.asking);
    expect(_lines(tester).single.color, c.accent);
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

    // So does what waits, and no light goes over the words.
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: app(
          const Column(
            children: [
              AgentMark(waiting: true),
              AgentWorkRow('Reading', state: AgentWork.working),
              AgentPresenceChip('Claude Code, reading', working: true),
            ],
          ),
        ),
      ),
    );
    expect(_lines(tester).map((l) => l.clock).nonNulls, isEmpty);
    expect(
      find.descendant(
        of: find.byType(InkGleam),
        matching: find.byType(RepaintBoundary),
      ),
      findsNothing,
    );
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
