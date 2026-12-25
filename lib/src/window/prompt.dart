import 'package:fluent_ui/fluent_ui.dart';

import '../../surfaces.dart';

/// A dialog that asks for one thing in writing: a name, a page number, a note.
///
/// It pops what was typed for [action], and null for Cancel and Esc. In one
/// line Enter sends it. An app whose dialogs are tied to a session shows it
/// with its own function; for any other there is [showPaperPrompt].
class PaperPrompt extends StatefulWidget {
  final String title;

  /// Over the field: what is asked for.
  final String label;
  final String initial;

  /// The verb on the button.
  final String action;

  /// Over the field and its label: what it is for, or how it is written.
  final String? help;
  final int maxLines;

  /// Typed unseen, as a password is.
  final bool secret;
  const PaperPrompt({
    super.key,
    required this.title,
    required this.label,
    this.initial = '',
    this.action = 'Save',
    this.help,
    this.maxLines = 1,
    this.secret = false,
  });

  @override
  State<PaperPrompt> createState() => _PaperPromptState();
}

class _PaperPromptState extends State<PaperPrompt> {
  late final _typed = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _send([String? _]) => Navigator.pop(context, _typed.text);

  @override
  Widget build(BuildContext context) => PaperDialog(
    constraints: const BoxConstraints(maxWidth: 540),
    title: Text(widget.title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.help case final help?) ...[
          Text(help),
          const SizedBox(height: 12),
        ],
        InfoLabel(
          label: widget.label,
          child: widget.secret
              ? PasswordBox(
                  key: const ValueKey('prompt-field'),
                  controller: _typed,
                  autofocus: true,
                  onSubmitted: _send,
                )
              : TextBox(
                  key: const ValueKey('prompt-field'),
                  decoration: fieldBox(context),
                  foregroundDecoration: fieldEdge,
                  controller: _typed,
                  autofocus: true,
                  minLines: 1,
                  maxLines: widget.maxLines,
                  onSubmitted: widget.maxLines == 1 ? _send : null,
                ),
        ),
      ],
    ),
    actions: [
      Button(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const ValueKey('prompt-ok'),
        onPressed: _send,
        child: Text(widget.action),
      ),
    ],
  );
}

/// Shows a [PaperPrompt]: what was typed, or null if it was left.
Future<String?> showPaperPrompt(
  BuildContext context, {
  required String title,
  required String label,
  String initial = '',
  String action = 'Save',
  String? help,
  int maxLines = 1,
  bool secret = false,
}) => showDialog<String>(
  context: context,
  barrierColor: dialogScrim,
  builder: (context) => PaperPrompt(
    title: title,
    label: label,
    initial: initial,
    action: action,
    help: help,
    maxLines: maxLines,
    secret: secret,
  ),
);
