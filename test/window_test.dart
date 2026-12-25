// The window of an app, on paper and on glass: where the sidebar is, what
// brings it back, and that the page stays clear of what lies over it.
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/window.dart';

const _mac = GlassLook(GlassMaterial.frosted, bar: 52, lights: 76);
const _page = Key('page');

Future<void> _show(
  WidgetTester tester, {
  Size size = const Size(1200, 800),
  GlassLook look = GlassLook.none,
  SidebarState? state,
  String? title = 'Cooling',
  VoidCallback? onSearch,
  VoidCallback? onSettings,
  List<Widget> notices = const [],
  bool framed = false,
  bool edge = false,
  Widget page = const SizedBox.expand(key: _page),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    PaperApp(
      title: 'Ember',
      look: look,
      home: PaperWindow(
        state: state,
        sidebar: (context, hide) => AppSidebar(
          name: 'Ember',
          onCollapse: hide,
          top: [SideRow('Cooling', onPressed: () => state?.putAway())],
        ),
        title: title,
        notices: notices,
        framed: framed,
        edge: edge,
        page: page,
        onSearch: onSearch,
        onSettings: onSettings,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  final command = AppKeys.mac
      ? LogicalKeyboardKey.metaLeft
      : LogicalKeyboardKey.controlLeft;
  await tester.sendKeyDownEvent(command);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(command);
  await tester.pumpAndSettle();
}

final _sidebar = find.byType(AppSidebar);
final _toggle = find.byKey(const ValueKey('sidebar-toggle'));

void main() {
  for (final (name, look) in [('paper', GlassLook.none), ('glass', _mac)]) {
    group('on $name', () {
      testWidgets('the sidebar goes and comes back', (tester) async {
        await _show(tester, look: look);
        expect(_sidebar, findsOneWidget);
        expect(_toggle, findsNothing);
        await tester.tap(find.byTooltip('Hide the sidebar (Ctrl+B)'));
        await tester.pumpAndSettle();
        expect(_sidebar, findsNothing);
        // The page says what it is while the sidebar does not.
        expect(find.text('Cooling'), findsOneWidget);
        await tester.tap(_toggle);
        await tester.pumpAndSettle();
        expect(_sidebar, findsOneWidget);
        await _press(tester, LogicalKeyboardKey.keyB);
        expect(_sidebar, findsNothing);
      });

      testWidgets('in a narrow window it lies over the page', (tester) async {
        final state = SidebarState();
        addTearDown(state.dispose);
        await _show(
          tester,
          size: const Size(700, 800),
          look: look,
          state: state,
        );
        // Away until it is asked for, and the page does not move for it.
        expect(_sidebar, findsNothing);
        final before = tester.getRect(find.byKey(_page));
        await tester.tap(_toggle);
        await tester.pumpAndSettle();
        expect(state.shown, isTrue);
        expect(tester.getRect(find.byKey(_page)), before);
        for (final away in [
          () => tester.tapAt(const Offset(600, 400)),
          () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
          () => tester.tap(find.text('Cooling').last),
        ]) {
          await away();
          await tester.pumpAndSettle();
          expect(_sidebar, findsNothing);
          state.shown = true;
          await tester.pumpAndSettle();
        }
        // Wide again it is beside the page, as it was left there.
        state.shown = false;
        tester.view.physicalSize = const Size(1200, 800);
        await tester.pumpAndSettle();
        expect(_sidebar, findsOneWidget);
        state.putAway();
        await tester.pumpAndSettle();
        expect(_sidebar, findsOneWidget);
      });

      testWidgets('the search and the settings have their keys', (
        tester,
      ) async {
        var searched = 0, set = 0;
        await _show(
          tester,
          look: look,
          onSearch: () => searched++,
          onSettings: () => set++,
        );
        await _press(tester, LogicalKeyboardKey.keyK);
        await _press(tester, LogicalKeyboardKey.comma);
        expect((searched, set), (1, 1));
        await _press(tester, LogicalKeyboardKey.keyB);
        await tester.tap(find.byTooltip('Search (Ctrl+K)'));
        await tester.pumpAndSettle();
        expect(searched, 2);
      });

      testWidgets('a notice stands before the page', (tester) async {
        await _show(
          tester,
          look: look,
          notices: const [Notice(title: Text('Demo'))],
        );
        final notice = tester.getRect(find.byType(Notice));
        final page = tester.getRect(find.byKey(_page));
        expect(notice.left, greaterThanOrEqualTo(sidebarWidth));
        expect(page.top, greaterThanOrEqualTo(notice.bottom));
      });
    });
  }

  testWidgets('on paper everything is side by side', (tester) async {
    await _show(tester);
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTRB(sidebarWidth, 0, 1200, 800),
    );
    await _press(tester, LogicalKeyboardKey.keyB);
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTRB(0, 44, 1200, 800),
    );
    expect(find.byType(GlassPane), findsNothing);
  });

  testWidgets('without a title the way back is in the corner', (tester) async {
    await _show(tester, title: null);
    await _press(tester, LogicalKeyboardKey.keyB);
    expect(
      tester.getRect(find.byKey(_page)),
      Offset.zero & const Size(1200, 800),
    );
    expect(tester.getRect(_toggle).topLeft, const Offset(8, 8));
  });

  testWidgets('on glass a page that knows of it fills the window', (
    tester,
  ) async {
    // One that does not ends where the glass begins.
    await _show(tester, look: _mac);
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTRB(sidebarWidth, PaperFrame.head, 1200, 800),
    );
    await _show(tester, look: _mac, edge: true);
    expect(
      tester.getRect(find.byKey(_page)),
      Offset.zero & const Size(1200, 800),
    );
    await _show(tester, look: _mac, framed: true);
    expect(
      tester.getRect(find.byKey(_page)),
      Offset.zero & const Size(1200, 800),
    );
    // Its own bar brings the sidebar back.
    await _press(tester, LogicalKeyboardKey.keyB);
    expect(_toggle, findsNothing);
  });

  testWidgets('a bar and a foot are bands on paper and panes on glass', (
    tester,
  ) async {
    Widget framed() => PaperFrame(
      bar: PaperBar(
        items: [
          BarItem.buttons([
            IconButton(icon: const Text('a'), onPressed: () {}),
          ]),
          BarItem.title('Words'),
          BarItem.buttons([
            IconButton(icon: const Text('b'), onPressed: () {}),
          ]),
        ],
      ),
      foot: const PaperFoot(child: SizedBox(height: 60, child: Text('foot'))),
      child: const SizedBox.expand(key: _page),
    );
    await _show(tester, framed: true, page: framed());
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTRB(sidebarWidth, 44, 1200, 740),
    );
    await _show(tester, look: _mac, framed: true, page: framed());
    expect(
      tester.getRect(find.byKey(_page)),
      Offset.zero & const Size(1200, 800),
    );
    expect(
      tester.getRect(find.byType(PaperBar)).left,
      sidebarWidth + PaperBar.gap,
    );
    expect(
      find.ancestor(of: find.text('foot'), matching: find.byType(GlassPane)),
      findsOneWidget,
    );
  });

  testWidgets('a page scrolls clear of the head, and on under it', (
    tester,
  ) async {
    final far = GlobalKey();
    await _show(
      tester,
      look: _mac,
      edge: true,
      page: PaperPage(
        title: 'Cooling',
        lead: 'How hard the fans work.',
        actions: [Button(onPressed: () {}, child: const Text('Now'))],
        children: [
          const SizedBox(height: 900),
          Text('Far', key: far),
          const SizedBox(height: 900),
        ],
      ),
    );
    final title = tester.getRect(find.text('Cooling').last);
    expect(title.top, greaterThan(PaperFrame.head));
    expect(title.top, lessThan(PaperFrame.head + 24));
    await Scrollable.ensureVisible(far.currentContext!);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Far')).top, PaperFrame.head);
  });

  testWidgets('a Mac has its own command key', (tester) async {
    AppKeys.mac = true;
    addTearDown(() => AppKeys.mac = false);
    expect(AppKeys.name('Ctrl Shift L'), '⌘ Shift L');
    expect(AppKeys.name('Search (Ctrl+K)'), 'Search (⌘K)');
    expect(AppKeys.name('F1'), 'F1');
    var searched = 0;
    await _show(tester, look: _mac, onSearch: () => searched++);
    await _press(tester, LogicalKeyboardKey.keyK);
    expect(searched, 1);
    expect(find.byTooltip('Hide the sidebar (⌘B)'), findsOneWidget);
    await tester.pumpWidget(
      const PaperApp(
        title: 'Ember',
        home: Center(child: Kbd('Ctrl K')),
      ),
    );
    expect(find.text('⌘ K'), findsOneWidget);
  });

  testWidgets('one line in writing', (tester) async {
    await tester.pumpWidget(
      const PaperApp(
        title: 'Ember',
        home: SizedBox.expand(key: _page),
      ),
    );
    Future<String?> ask({int maxLines = 1}) => showPaperPrompt(
      tester.element(find.byKey(_page)),
      title: 'What is this fan called?',
      label: 'Name',
      initial: 'CPU',
      maxLines: maxLines,
    );
    var answer = ask();
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('prompt-field')), 'Case');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(await answer, 'Case');
    // Left alone it changes nothing.
    answer = ask();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await answer, isNull);
    // In more than one line Enter is a new line, and the button sends it.
    answer = ask(maxLines: 3);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('prompt-ok')));
    await tester.pumpAndSettle();
    expect(await answer, 'CPU');
  });

  testWidgets('the theme is one of Flutter\'s three', (tester) async {
    ThemeMode? chosen;
    await tester.pumpWidget(
      PaperApp(
        title: 'Ember',
        home: Center(
          child: ThemeSetting(
            value: ThemeMode.system,
            onChanged: (mode) => chosen = mode,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Dark'));
    expect(chosen, ThemeMode.dark);
    await tester.pumpAndSettle();
  });

  testWidgets('the slider moves by hand and by key, and ends once', (
    tester,
  ) async {
    var value = 5;
    final ends = <int>[];
    await tester.pumpWidget(
      PaperApp(
        title: 'Ember',
        home: Center(
          child: SizedBox(
            width: 228,
            child: StatefulBuilder(
              builder: (context, set) => HandSlider(
                value: value,
                min: 0,
                max: 20,
                mark: 5,
                onChanged: (next) => set(() => value = next),
                onChangeEnd: ends.add,
                say: (value) => '$value degrees',
              ),
            ),
          ),
        ),
      ),
    );
    final slider = tester.getRect(find.byType(HandSlider));
    await tester.tapAt(slider.center);
    await tester.pump();
    expect(value, 10);
    expect(ends, [10]);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(value, 11);
    expect(ends, [10, 11]);
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pump();
    expect(value, 20);
    expect(tester.getSemantics(find.byType(HandSlider)).value, '20 degrees');
  });

  testWidgets('tiles fill their rows, and none is left alone', (tester) async {
    Future<int> rows(int count, {int? most}) async {
      await tester.pumpWidget(
        PaperApp(
          title: 'Ember',
          home: Center(
            child: SizedBox(
              width: 760,
              child: TileGrid(
                most: most,
                children: [
                  for (var i = 0; i < count; i++)
                    SizedBox(key: ValueKey(i), height: 40),
                ],
              ),
            ),
          ),
        ),
      );
      return {
        for (var i = 0; i < count; i++)
          tester.getRect(find.byKey(ValueKey(i))).top,
      }.length;
    }

    expect(await rows(3), 1);
    expect(await rows(4), 2);
    expect(await rows(6), 2);
    // Seven leave one alone in two columns as in three: then three it is.
    expect(await rows(7), 3);
    expect(await rows(4, most: 2), 2);
    expect(await rows(0), 0);
  });
}
