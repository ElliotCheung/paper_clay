// Glass on a Mac. What Apple draws can only be seen on one (tool/
// mac_pictures.sh takes pictures there); this holds what is Flutter's: that
// nothing changes without glass, and where things stand with it.
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/agent.dart';
import 'package:paper_clay/glass.dart';
import 'package:paper_clay/paper_clay.dart';
import 'package:paper_clay/surfaces.dart';

const _frosted = GlassLook(GlassMaterial.frosted, bar: 52, lights: 76);

Widget _app(Widget child, {GlassLook? look = _frosted}) => GlassScope(
  look: look,
  child: FluentApp(theme: buildTheme(Brightness.light), home: child),
);

Widget _sidebar() => AppSidebar(
  name: 'Imprint',
  onCollapse: () {},
  top: [SideRow('Albums', onPressed: () {})],
);

/// Where [finder] is, on the screen.
Rect _at(WidgetTester tester, Finder finder) => tester.getRect(finder);

void main() {
  test('what the system says becomes a look', () {
    GlassLook said(Map<String, Object?> what) => Glass.lookOf(what);
    expect(Glass.lookOf(null), GlassLook.none);
    expect(said({'liquid': true}).material, GlassMaterial.liquid);
    // Liquid Glass turns nearly solid by itself.
    expect(
      said({'liquid': true, 'solid': true}).material,
      GlassMaterial.liquid,
    );
    expect(said({'solid': true}).material, GlassMaterial.solid);
    expect(said({}).material, GlassMaterial.frosted);
    expect(
      said({'liquid': true, 'contrast': true, 'bar': 52, 'lights': 76.0}),
      const GlassLook(
        GlassMaterial.liquid,
        contrast: true,
        bar: 52,
        lights: 76,
      ),
    );
  });

  testWidgets('off a Mac, and in a test, there is none', (tester) async {
    await Glass.prepare();
    expect(Glass.look.value, GlassLook.none);
    late GlassLook without, within;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          without = context.glass;
          return GlassScope(
            child: Builder(
              builder: (context) {
                within = context.glass;
                return const SizedBox();
              },
            ),
          );
        },
      ),
    );
    expect(without, GlassLook.none);
    expect(within, GlassLook.none);
  });

  group('without glass', () {
    testWidgets('the sidebar and the work stand side by side', (tester) async {
      late EdgeInsets covered;
      await tester.pumpWidget(
        _app(
          look: null,
          GlassStage(
            width: sidebarWidth,
            sidebar: _sidebar(),
            child: Builder(
              builder: (context) {
                covered = MediaQuery.paddingOf(context);
                return const SizedBox.expand(key: ValueKey('work'));
              },
            ),
          ),
        ),
      );
      expect(
        _at(tester, find.byKey(const ValueKey('work'))).left,
        sidebarWidth,
      );
      expect(covered, EdgeInsets.zero);
      expect(find.byType(GlassPane), findsNothing);
      expect(find.byType(BackdropFilter), findsNothing);
    });

    testWidgets('a card keeps its paper, and a menu is fluent_ui\'s', (
      tester,
    ) async {
      const paper = BoxDecoration(color: Color(0xff123456));
      await tester.pumpWidget(
        _app(
          look: null,
          Center(
            child: Column(
              children: [
                const FloatBox(paper: paper, child: Text('a card')),
                const GlassFoot(child: Text('the foot')),
                MenuButton(
                  title: const Text('Add'),
                  items: [
                    MenuFlyoutItem(text: const Text('Text'), onPressed: () {}),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      expect(
        tester
            .widget<Container>(
              find.descendant(
                of: find.byType(FloatBox),
                matching: find.byType(Container),
              ),
            )
            .decoration,
        paper,
      );
      expect(find.byType(DropDownButton), findsOneWidget);
      expect(find.byType(GlassPane), findsNothing);
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.text('Text'), findsOneWidget);
      expect(find.byType(GlassPane), findsNothing);
    });
  });

  group('with glass', () {
    testWidgets('the work fills the window under the sidebar', (tester) async {
      late EdgeInsets covered;
      Widget stage(bool open) => _app(
        GlassStage(
          width: sidebarWidth,
          sidebar: open ? _sidebar() : null,
          child: Builder(
            builder: (context) {
              covered = MediaQuery.paddingOf(context);
              return const SizedBox.expand(key: ValueKey('work'));
            },
          ),
        ),
      );
      await tester.pumpWidget(stage(true));
      final work = find.byKey(const ValueKey('work'));
      expect(_at(tester, work), Offset.zero & const Size(800, 600));
      expect(covered.left, sidebarWidth);
      // Clear of the window's three buttons.
      expect(_at(tester, find.text('Imprint')).left, greaterThan(76));
      await tester.pumpWidget(stage(false));
      expect(covered.left, 0);
      expect(_at(tester, work), Offset.zero & const Size(800, 600));
    });

    testWidgets('the button in the head answers at the first click', (
      tester,
    ) async {
      var hidden = 0;
      await tester.pumpWidget(
        _app(AppSidebar(name: 'Imprint', onCollapse: () => hidden++)),
      );
      await tester.tap(find.byTooltip('Hide the sidebar (Ctrl+B)'));
      // No time passes: the handle behind it waits for a second click, the
      // button does not.
      expect(hidden, 1);
      await tester.pumpAndSettle();
    });

    testWidgets('the head and the foot say how much they cover', (
      tester,
    ) async {
      late EdgeInsets covered;
      Widget frame({Widget? foot}) => _app(
        GlassFrame(
          bar: GlassBar(
            items: [
              BarItem(Button(onPressed: () {}, child: const Text('Add'))),
            ],
          ),
          foot: foot,
          child: Builder(
            builder: (context) {
              covered = MediaQuery.paddingOf(context);
              return const SizedBox.expand(key: ValueKey('work'));
            },
          ),
        ),
      );
      await tester.pumpWidget(frame());
      expect(covered, const EdgeInsets.only(top: 52));
      expect(
        _at(tester, find.byKey(const ValueKey('work'))),
        Offset.zero & const Size(800, 600),
      );
      // Without a sidebar the bar begins beside the window's buttons.
      expect(_at(tester, find.byType(GlassBar)).left, 76 + GlassBar.gap);
      await tester.pumpWidget(
        frame(foot: const GlassFoot(child: SizedBox(height: 60, width: 300))),
      );
      expect(covered, const EdgeInsets.only(top: 52, bottom: 60 + 8));
    });

    testWidgets('a scroll bar keeps clear of what floats', (tester) async {
      await tester.pumpWidget(
        _app(
          GlassFrame(
            foot: const SizedBox(height: 60, width: 300),
            child: GlassScroll(
              child: ListView(children: const [SizedBox(height: 4000)]),
            ),
          ),
        ),
      );
      final bars = ScrollbarTheme.of(tester.element(find.byType(ListView)));
      for (final padding in [bars.padding, bars.hoveringPadding]) {
        final room = padding!.resolve(TextDirection.ltr);
        expect(room.top, 4 + GlassFrame.head);
        expect(room.bottom, 4 + 60 + GlassBar.gap);
      }
    });

    testWidgets('every pane of a bar is painted before its buttons', (
      tester,
    ) async {
      var pressed = 0;
      await tester.pumpWidget(
        _app(
          Center(
            child: GlassBar(
              items: [
                BarItem(
                  Button(onPressed: () => pressed++, child: const Text('One')),
                ),
                const BarItem.words(Text('a name')),
                BarItem(
                  Button(
                    onPressed: () => pressed += 10,
                    child: const Text('Two'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      expect(
        tester.renderObject(find.byType(GlassBar)),
        paints
          // The two shadows, then the first of the words.
          ..rrect()
          ..rrect()
          ..paragraph(),
      );
      final one = _at(tester, find.widgetWithText(Button, 'One'));
      final two = _at(tester, find.widgetWithText(Button, 'Two'));
      expect(one.left, 0);
      expect(two.right, 800);
      expect(one.height, lessThanOrEqualTo(GlassBar.height));
      await tester.tap(find.text('One'));
      await tester.tap(find.text('Two'));
      await tester.pumpAndSettle();
      expect(pressed, 11);
    });

    testWidgets('no glass on glass', (tester) async {
      await tester.pumpWidget(
        _app(
          const Center(
            child: GlassPane(child: GlassPane(child: Text('one pane'))),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsOneWidget);
    });

    testWidgets('a menu opens on a pane, and closes with a choice', (
      tester,
    ) async {
      final chosen = <String>[];
      var closed = 0;
      await tester.pumpWidget(
        _app(
          Center(
            child: MenuButton(
              title: const Text('Add'),
              onClose: () => closed++,
              items: [
                MenuFlyoutItem(
                  text: const Text('Text'),
                  onPressed: () => chosen.add('text'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(
        find.ancestor(of: find.text('Text'), matching: find.byType(GlassPane)),
        findsOneWidget,
      );
      await tester.tap(find.text('Text'));
      await tester.pumpAndSettle();
      expect(chosen, ['text']);
      expect(closed, 1);
      expect(find.text('Text'), findsNothing);
    });

    testWidgets('what the keyboard moves to is clear of what floats', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          GlassFrame(
            foot: const GlassFoot(child: SizedBox(width: 200, height: 60)),
            child: Builder(
              builder: (context) => SingleChildScrollView(
                padding: MediaQuery.paddingOf(context),
                child: Column(
                  children: [
                    for (var i = 0; i < 40; i++)
                      Button(onPressed: () {}, child: Text('Row $i')),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final foot = tester.getRect(find.byType(GlassFoot));
      Rect focused() {
        final box =
            FocusManager.instance.primaryFocus!.context!.findRenderObject()!
                as RenderBox;
        return box.localToGlobal(Offset.zero) & box.size;
      }

      for (var i = 0; i < 40; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.pump();
        expect(focused().bottom, lessThanOrEqualTo(foot.top), reason: '$i');
      }
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      for (var i = 0; i < 39; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.pump();
        expect(
          focused().top,
          greaterThanOrEqualTo(GlassFrame.head),
          reason: '$i back',
        );
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(find.text('Row 0').hitTestable(), findsOneWidget);
    });

    testWidgets('dialogs, the search and what an assistant asks stand on it', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const Column(
            children: [
              PaperDialog(
                title: Text('Delete 3 scans?'),
                content: Text('They go.'),
              ),
              GlassPane(child: AgentAsk(title: 'Claude Code asks')),
            ],
          ),
        ),
      );
      for (final words in ['They go.', 'Claude Code asks']) {
        expect(
          find.ancestor(of: find.text(words), matching: find.byType(GlassPane)),
          findsOneWidget,
        );
      }
      // The ask leaves its card to the pane.
      expect(
        tester
            .widget<Container>(
              find
                  .descendant(
                    of: find.byType(AgentAsk),
                    matching: find.byType(Container),
                  )
                  .first,
            )
            .decoration,
        isNull,
      );
    });

    testWidgets('solid when the person wants less transparency', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          look: const GlassLook(GlassMaterial.solid),
          const Center(child: GlassPane(child: Text('paper'))),
        ),
      );
      expect(find.byType(BackdropFilter), findsNothing);
      final sheet = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((b) => (b.decoration as BoxDecoration).color)
          .nonNulls;
      expect(sheet, isNotEmpty);
      expect(sheet.every((c) => c.a == 1), isTrue);
    });
  });
}
