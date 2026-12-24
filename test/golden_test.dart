// Pictures of the main kit pieces, in both themes, so that a change of look
// is seen in review and never arrives by accident.
//
// What they hold and what they do not:
//
// - Text is set in the test font (every glyph a box), because the fonts the
//   theme names (Segoe UI Variable, Georgia) are on Windows only and CI runs
//   on Linux. So these pictures hold colour, spacing, size, radius, stroke
//   and shadow. They do not hold the shapes of letters.
// - Icons are real: the package's own Phosphor font is loaded.
// - Two machines do not round an anti-aliased edge or a blurred shadow to
//   the same last bit, so a picture passes when at most [_tolerance] of its
//   pixels differ. A real change of look moves far more than that. The
//   pictures here were made on Windows with Flutter 3.47.5.
//
// After a change of look that is meant:
//
//     flutter test --update-goldens test/golden_test.dart
//
// and look at the pictures in `test/goldens/` before committing them.
import 'dart:io';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/agent.dart';
import 'package:paper_clay/agent_now.dart';
import 'package:paper_clay/agent_task.dart';
import 'package:paper_clay/agent_work.dart';
import 'package:paper_clay/paper_clay.dart';
import 'package:paper_clay/surfaces.dart';
import 'package:paper_clay/tokens.dart';

import 'support/app.dart';

/// The share of pixels that may differ between two machines: half of one
/// percent.
const _tolerance = .005;

class _Tolerant extends LocalFileComparator {
  _Tolerant(super.testFile);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= _tolerance) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}

const _size = Size(900, 760);

Future<void> _show(
  WidgetTester tester,
  Brightness brightness,
  Widget child,
) async {
  await windowSize(tester, _size);
  await tester.pumpWidget(app(child, brightness: brightness));
  await tester.pumpAndSettle();
}

Future<void> _matches(WidgetTester tester, String name) async {
  expect(tester.takeException(), isNull);
  await expectLater(
    find.byType(FluentApp),
    matchesGoldenFile('goldens/$name.png'),
  );
}

Widget _kitPage() => Builder(
  builder: (context) => ColoredBox(
    color: context.chrome,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSidebar(
          name: 'Imprint',
          onCollapse: () {},
          top: [
            NewRow('New album', onPressed: () {}),
            SideRow(
              'Search',
              icon: glyph,
              trailing: const Kbd('Ctrl K'),
              onPressed: () {},
            ),
            SideRow(
              'Inbox',
              icon: glyph,
              selected: true,
              trailing: const CountBadge(12),
              onPressed: () {},
            ),
            SideRow(
              'Assistant',
              leading: const AgentMark(size: 17),
              onPressed: () {},
            ),
            const SideLabel('Recent'),
            SideItem('Kind of Blue', note: 'Needs review', onPressed: () {}),
            SideItem('Blue Train', note: 'Filed', selected: true),
          ],
          foot: [SideRow('Settings', icon: glyph, onPressed: () {})],
        ),
        Expanded(
          child: ColoredBox(
            color: context.pageFill,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Albums', style: context.serif(28)),
                  Text('Twelve to look at.', style: context.bodySecondary),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: 300,
                    child: Segmented<int>(
                      items: const [(0, 'All'), (1, 'Review'), (2, 'Filed')],
                      selected: 1,
                      onChanged: (_) {},
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusChip('Neutral'),
                      StatusChip('Accent', tone: ChipTone.accent),
                      StatusChip('Filed', tone: ChipTone.ok),
                      StatusChip('Needs review', tone: ChipTone.warn),
                      StatusChip('Failed', tone: ChipTone.bad),
                      AgentTag('Added by assistant'),
                      AgentWorkChip(AgentWork.waiting),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const SectionTitle('Fans', note: 'From the firmware.'),
                  Notice(
                    title: const Text('Windows is holding the hardware back.'),
                    tone: ChipTone.warn,
                    icon: glyph,
                    action: Button(
                      onPressed: () {},
                      child: const Text('Restart as administrator'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceCard(
                          title: 'Quiet',
                          note: 'Slower fans.',
                          icon: glyph,
                          selected: true,
                          onPressed: () {},
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceCard(
                          title: 'Cool',
                          note: 'Faster fans.',
                          icon: glyph,
                          onPressed: () {},
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Panel(
                    child: Row(
                      children: [
                        Text('micro', style: context.micro),
                        const SizedBox(width: 12),
                        Text('fine', style: context.fine),
                        const SizedBox(width: 12),
                        Text('small', style: context.small),
                        const SizedBox(width: 12),
                        Text('caption', style: context.caption),
                        const SizedBox(width: 12),
                        Text(
                          'third',
                          style: context.caption.copyWith(color: context.text3),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(child: Meter(.4)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Toast('Filed 3 albums', actionLabel: 'Undo'),
                  const SizedBox(height: 8),
                  PlainError(
                    title: 'Could not save the tags',
                    help: 'The file is open in another program.',
                    details: '0x80070020',
                    onClose: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  ),
);

void _nothing() {}

/// An assistant at work, what waits for its owner, and the marks both leave
/// on a page. The moving ones are caught at one moment, the same each time:
/// a test's clock runs only as far as it is pumped.
Widget _assistantPage() => Builder(
  builder: (context) => ColoredBox(
    color: context.chrome,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 256,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AgentNow('Off', presence: AgentPresence.off),
                const AgentNow('Name', onPressed: _nothing),
                const AgentNow('Name', presence: AgentPresence.paused),
                const AgentNow(
                  'Name',
                  doing: 'Listening',
                  on: 'Album',
                  task: AgentTask.listening,
                  progress: .43,
                ),
                const AgentNow(
                  'Name',
                  doing: 'Looking',
                  on: 'Album',
                  task: AgentTask.looking,
                  needs: [
                    AgentNeed(
                      'Asks you',
                      detail: '2 questions',
                      blocking: true,
                      onPressed: _nothing,
                    ),
                    AgentNeed('Drafts', count: 3, onPressed: _nothing),
                  ],
                ),
                const SideLabel('Kinds'),
                for (final kind in AgentTask.values)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 3, 8, 3),
                    child: Row(
                      children: [
                        AgentMark(size: 20, working: true, task: kind),
                        const SizedBox(width: 10),
                        AgentMark(size: 20, task: kind),
                        const SizedBox(width: 10),
                        AgentMark(size: 14, task: kind),
                        const SizedBox(width: 10),
                        Text(kind.label, style: context.caption),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    AgentWorkChip(AgentWork.working, task: AgentTask.reading),
                    AgentWorkChip(AgentWork.done),
                    AgentWorkChip(AgentWork.waiting),
                    AgentWorkChip(AgentWork.failed),
                    AgentTag('Reads', compact: true, task: AgentTask.reading),
                    AgentTag('Asks', compact: true, waiting: true),
                    AgentTag('On hold', compact: true, held: true),
                    AgentTag('Conflict', compact: true, problem: true),
                  ],
                ),
                const SizedBox(height: 12),
                const AgentWorkRow(
                  'Reading',
                  time: '14:07',
                  state: AgentWork.working,
                  task: AgentTask.reading,
                ),
                const AgentWorkRow(
                  'Asking',
                  time: '14:06',
                  state: AgentWork.waiting,
                ),
                const AgentWorkRow(
                  'Drafted',
                  time: '14:05',
                  task: AgentTask.writing,
                ),
                const SizedBox(height: 12),
                AgentAsk(
                  title: 'Asks about your print',
                  description: 'Nothing is approved.',
                  actions: [
                    FilledButton(onPressed: () {}, child: const Text('Answer')),
                    Button(onPressed: () {}, child: const Text('Decline')),
                  ],
                ),
                for (final (task, progress, waiting) in const [
                  (null, null, false),
                  (AgentTask.reading, null, false),
                  (AgentTask.looking, null, false),
                  (AgentTask.writing, null, false),
                  (AgentTask.listening, .43, false),
                  (null, null, true),
                ])
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: AgentTouched(
                      active: true,
                      working: task != null,
                      task: task,
                      progress: progress,
                      waiting: waiting,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(task?.label ?? 'Touched'),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                // A scan, and a part of one.
                SizedBox(
                  height: 84,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final label in const ['Looking at this', null]) ...[
                        SizedBox(
                          width: 150,
                          child: AgentTouched(
                            active: true,
                            working: true,
                            task: AgentTask.looking,
                            label: label,
                            picture: true,
                            child: ColoredBox(color: context.sheet),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  ),
);

/// A page with suggestions to go through at its foot, and beside it what the
/// assistant took out of the document.
Widget _workPage() => Builder(
  builder: (context) => ColoredBox(
    color: context.pageFill,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 280,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AgentFinding(
                  title: 'Orders',
                  detail: '3 rows',
                  caution: '1 row not found',
                  onOpen: () {},
                  actions: [
                    FilledButton(onPressed: () {}, child: const Text('Copy')),
                    Button(onPressed: () {}, child: const Text('Save')),
                  ],
                  child: const FindingTable(
                    columns: ['Day', 'Sacks'],
                    rows: [
                      ['Mon', '12'],
                      ['Tue', '3'],
                      ['Wed', '0'],
                    ],
                    most: 2,
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: FindingTable(
                    columns: const ['Day', 'Sacks', 'Price'],
                    rows: const [
                      ['Mon', '12', '48.00'],
                      ['Tue', '3', '12.00'],
                      ['Wed', '0', '0.00'],
                    ],
                    sources: const ['P. 1', 'P. 2', 'P. 2'],
                    doubtful: const {2},
                    onSource: (_) {},
                  ),
                ),
              ),
              AgentReview(
                title: 'Teh to the',
                at: 2,
                of: 5,
                where: 'Page 4',
                onBack: () {},
                onNext: () {},
                onClose: () {},
                actions: [
                  Button(onPressed: () {}, child: const Text('No')),
                  FilledButton(onPressed: () {}, child: const Text('Yes')),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  ),
);

void main() {
  setUpAll(() async {
    final basedir = (goldenFileComparator as LocalFileComparator).basedir;
    goldenFileComparator = _Tolerant(basedir.resolve('golden_test.dart'));
    final font = File('fonts/Phosphor.ttf').readAsBytesSync();
    await (FontLoader(
      iconFont,
    )..addFont(Future.value(ByteData.sublistView(font)))).load();
  });

  for (final brightness in Brightness.values) {
    final theme = brightness.name;

    testWidgets('the sidebar, the controls and the messages ($theme)', (
      tester,
    ) async {
      await _show(tester, brightness, _kitPage());
      await _matches(tester, 'kit_$theme');
    });

    testWidgets('an assistant at work, and what waits ($theme)', (
      tester,
    ) async {
      await _show(tester, brightness, _assistantPage());
      // Into the round: ink on its way, the light over the words.
      await tester.pump(const Duration(milliseconds: 880));
      await _matches(tester, 'assistant_$theme');
    });

    testWidgets('what an assistant hands over ($theme)', (tester) async {
      await _show(tester, brightness, _workPage());
      await _matches(tester, 'work_$theme');
    });

    testWidgets('the search over a page ($theme)', (tester) async {
      await _show(tester, brightness, _kitPage());
      showCommandPalette(
        pageContext(tester),
        items: [
          for (var i = 0; i < 12; i++)
            PaletteItem(
              group: i < 5 ? 'Go to' : 'Actions',
              label: 'Item $i',
              detail: i == 7 ? 'Ctrl B' : null,
              icon: glyph,
              onRun: () {},
            ),
        ],
      );
      await tester.pumpAndSettle();
      await _matches(tester, 'palette_$theme');
    });

    testWidgets('a paper dialog over a page ($theme)', (tester) async {
      await _show(tester, brightness, _kitPage());
      final context = pageContext(tester);
      showDialog<void>(
        context: context,
        barrierColor: dialogScrim,
        builder: (context) => PaperDialog(
          title: const Text('Delete 3 scans?'),
          content: const Text('The pages on disk stay where they are.'),
          actions: [
            Button(onPressed: () {}, child: const Text('Cancel')),
            FilledButton(onPressed: () {}, child: const Text('Delete 3 scans')),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await _matches(tester, 'dialog_$theme');
    });

    testWidgets('settings over a page ($theme)', (tester) async {
      await _show(tester, brightness, _kitPage());
      showSettingsDialog(
        pageContext(tester),
        panes: [
          SettingsPane(
            label: 'Appearance',
            icon: glyph,
            builder: (context) => SettingRow(
              title: 'Theme',
              description: 'System follows the Windows setting',
              last: true,
              control: SizedBox(
                width: 240,
                child: Segmented<int>(
                  items: const [(0, 'System'), (1, 'Light'), (2, 'Dark')],
                  selected: 0,
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
          SettingsPane(
            label: 'About',
            icon: glyph,
            builder: (_) => const SizedBox.shrink(),
          ),
        ],
      );
      await tester.pumpAndSettle();
      await _matches(tester, 'settings_$theme');
    });
  }
}
