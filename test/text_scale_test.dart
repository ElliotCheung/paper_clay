// Windows has a setting for larger text (Accessibility > Text size), and
// Flutter passes it on as the text scale. The kit's rows, tabs and controls
// have to grow with it: a row of a fixed height cuts its own words off.
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/agent.dart';
import 'package:paper_clay/agent_now.dart';
import 'package:paper_clay/paper_clay.dart';
import 'package:paper_clay/surfaces.dart';
import 'package:paper_clay/tokens.dart';

import 'support/app.dart';

void _scale(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// The height of the text [label], and of the nearest [T] around it.
(double, double) _heights<T extends Widget>(WidgetTester tester, String label) {
  final text = find.text(label);
  return (
    tester.getSize(text).height,
    tester
        .getSize(find.ancestor(of: text, matching: find.byType(T)).first)
        .height,
  );
}

void main() {
  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('sidebar rows hold their words at a text scale of $scale', (
      tester,
    ) async {
      _scale(tester, scale);
      await windowSize(tester, const Size(1000, 900));
      await tester.pumpWidget(
        app(
          Align(
            alignment: Alignment.topLeft,
            child: AppSidebar(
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
                const SideLabel('Recent'),
                SideItem(
                  'Kind of Blue',
                  note: 'Needs review',
                  onPressed: () {},
                ),
              ],
              foot: [SideRow('Settings', icon: glyph, onPressed: () {})],
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      for (final label in ['Search', 'Inbox', 'Settings', 'New album']) {
        final (text, row) = _heights<SideRow>(tester, label);
        expect(row, greaterThanOrEqualTo(text), reason: label);
        // Never shorter than it was, so nothing moves at the usual size.
        expect(row, greaterThanOrEqualTo(34), reason: label);
      }
      final (cap, _) = _heights<Kbd>(tester, 'Ctrl K');
      expect(
        cap,
        closeTo(11 * scale * 16 / 12, 1),
        reason: 'the key cap grows too',
      );
      // The row is as tall as the key cap in it needs.
      expect(
        tester.getSize(find.widgetWithText(SideRow, 'Search')).height,
        greaterThanOrEqualTo(tester.getSize(find.byType(Kbd)).height),
      );
      if (scale == 1.0) {
        expect(
          tester.getSize(find.widgetWithText(SideRow, 'Inbox')).height,
          34,
        );
      }
    });

    testWidgets('controls and chips hold their words at a text scale of '
        '$scale', (tester) async {
      _scale(tester, scale);
      await windowSize(tester, const Size(1000, 900));
      await tester.pumpWidget(
        app(
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 420,
                  child: Segmented<int>(
                    items: const [(0, 'System'), (1, 'Light'), (2, 'Dark')],
                    selected: 1,
                    onChanged: (_) {},
                  ),
                ),
                const SizedBox(height: 12),
                const StatusChip('Needs review', tone: ChipTone.warn),
                const SizedBox(height: 12),
                AgentPresenceChip('Claude Code, reading', onPressed: () {}),
                const SizedBox(height: 12),
                const AgentTag('Added by assistant'),
                const SizedBox(height: 12),
                Builder(
                  builder: (context) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('micro', style: context.micro),
                      Text('fine', style: context.fine),
                      Text('small', style: context.small),
                      Text('prominent', style: context.prominent),
                      Text('reading', style: context.reading),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      for (final label in ['System', 'Light', 'Dark']) {
        final (text, control) = _heights<Segmented<int>>(tester, label);
        expect(control, greaterThanOrEqualTo(text + 4), reason: label);
      }
      {
        final (text, chip) = _heights<AgentPresenceChip>(
          tester,
          'Claude Code, reading',
        );
        expect(chip, greaterThanOrEqualTo(text));
        expect(chip, greaterThanOrEqualTo(34));
      }
      if (scale == 1.0) {
        // As it was: 26 for the segment and 2 of margin on each side.
        expect(tester.getSize(find.byType(Segmented<int>)).height, 30);
        expect(tester.getSize(find.byType(AgentPresenceChip)).height, 34);
      }
      // The sizes between the ramp's steps grow as all text does.
      expect(
        tester.getSize(find.text('micro')).height,
        closeTo(14 * scale, .5),
      );
      expect(tester.getSize(find.text('fine')).height, closeTo(16 * scale, .5));
      expect(
        tester.getSize(find.text('small')).height,
        closeTo(18 * scale, .5),
      );
      expect(
        tester.getSize(find.text('prominent')).height,
        closeTo(22 * scale, .5),
      );
    });

    testWidgets('the assistant\'s line and what waits hold their words at a '
        'text scale of $scale', (tester) async {
      _scale(tester, scale);
      await windowSize(tester, const Size(600, 900));
      await tester.pumpWidget(
        app(
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 256,
              child: AgentNow(
                'Claude Code',
                doing: 'Reading the track titles',
                on: 'Kind of Blue',
                onPressed: () {},
                needs: [
                  AgentNeed(
                    'Asks about Blue Train',
                    detail: '2 questions about your print',
                    blocking: true,
                    onPressed: () {},
                  ),
                  AgentNeed('Drafts to approve', count: 3, onPressed: () {}),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final whole = tester.getRect(find.byType(AgentNow));
      for (final words in [
        'Waiting for you',
        'Asks about Blue Train',
        '2 questions about your print',
        'Drafts to approve',
        'Reading the track titles',
        'Kind of Blue · Claude Code',
      ]) {
        final text = tester.getRect(find.text(words));
        expect(whole.contains(text.topLeft), isTrue, reason: words);
        expect(text.bottom, lessThanOrEqualTo(whole.bottom), reason: words);
      }
      final (words, card) = _heights<AgentNeedRow>(
        tester,
        'Asks about Blue Train',
      );
      expect(card, greaterThan(words));
    });

    testWidgets('settings tabs and the search hold their words at a text '
        'scale of $scale', (tester) async {
      _scale(tester, scale);
      // Narrow, so the settings sections are tabs across the top.
      await windowSize(tester, const Size(520, 800));
      await tester.pumpWidget(app(const SizedBox.expand()));
      showSettingsDialog(
        pageContext(tester),
        panes: [
          SettingsPane(
            label: 'Appearance',
            icon: glyph,
            builder: (_) => const SettingRow(
              title: 'Theme',
              description: 'System follows the Windows setting',
              last: true,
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
      expect(tester.takeException(), isNull);
      final tab = find.byKey(const ValueKey('settings-Appearance'));
      expect(
        tester.getSize(tab).height,
        greaterThanOrEqualTo(tester.getSize(find.text('Appearance')).height),
      );
      expect(tester.getSize(tab).height, greaterThanOrEqualTo(32));
      Navigator.of(pageContext(tester)).pop();
      await tester.pumpAndSettle();

      showCommandPalette(
        pageContext(tester),
        items: [
          for (var i = 0; i < 30; i++)
            PaletteItem(
              group: i < 15 ? 'Go to' : 'Actions',
              label: 'Item $i',
              icon: glyph,
              onRun: () {},
            ),
        ],
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // A row is as tall as its words and the Enter key cap need.
      final row = find.ancestor(
        of: find.text('Item 0'),
        matching: find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == '_PaletteRow',
        ),
      );
      expect(
        tester.getSize(row).height,
        greaterThanOrEqualTo(tester.getSize(find.text('Item 0')).height + 16),
      );
      expect(
        tester.getSize(row).height,
        greaterThanOrEqualTo(tester.getSize(find.text('Enter')).height),
      );
    });
  }
}
