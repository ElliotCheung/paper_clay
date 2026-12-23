/// One way to ask, and one way to say that a step failed.
///
/// The apps had each settled these for themselves, so a key did one thing
/// here and another there, and a failure was a dialog in one app and a line
/// that left by itself in the next. The rules they now share:
///
/// * **In a question, Enter changes nothing.** The button that leaves things
///   as they are has the focus, so Enter, Space and Esc all do that. The
///   action takes a click, or Tab and Enter. It is the same for every
///   question, so nobody has to know which kind this one is: a question is
///   asked only before what cannot be undone, and often comes up while the
///   person is typing.
/// * **In a line to fill in, Enter sends the line.** They typed it for that.
/// * **A step that failed stays until it is closed.** It may have happened
///   while they were elsewhere. A slip in what was just typed is before their
///   eyes: `showProblem` as it is, which leaves by itself.
///
/// Import it by name. `paper_clay.dart` does not export it:
///
/// ```dart
/// import 'package:paper_clay/dialogs.dart';
/// ```
library;

import 'package:fluent_ui/fluent_ui.dart';

import 'kit.dart';
import 'surfaces.dart';
import 'theme.dart';

/// A question with two answers: do it, or leave things as they are.
///
/// It is a [PaperDialog] that pops true for [action] and false for [keep].
/// Esc pops null: treat that as false. An app whose dialogs are tied to a
/// session shows it with its own function; for any other there is
/// [showPaperConfirm].
class PaperConfirm extends StatelessWidget {
  /// The question, or what will be done: `Delete 3 scans?`
  final String title;

  /// What will be lost and what will stay.
  final String? text;

  /// More than words, under [text]: a list of the files, say.
  final Widget? content;

  /// The verb and the thing: `Delete 3 scans`.
  final String action;

  /// The way back, which has the focus: `Cancel`, or what stays, such as
  /// `Keep them`.
  final String keep;

  /// Whether [action] takes something away for good. Its button is then red.
  /// The focus is the same either way.
  final bool destructive;
  final BoxConstraints constraints;
  const PaperConfirm({
    super.key,
    required this.title,
    this.text,
    this.content,
    required this.action,
    this.keep = 'Cancel',
    this.destructive = false,
    this.constraints = const BoxConstraints(maxWidth: 520),
  });

  @override
  Widget build(BuildContext context) => PaperDialog(
    constraints: constraints,
    title: Text(title),
    content: text == null && content == null
        ? null
        : SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (text != null) Text(text!),
                if (text != null && content != null) const SizedBox(height: 12),
                ?content,
              ],
            ),
          ),
    actions: [
      Button(
        autofocus: true,
        onPressed: () => Navigator.pop(context, false),
        child: Text(keep),
      ),
      FilledButton(
        style: destructive
            ? ButtonStyle(backgroundColor: WidgetStatePropertyAll(context.bad))
            : null,
        onPressed: () => Navigator.pop(context, true),
        child: Text(action),
      ),
    ],
  );
}

/// Asks with a [PaperConfirm], and says whether the answer was its [action].
/// Esc is a no.
Future<bool> showPaperConfirm(
  BuildContext context, {
  required String title,
  String? text,
  Widget? content,
  required String action,
  String keep = 'Cancel',
  bool destructive = false,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierColor: dialogScrim,
      builder: (context) => PaperConfirm(
        title: title,
        text: text,
        content: content,
        action: action,
        keep: keep,
        destructive: destructive,
      ),
    ) ??
    false;

/// Says that a step did not work: at the bottom of the window, where the
/// page can still be read and used, and until it is closed or another
/// message takes its place.
///
/// [title] says what did not happen, [help] what is still safe and what to
/// do next. The raw text goes in [details], folded away.
void showFailedStep(
  BuildContext context,
  String title, {
  String? help,
  String? details,
}) => showProblem(
  context,
  title,
  help: help,
  details: details,
  critical: true,
  stays: true,
);
