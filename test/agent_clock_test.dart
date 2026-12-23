// What a moving mark costs: the frames it makes the window draw, and when it
// makes none.
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/agent.dart';
import 'package:paper_clay/agent_task.dart';
import 'package:paper_clay/src/agent_ink.dart';

import 'support/app.dart';

/// The frames the page asks for in [time]. Time goes on in steps of 10 ms
/// with no frame of the test's own; one is drawn only where one was asked
/// for, as a window does it.
Future<int> _frames(
  WidgetTester tester, [
  Duration time = const Duration(seconds: 4),
]) async {
  const step = Duration(milliseconds: 10);
  var frames = 0;
  for (var at = Duration.zero; at < time; at += step) {
    await tester.binding.delayed(step);
    if (!tester.binding.hasScheduledFrame) continue;
    frames++;
    await tester.pump();
  }
  return frames;
}

void _window(WidgetTester tester, AppLifecycleState state) =>
    tester.binding.handleAppLifecycleStateChanged(state);

const _atWork = Column(
  children: [
    AgentPresenceChip('Claude Code, reading', working: true),
    AgentMark(working: true, task: AgentTask.reading),
    AgentWorkRow('Reading the pages', state: AgentWork.working),
    AgentTouched(
      active: true,
      working: true,
      task: AgentTask.writing,
      child: SizedBox(width: 80, height: 40),
    ),
  ],
);

void main() {
  testWidgets('a page of moving marks draws at most 13 frames a second', (
    tester,
  ) async {
    await tester.pumpWidget(app(_atWork));
    await tester.pump(const Duration(seconds: 1));
    // Four marks and two lights over words, and one clock: 100 frames in
    // these four seconds up to 0.6.0.
    final frames = await _frames(tester);
    debugPrint('Frames in 4 s with marks that move: $frames');
    expect(frames, inInclusiveRange(48, 52));
  });

  testWidgets('a round takes as long as it did', (tester) async {
    await tester.pumpWidget(app(const AgentMark(working: true)));
    // The clock still counts in 40 ms, two at a time.
    await tester.pump(inkTime * InkFigure.line.round);
    expect(InkClock.instance.tick, InkFigure.line.round);
  });

  testWidgets('nothing is drawn while the window is not the one in use', (
    tester,
  ) async {
    addTearDown(() => _window(tester, AppLifecycleState.resumed));
    await tester.pumpWidget(app(_atWork));
    await tester.pump(const Duration(seconds: 1));
    final clock = InkClock.instance;

    // Another window has the focus.
    _window(tester, AppLifecycleState.inactive);
    await tester.pump();
    final at = clock.tick;
    expect(await _frames(tester), 0);
    expect(clock.tick, at);
    // The marks stay as they were last drawn, and the words stay.
    expect(find.text('Reading the pages'), findsOneWidget);
    expect(find.text('Working'), findsOneWidget);

    // A change is still shown, and does not start them.
    await tester.pumpWidget(
      app(const AgentWorkRow('Building', state: AgentWork.working)),
    );
    expect(find.text('Building'), findsOneWidget);
    expect(await _frames(tester), 0);

    // Minimised: not even the clock runs, which it did up to 0.6.0.
    _window(tester, AppLifecycleState.hidden);
    final hidden = clock.tick;
    expect(await _frames(tester), 0);
    expect(clock.tick, hidden);

    // Back: they go on where they were.
    _window(tester, AppLifecycleState.inactive);
    _window(tester, AppLifecycleState.resumed);
    await tester.pump();
    expect(await _frames(tester), inInclusiveRange(48, 52));
    expect(clock.tick, greaterThan(hidden));
  });

  testWidgets('a mark that comes while another window is in use waits', (
    tester,
  ) async {
    addTearDown(() => _window(tester, AppLifecycleState.resumed));
    _window(tester, AppLifecycleState.inactive);
    await tester.pumpWidget(app(const AgentMark(working: true)));
    await tester.pump(const Duration(seconds: 1));
    expect(await _frames(tester), 0);
    _window(tester, AppLifecycleState.resumed);
    await tester.pump();
    expect(await _frames(tester), greaterThan(0));
  });

  testWidgets('no frame is asked for where no motion is wanted', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: app(_atWork),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(await _frames(tester), 0);
  });
}
