// The glass of paper_clay in a window that is nobody's app: a sidebar, a bar,
// a foot and a menu over pages one can scroll. For looking at, and for the
// pictures `tool/mac_pictures.sh` takes.
//
//   --dark          the dark theme
//   --frosted       as on a Mac before macOS 26
//   --solid         as with Reduce Transparency before macOS 26
//   --paper         without glass
//   --down=300      scrolled down
//   --dialog        with a dialog open
//   --alone         without the sidebar
//   --scroll        scrolls for three seconds and prints how long the frames
//                   took
//   --swatches      panes with more and more paper in them, over each kind of
//                   page
import 'dart:async';
import 'dart:io';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:paper_clay/dialogs.dart';
import 'package:paper_clay/glass.dart';
import 'package:paper_clay/paper_clay.dart';

Future<void> main(List<String> arguments) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Glass.prepare();
  final system = Glass.look.value;
  GlassLook of(GlassMaterial material) =>
      GlassLook(material, bar: system.bar, lights: system.lights);
  runApp(
    GlassScope(
      look: arguments.contains('--frosted')
          ? of(GlassMaterial.frosted)
          : arguments.contains('--solid')
          ? of(GlassMaterial.solid)
          : arguments.contains('--paper')
          ? GlassLook.none
          : null,
      child: FluentApp(
        debugShowCheckedModeBanner: false,
        themeMode: arguments.contains('--dark')
            ? ThemeMode.dark
            : ThemeMode.light,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: arguments.contains('--swatches')
            ? const Swatches()
            : Catalogue(arguments),
      ),
    ),
  );
}

class Catalogue extends StatefulWidget {
  final List<String> arguments;
  const Catalogue(this.arguments, {super.key});
  @override
  State<Catalogue> createState() => _CatalogueState();
}

class _CatalogueState extends State<Catalogue> {
  late final _scroll = ScrollController(
    initialScrollOffset: double.parse(
      widget.arguments
          .firstWhere((a) => a.startsWith('--down='), orElse: () => '--down=0')
          .substring(7),
    ),
  );
  late var _sidebar = !widget.arguments.contains('--alone');
  var _view = 'Read', _pressed = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      if (widget.arguments.contains('--scroll')) await _time();
      if (!mounted) return;
      if (widget.arguments.contains('--dialog')) {
        unawaited(
          showPaperConfirm(
            context,
            title: 'Delete 3 scans?',
            text: 'The pages on disk stay where they are.',
            action: 'Delete 3 scans',
          ),
        );
      }
    });
  }

  Future<void> _time() async {
    final material = context.glass.material.name;
    final frames = <FrameTiming>[];
    void take(List<FrameTiming> some) => frames.addAll(some);
    SchedulerBinding.instance.addTimingsCallback(take);
    await _scroll.animateTo(
      3000,
      duration: const Duration(seconds: 3),
      curve: Curves.linear,
    );
    await Future<void>.delayed(const Duration(seconds: 1));
    SchedulerBinding.instance.removeTimingsCallback(take);
    String at(double part, Duration Function(FrameTiming) of) {
      final all = [for (final f in frames) of(f).inMicroseconds]..sort();
      return (all[(part * (all.length - 1)).round()] / 1000).toStringAsFixed(1);
    }

    stdout.writeln(
      'scrolled on $material: '
      '${frames.length} frames; ms to build '
      '${at(.5, (f) => f.buildDuration)} (nine of ten under '
      '${at(.9, (f) => f.buildDuration)}), to draw '
      '${at(.5, (f) => f.rasterDuration)} (${at(.9, (f) => f.rasterDuration)})',
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.chrome,
    child: GlassStage(
      width: sidebarWidth,
      sidebar: !_sidebar
          ? null
          : AppSidebar(
              name: 'Catalogue',
              onCollapse: () => setState(() => _sidebar = false),
              top: [
                NewRow('Open', onPressed: () {}, trailing: const Kbd('⌘ O')),
                SideRow('Search', onPressed: () {}, trailing: const Kbd('⌘ K')),
                const SideLabel('Pages'),
                SideRow('The first', selected: true, onPressed: () {}),
                SideRow('The second', onPressed: () {}),
              ],
              body: const SizedBox(),
              foot: [SideRow('Settings', onPressed: () {})],
            ),
      child: context.glass.floats
          ? GlassFrame(bar: _bar(), foot: _foot(context), child: _pages())
          : Column(
              children: [
                Expanded(child: _pages()),
                _foot(context),
              ],
            ),
    ),
  );

  GlassBar _bar() => GlassBar(
    items: [
      if (!_sidebar)
        BarItem(
          SidebarToggle(onPressed: () => setState(() => _sidebar = true)),
        ),
      BarItem(
        SizedBox(
          width: 156,
          child: Segmented(
            items: const [('Read', 'Read'), ('Edit', 'Edit')],
            selected: _view,
            onChanged: (view) {
              // Said aloud, so that a script knows its click arrived.
              stdout.writeln('chose $view');
              setState(() => _view = view);
            },
          ),
        ),
      ),
      BarItem(
        MenuButton(
          title: const Text('Add'),
          items: [
            for (final name in ['Text', 'Picture…', 'Signature…'])
              MenuFlyoutItem(
                text: Text(name),
                onPressed: () => setState(() => _pressed++),
              ),
          ],
        ),
      ),
      BarItem.words(Text('Catalogue  ·  $_view, $_pressed pressed')),
      BarItem(SidebarToggle(onPressed: () => setState(() => _pressed++))),
      BarItem(
        Button(
          onPressed: () => setState(() => _pressed++),
          child: Text('Save', style: TextStyle(color: context.onAccent)),
        ),
        tint: context.accent,
      ),
    ],
  );

  Widget _foot(BuildContext context) => SizedBox(
    width: 720,
    child: GlassPane(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          children: [
            const Expanded(child: Text('12 words selected on page 1')),
            Button(onPressed: () {}, child: const Text('Let go')),
            const SizedBox(width: 8),
            FilledButton(onPressed: () {}, child: const Text('Copy')),
          ],
        ),
      ),
    ),
  );

  Widget _pages() => Builder(
    builder: (context) => ListView.builder(
      controller: _scroll,
      padding: MediaQuery.paddingOf(context) + const EdgeInsets.all(24),
      itemCount: 40,
      itemBuilder: (context, i) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        height: 150,
        // Everything a page can be: paper, ink, and pictures of any colour.
        color: const [
          Color(0xffffffff),
          Color(0xff111111),
          Color(0xff2f6fb0),
          Color(0xfffffdfa),
          Color(0xffc23b22),
          Color(0xffe8c84a),
        ][i % 6],
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.all(16),
        child: Text(
          'Lines of print that go by under the controls. ' * 8,
          style: TextStyle(
            color: i % 6 == 1 || i % 6 == 2
                ? const Color(0xffffffff)
                : const Color(0xff1f1e1b),
          ),
        ),
      ),
    ),
  );
}

/// How much paper the glass takes before it stops being glass.
class Swatches extends StatelessWidget {
  const Swatches({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.chrome,
    child: Column(
      children: [
        for (final (page, ink) in const [
          (Color(0xffffffff), Color(0xff1f1e1b)),
          (Color(0xff111111), Color(0xffffffff)),
          (Color(0xff2f6fb0), Color(0xffffffff)),
          (Color(0xffe8c84a), Color(0xff1f1e1b)),
        ])
          Expanded(
            child: ColoredBox(
              color: page,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Text(
                      'Lines of print that go by under the controls. ' * 60,
                      style: TextStyle(color: ink),
                    ),
                  ),
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (final paper in const [0, 10, 20, 30, 45, 60, 75])
                          GlassPane(
                            radius: 18,
                            tint: context.card.withValues(alpha: paper / 100),
                            child: SizedBox(
                              width: 104,
                              height: 64,
                              child: Center(child: Text('Paper $paper')),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
