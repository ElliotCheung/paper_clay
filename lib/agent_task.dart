/// What an assistant is on: the kinds of work, each with a drawing of its own.
///
/// "Working" says that something is going on. It does not say what, and a
/// person who looks up from their own work wants to know that first. So the
/// mark of an assistant at work is drawn for the kind of work it is on: lines
/// being read, a scan being looked over, a pen that writes.
///
/// The app picks the kind, since only it knows what a request means there,
/// and passes it to the widgets of `agent.dart` and `agent_now.dart` as
/// `task:`. The kind goes with words that say the same ("Reading the track
/// titles") and never stands in for them.
///
/// Import it by name. `paper_clay.dart` does not export it:
///
/// ```dart
/// import 'package:paper_clay/agent_task.dart';
/// ```
library;

/// One kind of work.
///
/// More kinds may come, unlike the states in `AgentWork`: an app picks one of
/// these and does not switch over them all.
enum AgentTask {
  /// At work, and there is no more to say than that: the assistant's own
  /// line, written again and again.
  working,

  /// Reading what the app holds, words or values: lines of print, and an eye
  /// that runs along them.
  reading,

  /// Looking at a picture or a scan: a sheet, and a light that passes over it.
  looking,

  /// Listening to a recording: strokes that rise and fall with the sound.
  listening,

  /// Writing something down, a value, a correction, a suggestion: a pen, and
  /// the line it leaves.
  writing,

  /// Going over something closely, a search, a comparison, a check before a
  /// change is made: a glass that circles.
  checking,

  /// Putting things in another order, or joining and parting them: blocks,
  /// and one that hops to a new place.
  arranging,

  /// Making something whole out of parts, a file, a book: bricks laid one on
  /// another.
  building;

  /// The word for it, where the app has none of its own.
  String get label => switch (this) {
    working => 'Working',
    reading => 'Reading',
    looking => 'Looking',
    listening => 'Listening',
    writing => 'Writing',
    checking => 'Checking',
    arranging => 'Arranging',
    building => 'Building',
  };
}
