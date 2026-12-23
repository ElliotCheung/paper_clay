/// Setting up an assistant, from choosing it to seeing it connected.
///
/// Each app that an assistant can work with has a small MCP server beside it.
/// The program the assistant runs in has to be told of that server once, and
/// every such program is told in its own way. The apps had each shown one
/// command and stopped there: where to run it, what to do next and whether it
/// had worked was left to the person.
///
/// [showAgentSetup] goes the whole way in one dialog: which assistant, what
/// to run or paste and where, what to ask it first, and a line that turns
/// green when it has connected. If it does not, the same page says what to
/// look at.
///
/// The library knows nothing of the connection itself. The app makes the
/// pairing key, keeps it and says when the assistant is there.
///
/// Import it by name. `paper_clay.dart` does not export it:
///
/// ```dart
/// import 'package:paper_clay/agent_setup.dart';
/// ```
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';

import 'agent.dart';
import 'common.dart';
import 'kit.dart';
import 'surfaces.dart';
import 'theme.dart';

const _copy = IconData(0xe1ca, fontFamily: iconFont);
const _check = IconData(0xe182, fontFamily: iconFont);
const _chevronDown = IconData(0xe136, fontFamily: iconFont);
const _chevronRight = IconData(0xe13a, fontFamily: iconFont);

/// A program an assistant runs in, which starts the app's MCP server.
///
/// It can grow: name one, do not switch over all of them.
enum AgentProgram {
  claudeCode('Claude Code'),
  claudeDesktop('Claude Desktop'),
  codex('Codex'),
  pi('Pi'),

  /// Any other program that speaks MCP.
  other('Another');

  /// What it is called on its button.
  final String label;
  const AgentProgram(this.label);

  /// What it is called in a sentence, and in the app's list until the person
  /// connects: `Assistant` for one we have no name for.
  String get title => this == other ? 'Assistant' : label;
}

/// The app's MCP server as a host starts it: what it is called there, the
/// program, and what the program is given (the pairing key among it).
class AgentServer {
  final String name;
  final String program;
  final List<String> arguments;
  const AgentServer(
    this.name, {
    required this.program,
    this.arguments = const [],
  });

  /// What tells [host] of this server: a command to run once in a terminal,
  /// or what to add to its settings ([AgentProgram.claudeDesktop] and
  /// [AgentProgram.other]).
  String setupFor(AgentProgram host) => switch (host) {
    // `--scope user`: in every folder, not only the one it is run in.
    AgentProgram.claudeCode =>
      'claude mcp add --transport stdio --scope user $name -- $_start',
    AgentProgram.codex => 'codex mcp add $name -- $_start',
    AgentProgram.pi => 'pi mcp add $name --exposure direct -- $_start',
    // Written out: an encoder gives each argument a line of its own.
    AgentProgram.claudeDesktop || AgentProgram.other =>
      '{\n'
          '  "mcpServers": {\n'
          '    ${jsonEncode(name)}: {\n'
          '      "command": ${jsonEncode(program)},\n'
          '      "args": [${arguments.map(jsonEncode).join(', ')}]\n'
          '    }\n'
          '  }\n'
          '}',
  };

  /// The command that takes an earlier set-up out of [host] again; null where
  /// it is not done with a command, or we do not know it.
  String? removalFor(AgentProgram host) => switch (host) {
    AgentProgram.claudeCode => 'claude mcp remove $name --scope user',
    AgentProgram.codex => 'codex mcp remove $name',
    _ => null,
  };

  String get _start => [
    '"$program"',
    for (final a in arguments) a.contains(' ') ? '"$a"' : a,
  ].join(' ');
}

/// Shows how to connect an assistant to [app], in three steps, and says when
/// it is there.
///
/// [server] holds a pairing key that the app has just made. The app keeps
/// nothing yet: [onSave] is called with the assistant's name when the dialog
/// opens and whenever another one is chosen, and stores the key under that
/// name in place of the one before. If the person leaves without having taken
/// the command, [onDiscard] is called, so that a look costs nothing.
///
/// [connected] says whether the assistant with this key is connected now. It
/// is asked again whenever [changes] tells of something.
///
/// [ask] is the first thing to say to the assistant: something harmless that
/// makes it connect and shows that it works. [note] says what the assistant
/// may do in this app and what stays with the person. [where] is where the
/// app lists its assistants.
Future<void> showAgentSetup(
  BuildContext context, {
  required String app,
  required AgentServer server,
  required ValueChanged<String> onSave,
  required VoidCallback onDiscard,
  required Listenable changes,
  required bool Function() connected,
  required String ask,
  String? note,
  String where = 'Settings › Assistants',
  AgentProgram initial = AgentProgram.claudeCode,
}) => showDialog<void>(
  context: context,
  barrierColor: dialogScrim,
  builder: (context) => _AgentSetup(
    app: app,
    server: server,
    onSave: onSave,
    onDiscard: onDiscard,
    changes: changes,
    connected: connected,
    ask: ask,
    note: note,
    where: where,
    initial: initial,
  ),
);

class _AgentSetup extends StatefulWidget {
  final String app, ask, where;
  final String? note;
  final AgentServer server;
  final ValueChanged<String> onSave;
  final VoidCallback onDiscard;
  final Listenable changes;
  final bool Function() connected;
  final AgentProgram initial;
  const _AgentSetup({
    required this.app,
    required this.server,
    required this.onSave,
    required this.onDiscard,
    required this.changes,
    required this.connected,
    required this.ask,
    required this.note,
    required this.where,
    required this.initial,
  });
  @override
  State<_AgentSetup> createState() => _AgentSetupState();
}

class _AgentSetupState extends State<_AgentSetup> {
  late AgentProgram _host = widget.initial;

  /// The command was copied or selected, or the assistant came: from then on
  /// the key is in use somewhere, and is kept.
  bool _taken = false;
  bool _connected = false, _help = false;

  @override
  void initState() {
    super.initState();
    widget.changes.addListener(_look);
    _connected = widget.connected();
    // The app's settings tell their listeners, some of which are being built.
    scheduleMicrotask(() {
      if (mounted) widget.onSave(_host.title);
    });
  }

  @override
  void dispose() {
    widget.changes.removeListener(_look);
    if (!_taken) scheduleMicrotask(widget.onDiscard);
    super.dispose();
  }

  void _look() {
    final now = widget.connected();
    if (!mounted || now == _connected) return;
    setState(() {
      _connected = now;
      _taken = _taken || now;
    });
  }

  void _choose(AgentProgram host) {
    if (host == _host) return;
    setState(() => _host = host);
    widget.onSave(host.title);
  }

  bool get _pasted =>
      _host == AgentProgram.claudeDesktop || _host == AgentProgram.other;

  String get _them =>
      _host == AgentProgram.other ? 'the assistant' : _host.label;

  String get _how => switch (_host) {
    AgentProgram.claudeDesktop =>
      'In Claude Desktop, open Settings, then Developer, then Edit Config, '
          'and add this to the file. If it already has an "mcpServers" part, '
          'put only the "${widget.server.name}" entry into it.',
    AgentProgram.other =>
      'Add this to the settings where it lists its MCP servers. The names may '
          'differ a little there; the program and its arguments stay the same.',
    _ when Platform.isWindows =>
      'Open Terminal or PowerShell from the Start menu, paste this and press '
          'Enter. It holds from then on, in every folder.',
    _ =>
      'Open a terminal, paste this and press Enter. It holds from then on, in '
          'every folder.',
  };

  String get _start => switch (_host) {
    AgentProgram.claudeDesktop =>
      'Save the file, quit Claude Desktop completely and start it again. '
          'Then ask it:',
    AgentProgram.other => 'Start the assistant again. Then ask it:',
    _ => 'Start $_them, again if it was running. Then ask it:',
  };

  /// What to look at when it does not come, the likeliest first.
  List<Widget> _checks(BuildContext context) {
    final name = widget.server.name;
    final removal = widget.server.removalFor(_host);
    Widget line(String text) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(text, style: context.bodySecondary),
    );
    return [
      switch (_host) {
        AgentProgram.claudeCode || AgentProgram.codex => line(
          'Type /mcp in $_them. "$name" should be in the list, and connected. '
          'If it is not there, start $_them again.',
        ),
        AgentProgram.claudeDesktop => line(
          'Quit it from the icon beside the clock too: closing its window is '
          'not enough. "$name" should then be in its list of connectors.',
        ),
        _ => line(
          'See whether "$name" is in its list of MCP servers. If it is not, '
          'start it again.',
        ),
      },
      if (!_pasted)
        line(
          removal == null
              ? 'If it says that "$name" is there already, remove that one '
                    'first, then run the command above again.'
              : 'If it says that "$name" is there already, run this first, '
                    'then the command above again:',
        ),
      if (!_pasted && removal != null) ...[
        const SizedBox(height: 6),
        _Copied(removal, tooltip: 'Copy the command'),
      ],
      line(
        '${widget.app} has to be open, and one assistant is connected at a '
        'time. ${widget.where} shows whether another one is.',
      ),
      line(
        'If you moved ${widget.app} to another folder since, set the assistant '
        'up again.',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => PaperDialog(
    constraints: const BoxConstraints(maxWidth: 680, maxHeight: 860),
    title: Text('Connect an assistant to ${widget.app}'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.note case final note?) ...[
            Text(note, style: context.bodySecondary),
            const SizedBox(height: 18),
          ],
          _Step(
            1,
            'Which assistant do you use?',
            child: Segmented<AgentProgram>(
              keyPrefix: 'agent-program',
              items: [for (final h in AgentProgram.values) (h, h.label)],
              selected: _host,
              onChanged: _choose,
            ),
          ),
          _Step(
            2,
            _pasted ? 'Add this to its settings' : 'Run this once',
            note: _how,
            foot:
                'It holds a key that lets this assistant in without asking. The '
                'key is shown only now; do not pass it on. Forget the assistant '
                'in ${widget.where} to take it back.',
            child: _Copied(
              widget.server.setupFor(_host),
              key: const ValueKey('agent-setup'),
              tooltip: _pasted ? 'Copy the settings' : 'Copy the command',
              onTaken: () => _taken = true,
            ),
          ),
          _Step(
            3,
            'Say hello',
            note: _start,
            last: true,
            child: _Copied(widget.ask, plain: true, tooltip: 'Copy'),
          ),
          Semantics(
            liveRegion: true,
            child: _connected
                ? Notice(
                    key: const ValueKey('agent-connected'),
                    tone: ChipTone.ok,
                    title: Text(
                      '${_host.title} is connected. It comes back by itself '
                      'whenever ${widget.app} is open.',
                    ),
                  )
                : Row(
                    children: [
                      const AgentPresenceDot(AgentPresence.off),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Not connected yet. This line changes when '
                          '$_them connects.',
                          style: context.bodySecondary,
                        ),
                      ),
                    ],
                  ),
          ),
          if (!_connected) ...[
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: HyperlinkButton(
                key: const ValueKey('agent-setup-help'),
                onPressed: () => setState(() => _help = !_help),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_help ? _chevronDown : _chevronRight, size: 12),
                    const SizedBox(width: 6),
                    const Text('It does not connect'),
                  ],
                ),
              ),
            ),
            if (_help) ..._checks(context),
          ],
        ],
      ),
    ),
    actions: [
      FilledButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(_connected ? 'Done' : 'Close'),
      ),
    ],
  );
}

/// A numbered part of the way.
class _Step extends StatelessWidget {
  final int number;
  final String title;
  final String? note;
  final Widget child;

  /// Under the [child], in small.
  final String? foot;
  final bool last;
  const _Step(
    this.number,
    this.title, {
    this.note,
    this.foot,
    required this.child,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: last ? 14 : 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('$number. $title', style: context.bodyStrong),
        ),
        if (note case final note?) ...[
          const SizedBox(height: 2),
          Text(note, style: context.bodySecondary),
        ],
        const SizedBox(height: 8),
        child,
        if (foot case final foot?) ...[
          const SizedBox(height: 6),
          Text(foot, style: context.caption),
        ],
      ],
    ),
  );
}

/// Text to take along, with a button that copies it and says that it did.
class _Copied extends StatefulWidget {
  final String text, tooltip;

  /// Words to say, not something to type.
  final bool plain;

  /// It was copied, or some of it selected.
  final VoidCallback? onTaken;
  const _Copied(
    this.text, {
    super.key,
    required this.tooltip,
    this.plain = false,
    this.onTaken,
  });
  @override
  State<_Copied> createState() => _CopiedState();
}

class _CopiedState extends State<_Copied> {
  bool _done = false;

  @override
  void didUpdateWidget(_Copied old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) _done = false;
  }

  Future<void> _take() async {
    // From the press on, however long the clipboard takes: the dialog may be
    // closed before it answers.
    widget.onTaken?.call();
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (mounted) setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
    decoration: BoxDecoration(
      color: context.subtle,
      border: Border.all(color: context.stroke),
      borderRadius: Metrics.controlRadius,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: SelectableText(
              widget.text,
              style: widget.plain ? context.body : context.mono,
              onSelectionChanged: (selection, _) {
                if (!selection.isCollapsed) widget.onTaken?.call();
              },
            ),
          ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: widget.tooltip,
          child: Button(
            onPressed: _take,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_done ? _check : _copy, size: 14),
                const SizedBox(width: 6),
                Text(_done ? 'Copied' : 'Copy'),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
