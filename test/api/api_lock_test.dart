// The frozen surface, by how it is called.
//
// Each public widget and function is called twice below, the way an app
// calls it: once with the fewest arguments 0.2.0 allowed, and once with every
// argument 0.2.0 had. This file must keep compiling, unchanged, until a 1.0
// that breaks it on purpose:
//
//   * a removed or renamed argument breaks the full call;
//   * an argument that became required breaks the short call;
//   * a type that got narrower breaks whichever call passes it.
//
// A new optional argument breaks nothing here, and that is the room the
// package has to grow in. Do not edit a call to make it compile: the app
// code that looks like it would break the same way. New API gets new calls
// at the end of the file.
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/agent.dart' as agent;
import 'package:paper_clay/agent.dart';
import 'package:paper_clay/agent_now.dart' as agent_now;
import 'package:paper_clay/agent_now.dart';
import 'package:paper_clay/agent_rules.dart' as agent_rules;
import 'package:paper_clay/agent_rules.dart';
import 'package:paper_clay/agent_setup.dart' as agent_setup;
import 'package:paper_clay/agent_setup.dart';
import 'package:paper_clay/agent_task.dart' as agent_task;
import 'package:paper_clay/agent_task.dart';
import 'package:paper_clay/agent_work.dart' as agent_work;
import 'package:paper_clay/common.dart' as common;
import 'package:paper_clay/dialogs.dart' as dialogs;
import 'package:paper_clay/dialogs.dart';
import 'package:paper_clay/glass.dart' as glass;
import 'package:paper_clay/glass.dart' show GlassTokens;
import 'package:paper_clay/icon_font.dart' as icon_font;
import 'package:paper_clay/kit.dart' as kit;
import 'package:paper_clay/lists.dart' as lists;
import 'package:paper_clay/lists.dart';
import 'package:paper_clay/paper_clay.dart';
import 'package:paper_clay/pieces.dart' as pieces;
import 'package:paper_clay/surfaces.dart' as surfaces;
import 'package:paper_clay/surfaces.dart';
import 'package:paper_clay/theme.dart' as theme;
import 'package:paper_clay/tokens.dart' as tokens;
import 'package:paper_clay/tokens.dart';
import 'package:paper_clay/window.dart' as window;
import 'package:paper_clay/window_frame.dart' as window_frame;

import '../support/app.dart';

const _box = SizedBox();
void _nothing() {}

/// Every widget with the fewest arguments 0.2.0 allowed.
List<Object> _short(TextEditingController text) => [
  // common.dart
  const Panel(child: _box),
  const Hint('text'),
  const PageTitle('title'),
  const SettingsSection('text'),
  const PlainSettings(child: _box),
  const SettingsCard(header: 'header'),
  const SideOrBelow(indent: 40, children: [_box, _box]),
  const EmptyState(icon: glyph, title: 'title'),
  const Prose(child: _box),
  // kit.dart
  const ShortcutScope(bindings: {}, child: _box),
  const Kbd('Ctrl+K'),
  const CountBadge(3),
  const AppSidebar(name: 'name'),
  const SidebarToggle(onPressed: _nothing),
  const SideRow('label'),
  const NewRow('label'),
  const SideLabel('text'),
  const SideItem('title'),
  const Dot(Color(0xff000000)),
  const Segmented<int>(items: [(1, 'one')], selected: 1, onChanged: null),
  AskBox(controller: text, placeholder: 'placeholder', submitIcon: glyph),
  const ResumeRow(title: 'title', note: 'note', action: _box),
  const EvidencePanel(title: 'title', child: _box),
  const SplitWithPanel(panel: null, child: _box),
  const FloatingBar(children: [_box]),
  const PaletteItem(group: 'group', label: 'label', onRun: _nothing),
  SettingsPane(label: 'label', icon: glyph, builder: (context) => _box),
  const SettingRow(title: 'title'),
  const Toast('text'),
  const PlainError(title: 'title'),
  // window_frame.dart
  const WindowFrameTheme(channel: 'app/window', child: _box),
];

/// Every widget with every argument 0.2.0 had.
List<Object> _full(TextEditingController text, FocusNode focus) => [
  // common.dart
  const Panel(key: Key('k'), padding: EdgeInsets.all(8), child: _box),
  const Hint('text', key: Key('k'), icon: glyph, tone: ChipTone.warn),
  const PageTitle(
    'title',
    key: Key('k'),
    leading: _box,
    commands: <Widget>[_box],
    description: <Widget>[_box],
  ),
  const SettingsSection(
    'text',
    key: Key('k'),
    description: 'description',
    first: true,
  ),
  const PlainSettings(key: Key('k'), child: _box),
  const SettingsCard(
    key: Key('k'),
    icon: glyph,
    header: 'header',
    description: 'description',
    trailing: _box,
    child: _box,
  ),
  const SideOrBelow(key: Key('k'), indent: 40, children: <Widget>[_box, _box]),
  const EmptyState(
    key: Key('k'),
    icon: glyph,
    title: 'title',
    text: 'text',
    actions: <Widget>[_box],
  ),
  const Prose(key: Key('k'), maxWidth: 600, child: _box),
  // kit.dart
  ShortcutScope(
    key: const Key('k'),
    bindings: <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.keyK, control: true): _nothing,
    },
    child: _box,
  ),
  const Kbd('Ctrl+K', key: Key('k')),
  const CountBadge(3, key: Key('k')),
  AppSidebar(
    key: const Key('k'),
    name: 'name',
    mark: MemoryImage(Uint8List(0)),
    onCollapse: _nothing,
    top: const <Widget>[_box],
    body: _box,
    foot: const <Widget>[_box],
  ),
  const SidebarToggle(key: Key('k'), onPressed: _nothing),
  const SideRow(
    'label',
    key: Key('k'),
    icon: glyph,
    leading: _box,
    trailing: _box,
    selected: true,
    color: Color(0xff000000),
    tooltip: 'tooltip',
    onPressed: _nothing,
  ),
  const NewRow('label', key: Key('k'), onPressed: _nothing, trailing: _box),
  const SideLabel('text', key: Key('k'), trailing: _box),
  SideItem(
    'title',
    key: const Key('k'),
    note: 'note',
    trailing: _box,
    selected: true,
    onPressed: _nothing,
    onSecondary: (Offset position) {},
  ),
  const Dot(Color(0xff000000), key: Key('k'), size: 9),
  Segmented<String>(
    key: const Key('k'),
    items: const <(String, String)>[('a', 'A'), ('b', 'B')],
    selected: 'a',
    onChanged: (String value) {},
    keyPrefix: 'prefix',
  ),
  AskBox(
    key: const Key('k'),
    controller: text,
    placeholder: 'placeholder',
    submitIcon: glyph,
    tools: const <Widget>[_box],
    onSubmit: _nothing,
    submitTooltip: 'Go',
    chosen: _box,
    focusNode: focus,
    autofocus: true,
    minLines: 1,
    maxLines: 6,
    submitWhenEmpty: true,
  ),
  const ResumeRow(
    key: Key('k'),
    title: 'title',
    note: 'note',
    action: _box,
    onPressed: _nothing,
    trailing: _box,
  ),
  const EvidencePanel(
    key: Key('k'),
    title: 'title',
    subtitle: 'subtitle',
    actions: <Widget>[_box],
    onClose: _nothing,
    closeTooltip: 'Close',
    child: _box,
  ),
  const SplitWithPanel(
    key: Key('k'),
    panel: _box,
    initial: 460,
    min: 320,
    max: 900,
    child: _box,
  ),
  const FloatingBar(
    key: Key('k'),
    padding: EdgeInsets.all(4),
    children: <Widget>[_box],
  ),
  const PaletteItem(
    group: 'group',
    label: 'label',
    onRun: _nothing,
    detail: 'detail',
    icon: glyph,
    keywords: 'key words',
  ),
  SettingsPane(
    label: 'label',
    icon: glyph,
    builder: (BuildContext context) => _box,
    description: 'description',
  ),
  const SettingRow(
    key: Key('k'),
    title: 'title',
    description: 'description',
    control: _box,
    last: true,
    child: _box,
  ),
  const Toast('text', key: Key('k'), actionLabel: 'Undo', onAction: _nothing),
  const PlainError(
    key: Key('k'),
    title: 'title',
    help: 'help',
    details: 'details',
    actions: <Widget>[_box],
    critical: true,
    onClose: _nothing,
  ),
  // window_frame.dart
  const WindowFrameTheme(key: Key('k'), channel: 'app/window', child: _box),
];

/// The functions, with the argument lists 0.2.0 had. A function with a new
/// optional argument still fits these types; one that lost an argument, or
/// now needs another, does not.
void _functions() {
  // common.dart
  final Widget Function(IconData, String) label = iconLabel;
  final Widget Function(IconData, String, {double size}) labelSized = iconLabel;
  final EdgeInsets Function(double) padding = pagePadding;
  final EdgeInsets Function(double, {double top, double bottom, double max})
  paddingFull = pagePadding;
  final bool Function(BuildContext) plain = PlainSettings.of;
  // kit.dart
  final Future<void> Function(BuildContext, {required List<PaletteItem> items})
  palette = showCommandPalette;
  final Future<void> Function(
    BuildContext, {
    required List<PaletteItem> items,
    String placeholder,
  })
  paletteFull = showCommandPalette;
  final Future<void> Function(BuildContext, {required List<SettingsPane> panes})
  settings = showSettingsDialog;
  final Future<void> Function(
    BuildContext, {
    required List<SettingsPane> panes,
    int initial,
  })
  settingsFull = showSettingsDialog;
  final void Function(
    BuildContext, {
    required Widget Function(BuildContext, VoidCallback) builder,
  })
  message = showMessage;
  final void Function(
    BuildContext, {
    required Widget Function(BuildContext, VoidCallback) builder,
    Duration duration,
  })
  messageFull = showMessage;
  final void Function() dismiss = dismissMessage;
  final void Function(BuildContext, String) toast = showToast;
  final void Function(
    BuildContext,
    String, {
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration,
  })
  toastFull = showToast;
  final void Function(BuildContext, String) problem = showProblem;
  final void Function(
    BuildContext,
    String, {
    String? help,
    String? details,
    bool critical,
  })
  problemFull = showProblem;
  final bool Function(List<String>) matches = const PaletteItem(
    group: '',
    label: '',
    onRun: _nothing,
  ).matches;
  // theme.dart
  final FluentThemeData Function(Brightness) themeOf = buildTheme;
  final Color Function(Brightness) chrome = chromeColor;
  // window_frame.dart
  final void Function(String) connect = WindowFrame.connect;
  final Future<void> Function(bool) setDark = WindowFrame.setDark;

  expect([
    label, labelSized, padding, paddingFull, plain, palette, paletteFull, //
    settings, settingsFull, message, messageFull, dismiss, toast, toastFull,
    problem, problemFull, matches, themeOf, chrome, connect, setDark,
  ], hasLength(21));
}

void main() {
  test('every widget is still called the way 0.2.0 was', () {
    final text = TextEditingController();
    final focus = FocusNode();
    addTearDown(text.dispose);
    addTearDown(focus.dispose);
    final short = _short(text), full = _full(text, focus);
    expect(short, hasLength(31));
    expect(full, hasLength(short.length));
    for (var i = 0; i < short.length; i++) {
      expect(
        full[i].runtimeType.toString().split('<').first,
        short[i].runtimeType.toString().split('<').first,
      );
    }
  });

  test('every function still takes what 0.2.0 took', _functions);

  test('the constants keep their types and the values apps lay out with', () {
    const double measure = proseMaxWidth, side = sidebarWidth;
    const String font = iconFont, family = iconFontFamily;
    const String package = iconFontPackage;
    const double control = Metrics.control, card = Metrics.card;
    const double overlay = Metrics.overlay, gutter = Metrics.pageGutter;
    const double page = Metrics.pageMaxWidth, gap = Metrics.cardGap;
    const double group = Metrics.groupGap;
    const BorderRadius controlRadius = Metrics.controlRadius;
    const BorderRadius cardRadius = Metrics.cardRadius;
    const BorderRadius overlayRadius = Metrics.overlayRadius;
    final AccentColor accent = clay;
    expect(ChipTone.values, [
      ChipTone.neutral,
      ChipTone.accent,
      ChipTone.ok,
      ChipTone.warn,
      ChipTone.bad,
    ], reason: 'apps switch on every tone, so the set is closed');
    expect([measure, side], [720.0, 272.0]);
    expect(font, 'packages/$package/$family');
    expect([control, card, overlay], [8.0, 12.0, 16.0]);
    expect([gutter, page, gap, group], [40.0, 1000.0, 8.0, 32.0]);
    expect(controlRadius, BorderRadius.circular(control));
    expect(cardRadius, BorderRadius.circular(card));
    expect(overlayRadius, BorderRadius.circular(overlay));
    expect(accent, isNotNull);
  });

  for (final brightness in Brightness.values) {
    testWidgets('every token still reads, with its type (${brightness.name})', (
      tester,
    ) async {
      await tester.pumpWidget(app(_box, brightness: brightness));
      final context = pageContext(tester);
      // theme.dart
      final FluentThemeData fluent = context.fluent;
      final ResourceDictionary res = context.res;
      final bool dark = context.dark;
      final List<Color> colours = [
        context.accent,
        context.accentSoft,
        context.onAccent,
        context.ok,
        context.okSoft,
        context.warn,
        context.warnSoft,
        context.bad,
        context.badSoft,
        context.text2,
        context.text3,
        context.stroke,
        context.divider,
        context.chrome,
        context.card,
        context.subtle,
        context.sheet,
        context.agentMark,
        context.agentSoft,
        // kit.dart
        context.pageFill,
        context.sunken,
      ];
      final List<TextStyle> styles = [
        context.caption,
        context.body,
        context.bodySecondary,
        context.bodyStrong,
        context.bodyLarge,
        context.subtitle,
        context.titleStyle,
        context.mono,
        context.serif(19),
      ];
      expect(fluent.brightness, brightness);
      expect(res, isNotNull);
      expect(dark, brightness == Brightness.dark);
      expect(colours, hasLength(21));
      expect(styles, hasLength(9));
      expect(context.serif(19).fontSize, 19);
    });
  }

  test('each library can be imported alone', () {
    // Apps import one library when two would clash with a name of theirs.
    expect(common.proseMaxWidth, proseMaxWidth);
    expect(icon_font.iconFont, iconFont);
    expect(kit.sidebarWidth, sidebarWidth);
    expect(theme.Metrics.card, Metrics.card);
    expect(window_frame.WindowFrame.connect, WindowFrame.connect);
  });

  // ---- 0.3.0: agent.dart, which an app imports by name -------------------

  test('the agent library is still called the way 0.3.0 was', () {
    const key = ValueKey('k');
    // The fewest arguments 0.3.0 allowed.
    final short = <Object>[
      const AgentMark(),
      const AgentPresenceDot(AgentPresence.connected),
      const AgentPresenceChip('label'),
      const AgentTag('label'),
      const AgentWorkChip(AgentWork.done),
      const AgentWorkRow('title'),
      const AgentTouched(active: false, child: _box),
      const AgentProposal(title: 'title'),
      const AgentAsk(title: 'title'),
    ];
    // Every argument 0.3.0 had.
    final full = <Object>[
      const AgentMark(key: key, size: 17, problem: true, icon: glyph),
      const AgentPresenceDot(AgentPresence.paused, key: key, size: 9),
      const AgentPresenceChip(
        'label',
        key: key,
        presence: AgentPresence.asking,
        tooltip: 'tooltip',
        icon: glyph,
        onPressed: _nothing,
      ),
      const AgentTag(
        'label',
        key: key,
        compact: true,
        problem: true,
        icon: glyph,
      ),
      const AgentWorkChip(
        AgentWork.waiting,
        key: key,
        label: 'label',
        icon: glyph,
      ),
      const AgentWorkRow(
        'title',
        key: key,
        state: AgentWork.failed,
        stateLabel: 'label',
        time: '14:05',
        detail: 'detail',
        details: _box,
        initiallyOpen: true,
        trailing: _box,
      ),
      const AgentTouched(
        key: key,
        active: true,
        label: 'label',
        icon: glyph,
        child: _box,
      ),
      const AgentProposal(
        key: key,
        title: 'title',
        actions: [_box],
        reason: 'reason',
        icon: glyph,
        child: _box,
      ),
      const AgentAsk(
        key: key,
        title: 'title',
        description: 'description',
        actions: [_box],
        icon: glyph,
        child: _box,
      ),
    ];
    expect(full, hasLength(short.length));
    for (var i = 0; i < short.length; i++) {
      expect(full[i].runtimeType, short[i].runtimeType);
    }
  });

  test('the agent library keeps its states, its words and its glyph', () {
    const IconData mark = agentGlyph;
    final String words = AgentWork.waiting.label;
    final bool open = AgentWork.waiting.active;
    expect(AgentWork.values, [
      AgentWork.working,
      AgentWork.done,
      AgentWork.waiting,
      AgentWork.refused,
      AgentWork.failed,
      AgentWork.ended,
    ], reason: 'apps may switch on every state, so the set is closed');
    expect(AgentPresence.values, [
      AgentPresence.off,
      AgentPresence.asking,
      AgentPresence.connected,
      AgentPresence.paused,
    ], reason: 'apps may switch on every value, so the set is closed');
    expect(mark.fontFamily, iconFont);
    expect(words, 'Waiting for you');
    expect(open, isTrue);
    // It is imported by name, and can be imported with a prefix.
    expect(agent.agentGlyph, agentGlyph);
  });

  // ---- 0.4.0: surfaces.dart, which an app imports by name ----------------

  test('the surfaces library is still called the way 0.4.0 was', () {
    const key = ValueKey('k');
    // The fewest arguments 0.4.0 allowed.
    final short = <Object>[
      const StatusChip('label'),
      const SectionTitle('text'),
      const Notice(title: _box),
      const Meter(0.5),
      const ChoiceCard(title: 'title'),
      const PaperDialog(),
      const StartupProblem(title: 'title', text: 'text'),
    ];
    // Every argument 0.4.0 had.
    final full = <Object>[
      const StatusChip('label', key: key, tone: ChipTone.warn, icon: glyph),
      const SectionTitle(
        'text',
        key: key,
        note: 'note',
        aside: 'aside',
        trailing: _box,
        serif: true,
      ),
      const Notice(
        key: key,
        title: _box,
        content: _box,
        tone: ChipTone.bad,
        icon: glyph,
        action: _box,
        onClose: _nothing,
      ),
      const Meter(
        0.5,
        key: key,
        width: 120,
        height: 6,
        color: Color(0xff8a8a8a),
      ),
      const ChoiceCard(
        key: key,
        title: 'title',
        note: 'note',
        icon: glyph,
        leading: _box,
        selected: true,
        chips: [_box],
        onPressed: _nothing,
      ),
      const PaperDialog(
        key: key,
        title: _box,
        content: _box,
        actions: [_box],
        constraints: BoxConstraints(maxWidth: 520),
      ),
      const StartupProblem(
        key: key,
        title: 'title',
        text: 'text',
        details: 'details',
        icon: glyph,
      ),
    ];
    expect(full, hasLength(short.length));
    for (var i = 0; i < short.length; i++) {
      expect(full[i].runtimeType, short[i].runtimeType);
    }
  });

  testWidgets('the surfaces library keeps its dialog and field pieces', (
    tester,
  ) async {
    await tester.pumpWidget(app(_box));
    final context = pageContext(tester);
    const Color scrim = dialogScrim;
    final WidgetStateProperty<BoxDecoration> box = fieldBox(context);
    const WidgetStateProperty<BoxDecoration> edge = fieldEdge;
    expect(scrim.a, lessThan(1), reason: 'the page shows through the scrim');
    expect(box.resolve({}).border, isNotNull);
    expect(edge.resolve({WidgetState.focused}).border?.bottom.width, 0);
    // It is imported by name, and can be imported with a prefix.
    expect(surfaces.dialogScrim, dialogScrim);
  });

  // ---- 0.4.1: the working mark, and agent_rules.dart by name -------------

  test('the working mark is asked for the way 0.4.1 did', () {
    const key = ValueKey('k');
    final marks = <Widget>[
      const AgentMark(key: key, size: 17, problem: true, working: true),
      const AgentPresenceChip('label', working: true),
      const AgentTag('label', compact: true, working: true),
    ];
    expect(marks, hasLength(3));
  });

  test('the rules library is still called the way 0.4.1 was', () {
    final handles = AgentHandles<String>('a');
    final String prefix = handles.prefix;
    final String name = handles.of('one');
    final String? found = handles.find(name);
    handles.forget('one');
    final bool retired = handles.retired(name);
    expect((prefix, name, found, retired), ('a', 'a0', 'one', true));

    final revisions = AgentRevisions<String>();
    final int first = revisions.of('one');
    final int bumped = revisions.bump('one');
    final int raised = revisions.raise('one', 7);
    final bool current = revisions.current('one', 7);
    expect((first, bumped, raised, current), (0, 1, 7, true));

    final queue = AgentQueue<int>();
    queue.add(1);
    queue.add(2);
    final Iterable<int> waiting = queue;
    final bool removed = queue.remove(1);
    final int left = queue.settle((item) => item == 2);
    final List<int> rest = queue.clear();
    expect((waiting.length, removed, left), (0, true, 1));
    expect(rest, isEmpty);
    // It is imported by name, and can be imported with a prefix.
    expect(agent_rules.AgentQueue<int>().isEmpty, isTrue);
  });

  // ---- 0.5.0: tokens.dart and lists.dart by name, and four arguments ------

  testWidgets('the tokens library is asked for the way 0.5.0 did', (
    tester,
  ) async {
    await tester.pumpWidget(app(_box));
    final context = pageContext(tester);
    const colors = <Color>[
      noColor,
      scrim,
      scrimDeep,
      sheetShadow,
      liftShadow,
      sheetInk,
      sheetInk2,
    ];
    final styles = <TextStyle>[
      context.micro,
      context.fine,
      context.small,
      context.prominent,
      context.reading,
    ];
    expect(colors, hasLength(7));
    expect(styles.map((s) => s.fontSize), [10, 11, 13, 16, 16]);
    // It is imported by name, and can be imported with a prefix.
    expect(tokens.scrim, scrim);
  });

  testWidgets('the lists library is asked for the way 0.5.0 did', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    const key = ValueKey('k');
    final short = SideList(itemCount: 1, itemBuilder: (_, _) => _box);
    final full = SideList(
      key: key,
      itemCount: 2,
      itemBuilder: (_, i) => SizedBox(key: ValueKey(i), height: 10),
      itemExtent: 10,
      controller: controller,
      padding: EdgeInsets.zero,
      findChildIndexCallback: (key) => (key as ValueKey<int>).value,
    );
    await tester.pumpWidget(app(Column(children: [Expanded(child: full)])));
    expect(short.itemExtent, isNull);
    expect(find.byType(lists.SideList), findsOneWidget);
  });

  testWidgets('the arguments 0.5.0 added are optional, and are these', (
    tester,
  ) async {
    await tester.pumpWidget(app(_box));
    final context = pageContext(tester);
    showMessage(context, builder: (_, _) => _box, stays: true);
    showProblem(context, 'title', stays: true);
    await tester.pump();
    dismissMessage(context);
    dismissMessage();
    await tester.pump();
    final Future<void> palette = showCommandPalette(
      context,
      items: const [],
      most: 500,
    );
    await tester.pumpAndSettle();
    Navigator.of(context).pop();
    await tester.pumpAndSettle();
    await palette;
  });

  // ---- 0.6.0: agent_now.dart and agent_task.dart by name, and what an
  // ---- assistant is on --------------------------------------------------

  test('the kinds of work are asked for the way 0.6.0 did', () {
    const kinds = <AgentTask>[
      AgentTask.working,
      AgentTask.reading,
      AgentTask.looking,
      AgentTask.listening,
      AgentTask.writing,
      AgentTask.checking,
      AgentTask.arranging,
      AgentTask.building,
    ];
    final List<String> words = [for (final kind in kinds) kind.label];
    expect(words.first, 'Working');
    // It is imported by name, and can be imported with a prefix.
    expect(agent_task.AgentTask.values, containsAll(kinds));
  });

  testWidgets('what it is on and what waits, the way 0.6.0 did', (
    tester,
  ) async {
    const key = ValueKey('k');
    const need = AgentNeed(
      'title',
      detail: 'detail',
      count: 3,
      blocking: true,
      onPressed: _nothing,
    );
    const widgets = <Widget>[
      AgentNow('name'),
      AgentNow(
        'name',
        key: key,
        presence: AgentPresence.connected,
        doing: 'doing',
        task: AgentTask.reading,
        on: 'on',
        progress: .5,
        note: 'note',
        needs: [need, AgentNeed('title')],
        most: 3,
        tooltip: 'tooltip',
        onPressed: _nothing,
      ),
      AgentNeedRow(need, key: ValueKey('need')),
    ];
    await tester.pumpWidget(app(const Column(children: widgets)));
    const Duration dwell = AgentNow.dwell;
    expect(dwell, greaterThan(Duration.zero));
    expect(find.byType(agent_now.AgentNow), findsNWidgets(2));
    final String title = need.title;
    final String? detail = need.detail;
    final int? count = need.count;
    final bool blocking = need.blocking;
    final VoidCallback? go = need.onPressed;
    expect((title, detail, count, blocking), ('title', 'detail', 3, true));
    expect(go, isNotNull);
  });

  test('the arguments 0.6.0 added are optional, and are these', () {
    const widgets = <Widget>[
      AgentMark(task: AgentTask.reading, waiting: true, held: true),
      AgentPresenceChip('label', task: AgentTask.reading),
      AgentTag(
        'label',
        task: AgentTask.reading,
        waiting: true,
        held: true,
        solid: true,
      ),
      AgentWorkChip(AgentWork.working, task: AgentTask.reading),
      AgentWorkRow('title', task: AgentTask.reading),
      AgentTouched(
        active: true,
        working: true,
        task: AgentTask.reading,
        progress: .5,
        waiting: true,
        picture: true,
        padding: EdgeInsets.zero,
        child: _box,
      ),
    ];
    expect(widgets, hasLength(6));
  });

  // ---- 0.6.1: dialogs.dart by name ---------------------------------------

  testWidgets('questions and failures, the way they were added', (
    tester,
  ) async {
    const widgets = <Widget>[
      PaperConfirm(title: 'title', action: 'action'),
      PaperConfirm(
        key: ValueKey('k'),
        title: 'title',
        text: 'text',
        content: _box,
        action: 'action',
        keep: 'keep',
        destructive: true,
        constraints: BoxConstraints(maxWidth: 440),
      ),
    ];
    expect(widgets, everyElement(isA<dialogs.PaperConfirm>()));

    await tester.pumpWidget(app(_box));
    final context = pageContext(tester);
    final Future<bool> short = showPaperConfirm(
      context,
      title: 'title',
      action: 'action',
    );
    await tester.pumpAndSettle();
    Navigator.pop(tester.element(find.byType(PaperConfirm)), true);
    await tester.pumpAndSettle();
    expect(await short, isTrue);
    final Future<bool> full = showPaperConfirm(
      context,
      title: 'title',
      text: 'text',
      content: _box,
      action: 'action',
      keep: 'keep',
      destructive: true,
    );
    await tester.pumpAndSettle();
    Navigator.pop(tester.element(find.byType(PaperConfirm)));
    await tester.pumpAndSettle();
    expect(await full, isFalse);

    showFailedStep(context, 'title');
    showFailedStep(context, 'title', help: 'help', details: 'details');
    await tester.pumpAndSettle();
    dismissMessage(context);
    await tester.pumpAndSettle();
  });

  // ---- 0.6.2: agent_setup.dart by name ----------------------------------

  test('what a host is told, the way it was added', () {
    const short = AgentServer('name', program: 'program');
    const full = AgentServer('name', program: 'program', arguments: ['a']);
    expect([short, full], everyElement(isA<agent_setup.AgentServer>()));
    final String setup = full.setupFor(AgentProgram.claudeCode);
    final String? removal = full.removalFor(AgentProgram.other);
    expect(setup, isNotEmpty);
    expect(removal, isNull);
    // It may grow; these stay.
    expect(
      AgentProgram.values,
      containsAll([
        AgentProgram.claudeCode,
        AgentProgram.claudeDesktop,
        AgentProgram.codex,
        AgentProgram.pi,
        AgentProgram.other,
      ]),
    );
    final (String label, String title) = (
      AgentProgram.other.label,
      AgentProgram.other.title,
    );
    expect([label, title], everyElement(isNotEmpty));
  });

  testWidgets('setting an assistant up, the way it was added', (tester) async {
    await tester.pumpWidget(app(_box));
    final context = pageContext(tester);
    final changes = ValueNotifier(0);
    final Future<void> short = showAgentSetup(
      context,
      app: 'app',
      server: const AgentServer('name', program: 'program'),
      onSave: (String name) {},
      onDiscard: () {},
      changes: changes,
      connected: () => false,
      ask: 'ask',
    );
    await tester.pumpAndSettle();
    Navigator.pop(tester.element(find.text('ask')));
    await tester.pumpAndSettle();
    await short;
    showAgentSetup(
      context,
      app: 'app',
      server: const AgentServer('name', program: 'program'),
      onSave: (String name) {},
      onDiscard: () {},
      changes: changes,
      connected: () => true,
      ask: 'ask',
      note: 'note',
      where: 'where',
      initial: AgentProgram.pi,
    );
    await tester.pumpAndSettle();
    Navigator.pop(tester.element(find.text('note')));
    await tester.pumpAndSettle();
  });

  // ---- 0.7.0: a card the assistant is at ----------------------------------

  test('the arguments 0.7.0 added are optional, and are these', () {
    const widgets = <Widget>[
      AgentTouched(active: true, corners: Metrics.cardRadius, child: _box),
      AgentTouched(
        active: true,
        working: true,
        task: AgentTask.listening,
        progress: .5,
        label: 'label',
        corners: BorderRadius.all(Radius.circular(12)),
        cornerMark: false,
        child: _box,
      ),
    ];
    expect(widgets, hasLength(2));
    const BorderRadius? none = null;
    const plain = AgentTouched(active: true, child: _box);
    expect(plain.corners, none);
    expect(plain.cornerMark, isTrue);
  });

  // ---- 0.8.0: the window, glass, agent_work.dart and the sheet by night ----

  test('what 0.8.0 added is called like this', () {
    void on(int row) {}
    final widgets = <Widget>[
      const agent_work.AgentReview(title: 'title'),
      agent_work.AgentReview(
        title: 'title',
        at: 1,
        of: 2,
        where: 'where',
        reason: 'reason',
        actions: const [_box],
        onBack: _nothing,
        onNext: _nothing,
        onClose: _nothing,
        child: _box,
      ),
      const agent_work.AgentFinding(title: 'title'),
      agent_work.AgentFinding(
        title: 'title',
        detail: 'detail',
        caution: 'caution',
        actions: const [_box],
        onOpen: _nothing,
        child: _box,
      ),
      const agent_work.FindingTable(rows: []),
      agent_work.FindingTable(
        columns: const ['column'],
        rows: const [
          ['cell'],
        ],
        sources: const ['source', null],
        doubtful: const {0},
        onSource: on,
        most: 3,
      ),
    ];
    expect(widgets, hasLength(6));
    const <Color>[tokens.nightSheet, tokens.nightInk];
  });

  test('the glass of 0.8.0 is called like this', () {
    // Every material and weight is one an app may name.
    expect(glass.GlassMaterial.values.map((m) => m.name), [
      'none',
      'solid',
      'frosted',
      'liquid',
    ]);
    expect(glass.GlassWeight.values.map((w) => w.name), [
      'thin',
      'regular',
      'thick',
    ]);
    const glass.GlassLook look = glass.GlassLook(
      glass.GlassMaterial.frosted,
      contrast: true,
      bar: 52,
      lights: 76,
    );
    final bool floats = look.floats;
    expect(floats, isTrue);
    expect(glass.GlassLook.none.floats, isFalse);
    final ValueNotifier<glass.GlassLook> system = glass.Glass.look;
    expect(system.value, glass.GlassLook.none);
    // Named, not called: they talk to a Mac.
    const Future<void> Function() prepare = glass.Glass.prepare;
    const List<void Function()> moves = [glass.Glass.drag, glass.Glass.zoom];
    expect([prepare, ...moves], hasLength(3));

    const widgets = <Widget>[
      glass.GlassScope(child: _box),
      glass.GlassScope(look: look, child: _box),
      glass.GlassPane(child: _box),
      glass.GlassPane(
        radius: 12,
        weight: glass.GlassWeight.thin,
        tint: Color(0x00000000),
        child: _box,
      ),
      glass.FloatBox(paper: BoxDecoration(), child: _box),
      glass.FloatBox(
        paper: BoxDecoration(),
        radius: 12,
        weight: glass.GlassWeight.regular,
        width: 100,
        constraints: BoxConstraints(),
        margin: EdgeInsets.zero,
        padding: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: _box,
      ),
      glass.WindowHandle(),
      glass.GlassScroll(child: _box),
      glass.MenuButton(title: _box, items: []),
      glass.MenuButton(
        title: _box,
        items: [],
        disabled: true,
        placement: FlyoutPlacementMode.bottomLeft,
        onClose: _nothing,
      ),
    ];
    expect(widgets, hasLength(10));
    const Widget Function(BuildContext, List<MenuFlyoutItemBase>) menu =
        glass.paperMenu;
    expect(menu, isNotNull);
    glass.GlassLook of(BuildContext context) => context.glass;
    List<bool> on(BuildContext context) => [
      context.onGlass,
      context.onGlassBar,
    ];
    List<Color> fills(BuildContext context) => [context.well, context.plate];
    expect([of, on, fills], hasLength(3));
  });

  test('the window of 0.8.0 is called like this', () {
    Widget sidebar(BuildContext context, VoidCallback hide) => _box;
    void theme(ThemeMode mode) {}
    void number(int value) {}
    String say(int value) => '$value';
    final window.SidebarState state = window.SidebarState();
    window.SidebarState(open: false)
      ..shown = true
      ..toggle()
      ..putAway()
      ..dispose();
    final bool shown = state.shown;
    expect(shown, isTrue);
    final Widget row = window.ThemeSetting(
      value: ThemeMode.dark,
      onChanged: theme,
    );
    final widgets = <Widget>[
      const window.PaperApp(title: 'title', home: _box),
      const window.PaperApp(
        title: 'title',
        channel: 'app/window',
        themeMode: ThemeMode.dark,
        look: glass.GlassLook.none,
        home: _box,
      ),
      window.PaperWindow(sidebar: sidebar, page: _box),
      window.PaperWindow(
        sidebar: sidebar,
        state: state,
        title: 'title',
        actions: const [_box],
        notices: const [_box],
        page: _box,
        framed: true,
        edge: true,
        narrow: 800,
        veil: const Color(0x00000000),
        shortcuts: const {SingleActivator(LogicalKeyboardKey.f1): _nothing},
        onSearch: _nothing,
        onSettings: _nothing,
      ),
      const window.PaperFrame(child: _box),
      const window.PaperFrame(
        bar: _box,
        notice: _box,
        under: _box,
        foot: _box,
        ground: Color(0xff000000),
        child: _box,
      ),
      window.PaperBar(
        items: [
          const window.BarItem(_box),
          const window.BarItem(_box, tint: Color(0xff000000)),
          const window.BarItem.words(_box),
          window.BarItem.title('title'),
          window.BarItem.buttons(const [_box]),
        ],
      ),
      const window.PaperFoot(child: _box),
      const window.PaperPage(children: [_box]),
      const window.PaperPage(
        title: 'title',
        lead: 'lead',
        actions: [_box],
        beside: 600,
        name: 'name',
        children: [_box],
      ),
      const window.PageScroll(child: _box),
      const window.PageScroll(padding: EdgeInsets.zero, child: _box),
      const window.PaperPrompt(title: 'title', label: 'label'),
      const window.PaperPrompt(
        title: 'title',
        label: 'label',
        initial: 'initial',
        action: 'action',
        help: 'help',
        maxLines: 3,
        secret: false,
      ),
      row,
      window.ThemeSetting(
        value: ThemeMode.system,
        onChanged: theme,
        description: 'description',
        last: true,
      ),
      pieces.HandSlider(value: 1, min: 0, max: 2, onChanged: number),
      pieces.HandSlider(
        value: 1,
        min: 0,
        max: 2,
        mark: 1,
        onChanged: number,
        onChangeEnd: number,
        say: say,
      ),
      const pieces.TileGrid(children: [_box]),
      const pieces.TileGrid(minWidth: 100, most: 3, children: [_box]),
    ];
    expect(widgets, hasLength(20));
    Future<String?> prompt(BuildContext context) => window.showPaperPrompt(
      context,
      title: 'title',
      label: 'label',
      initial: 'initial',
      action: 'action',
      help: 'help',
      maxLines: 1,
      secret: true,
    );
    expect(prompt, isNotNull);
    const double head = window.PaperFrame.head;
    expect(head + window.PaperBar.height + window.PaperBar.gap, 96);
    final SingleActivator key = pieces.AppKeys.command(
      LogicalKeyboardKey.keyK,
      shift: true,
      alt: true,
    );
    expect(key.shift && key.alt, isTrue);
    final String cap = pieces.AppKeys.name('F1');
    final bool mac = pieces.AppKeys.mac;
    expect((cap, mac), ('F1', false));
    final Path line = pieces.Hand(1, 1).line(Path(), 2, from: .5, taper: .2);
    final Path shape = pieces.Hand(1, 1).shape(Path());
    expect([line, shape], hasLength(2));
    state.dispose();
  });
}
