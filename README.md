# paper_clay

The paper-and-clay design language shared by **Imprint**, **Folio**, **Platen** and **Ember**: warm paper
surfaces, near-black warm ink, one clay accent, serif headings over a plain sans body, hairline
borders instead of bevels and shadows. Built on [fluent_ui](https://pub.dev/packages/fluent_ui)
4.17.0 for Windows.

It is maintained here once. Each app depends on this package instead of keeping its own copy.
Since 0.2.0 its public API is frozen: see [Stability](#stability-and-how-it-grows).

## What is in it

| Library | Contents |
| --- | --- |
| `theme.dart` | `buildTheme(brightness)`, the `clay` accent, `chromeColor`, `Metrics` (radii, gaps, page measure) and the `Tokens` extension on `BuildContext` (`context.body`, `context.caption`, `context.card`, `context.stroke`, …). Fonts are ones Windows ships; nothing is downloaded. |
| `kit.dart` | The layout pieces: `AppSidebar`, `SideRow`/`SideItem`/`NewRow`/`SideLabel`, `SidebarToggle`, `AskBox`, `ResumeRow`, `EvidencePanel`, `SplitWithPanel`, `FloatingBar`, `Segmented`, `CountBadge`, `Dot`, `Kbd`, `ShortcutScope`, the command palette (`showCommandPalette`, `PaletteItem`), the settings dialog (`showSettingsDialog`, `SettingsPane`, `SettingRow`), and messages (`showMessage`, `dismissMessage`, `showToast`, `Toast`, `showProblem`, `PlainError`). It names no icon of any app; apps pass theirs in. |
| `common.dart` | Shared page widgets: `PageTitle`, `Prose`, `proseMaxWidth`, `pagePadding`, `Panel`, `Hint`, `ChipTone`, `iconLabel`, `SettingsSection`, `SettingsCard`, `PlainSettings`, `SideOrBelow`, `EmptyState`. |
| `window_frame.dart` | `WindowFrameTheme`, which tints the native title bar to the app's brightness over the app's own method channel, and `WindowFrame` (`connect`, `setDark`). |
| `icon_font.dart` | The bundled icon font: Phosphor Icons, regular weight, outlines scaled up by a fifth (`fonts/Phosphor.ttf`, MIT, see `fonts/Phosphor-LICENSE.txt`). `iconFont` is the family name to give `IconData`. |
| `paper_clay.dart` | Exports all of the above. |
| `agent.dart` | Since 0.3.0, and imported by name. One look for what an assistant does in an app: `AgentMark` and `agentGlyph`, `AgentPresenceChip` and `AgentPresenceDot`, `AgentTag`, `AgentWork` with `AgentWorkChip` and `AgentWorkRow`, `AgentTouched`, `AgentProposal`, `AgentAsk`. See [Assistant work](#assistant-work). |

## Using it in an app

1. **Depend on it** in the app's `pubspec.yaml`:

   ```yaml
   dependencies:
     paper_clay:
       git:
         url: https://github.com/ElliotCheung/paper_clay.git
         ref: v0.3.0          # a tag, so an app moves to a new look on purpose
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

## Assistant work

Every app in the family can be operated by an assistant over MCP. `agent.dart` is how that work is
shown, so it reads the same in each of them.

```dart
import 'package:paper_clay/agent.dart';
```

| When | Use |
| --- | --- |
| Naming an assistant anywhere: a heading, a sidebar row | `AgentMark`, the one glyph in its gold |
| The status bar says who is connected and what it is doing | `AgentPresenceChip`, or `AgentPresenceDot` beside your own words |
| An assistant asks to connect, or asks a question | `AgentAsk`: what it asks, what a yes allows and what it does not, the buttons |
| The list of what it did | `AgentWorkRow` per line, with an `AgentWork` state |
| A state on its own | `AgentWorkChip` |
| Something on the page is what it is working on | `AgentTouched` around it |
| A row or a card it had a hand in | `AgentTag('Added by assistant')`, or `compact: true` in a crowded row |
| A change it suggests, waiting for you | `AgentProposal`, with your Accept and Dismiss buttons |

Four rules make it one look. The widgets hold the first three; the fourth is for the app.

1. **One colour.** What an assistant did, proposes or touched is gold: `context.agentMark` on
   `context.agentSoft`. Nothing else in an app is gold.
2. **Gold is not approval.** Green is what the owner accepted. Finished assistant work stays gold
   (`AgentWork.done` is gold, not green) until they accept it, and then the app shows that its own
   way.
3. **Quiet when it is fine.** Finished work is its glyph and what it was. Any other state says so in
   words: `Working`, `Waiting for you`, `Refused`, `Failed`, `Ended`. What waits for the owner takes
   the app's warning colour, because it is the one thing here that needs them.
4. **Say what a yes means.** An `AgentAsk` gets a `description` of what the assistant will be able
   to do and what it will not, and always a way to decline.

The library only draws. It knows nothing of MCP or of an app's bridge: the app decides what an
assistant may do and passes in the words.

## What stays in each app

- The app shell (`shell.dart`) and its pages.
- Dialogs tied to the app's session (`humanDialog`, `showConfirm`, `showTextPrompt`, Imprint's `PaperDialog`).
- The app's icon names (`AppIcons`) and the app icon (`tool/draw_icon.dart`, `images/mark.png`).
- Widgets only one app uses, and ones that have drifted (below).
- The native window channel in `windows/runner`.

## Candidates to unify next

These exist in more than one app but have drifted, so they are not in the package yet. When they come, they come as new libraries (see below):

| Widget | Difference |
| --- | --- |
| `SectionTitle` | Imprint/Folio: a `trailing` widget beside the title. Ember: a `note` line under it and a top gap. |
| `SelectorBar` | Imprint: pill-shaped selection. Folio: an underline. |
| `StatusChip` | Each app's own states and icons; a shared chip that takes a tone, an icon and a label would fit all three. |
| Dialogs | Imprint's plain-sheet `PaperDialog` (in `widgets/paper.dart`) is newer than Folio's `ContentDialog` use. |
| Ember's `Meter`, `Stat`, `Sparkline`, `TileGrid`, `Notice`, `ChoiceCard`, `PageFrame` | Only in Ember so far. |

## Stability and how it grows

From 0.2.0 the apps can build on the package without reading its source again. The number says the
package is young, not that its API is loose: it promises more than
[semantic versioning](https://semver.org) asks of a 0.x version.

**What is frozen from 0.2.0 on.** Every public name in the five libraries, and the way each one is
called. A library added later is frozen the same way from the version that adds it: `agent.dart`
from 0.3.0.

- No widget, function, constant, token or enum value is removed or renamed.
- No argument is removed, renamed, made required, or given a narrower type.
- `paper_clay.dart` exports the five libraries above and nothing else.
- The values in `ChipTone` are final. Apps switch on every one of them, so a new tone would break
  their builds. The same holds for `AgentWork` and `AgentPresence`.

**Where it can still grow.** There are three ways, and none of them touches app code:

1. **A new optional argument** on something that exists, with a default that keeps today's
   behaviour. `AskBox(maxLines: 6)` came this way.
2. **A new library** for new widgets and tokens, for example `package:paper_clay/status.dart`. An
   app imports it on purpose. It is not added to `paper_clay.dart`, because every app already has
   widgets of its own (`StatusChip`, `Notice`, `SectionTitle`), and a name that arrived through the
   barrel could collide with one of them.
3. **Inside.** How a widget is built can change, and code can move to `lib/src/`, as long as the
   calls above keep working and the look stays what the changelog says it is.

A name that something better replaces is marked `@Deprecated`, with the replacement in the message,
and stays until 1.0.

**What a version number means.**

| Change | Version |
| --- | --- |
| A fix, with no change an app has to answer | patch: 0.2.x |
| A new optional argument, a new library, or a change of look worth describing | minor: 0.3.0, 0.4.0, … |
| Anything on the frozen list | not before 1.0.0, and then only on purpose, listed in the changelog |

**What holds it.** Two tests in `test/api/` fail when the promise is broken, so it does not rest on
memory:

- `api_lock_test.dart` calls every widget and function the way 0.2.0 allowed, once with the fewest
  arguments and once with all of them. It has to keep compiling, unchanged.
- `public_names_test.dart` compares the package with lists of names. `names_0.2.txt` is what 0.2.0
  published and `names_0.3.txt` what 0.3.0 did. They are never edited: a missing name fails.
  `names.txt` is what is published today: a new name fails until the list is regenerated, so nothing
  is added by accident.

CI runs both on every push, with the formatter and the analyzer.

## Changing the look

A change here changes every app that moves to the new version. Raise the version, describe the
visible change in `CHANGELOG.md`, tag it, and move each app's `ref` when you want it there.
`fluent_ui` updates land here first; the apps follow.

## Development

```powershell
flutter pub get
dart format lib test
flutter analyze
flutter test
```

After adding public API on purpose, add it to `CHANGELOG.md`, add its calls at the end of
`test/api/api_lock_test.dart`, and regenerate today's list of names. A version that publishes new
names also keeps a copy of that list as `test/api/names_<version>.txt`:

```powershell
$env:PAPER_CLAY_NAMES = 'write'; flutter test test/api; Remove-Item Env:PAPER_CLAY_NAMES
```

`tool/scale_icon_font.py` rebuilds `fonts/Phosphor.ttf` from a fresh Phosphor release (needs
fontTools; development only).

The repository has no licence file yet, and the choice of one is its owner's. The icon font is MIT
(`fonts/Phosphor-LICENSE.txt`).
