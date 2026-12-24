/// Since 0.5.0, and imported by name. The few colours and text sizes the apps
/// had each written out as numbers: the veil over a page, the shadow under a
/// sheet of paper, ink on a sheet that stays paper in the dark theme, and the
/// sizes between the ramp's steps.
///
/// ```dart
/// import 'package:paper_clay/tokens.dart';
/// ```
///
/// With these, a hex colour or a bare `fontSize` in an app is a sign that
/// something is missing here, as "paper_clay first" in the README says.
library;

import 'package:fluent_ui/fluent_ui.dart';

import 'theme.dart';

/// No colour at all: a border or a fill that is there for its size and not
/// to be seen, the resting state of a hover fill.
const noColor = Color(0x00000000);

/// The veil over the page while something light is open over it: the search,
/// a sidebar laid over a narrow window. (A question that has to be answered
/// takes `dialogScrim` from `surfaces.dart`, which is warmer and deeper.)
const scrim = Color(0x33000000);

/// A deeper veil, for words or a control laid over a scan or a picture, so
/// they read whatever is under them.
const scrimDeep = Color(0x66000000);

/// The shadow under a sheet of paper lying on the desk: a scan, a print. Wide
/// and soft (a blur of 12 to 16).
const sheetShadow = Color(0x291f1e1b);

/// The shadow under something small that is lifted off the page: a thumbnail
/// being dragged, a handle. Close and short (a blur of 2 to 4).
const liftShadow = Color(0x401f1e1b);

/// Ink on a sheet (`context.sheet`). A sheet stays paper in the dark theme,
/// so what is written on it stays dark too, and does not follow the theme's
/// ink.
const sheetInk = Color(0xff1f1e1b);

/// The quieter ink on a sheet: a note under a scan, a page number.
const sheetInk2 = Color(0xff5f5d57);

/// A sheet read by night, and the ink on it: for an app that turns a page of
/// its own dark in the dark theme, where its owner asks for that. It lies a
/// little above the desk, so its edge still shows. `context.sheet` is the
/// sheet that stays paper.
const nightSheet = Color(0xff262522);
const nightInk = Color(0xffe0dcd2);

/// The text sizes between the steps of the ramp in `theme.dart`. Each keeps
/// the line height its size needs, and each grows with the system's text
/// size as every `Text` does.
extension TextTokens on BuildContext {
  /// The smallest text there is: a label on a thumbnail, a page number in a
  /// strip. 10 on a line of 14. Use it sparingly, and never for a sentence.
  TextStyle get micro => caption.copyWith(fontSize: 10, height: 14 / 10);

  /// A key cap, a count, a unit beside a number: 11 on a line of 16.
  TextStyle get fine => caption.copyWith(fontSize: 11, height: 16 / 11);

  /// A dense row: a line of a list that has many. 13 on a line of 18, in the
  /// body's ink.
  TextStyle get small => body.copyWith(fontSize: 13, height: 18 / 13);

  /// The words on the one large button of a page. 16 on a line of 22.
  TextStyle get prominent => body.copyWith(fontSize: 16, height: 22 / 16);

  /// Running text that is read at length: the text of a book beside its
  /// scan. 16, with room between the lines.
  TextStyle get reading => bodyLarge.copyWith(fontSize: 16, height: 1.7);
}
