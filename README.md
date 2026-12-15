# paper_clay

The paper-and-clay design language shared by **Imprint**, **Folio** and **Ember**: warm paper
surfaces, near-black warm ink, one clay accent, serif headings over a plain sans body, hairline
borders instead of bevels and shadows. Built on [fluent_ui](https://pub.dev/packages/fluent_ui)
4.17.0 for Windows.

It is maintained here once. Each app depends on this package instead of keeping its own copy.

## What is in it

| Library | Contents |
| --- | --- |
| `theme.dart` | `buildTheme(brightness)`, the `clay` accent, `chromeColor`, `Metrics` (radii, gaps, page measure) and the `Tokens` extension on `BuildContext` (`context.body`, `context.caption`, `context.card`, `context.stroke`, …). Fonts are ones Windows ships; nothing is downloaded. |
| `kit.dart` | The layout pieces: `AppSidebar`, `SideRow`/`SideItem`/`NewRow`/`SideLabel`, `SidebarToggle`, `AskBox`, `ResumeRow`, `EvidencePanel`, `SplitWithPanel`, `FloatingBar`, `Segmented`, `CountBadge`, `Dot`, `Kbd`, `ShortcutScope`, the command palette (`showCommandPalette`, `PaletteItem`), the settings dialog (`showSettingsDialog`, `SettingsPane`, `SettingRow`), and messages (`showMessage`, `showToast`, `Toast`, `showProblem`, `PlainError`). It names no icon of any app; apps pass theirs in. |
| `common.dart` | Shared page widgets: `PageTitle`, `Prose`, `proseMaxWidth`, `pagePadding`, `Panel`, `Hint`, `ChipTone`, `FieldLabel`, `iconLabel`, `SettingsSection`, `SettingsCard`, `PlainSettings`, `SideOrBelow`, `EmptyState`. |
| `window_frame.dart` | `WindowFrameTheme`, which tints the native title bar to the app's brightness over the app's own method channel, and `WindowFrame` (`connect`, `setDark`). |
| `icon_font.dart` | The bundled icon font: Phosphor Icons, regular weight, outlines scaled up by a fifth (`fonts/Phosphor.ttf`, MIT, see `fonts/Phosphor-LICENSE.txt`). `iconFont` is the family name to give `IconData`. |
| `paper_clay.dart` | Exports all of the above. |

## Using it in an app

1. **Depend on it** in the app's `pubspec.yaml`:

   ```yaml
   dependencies:
     paper_clay:
       git:
         url: https://github.com/<you>/paper_clay.git
         ref: v0.1.0          # a tag, so an app moves to a new look on purpose
   ```

   For local work on the package and an app together, use a path instead:
   `paper_clay: {path: ../paper_clay}`. Keep `fluent_ui` pinned to the same version as here.

2. **Icons.** Remove the app's own `fonts:` entry for Phosphor and its copy of `fonts/Phosphor.ttf`.
   The app keeps its icon names and points them at the package's font:

   ```dart
   import 'package:paper_clay/icon_font.dart';

   abstract final class AppIcons {
     /// plus
     static const add = IconData(0xe3d4, fontFamily: _font);
   }

   const _font = iconFont;
   ```

   `iconFont` is `packages/paper_clay/Phosphor`, the name Flutter gives a font that a package
   bundles, so no `fontPackage:` goes beside it (`TextStyle` and the release build's icon tree
   shaking both resolve it that way). Keep every `IconData` const, so a release build keeps only the
   glyphs that are used.

3. **Window frame.** Wrap the app as before and name the channel its Windows runner listens on:

   ```dart
   WindowFrameTheme(channel: 'imprint/window', child: child)
   ```

   The runner answers `setDark` (a bool) by tinting the title bar. That native code stays in each
   app's `windows/runner`.

4. **Imports.** Import `package:paper_clay/paper_clay.dart`, or one library at a time. An app that
   already has `ui/theme.dart`, `ui/widgets/kit.dart` and so on can keep those files as one-line
   re-exports (`export 'package:paper_clay/theme.dart';`), so its own imports don't change. Keep the
   re-exports one-to-one: `kit.dart` has a `showMessage`, and an app may have its own.

## What stays in each app

- The app shell (`shell.dart`) and its pages.
- Dialogs tied to the app's session (`humanDialog`, `showConfirm`, `showTextPrompt`, Imprint's `PaperDialog`).
- The app's icon names (`AppIcons`) and the app icon (`tool/draw_icon.dart`, `images/mark.png`).
- Widgets only one app uses, and ones that have drifted (below).
- The native window channel in `windows/runner`.

## Candidates to unify next

These exist in more than one app but have drifted, so they were left out of 0.1.0:

| Widget | Difference |
| --- | --- |
| `SectionTitle` | Imprint/Folio: a `trailing` widget beside the title. Ember: a `note` line under it and a top gap. |
| `SelectorBar` | Imprint: pill-shaped selection. Folio: an underline. |
| `StatusChip` | Each app's own states and icons; a shared chip that takes a tone, an icon and a label would fit all three. |
| Dialogs | Imprint's plain-sheet `PaperDialog` (in `widgets/paper.dart`) is newer than Folio's `ContentDialog` use. |
| Ember's `Meter`, `Stat`, `Sparkline`, `TileGrid`, `Notice`, `ChoiceCard`, `PageFrame` | Only in Ember so far. |

## Changing the look

A change here changes every app that moves to the new version. Raise the version, describe the
visible change in `CHANGELOG.md`, tag it, and move each app's `ref` when you want it there.
`fluent_ui` updates land here first; the apps follow.

## Development

```powershell
flutter pub get
flutter analyze
flutter test
dart format lib test
```

`tool/scale_icon_font.py` rebuilds `fonts/Phosphor.ttf` from a fresh Phosphor release (needs
fontTools; development only).

Choose a licence before making the repository public. The icon font is MIT (`fonts/Phosphor-LICENSE.txt`).
