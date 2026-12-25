# paper_clay

The paper-and-clay design language shared by **Imprint**, **Folio**, **Platen**, **Ember** and
**Palimpsest**: warm paper surfaces, near-black warm ink, one clay accent, serif headings over a
plain sans body, hairline borders instead of bevels and shadows. Built on
[fluent_ui](https://pub.dev/packages/fluent_ui) 4.17.0, for Windows, Linux and macOS.

It is maintained here once. Each app depends on this package instead of keeping its own copy.
Since 0.2.0 its public API is frozen: see [Stability](#stability-and-how-it-grows). An app looks
here before it builds a widget of its own: see [paper_clay first](#paper_clay-first).

## What is in it

Four ways in, by what a file of an app is for. Each holds the ones before it but the last, so a file
takes one import, or two where an assistant's work is shown.

| Import | For | What is in it |
| --- | --- | --- |
| `look.dart` | a painter, a picture, a list of icons | The theme and its ink, the colours, the type, `Metrics`, the icon font, and `AppKeys`, which writes a key the way the computer does: `Ctrl K`, or `⌘ K` on a Mac |
| `pieces.dart` | a page, a widget | Rows, chips, cards, notices, fields, `Segmented`, `Meter`, `HandSlider`, `TileGrid`, `MenuButton`, a long list |
| `window.dart` | the shell and what it opens | `PaperApp`, `PaperWindow` and `PaperPage`; the sidebar; the bar over a page (`PaperFrame`, `PaperBar`, `PaperFoot`); the search, the settings, questions, prompts and messages; Liquid Glass on a Mac |
| `assistant.dart` | whatever shows an assistant's work | Who is there and what it is on, what it did, suggests, asks and hands over, and how it is set up |

They came with 0.8.0. The libraries they are made of are below. All of them stay, with the names
they have, so an app that imports those moves over when it wants to, a file at a time or not at all.

| Library | Contents |
| --- | --- |
| `theme.dart` | `buildTheme(brightness)`, the `clay` accent, `chromeColor`, `Metrics` (radii, gaps, page measure) and the `Tokens` extension on `BuildContext` (`context.body`, `context.caption`, `context.card`, `context.stroke`, …). Fonts are ones Windows ships; nothing is downloaded. |
| `kit.dart` | The layout pieces: `AppSidebar`, `SideRow`/`SideItem`/`NewRow`/`SideLabel`, `SidebarToggle`, `AskBox`, `ResumeRow`, `EvidencePanel`, `SplitWithPanel`, `FloatingBar`, `Segmented`, `CountBadge`, `Dot`, `Kbd`, `ShortcutScope`, the command palette (`showCommandPalette`, `PaletteItem`), the settings dialog (`showSettingsDialog`, `SettingsPane`, `SettingRow`), and messages (`showMessage`, `dismissMessage`, `showToast`, `Toast`, `showProblem`, `PlainError`). It names no icon of any app; apps pass theirs in. |
| `common.dart` | Shared page widgets: `PageTitle`, `Prose`, `proseMaxWidth`, `pagePadding`, `Panel`, `Hint`, `ChipTone`, `iconLabel`, `SettingsSection`, `SettingsCard`, `PlainSettings`, `SideOrBelow`, `EmptyState`. |
| `window_frame.dart` | `WindowFrameTheme`, which tints the native title bar to the app's brightness over the app's own method channel, and `WindowFrame` (`connect`, `setDark`). |
| `icon_font.dart` | The bundled icon font: Phosphor Icons, regular weight, outlines scaled up by a fifth (`fonts/Phosphor.ttf`, MIT, see `fonts/Phosphor-LICENSE.txt`). `iconFont` is the family name to give `IconData`. |
| `paper_clay.dart` | Exports all of the above. |
| `agent.dart` | Since 0.3.0, and imported by name. One look for what an assistant does in an app: `AgentMark` (a small drawing by hand, which moves while the assistant works) and `agentGlyph`, `AgentPresenceChip` and `AgentPresenceDot`, `AgentTag`, `AgentWork` with `AgentWorkChip` and `AgentWorkRow`, `AgentTouched`, `AgentProposal`, `AgentAsk`. See [Assistant work](#assistant-work). |
| `agent_now.dart` | Since 0.6.0, and imported by name. `AgentNow` for the foot of a sidebar: what the assistant is on now, and over it what waits for its owner, as a list of `AgentNeed` (`AgentNeedRow` for one by itself). See [Assistant work](#assistant-work). |
| `agent_task.dart` | Since 0.6.0, and imported by name. `AgentTask`: the kind of work, which decides what is drawn. Plain Dart, so a bridge can name it. See [Assistant work](#assistant-work). |
| `agent_rules.dart` | Since 0.4.1, and imported by name. Three small rules that let an assistant keep working while its owner moves about the app: `AgentHandles` (a name that stays), `AgentRevisions` (a count for each thing) and `AgentQueue` (a place to wait). Plain Dart; it draws nothing. See [Assistant work](#assistant-work). |
| `agent_setup.dart` | Since 0.6.2, and imported by name. `showAgentSetup`: connecting an assistant, from choosing it to seeing it there. See [Setting an assistant up](#setting-an-assistant-up). |
| `agent_work.dart` | Since 0.8.0, and imported by name. What an assistant hands its owner: `AgentReview`, the changes it suggests one at a time at the foot of the page; `AgentFinding` and `FindingTable`, what it took out of a document. See [Assistant work](#assistant-work). |
| `tokens.dart` | Since 0.5.0, and imported by name. The colours and text sizes the apps had written out as numbers: `noColor`, the veils `scrim` and `scrimDeep`, the shadows `sheetShadow` and `liftShadow`, `sheetInk` and `sheetInk2` for what is written on `context.sheet`, and `context.micro`, `context.fine`, `context.small`, `context.prominent` and `context.reading`. See [Text size, contrast and long lists](#text-size-contrast-and-long-lists). |
| `lists.dart` | Since 0.5.0, and imported by name. `SideList`: the rows of a long sidebar, built as they scroll into view. |
| `dialogs.dart` | Since 0.6.1, and imported by name. One way to ask and one way to say that a step failed: `PaperConfirm` with `showPaperConfirm`, and `showFailedStep`. See [Questions and failures](#questions-and-failures). |
| `glass.dart` | Since 0.8.0, and imported by name. What glass is made of, for an app that draws more of it than the window does: `Glass`, `GlassScope` and `GlassLook`, `GlassPane` and `FloatBox` for one pane, `GlassScroll`, `WindowHandle`, `MenuButton` and `paperMenu`. See [Glass on a Mac](#glass-on-a-mac). |
| `surfaces.dart` | Since 0.4.0, and imported by name. The quiet surfaces the apps had each drawn for themselves: `StatusChip`, `SectionTitle`, `Notice`, `Meter`, `ChoiceCard`, `PaperDialog` with `dialogScrim`, `fieldBox` and `fieldEdge` for a hairline text field, and `StartupProblem`. See [Shared surfaces](#shared-surfaces) and [Voice](#voice). |

## Using it in an app

1. **Depend on it** in the app's `pubspec.yaml`:

   ```yaml
   dependencies:
     paper_clay:
       git:
         url: https://github.com/ElliotCheung/paper_clay.git
         ref: v0.8.0          # a tag, so an app moves to a new look on purpose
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

3. **The window.** `PaperApp` is the root, and `PaperWindow` the window in it. The app says what is
   in them:

   ```dart
   import 'package:paper_clay/window.dart';

   Future<void> main() async {
     WidgetsFlutterBinding.ensureInitialized();
     await Glass.prepare(); // does nothing but on a Mac
     runApp(PaperApp(title: 'Ember', channel: 'ember/window', home: const Shell()));
   }

   PaperWindow(
     sidebar: (context, hide) => AppSidebar(name: 'Ember', onCollapse: hide, …),
     title: 'Cooling',
     onSearch: _search,
     onSettings: _settings,
     edge: true,
     page: PaperPage(title: 'Cooling', lead: 'Two fans, both quiet', children: […]),
   )
   ```

   `channel` is the one the app's Windows runner listens on. It answers `setDark` (a bool) by
   tinting the title bar; that native code stays in each app's `windows/runner`.

4. **Imports.** One of the [four](#what-is-in-it), by what the file is for. An app that has
   `ui/theme.dart`, `ui/widgets/kit.dart` and so on as one-line re-exports can keep them.

## The window

Four of the apps had each built the same window, a hundred and thirty lines of it, and it had to be
built again for a Mac. Now it is here, and each app fills it in.

| What the app gives | What the window does with it |
| --- | --- |
| `sidebar` | Stands beside the page, on a pane of glass on a Mac. Below `narrow` (900) it lies over the page and goes with Esc or a click beside it; `narrow: 0` keeps it beside the page always. `Ctrl B` hides and shows it |
| `title`, `actions` | A strip over the page while the sidebar is hidden, with the button that brings it back and the search. Without a title, the button alone in the corner |
| `notices` | What has to be read before the page, and stays: a demo, a step that did not finish |
| `page` | A `PaperPage` (a heading, a line under it, sections in a centred column) or anything else |
| `framed: true` | The page is a `PaperFrame`, with a bar and a foot of its own |
| `state` | A `SidebarState`, for an app whose menu or search shows the sidebar too |
| `onSearch`, `onSettings`, `shortcuts` | Keys that work anywhere in it, a Mac's Command where that is the key |

A page about one open thing, a document or a scan, has a bar with its tools: that is `PaperFrame`,
with `bar` (a `PaperBar` of `BarItem`s), `under` it, `foot` and the work itself as `child`. On paper
these are strips, one under the other. On a Mac the work fills the window and they float over it.

## Assistant work

Every app in the family can be operated by an assistant over MCP. `agent.dart` is how that work is
shown, so it reads the same in each of them.

```dart
import 'package:paper_clay/agent.dart';
```

| When | Use |
| --- | --- |
| The sidebar says what the assistant is on, and what waits for its owner | `AgentNow` at its foot: `doing: 'Reading the track titles'`, `on: 'Kind of Blue'`, and an `AgentNeed` for each thing that waits |
| Naming an assistant anywhere: a heading, a sidebar row | `AgentMark`, the written line in its gold |
| The assistant is on something now | `working: true` on `AgentMark`, `AgentPresenceChip`, `AgentTag` or `AgentTouched`, with the `task` it is on. `AgentWorkChip` and `AgentWorkRow` move by themselves for `AgentWork.working` |
| A status bar says who is connected and what it is doing | `AgentPresenceChip`, or `AgentPresenceDot` beside your own words |
| An assistant asks to connect, or asks a question | `AgentAsk`: what it asks, what a yes allows and what it does not, the buttons |
| The list of what it did | `AgentWorkRow` per line, with an `AgentWork` state and the `task` it was |
| A state on its own | `AgentWorkChip` |
| Something on the page is what it is working on | `AgentTouched` around it, `working: true` while it is |
| What it is working on is a card, with a surface, a hairline and round corners of its own | `AgentTouched(corners: Metrics.cardRadius)` around the card itself. The card's own edge is gone over in gold; there is no wash and no bar. Round a paragraph of running text, add `cornerMark: false` |
| It looks at a scan, or at a part of one | `AgentTouched(picture: true)` around the page or over that part. If the page can be enlarged, leave out the `label` and put an `AgentTag(compact: true, solid: true)` in the corner of the pane |
| A row or a card it had a hand in | `AgentTag('Added by assistant')`, or `compact: true` in a crowded row |
| A row or a card it asks something about | `AgentTag('Asks you', waiting: true)` |
| What it wants to do is on hold, and goes on by itself | `held: true` on `AgentTag` or `AgentMark` |
| A change it suggests, waiting for you | `AgentProposal`, with your Accept and Dismiss buttons |
| Several changes on a page, to go through one after another | `AgentReview` at the foot of that page, with `at` and `of` (`agent_work.dart`) |
| What it took out of a document for its owner | `AgentFinding` with a look at it and the buttons that copy or save it, and `FindingTable` for the whole table, each row with the place it was read (`agent_work.dart`) |

Five rules make it one look. The widgets hold the first four; the fifth is for the app.

1. **Gold is the assistant's hand.** What it did, proposes or touched is gold: `context.agentMark` on
   `context.agentSoft`. Nothing else in an app is gold.
2. **Clay is its owner's turn.** What waits for them is on plain paper with a hairline round it,
   under a clay bubble with a question in it: the app's one accent, as on the button that answers.
   What moves goes on by itself. What stands still in clay is theirs, so the two are told apart by
   colour, by shape and by whether they move. The bubble knocks three times when it appears and then
   rests: it may stand there for hours, and what waits patiently does not tug at a sleeve.
3. **Gold is not approval.** Green is what the owner accepted. Finished assistant work stays gold
   (`AgentWork.done` is gold, not green) until they accept it, and then the app shows that its own
   way.
4. **Quiet when it is fine.** Work under way is a small drawing and a light over plain words, never a
   block of colour. Finished work is its mark and what it was. Any other state says so in words:
   `Working`, `Waiting for you`, `Refused`, `Failed`, `Ended`.
5. **Say what a yes means.** An `AgentAsk` gets a `description` of what the assistant will be able
   to do and what it will not, and always a way to decline.

The library only draws. It knows nothing of MCP or of an app's bridge: the app decides what an
assistant may do and passes in the words.

**What it is on, and what it needs.** `AgentNow` answers the two questions a person has when they
look up from their own work, each in a place of its own:

```dart
import 'package:paper_clay/agent_now.dart';
import 'package:paper_clay/agent_task.dart';

AgentNow(
  'Claude Code',
  doing: 'Reading the track titles', // null when it is on nothing
  on: 'Kind of Blue',
  task: AgentTask.reading,
  needs: [
    AgentNeed('Asks about Blue Train', blocking: true, onPressed: openQuestion),
    AgentNeed('Drafts to approve', count: 3, onPressed: openInbox),
  ],
  onPressed: showActivity,
)
```

The assistant's own line keeps its place and its height whether it works or not, and what waits comes
up over it, so nothing under a person's hand moves. Requests can follow each other faster than words
can be read, so each is shown for at least `AgentNow.dwell`. `blocking` is for what the assistant
cannot go on without: a question it asked, a permission. It gets a card, and a screen reader says it.
Work that is finished and can be looked at any time is a plain row with a count.

**The drawings.** The mark of an assistant is one line written by hand, with the pen's tip at its
end. While the assistant works, the mark is drawn for the kind of work, twelve or thirteen times a
second from one clock, which stands still while the window is minimised or another one has the focus. A quiet subject is there all the time and ink moves over it, so the shape can be read
at any moment and no drawing is ever empty. Still, it is all in full ink: that is finished work.

| `AgentTask` | The drawing | On the page, in `AgentTouched` |
| --- | --- | --- |
| `working` | The assistant's own line, written and taken up again | A soft light goes over it |
| `reading` | Lines of print, and an eye that runs along them | A soft light goes over it |
| `looking` | A picture, and an eye that goes over the hill and up to the sun | Its edges glow and dim |
| `listening` | Strokes that rise and fall as sound does | With `progress`, a line is written along its foot |
| `writing` | A pen, and the line it leaves | The bar beside it is written by hand |
| `checking` | A glass that circles over lines | A soft light goes over it |
| `arranging` | Blocks that change places | The bar beside it is written by hand |
| `building` | Bricks laid one on another | The bar beside it is written by hand |

On a card (`AgentTouched(corners:)`) the same work shows on the card's own edge, in one line of
gold just inside its hairline. The line is whole where the assistant was, or wrote. While it works
the line is faint: a light goes over the card, or the line is written round it, and with `progress`
its foot is in full ink as far as the work is.

In a line of a list the mark at its start moves and a light goes over its words; the mark in its
`Working` pill stands still. Everything stands still where the system asks for no motion. An app that
passes its own `icon` keeps a still glyph.

### Keeping an assistant's place

The owner of an app opens another album, turns a page, opens a dialog. None of that should break
what an assistant is doing. `agent_rules.dart` holds the three rules the apps share for it:

```dart
import 'package:paper_clay/agent_rules.dart';
```

| The rule | Use | In the apps |
| --- | --- | --- |
| A name that stays | `AgentHandles<T>('a')`: `of(thing)` names a thing the first time it is asked for; the name never moves to another thing and is never used twice | Imprint's albums are `a0`, `a1`, … whatever is opened, added or filed |
| A count for each thing | `AgentRevisions<T>`: `bump` on a change, `current(thing, seen)` when an assistant sends back what it last saw | A change to one album or block does not make work on another one stale |
| A place to wait | `AgentQueue<T>`: `add` what cannot be done now, `settle` when the app is free | Folio holds edits while a dialog is open; Imprint holds proposals while an album is busy |

What an assistant may do, what counts as a conflict and what is said about it stay in each app.
The connection itself (the pipe, the helper, MCP) is still each app's own.

### Setting an assistant up

The program an assistant runs in has to be told of the app once, and each such program is told in its
own way. `agent_setup.dart` knows the ways, and goes along to the end of it:

```dart
import 'package:paper_clay/agent_setup.dart';

final key = newPairingKey();
showAgentSetup(
  context,
  app: 'Folio',
  server: AgentServer('folio', program: helper, arguments: ['--key', key]),
  onSave: (name) => settings.rememberHost(name, key),
  onDiscard: () => settings.forgetHost(hashOf(key)),
  changes: bridge,
  connected: () => bridge.connectedKeyHash == hashOf(key),
  ask: 'Connect to Folio and tell me which book is open.',
  note: 'It reads the open book and suggests changes. You accept or dismiss each one.',
);
```

1. **Offer it where the work begins**, not only in Settings: a quiet line on the start page until one
   assistant is set up, and an entry in the search. Never a banner.
2. **Switch the link on first** if it is off. Asking to set one up is asking for that.
3. **`ask` is harmless.** It makes the assistant connect and changes nothing.
4. **A key is kept only when it was taken.** Someone who looks and leaves has not let anything in.
5. The same steps are in the app's `docs/assistants.md`, for whoever reads before they start.

## Shared surfaces

The pieces every app had drawn for itself, a little differently each time. `surfaces.dart` holds one
of each, so a status, a notice or a dialog looks and reads the same in all four.

```dart
import 'package:paper_clay/surfaces.dart';
```

| When | Use |
| --- | --- |
| A row or a card has a state worth a word | `StatusChip('Needs review', tone: ChipTone.warn)` |
| A page has parts that need names | `SectionTitle('Fans')`, with a `note` under it, an `aside` or a `trailing` widget beside it. `serif: true` on a reading page |
| Something on this page is worth knowing while it lasts | `Notice(title: Text(…))`, with a `tone`, one `action` and, if it can be put away, `onClose` |
| Something just happened and needs no answer | `showMessage` from `kit.dart`, which goes away again |
| How full, how far, how hot | `Meter(0.4)` beside the number in words |
| One of a few ways to go, each worth a line of explanation | `ChoiceCard`, one per way, with `selected` on the one in force |
| A question that has to be answered before anything else | `showPaperConfirm`, or a `PaperConfirm` in the app's own dialog function |
| A dialog that is more than a question | `PaperDialog` in `showDialog`, with `dialogScrim` as the barrier colour |
| A step that did not work | `showFailedStep` |
| A text field on paper | `TextBox(decoration: fieldBox(context), foregroundDecoration: fieldEdge)` |
| The app could not start | `StartupProblem` in place of the shell |

What they share:

1. **State is in the words.** A colour and a glyph go with the words and never stand in for them.
   The five tones are the ones `ChipTone` already had: neutral, accent, ok, warn, bad.
2. **Quiet when it is fine.** A notice with one sentence is set in plain weight on a soft fill. Only
   a notice with more to read under it gets a strong first line.
3. **One thing to do.** A notice has room for one action. A dialog puts its main button last, and
   every button is wide enough to hit.
4. **No motion that was not asked for.** What moves here moves for 140 ms, and not at all when
   Windows is set to show no animations.

The library only draws. What the words say is the app's; see [Voice](#voice).

### Questions and failures

`dialogs.dart` holds these three rules, so that a key does the same thing in every app and a failure
is found where the last one was.

```dart
import 'package:paper_clay/dialogs.dart';
```

1. **In a question, Enter changes nothing.** The button that leaves things as they are has the focus:
   Enter, Space and Esc all do that. The action takes a click, or Tab and Enter. It is the same for
   every question, red button or not. A question is asked only before what cannot be undone, it can
   come up while the person is typing, and they should not have to work out which kind it is. In a
   dialog an app builds itself, give that button `autofocus: true`.
2. **In a line to fill in, Enter sends the line.** They typed it for that.
3. **A step that failed stays until it is closed**, at the bottom of the window (`showFailedStep`). It
   may have failed while they were elsewhere. It is not a dialog: the page can still be read and used,
   and the next message takes its place. A slip in what was just typed is before their eyes and
   leaves by itself (`showProblem`). What worked is a toast, or nothing. A failure that says what
   became of files on disk, and so has to be read before going on, may still be a dialog.

## Glass on a Mac

On macOS 26 and later an app can stand on Apple's Liquid Glass. The glass is the system's own
(`NSGlassEffectView`, hosted under Flutter's controls), so it bends and lights what is under it as
Apple's apps do, and it follows Reduce Transparency and Increase Contrast by itself. It is still
paper_clay: the glass is tinted with the paper of the theme, so ink keeps its contrast.

An app on `PaperApp` and `PaperWindow` has it by itself. It needs `await Glass.prepare();` in `main`,
and in `macos/Runner/MainFlutterWindow.swift`, so the work runs up under the title bar and the
window's three buttons stand on the sidebar:

```swift
import paper_clay
…
PaperClayWindow.adopt(self)
```

| The system | What floats is |
| --- | --- |
| macOS 26 and later, built with Xcode 26 or later | Liquid Glass |
| macOS 12 to 15 | frosted paper, blurred by Flutter |
| the same with Reduce Transparency | solid paper with a hairline |
| Windows and Linux, or an app without a `GlassScope` | nothing: strips and panels on paper |

`context.glass.floats` says whether anything does. How much of the work the sidebar, the head and the
foot cover is `MediaQuery.paddingOf(context)` inside it, as with a phone's notch. Give a list that
padding, and its first line starts clear of the glass and scrolls under it; put a `GlassScroll`
round it, and its scroll bar keeps clear too.

A page that is one column has it simpler, in a `PageScroll`, which `PaperPage` is built on. It ends
where the glass begins and still goes on under it, and a place it is told to show
(`Scrollable.ensureVisible`) is never under the head. What the keyboard moves to in a `PaperFrame` is
brought clear by itself. `PaperWindow(edge: true)` says that the page does one of these; any other
page is kept below the head whole.

**Where glass goes, and where it does not:**

- Only on what floats: the sidebar, the bar, a menu, a dialog, the search, what stands at the foot.
  Never on the work: a page, a list, a card on a page stays paper.
- Never glass on glass. What stands on a pane has no surface of its own: `context.well` is a step
  down and `context.plate` a step up, on paper and on glass alike.
- In a `PaperBar`, one pane for what belongs together. Words that only say something stand between
  the panes, without one (`BarItem.words`). One button at most has a `tint`: the one that matters.
- A bar's empty part moves the window, and a double click on it does what the person chose for title
  bars. `WindowHandle` is that part, for a head of your own.

Glass can be judged on a Mac only. `.github/workflows/mac.yml` builds `example/` on one and takes
pictures of it in each of its states (`tool/mac_pictures.sh`). A widget test gives the look by hand:
`PaperApp(look: GlassLook(GlassMaterial.frosted), …)`, or a `GlassScope` with the same `look`.

## Text size, contrast and long lists

Three things every piece here holds to, and every piece an app builds should too.

**Text grows.** Windows has a setting for larger text, and Flutter passes it to every `Text`. So a
row that holds words is given a least height, never a height: `constraints: BoxConstraints(minHeight:
34)`, not `height: 34`. `SideRow`, `Segmented`, the settings tabs and the chips do this, and
`test/text_scale_test.dart` lays them out at 1, 1.5 and 2 times the usual size.

**Small text can be read.** Every ink reads at 4.5:1 or better on the page, the chrome and a card,
in both themes (`test/contrast_test.dart`). The quietest, `context.text3`, is for a caption or a key
cap. For the sizes between the ramp's steps there are names, so no app writes a `fontSize`:

| Use | For |
| --- | --- |
| `context.micro` (10) | a label on a thumbnail, a page number in a strip; never a sentence |
| `context.fine` (11) | a key cap, a count, a unit beside a number |
| `context.small` (13) | a line of a dense list |
| `context.prominent` (16) | the words on the one large button of a page |
| `context.reading` (16) | running text read at length |

And for the colours that are not the theme's: `noColor`, `scrim` and `scrimDeep` (a veil over the
page, a deeper one over a picture), `sheetShadow` and `liftShadow`, `sheetInk` and `sheetInk2` (a
sheet stays paper in the dark theme, so its ink stays dark).

**Long lists build what is in view.** The search does it by itself: give `showCommandPalette` every
item and say how many may be listed with `most:`. A sidebar of every album or book is a `SideList`
in `AppSidebar(body:)`. An app's own long list is a `ListView.builder`, never a `Column` in a
`SingleChildScrollView`.

Messages (`showMessage`, `showToast`, `showProblem`) belong to the window they were shown in, one at
a time in each. A problem that still holds can be made to stay until it is closed (`stays: true`).

## Voice
The look is half of what makes these apps feel the way they do. The other half is how they speak.
They are tools someone made for themselves, and they should sound like it: a person who knows the
work, says what is going on, and leaves the decision where it belongs. These rules hold in every
app, for every label, message, empty page and dialog.

1. **Plain words.** Write it the way you would say it across a desk. No codes, no jargon, no
   capitals for emphasis. The detail someone would need to help goes underneath, where it can be
   copied (`StartupProblem(details:)`, `PlainError`).
2. **A button says what it does.** A verb and the thing: `Move 12 files`, `Keep both`, `Stop the
   fan curve`. Never `OK`, `Yes` or `Submit` on something that changes anything.
3. **Always a way back.** Every dialog can be left without doing anything, and says so (`Cancel`,
   `Not now`). What can be undone is done at once, with an Undo beside the message that says so.
4. **Ask before what cannot be undone, and only then.** The question names what will be lost and
   what will stay. A question nobody needed teaches people to click through the one that mattered.
5. **No blame.** A problem says what happened, what is still safe and what to do next. Not
   `invalid`, `illegal`, `failed to`, and never an exclamation mark.
6. **Quiet when all is well.** No banner for a thing that simply worked. Colour, weight and motion
   are for what needs the person, so that they still mean something when they appear.
7. **Honest about a guess.** When the app worked something out (a match, a reading, a suggestion),
   it says that it is a guess and shows what it rests on. It never rounds a doubt up to a fact.
8. **The owner decides.** The app and any assistant suggest. Nothing is sent, deleted or
   overwritten by itself. A no is as easy to give as a yes: no ticked boxes, no nagging, no count
   of days, no button made small on purpose.
9. **An empty page is a place to start.** It says what will be here and gives the one way to begin
   (`EmptyState`).

| Instead of | Write |
| --- | --- |
| `Error: operation failed (0x80070005)` | `Could not save the tags. The file is open in another program. Close it there and try again.` with the code under it |
| `Are you sure?` `Yes` `No` | `Delete 3 scans? The pages on disk stay where they are.` `Delete 3 scans` `Cancel` |
| `Success!` | nothing, or `Saved` for a moment |
| `Invalid input` | `A name cannot contain / or \.` |
| `No data` | `Nothing scanned yet. Put a page on the glass and press Scan.` |
| `AI match: Kind of Blue` | `Probably Kind of Blue. Matched on the disc's track lengths.` |

## paper_clay first

An app builds on this package before it builds anything of its own. For anyone working on one of the
apps, a person or an assistant:

1. **Look here first.** Before writing a widget, a colour, a gap, a text style, a dialog or a
   message surface, look for it in the tables above. If it is here, use it as it is.
2. **Do not copy and adjust.** A copy in an app drifts, and then there are two. If a piece here is
   close but not right, change it here: a new optional argument keeps every other app as it was.
3. **No raw values.** Colours come from `Tokens` and `KitTokens`, sizes from `Metrics`, text styles
   from `context.body`, `context.caption`, `context.serif(…)` and the rest. A hex colour or a bare
   `fontSize` in an app is a sign something is missing here.
4. **New and only one app needs it:** build it in the app from these tokens, and keep it there.
5. **The second app needs it:** move it here, with tests and a line in the changelog, then delete both
   copies. That is how the window, the prompt and the slider came here.
6. **Assistant work** is shown with `agent.dart`, and words follow [Voice](#voice).
7. **Move on purpose.** An app pins a tag. It moves to a new one in a change of its own, and lets
   `flutter pub get` write the lock file.

## What stays in each app

- What is in its window (`shell.dart`): the rows of the sidebar, what the search finds, its pages.
- The function that shows a dialog tied to the app's session (`humanDialog`), with `PaperConfirm`,
  `PaperPrompt` or `PaperDialog` in it.
- The app's icon names (`AppIcons`) and the app icon (`tool/draw_icon.dart`, `images/mark.png`).
- Widgets only one app uses, and ones that have drifted (below).
- The native window channel in `windows/runner`.

## Candidates to unify next

The window, the prompt for one line, the theme setting, the slider and the grid of tiles came in with
0.8.0. These are still each app's own, and come the same way when a second app needs them:

| Widget | Where it stands |
| --- | --- |
| The panel of an assistant | Folio's and Palimpsest's `ui/assistant.dart` are the same but for the words. The first to come, once a third app has one: then it is plain what differs. |
| How settings are kept | Four apps write a file of settings in nearly the same way. It draws nothing, so it may belong in a package of its own. |
| `SelectorBar` | Imprint: a filled tab. Folio: an underline. `Segmented` already covers a short choice; one of the two looks has to win first. |
| Imprint's `Fold`, `Happens`, `QuestionCard`, `FootBar`, `ReadingPage`, `LinkAction` | Only in Imprint so far. |
| Ember's `Stat`, `Sparkline` | Only in Ember so far. |

## Stability and how it grows

From 0.2.0 the apps can build on the package without reading its source again. The number says the
package is young, not that its API is loose: it promises more than
[semantic versioning](https://semver.org) asks of a 0.x version.

**What is frozen from 0.2.0 on.** Every public name in the five libraries, and the way each one is
called. A library added later is frozen the same way from the version that adds it: `agent.dart`
from 0.3.0, `surfaces.dart` from 0.4.0, `agent_rules.dart` from 0.4.1, `tokens.dart` and
`lists.dart` from 0.5.0, `agent_now.dart` and `agent_task.dart` from 0.6.0,
`dialogs.dart` from 0.6.1, `agent_work.dart`, `glass.dart` and the four ways in from 0.8.0.

- No widget, function, constant, token or enum value is removed or renamed.
- No argument is removed, renamed, made required, or given a narrower type.
- `paper_clay.dart` exports the five libraries above and nothing else, and none of the libraries that
  were there before 0.8.0 gains a name.
- The values in `ChipTone` are final. Apps switch on every one of them, so a new tone would break
  their builds. The same holds for `AgentWork` and `AgentPresence`. `AgentTask` is the exception, and
  says so: an app names the kind of work and never switches over all of them, so a new kind of work
  can be added.

**Where it can still grow.** There are three ways, and none of them touches app code:

1. **A new optional argument** on something that exists, with a default that keeps today's
   behaviour. `AskBox(maxLines: 6)` came this way.
2. **A new name** in one of the four ways in, which is where new widgets and tokens go. An app that
   takes those has agreed to that: if it has a widget of its own by the same name, its own wins
   where it is declared, and an import can `hide` the other. The older libraries keep to the names
   they have, so nothing collides in an app that takes those.
3. **Inside.** How a widget is built can change, and code can move to `lib/src/`, as long as the
   calls above keep working and the look stays what the changelog says it is.

A name that something better replaces is marked `@Deprecated`, with the replacement in the message,
and stays until 1.0.

**What a version number means.**

| Change | Version |
| --- | --- |
| A fix, with no change an app has to answer | patch: 0.2.x |
| A new optional argument, a new name, or a change of look worth describing | minor: 0.3.0, 0.4.0, … |
| Anything on the frozen list | not before 1.0.0, and then only on purpose, listed in the changelog |

**What holds it.** Two tests in `test/api/` fail when the promise is broken, so it does not rest on
memory:

- `api_lock_test.dart` calls every widget and function the way 0.2.0 allowed, once with the fewest
  arguments and once with all of them. It has to keep compiling, unchanged.
- `public_names_test.dart` compares the package with lists of names. `names_0.2.txt` is what 0.2.0
  published, `names_0.3.txt` what 0.3.0 did, and so on to `names_0.8.txt`. They are never edited: a
  missing name fails.
  `names.txt` is what is published today: a new name fails until the list is regenerated, so nothing
  is added by accident.

CI runs both on every push, with the formatter and the analyzer.

## Changing the look

A change here changes every app that moves to the new version. Raise the version, describe the
visible change in `CHANGELOG.md`, tag it, and move each app's `ref` when you want it there.
`fluent_ui` updates land here first; the apps follow.

## A new Flutter

The package and the apps are built with the newest stable Flutter. It is pinned by version, commit
and SHA-256 in `tool/flutter.pin`, the one place in each repository that names it: the scripts and
the checks on GitHub read it there.

One build stays behind: Palimpsest's app for Intel Macs, because Flutter tests on none of those
since 3.50. Its pin is `tool/flutter-intel-mac.pin`, in Palimpsest and here, and the checks run on
both. So the package uses nothing that only the newer one has. Move that pin only to a version
that was tried on an Intel Mac.

To move to a new one, on a branch in each repository:

1. **Pin it.** `tool/pin_flutter.py` says what is pinned and what the newest is.
   `tool/pin_flutter.py <version> . ../ember ../palimpsest` pins it in the folders named, from
   Flutter's own list of releases.
2. **Here first.** Run the four commands under "Development" with it, push, and wait for both
   checks (CI and Mac).
3. **Then each app.** `tool/bootstrap_flutter` installs it, `flutter pub get` in the app's folder
   writes `pubspec.lock` (Flutter chooses the versions of a few packages itself), and the build
   script runs the rest. An app that GitHub does not check has to be built on Windows by someone
   before it counts as tested.
4. **Merge.** When only the last number moved (3.50.4 to 3.50.5), once everything has passed. A
   bigger step waits for the owner, because it can change how the apps look and feel: read what
   Flutter says it changes, compare pictures from before and after, and show them.

This is no reason for a new version of the package or of an app: what the apps take from here stays
the same. An installed app gets the new Flutter with its next release.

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

`test/golden_test.dart` compares pictures of the main pieces, in both themes, with the ones in
`test/goldens/`. Text in them is set in the test font, so they hold colour, spacing and shape but
not letters; the note at the top of the file says why, and how to make them again after a change of
look that is meant.

`tool/scale_icon_font.py` rebuilds `fonts/Phosphor.ttf` from a fresh Phosphor release (needs
fontTools; development only).

The repository has no licence file yet, and the choice of one is its owner's. The icon font is MIT
(`fonts/Phosphor-LICENSE.txt`).
