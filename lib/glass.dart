/// Liquid Glass for the Mac versions of the apps: what the system offers, and
/// a pane of it for the rare thing an app floats over its page by itself.
///
/// An app needs little of this. `window.dart` lays its window out on glass
/// where there is some, and holds these too. See "Glass on a Mac" in the
/// README for where glass belongs and where it does not.
library;

export 'src/glass/frame.dart' show GlassScroll;
export 'src/glass/head.dart' show WindowHandle;
export 'src/glass/look.dart'
    show Glass, GlassLook, GlassMaterial, GlassScope, GlassTokens, GlassWeight;
export 'src/glass/menu.dart';
export 'src/glass/pane.dart' show FloatBox, GlassPane;
