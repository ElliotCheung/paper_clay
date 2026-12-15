/// The icon font every app in the family uses: Phosphor Icons, regular
/// weight, rounded line glyphs that sit with the warm paper-and-clay look.
/// It is bundled here once (fonts/Phosphor.ttf, MIT) with its outlines scaled
/// up by a fifth, so a glyph fills its box and every icon size in the layouts
/// holds (tool/scale_icon_font.py).
///
/// An app keeps its own icon names and maps each to a glyph, so one place
/// decides which glyph means what:
///
/// ```dart
/// abstract final class AppIcons {
///   /// plus
///   static const add = IconData(0xe3d4, fontFamily: iconFont);
/// }
/// ```
///
/// Keep the `IconData` const: a release build then keeps only the glyphs
/// that are used.
library;

/// The family name to give an icon's `IconData`. It is already qualified
/// with this package, which is how Flutter names a font a package bundles
/// (`TextStyle` and the release build's icon tree shaking both read it so),
/// so no `fontPackage:` is needed beside it.
const iconFont = 'packages/$iconFontPackage/$iconFontFamily';

/// The icon font's family as this package's pubspec declares it.
const iconFontFamily = 'Phosphor';

/// The package that bundles the icon font.
const iconFontPackage = 'paper_clay';
