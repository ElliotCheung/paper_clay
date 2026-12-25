/// The window of an app and all that happens in it: the root, the sidebar and
/// the page beside it, the bar over a page, the search, the settings, what is
/// asked and what is said. It is laid out here for every system: flat on
/// Windows and Linux, on Liquid Glass on a Mac.
///
/// It holds `pieces.dart` and `look.dart` too, so a shell takes this one
/// import. What an assistant does is in `assistant.dart`.
library;

export 'dialogs.dart';
export 'glass.dart';
export 'kit.dart';
export 'pieces.dart';
export 'src/glass/frame.dart' show PaperFoot, PaperFrame;
export 'src/glass/head.dart' show BarItem, PaperBar;
export 'src/window/app.dart';
export 'src/window/page.dart';
export 'src/window/prompt.dart';
export 'src/window/theme_setting.dart';
export 'src/window/window.dart';
export 'window_frame.dart';
