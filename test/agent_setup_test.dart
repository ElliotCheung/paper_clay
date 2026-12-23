// What each host is told, and the way from choosing one to seeing it there.
import 'dart:convert';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/agent_setup.dart';

import 'support/app.dart';

const _server = AgentServer(
  'folio',
  program: r'C:\My apps\Folio\folio-mcp.exe',
  arguments: ['--key', 'KEY'],
);

void main() {
  group('what a host is told', () {
    const start = r'"C:\My apps\Folio\folio-mcp.exe" --key KEY';

    test('a command where the host has one', () {
      expect(
        _server.setupFor(AgentProgram.claudeCode),
        'claude mcp add --transport stdio --scope user folio -- $start',
      );
      expect(
        _server.setupFor(AgentProgram.codex),
        'codex mcp add folio -- $start',
      );
      expect(
        _server.setupFor(AgentProgram.pi),
        'pi mcp add folio --exposure direct -- $start',
      );
    });

    test('settings to paste where it has none', () {
      for (final host in [AgentProgram.claudeDesktop, AgentProgram.other]) {
        expect(jsonDecode(_server.setupFor(host)), {
          'mcpServers': {
            'folio': {
              'command': r'C:\My apps\Folio\folio-mcp.exe',
              'args': ['--key', 'KEY'],
            },
          },
        });
      }
    });

    test('how to take it out again, where we know it', () {
      expect(
        _server.removalFor(AgentProgram.claudeCode),
        'claude mcp remove folio --scope user',
      );
      expect(_server.removalFor(AgentProgram.codex), 'codex mcp remove folio');
      expect(_server.removalFor(AgentProgram.claudeDesktop), isNull);
    });
  });

  group('the dialog', () {
    late List<String> log;
    late ValueNotifier<bool> there;
    String? clipboard;

    Future<void> open(WidgetTester tester, {Size? size}) async {
      log = [];
      there = ValueNotifier(false);
      clipboard = null;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      await windowSize(tester, size ?? const Size(1000, 900));
      await tester.pumpWidget(app(const SizedBox.expand()));
      showAgentSetup(
        pageContext(tester),
        app: 'Folio',
        server: _server,
        onSave: (name) => log.add('save $name'),
        onDiscard: () => log.add('discard'),
        changes: there,
        connected: () => there.value,
        ask: 'Connect to Folio and tell me which book is open.',
        note: 'It suggests; you decide.',
      );
      await tester.pumpAndSettle();
    }

    Future<void> close(WidgetTester tester) async {
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.textContaining('Connect an assistant'), findsNothing);
    }

    testWidgets('a look costs nothing: no key is left behind', (tester) async {
      await open(tester);
      expect(log, ['save Claude Code']);
      await close(tester);
      expect(log, ['save Claude Code', 'discard']);
    });

    testWidgets('a copied command keeps its key, under the name chosen', (
      tester,
    ) async {
      await open(tester);
      await press(
        tester,
        find.byKey(const ValueKey('agent-program-AgentProgram.codex')),
      );
      expect(log, ['save Claude Code', 'save Codex']);
      await press(
        tester,
        find.descendant(
          of: find.byKey(const ValueKey('agent-setup')),
          matching: find.byType(Button),
        ),
      );
      await tester.pump();
      expect(clipboard, _server.setupFor(AgentProgram.codex));
      expect(find.text('Copied'), findsOneWidget);
      await close(tester);
      expect(log.last, 'save Codex');
    });

    testWidgets('it says when the assistant is there, and keeps the key', (
      tester,
    ) async {
      await open(tester);
      expect(find.textContaining('Not connected yet'), findsOneWidget);
      expect(find.byKey(const ValueKey('agent-connected')), findsNothing);
      there.value = true;
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('agent-connected')), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      expect(find.byKey(const ValueKey('agent-setup-help')), findsNothing);
      await close(tester);
      expect(log, ['save Claude Code']);
    });

    testWidgets('each host is told where to go and what to look at', (
      tester,
    ) async {
      await open(tester);
      final help = find.byKey(const ValueKey('agent-setup-help'));
      await tester.ensureVisible(help);
      await press(tester, help);
      await tester.pumpAndSettle();
      expect(find.textContaining('/mcp'), findsOneWidget);
      expect(find.text('claude mcp remove folio --scope user'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('agent-program-AgentProgram.claudeDesktop')),
      );
      await press(
        tester,
        find.byKey(const ValueKey('agent-program-AgentProgram.claudeDesktop')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Edit Config'), findsOneWidget);
      expect(find.textContaining('quit Claude Desktop'), findsOneWidget);
      expect(find.textContaining('mcp remove'), findsNothing);
      await close(tester);
    });

    testWidgets('it fits a small window with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, size: const Size(560, 480));
      expect(tester.takeException(), isNull);
      await close(tester);
    });
  });
}
