// What an assistant is on, and what waits for its owner: two answers, each in
// a place of its own.
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/agent.dart';
import 'package:paper_clay/agent_now.dart';
import 'package:paper_clay/agent_task.dart';
import 'package:paper_clay/paper_clay.dart';
import 'package:paper_clay/src/agent_ink.dart';

import 'support/app.dart';

/// The foot of a sidebar: [now] stands on the bottom, over one more row.
Widget _foot(AgentNow now, {bool still = false, double width = 256}) =>
    MediaQuery(
      data: MediaQueryData(disableAnimations: still),
      child: app(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            height: 560,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Expanded(child: SizedBox()),
                now,
                SideRow('Settings', icon: glyph, onPressed: () {}),
              ],
            ),
          ),
        ),
      ),
    );

/// The drawing on the assistant's own line, once another has given way.
InkPainter _drawing(WidgetTester tester) =>
    tester
            .widgetList<CustomPaint>(
              find.descendant(
                of: find.byType(InkMark),
                matching: find.byType(CustomPaint),
              ),
            )
            .last
            .painter!
        as InkPainter;

Finder get _light => find.descendant(
  of: find.byType(InkGleam),
  matching: find.byType(RepaintBoundary),
);

void main() {
  testWidgets('at rest it says who is there, and nothing more', (tester) async {
    for (final (presence, note, height) in [
      (AgentPresence.off, null, 34.0),
      (AgentPresence.asking, 'Asks to connect', 50.0),
      (AgentPresence.connected, 'Connected', 50.0),
      (AgentPresence.paused, 'Paused', 50.0),
    ]) {
      await tester.pumpWidget(_foot(AgentNow('Someone', presence: presence)));
      await tester.pumpAndSettle();
      expect(find.text('Someone'), findsOneWidget);
      expect(find.byType(Text), findsNWidgets(note == null ? 2 : 3));
      if (note != null) expect(find.text(note), findsOneWidget);
      expect(tester.getSize(find.byType(AgentNow)).height, height);
      expect(
        tester.widget<AgentPresenceDot>(find.byType(AgentPresenceDot)).presence,
        presence,
      );
      expect(_drawing(tester).clock, isNull, reason: 'nothing moves at rest');
      expect(_light, findsNothing);
    }
    // The app's own words for it, where it has better ones.
    await tester.pumpWidget(
      _foot(const AgentNow('Someone', note: '3 changes on hold')),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 changes on hold'), findsOneWidget);
    expect(find.text('Connected'), findsNothing);
  });

  testWidgets('at work it says what, and on what', (tester) async {
    await tester.pumpWidget(_foot(const AgentNow('Someone')));
    await tester.pumpAndSettle();
    final rest = tester.getRect(find.byType(AgentNow));

    await tester.pumpWidget(
      _foot(
        const AgentNow(
          'Someone',
          doing: 'Reading the track titles',
          on: 'Kind of Blue',
          task: AgentTask.reading,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Reading the track titles'), findsOneWidget);
    expect(find.text('Kind of Blue · Someone'), findsOneWidget);
    expect(_drawing(tester).figure, InkFigure.reading);
    expect(_drawing(tester).clock, isNotNull);
    expect(_light, findsOneWidget);
    expect(find.byType(AgentPresenceDot), findsNothing);
    // The sidebar does not move with each request.
    expect(tester.getRect(find.byType(AgentNow)), rest);
  });

  testWidgets('each piece of work stays long enough to be read', (
    tester,
  ) async {
    Widget doing(String? what, [AgentTask task = AgentTask.reading]) =>
        _foot(AgentNow('Someone', doing: what, task: task));
    await tester.pumpWidget(doing('Reading the tags'));
    await tester.pump(const Duration(milliseconds: 100));
    // Two more within the tenth of a second: the first still stands.
    await tester.pumpWidget(doing('Checking the draft', AgentTask.checking));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(doing('Proposing titles', AgentTask.writing));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Reading the tags'), findsOneWidget);
    expect(find.text('Proposing titles'), findsNothing);
    // Then what is true by then, and not what was over long ago.
    await tester.pump(AgentNow.dwell);
    await tester.pumpAndSettle();
    expect(find.text('Reading the tags'), findsNothing);
    expect(find.text('Checking the draft'), findsNothing);
    expect(find.text('Proposing titles'), findsOneWidget);
    expect(_drawing(tester).figure, InkFigure.writing);

    // Work that is over is over: at rest again, after its time.
    await tester.pump(AgentNow.dwell);
    await tester.pumpWidget(doing(null));
    await tester.pumpAndSettle();
    expect(find.text('Proposing titles'), findsNothing);
    expect(find.text('Connected'), findsOneWidget);
    // And work that begins after a rest shows at once.
    await tester.pumpWidget(doing('Reading the tags'));
    await tester.pump();
    expect(find.text('Reading the tags'), findsOneWidget);
  });

  testWidgets('what waits is listed by name, what cannot wait first', (
    tester,
  ) async {
    final went = <String>[];
    AgentNeed need(String title, {bool blocking = false, int? count}) =>
        AgentNeed(
          title,
          blocking: blocking,
          count: count,
          onPressed: () => went.add(title),
        );
    await tester.pumpWidget(_foot(const AgentNow('Someone')));
    await tester.pumpAndSettle();
    expect(find.text('Waiting for you'), findsNothing);
    final own = tester.getRect(find.text('Someone'));

    await tester.pumpWidget(
      _foot(
        AgentNow(
          'Someone',
          needs: [
            need('Drafts to approve', count: 3),
            need('Asks about Blue Train', blocking: true),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Waiting for you'), findsOneWidget);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Waiting for you'), lessThan(top('Asks about Blue Train')));
    expect(top('Asks about Blue Train'), lessThan(top('Drafts to approve')));
    expect(find.widgetWithText(CountBadge, '3'), findsOneWidget);
    // It comes up over the assistant's own line, which stays where it is.
    expect(top('Drafts to approve'), lessThan(own.top));
    expect(tester.getRect(find.text('Someone')), own);

    await press(tester, find.text('Drafts to approve'));
    await press(tester, find.text('Asks about Blue Train'));
    expect(went, ['Drafts to approve', 'Asks about Blue Train']);
  });

  testWidgets('a long list is cut, and the rest counted', (tester) async {
    var opened = 0;
    Widget page(int count) => _foot(
      AgentNow(
        'Someone',
        onPressed: () => opened++,
        needs: [for (var i = 0; i < count; i++) AgentNeed('Thing $i')],
      ),
    );
    await tester.pumpWidget(page(3));
    await tester.pumpAndSettle();
    expect(find.text('Thing 2'), findsOneWidget);
    expect(find.textContaining('more'), findsNothing);
    await tester.pumpWidget(page(4));
    await tester.pumpAndSettle();
    expect(find.text('Thing 3'), findsNothing);
    expect(find.text('And one more'), findsOneWidget);
    await tester.pumpWidget(page(9));
    await tester.pumpAndSettle();
    expect(find.text('And 6 more'), findsOneWidget);
    await press(tester, find.text('And 6 more'));
    expect(opened, 1);
  });

  testWidgets('what cannot wait is a paper card that knocks and rests', (
    tester,
  ) async {
    const asks = AgentNeed(
      'Asks about Blue Train',
      detail: '2 questions about your print',
      blocking: true,
      onPressed: _nothing,
    );
    await tester.pumpWidget(app(const Column(children: [AgentNeedRow(asks)])));
    final c = pageContext(tester);
    final card =
        tester
                .widget<AnimatedContainer>(
                  find.descendant(
                    of: find.byType(AgentNeedRow),
                    matching: find.byType(AnimatedContainer),
                  ),
                )
                .decoration!
            as BoxDecoration;
    expect(card.color, c.card);
    expect((card.border! as Border).top.color, c.stroke);
    expect(find.text('2 questions about your print'), findsOneWidget);
    expect(_drawing(tester).figure, InkFigure.asking);
    expect(_drawing(tester).color, c.accent);
    expect(_drawing(tester).clock, isNotNull);
    await tester.pump(inkTime * InkFigure.asking.round * InkKnock.times);
    await tester.pump();
    expect(_drawing(tester).clock, isNull);

    // Said when it comes, as one stop with one press.
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.text('Asks about Blue Train')),
      isSemantics(
        isButton: true,
        hasTapAction: true,
        isLiveRegion: true,
        label: 'Asks about Blue Train\n2 questions about your print',
      ),
    );
    handle.dispose();
  });

  testWidgets('what only waits to be looked at is a quiet row', (tester) async {
    await tester.pumpWidget(
      app(
        const Column(
          children: [
            AgentNeedRow(
              AgentNeed('Drafts to approve', count: 3, onPressed: _nothing),
            ),
          ],
        ),
      ),
    );
    expect(find.byType(InkMark), findsNothing);
    final c = pageContext(tester);
    expect(tester.widget<Dot>(find.byType(Dot)).color, c.accent);
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.text('Drafts to approve')),
      isSemantics(isButton: true, isLiveRegion: false),
    );
    handle.dispose();
  });

  testWidgets('how far the work is is drawn, and said', (tester) async {
    Widget page(String doing) => _foot(
      AgentNow(
        'Someone',
        doing: doing,
        on: 'Blue Train',
        task: AgentTask.listening,
        progress: .43,
        onPressed: _nothing,
      ),
    );
    InkPassPainter? line() => [
      for (final paint in tester.widgetList<CustomPaint>(
        find.byType(CustomPaint),
      ))
        if (paint.painter case final InkPassPainter painter) painter,
    ].firstOrNull;
    await tester.pumpWidget(page('Listening to track 3 of 9'));
    await tester.pumpAndSettle();
    expect(line()!.progress, closeTo(.43, .001));
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.text('Listening to track 3 of 9')),
      isSemantics(isButton: true, value: '43%'),
    );
    handle.dispose();
    // The next piece has begun but the words are still of the last one: how
    // far the new one is does not belong under them.
    await tester.pump(AgentNow.dwell);
    await tester.pumpWidget(page('Listening to track 4 of 9'));
    await tester.pumpWidget(page('Listening to track 5 of 9'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Listening to track 5 of 9'), findsNothing);
    expect(line(), isNull);
  });

  testWidgets('a press opens what the app keeps behind it', (tester) async {
    var opened = 0;
    await tester.pumpWidget(
      _foot(
        AgentNow(
          'Someone',
          doing: 'Reading the tags',
          tooltip: 'What the assistant did',
          onPressed: () => opened++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('What the assistant did'), findsOneWidget);
    await press(tester, find.text('Reading the tags'));
    expect(opened, 1);
  });

  testWidgets('nothing moves when the system asks for no motion', (
    tester,
  ) async {
    Widget page(String doing, {List<AgentNeed> needs = const []}) =>
        _foot(AgentNow('Someone', doing: doing, needs: needs), still: true);
    await tester.pumpWidget(page('Reading the tags'));
    expect(_drawing(tester).clock, isNull);
    expect(_light, findsNothing);
    await tester.pump(AgentNow.dwell);
    await tester.pumpWidget(
      page(
        'Proposing titles',
        needs: const [AgentNeed('Asks you', blocking: true)],
      ),
    );
    await tester.pump();
    // The new words are there at once, and the old ones gone.
    expect(find.text('Proposing titles'), findsOneWidget);
    expect(find.text('Reading the tags'), findsNothing);
    final marks = tester.widgetList<CustomPaint>(
      find.descendant(
        of: find.byType(InkMark),
        matching: find.byType(CustomPaint),
      ),
    );
    expect(marks.map((m) => (m.painter! as InkPainter).clock).nonNulls, [
      // Nothing.
    ]);
  });

  testWidgets('long words are cut and nothing spills', (tester) async {
    await tester.pumpWidget(
      _foot(
        width: 180,
        AgentNow(
          'An assistant with a very long name of its own',
          doing: 'Arranging the works and their movements in order',
          on: 'The complete string quartets, in ten volumes',
          progress: .5,
          onPressed: _nothing,
          needs: const [
            AgentNeed(
              'Asks about the complete string quartets, in ten volumes',
              detail: 'It needs the label and the year of this edition',
              blocking: true,
              onPressed: _nothing,
            ),
            AgentNeed(
              'Drafts of albums that are ready to be approved',
              count: 128,
              onPressed: _nothing,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(AgentNow)).width, 180);
  });
}

void _nothing() {}
