# Changelog

## 0.8.1 — 2026-12-26

Three small repairs. No name has been added, renamed or removed, and an app that moves here from 0.8.0
has nothing to change.

- `TileGrid` takes a column away only where that spares a tile standing alone. Seven tiles in three
  columns went to two, and one still stood alone.
- The rows of the search show an arrow, as every other list does. The hand is for links, on all three
  systems.
- Words in a fixed width are in Menlo on a Mac that has no Consolas, and no longer in Courier New.

Inside the package, what two or three files each had for themselves is there once: the glyphs of the
small buttons, the paper a menu and a dialog stand on, and the way a piece says to a screen reader what
it is. Nothing looks or answers differently for it.

The checks run on Flutter 3.50.4 and on 3.47.9, which an app for Intel Macs is still built with.
`tool/flutter.pin` and `tool/flutter-intel-mac.pin` name the two, and `tool/pin_flutter.py` moves an app
to a newer one ("A new Flutter" in the README).

## 0.8.0 — 2026-12-25

The package has a new shape: one window that every app fills in, and four ways in, by what a file is
for. Every call an app makes today still compiles. Nothing has been removed or renamed, and an app
that changes nothing looks as it did. Each moves to the new shape when it wants to.

### Added

- **Four ways in.** An app wrote up to eight imports at the head of a file, and had to know which
  library each piece had come in with. Now there is `look.dart` for a painter, `pieces.dart` for a
  page, `window.dart` for the shell and `assistant.dart` for an assistant's work. Each of the first
  three holds the one before it. New pieces go there; the older libraries keep the names they have.
- **The window** (`window.dart`). Four apps had each built the same one.
  - `PaperApp` is the root: the theme in both kinds of light, the title bar in its colour, and glass
    where the system has it.
  - `PaperWindow` is the sidebar and the page, the strip while the sidebar is hidden, the sidebar
    over the page in a narrow window, the notices before the page, and the keys for all of it.
    `SidebarState` is for an app that shows and hides the sidebar from elsewhere too.
  - `PaperPage` is a page of sections under a heading, and `PageScroll` the column it scrolls in.
  - `PaperFrame`, with a `PaperBar` of `BarItem`s and a `PaperFoot`, is the page about one open
    thing: its tools at the head, what is picked or suggested at the foot.
- **Liquid Glass on a Mac.** On macOS 26 and later the sidebar, the bar, menus, dialogs, the search
  and what stands at the foot of a page float over the work on Apple's own glass, tinted with the
  paper of the theme. Before macOS 26 they are frosted paper, and solid paper where the person asked
  the system for less transparency. The window above lays itself out for it, so an app has it with
  `await Glass.prepare()` in `main` and `PaperClayWindow.adopt(self)` in its Mac runner. On Windows
  and Linux nothing changes.
  - `glass.dart` is what it is made of, for an app that draws more of it: `GlassPane` and `FloatBox`
    for one pane, `MenuButton` and `paperMenu`, `GlassScroll` for scroll bars that keep clear of
    what floats, `WindowHandle` for an empty part of the head that moves the window.
  - `context.glass`, `context.onGlass`, `context.well` and `context.plate` are for a widget that
    stands on paper in one place and on glass in another.
- **Pieces that two or three apps had each for themselves:** `PaperPrompt` with `showPaperPrompt`,
  which asks for one line; `ThemeSetting`, the row that chooses the light; `HandSlider`, drawn with
  `Hand`; and `TileGrid`.
- `AppKeys`: a key with the command key of the computer (`AppKeys.command`), and its name as that
  computer writes it (`AppKeys.name`: `Ctrl K`, or `⌘ K` on a Mac). `Kbd` writes it that way by
  itself.
- `agent_work.dart`, imported by name (`import 'package:paper_clay/agent_work.dart';`): what an
  assistant hands its owner.
  - `AgentReview` goes through suggested changes one at a time, along the foot of the page they are
    for. The page stays in view, so each is decided where it would be made; the way back and on and
    the buttons stay under the same hand from one change to the next.
  - `AgentFinding` is one thing it took out of a document, a table or a text: what it is, how much
    of it and from where, a look at it, and what can be done with it. `caution` says what its owner
    should know before they rely on it.
  - `FindingTable` is such a table. Figures stand under each other, and each row can say where it was
    read, so a figure is checked against the page in one press. A row that was not found where it
    says carries a warning.
- `nightSheet` and `nightInk` in `tokens.dart`: a sheet read by night, and the ink on it, for an app
  that turns a page of its own dark in the dark theme. `context.sheet` stays paper in both.
- The package has a Mac half (Swift, in `macos/`). It is built for the Mac only: on Windows and Linux
  nothing native is added to an app.
- `example/`, a window to look at the glass in, and a check that builds it on a Mac and takes
  pictures of it.

### Fixed

- On a Mac the button for the sidebar names the key there is: ⌘B, not Ctrl+B.
- `EvidencePanel` cuts a title that is too long for it, where it ran over its edge, and gives its
  subtitle the room there is.

### For the apps

- **Palimpsest** is on the new window. Its Mac version has the glass; on Windows and Linux it looks
  as it did.
- **Folio, Imprint, Platen and Ember** need nothing. When one moves over, its own window, prompt,
  theme setting, slider and tiles go, and it is ready for a Mac as far as the look goes.
  - Imprint has a `showMessage` and Platen a `StartupProblem` of its own: where a file takes a way in
    and that one, `hide` the package's.

## 0.7.0 — 2026-12-24

Every call an app makes today still compiles. Nothing has been removed or renamed. An app that
changes nothing looks as it did.

### Added

- **`AgentTouched(corners:)`, for a card the assistant is at.** `AgentTouched` was drawn for a row
  or a paragraph: a wash behind it, a bar beside it, a line along its foot and the mark in the
  corner. Round a card, which has a surface, a hairline and round corners of its own, that is four
  signals, and two of them the wrong shape: a square block of colour behind a round card. With the
  card's `corners` (`Metrics.cardRadius` for a card of the kit) the card is left as it is, and its
  own edge says it, in one line of the assistant's gold, written by hand just inside the card's
  hairline:

  | What goes on | The edge | The mark, in the top right corner |
  | --- | --- | --- |
  | It was here, or wrote this | whole, in full ink | still |
  | It reads, listens or checks | faint, and a soft light goes over the card | none: the light says it |
  | It looks | glows and dims | still |
  | It writes, arranges or builds | faint, and written round the card by hand | still |
  | With `progress` | faint, and its foot in full ink as far as the work is | moves |
  | It asks about this (`waiting`) | whole, in clay | the bubble |

  `cornerMark: false` leaves the mark out, for a paragraph of running text whose first line may end
  in that corner: the edge still says where the assistant is.

  No wash, no bar, and nothing outside the card's own bounds. The card keeps its whole width, so
  `padding` is not used. The line comes at once and dries slowly, as the mark on a row does, and
  where the system asks for no motion it is whole and still.

### For the apps

- **Folio** shows the mark on the text of a paragraph, inside the round frame the paragraph has
  (`AssistantOnText` in `_Selectable`). To take the new look it puts the mark round that frame, with
  `corners: Metrics.cardRadius` and `cornerMark: false`.
- **Imprint** shows the mark round a question to settle (`FactRow` as a card, inside
  `AgentHighlightRegion`). To take the new look it passes `corners: Metrics.cardRadius` there, and
  moves the 10 px under the card out of the marked part, so that the line goes round the card and
  not round the room under it. Its rows, its fields and its scans stay as they are.
- Palimpsest, Platen and Ember do not use `AgentTouched`, and need nothing.

## 0.6.2 — 2026-12-24

Every call an app makes today still compiles. Nothing has been removed or renamed.

### Added

- `agent_setup.dart`, imported by name (`import 'package:paper_clay/agent_setup.dart';`):
  `showAgentSetup`, which takes a person from choosing their assistant to seeing it connected, and
  says what to look at when it does not come. `AgentProgram` is the programs it knows (Claude Code,
  Claude Desktop, Codex, Pi, any other) and `AgentServer` what each of them is told. The README has
  it under "Setting an assistant up".

## 0.6.1 — 2026-12-23

Every call an app makes today still compiles. Nothing has been removed or renamed.

### Changed look

- **A mark that moves costs the window half as many frames**: 12.5 drawings a second, where it had
  25. A round takes as long as it did and the drawings are the same; every second one is shown.
- **It stands still while the window is not the one in use**, minimised or with the focus in another
  window, and goes on when the person comes back. It moved behind other windows until now, and its
  clock ran on in a minimised one. What it says in words is shown as before.

### Added

- `dialogs.dart`, imported by name (`import 'package:paper_clay/dialogs.dart';`): `PaperConfirm` and
  `showPaperConfirm`, a question in which Enter, Space and Esc leave things as they are, and
  `showFailedStep`, a failure that stays until it is closed. The README has the rules under
  "Questions and failures".

### For whoever writes an app's tests

- The clock ticks every 80 ms, where it did every 40. It does not tick after
  `handleAppLifecycleStateChanged` with anything but `resumed`.

## 0.6.0 — 2026-12-23

What an assistant is working on and what waits for its owner are now told apart at a glance. Until
now one was gold on gold and the other amber on gold: measured (CIEDE2000), the two inks were 4.4
apart in the light theme and 2.5 in the dark one, on fills 0 and 2.8 apart. Gold and clay are 21
apart in both. And one squiggle stood for every kind of work. Nothing 0.2.0 to 0.5.0 published has
been removed or renamed, and every call an app makes today still compiles.

### Changed look

- **Clay is its owner's turn.** What waits for them (`AgentWork.waiting`, `AgentAsk`) is clay on plain
  paper with a hairline round it, under a bubble with a question in it, where it was amber on gold
  with a speech glyph. `AgentAsk` is a paper card, where it was a gold block. The bubble knocks three
  times when it appears and is then still. `AgentPresenceDot` is clay when an assistant asks to be let
  in, amber when it is paused; it was amber for both.
- **The mark of work under way** glides: 25 drawings a second, where it had 8, over a faint line that is
  always there, so it is never empty. At 12 to 16 px it is drawn a little heavier.
- **A light goes over the words** of the work under way, in `AgentWorkRow` and `AgentPresenceChip`. The
  words keep their own ink under it.
- The mark in a pill, a tag and the presence chip is 14 px, where it was 12, and 16 at the start of an
  `AgentWorkRow`. The compact `AgentTag` had stretched its mark over its whole circle; it is 14 px in
  the middle of it now.
- A tag about a conflict lies on the app's soft red, where red ink lay on gold.
- `AgentTouched` comes at once and dries over six tenths of a second, so the eye can still find what
  was touched a moment ago. It took 140 ms both ways.

### Added

- `agent_now.dart`, imported by name (`import 'package:paper_clay/agent_now.dart';`): `AgentNow` for the
  foot of a sidebar, with what the assistant is on (a drawing, the work, what it is about, how far it
  is) and over it, under "Waiting for you", an `AgentNeed` for each thing its owner has to do.
  `AgentNeedRow` is one of them by itself.
- `agent_task.dart`, imported by name: `AgentTask`, the kinds of work, each with a drawing and words of
  its own: working, reading, looking, listening, writing, checking, arranging, building. It is plain
  Dart, and can grow: name a kind, do not switch over all of them.
- `task:` on `AgentMark`, `AgentPresenceChip`, `AgentTag`, `AgentWorkChip`, `AgentWorkRow` and
  `AgentTouched`: what is drawn. Without it, the assistant's own line as before. Finished work with a
  `task` keeps the still drawing of it.
- `waiting:` on `AgentMark`, `AgentTag` and `AgentTouched`: this is what the assistant asks about.
- `held:` on `AgentMark` and `AgentTag`: what the assistant wants to do is on hold and goes on by
  itself.
- `working:` and `progress:` on `AgentTouched`: it is at work here now, shown by the kind of work, and
  how far it is. Reading, which is most of what an assistant does and changes nothing, is the lightest:
  a light on a faint wash, with no bar in full ink and no drawing.
- `picture:` on `AgentTouched`, for a scan or a part of one: nothing is laid over it or set beside it.
  There is a line round its edge, with a light within while the assistant looks at it, and with a
  `label` the mark on a disc in the corner. `solid:` on `AgentTag` is that disc, to be seen on any
  paper.
- `padding:` on `AgentTouched`: the room it keeps free beside its child, 6 px and 14 px as before.
  None for text with margins of its own, so that its lines break where they would without it.

### For whoever writes an app's tests

- What waits is now `context.accent` on `context.card`, where it was `context.warn` on
  `context.warnSoft`, and is a drawing where it was an `Icon`.
- The clock ticks every 40 ms, where it did every 125. It is still a timer and not a ticker, so
  `pumpAndSettle` comes to rest with a mark that moves.

## 0.5.0 — 2026-12-22

What a review of the four apps found in the package: text that grows with the system's text size,
a quietest ink that can be read, long lists that build only what is in view, messages and shortcuts
that are safe with more than one window, and names for the colours and sizes the apps had written
out as numbers. Nothing 0.2.0 to 0.4.1 published has been removed or renamed, and every call an app
makes today does what it did.

### Changed look

- **The quietest ink is darker.** `context.text3` (captions, key caps, group names, a note under a
  title) is `#6f6c64` in the light theme, where it was `#7d7a72`, and `#9a978e` in the dark one,
  where it was `#96938a`. Text of 11 and 12 px in it now reads at 4.5:1 or better on every surface
  it is set on:

  | `text3` on | light, before | light, now | dark, before | dark, now |
  | --- | --- | --- | --- | --- |
  | the page | 4.04 | 4.94 | 5.05 | 5.31 |
  | the chrome (sidebar) | 3.83 | 4.68 | 5.60 | 5.89 |
  | a card | 4.22 | 5.16 | 4.48 | 4.72 |

  It is still a clear step lighter than `text2` (6.20 on the light page). The same ink draws the
  edge of an empty checkbox and of a selected `ChoiceCard`, which are a shade darker with it.
- **Rows grow with the text.** `SideRow`, `Segmented`, the tabs of a narrow settings dialog and
  `AgentPresenceChip` had a fixed height, and cut their own words off when Windows was set to show
  larger text. They are now at least as tall as they were (34, 26, 32 and 34) and taller when the
  text is. At the usual text size nothing moves.
- **Marks at work move together.** Every `AgentMark` that is `working` is now drawn from one clock,
  so they are all at the same point of the line. Each had its own before.

### Added

- `tokens.dart`, imported by name (`import 'package:paper_clay/tokens.dart';`), for what the apps
  wrote as numbers:
  - `noColor`; the veils `scrim` and `scrimDeep`; the shadows `sheetShadow` (under a scan or a
    print) and `liftShadow` (under something lifted); `sheetInk` and `sheetInk2`, the inks on
    `context.sheet`, which stays paper in the dark theme.
  - `TextTokens` on `BuildContext`: `context.micro` (10), `context.fine` (11), `context.small`
    (13), `context.prominent` (16, a large button) and `context.reading` (16, running text).
- `lists.dart`, imported by name: `SideList`, the rows of a long sidebar built as they scroll into
  view. It goes in `AppSidebar(body:)`.
- `most:` on `showCommandPalette`, 40 unless given: how many matches are listed. The list builds
  only the rows in view, so it can be as large as an app's list is long.
- `stays:` on `showMessage` and `showProblem`, false unless given: the message does not leave by
  itself. For a problem that still holds.
- `dismissMessage` takes an optional `BuildContext`: with it, only that window's message goes.
- The README's "Text size, contrast and long lists".

### Changed

- The search (`showCommandPalette`) builds the rows in view, where it built every match, and works
  out what each item is searched by once, where it did so on every key. The order of the matches
  is as before.
- A message belongs to the overlay it was shown in. With two windows, or two overlays in one, a
  message in one no longer takes the other's away.
- A message fades in with a `FadeTransition`, where an `Opacity` was built again on every frame.
- `ShortcutScope` no longer asks for the focus as it appears. It takes it once it has come to rest
  on nothing, as it already did when a control gave the focus up. A text field inside that asks
  for the focus as it appears (`autofocus`) is not passed over.
- The moving `AgentMark` is painted again by its clock, with no widget built, and a page of them
  runs one timer, where each ran its own and built itself eight times a second.

- `buildTheme` answers the same theme each time it is asked for a brightness, where it built a new
  one. An app builds its `FluentApp` again when a setting changes, and fluent_ui took each new
  theme as a change of theme: it faded to it for a fifth of a second and built every widget that
  reads the theme again on each frame of the fade (13 times, measured). Now a setting that is not
  the theme restyles nothing.

### For whoever writes an app's tests

- Rows of the search that are out of view are not in the tree: scroll or use the arrow keys to one
  before looking for its text.
- A test that compared two builds of the moving mark's painter finds the same painter: listen to
  it (`painter.addListener`) to count its drawings.
- `test/golden_test.dart` holds pictures of the main pieces in both themes; see the note at its top
  for what they hold and how to make them again.

## 0.4.1 — 2026-12-18

A mark for an assistant that shows when it is working, and the three rules that let it keep working
while its owner moves about the app. Nothing 0.2.0 to 0.4.0 published has been removed or renamed.
One thing looks different in every app that moves to this version: the assistant's mark.

### Changed look

- The mark of an assistant is now one line written by hand, with the pen's tip at its end, where it
  was a robot glyph. `AgentMark`, `AgentPresenceChip`, `AgentTag`, `AgentTouched` and `AgentAsk`
  all draw it, in the same gold and at the same size as before, so no layout moves.
- Work under way (`AgentWork.working`) is shown by the line being written again and again, in
  `AgentWorkChip` and `AgentWorkRow`, where it was a still glyph. In a line of a list only the mark
  at its start moves.
- `agentGlyph` is still there and still the robot. An app that wants it back passes
  `icon: agentGlyph`; a glyph does not move.

### Added

- `working:` on `AgentMark`, `AgentPresenceChip` and `AgentTag`, false unless given. With it the
  line moves: it says the assistant is on something now. It stands still where the system asks for
  no motion, and it does not run off stage.
- `agent_rules.dart`, imported by name (`import 'package:paper_clay/agent_rules.dart';`). Plain
  Dart that draws nothing:
  - `AgentHandles`: a short name for each thing an assistant works on, which never moves to
    another thing and is never used twice.
  - `AgentRevisions`: a count of changes for each thing, which only goes up, so a change to one
    thing does not make work on another one stale.
  - `AgentQueue`: work that waits until the app is free, looked at again in order.
- The README's "Keeping an assistant's place".

### For whoever writes an app's tests

- The moving mark is driven by a timer of 125 ms, not by a ticker, so `pumpAndSettle` still
  returns on a page that shows it.
- A test that looked for `Icon(agentGlyph)` finds none: look for `AgentMark`.

## 0.4.0 — 2026-12-18

The quiet surfaces every app had drawn for itself, once, and the rules for how the apps speak.
Nothing 0.2.0 or 0.3.0 published has changed: an app that does not import the new library builds
and looks exactly as it did.

### Added

- `surfaces.dart`, imported by name (`import 'package:paper_clay/surfaces.dart';`). The barrel does
  not export it, so it cannot collide with a widget an app still has under the same name.
  - `StatusChip`: a state in a pill, with a tone and an optional glyph. The same as the copies in
    Folio, Imprint and Ember.
  - `SectionTitle`: the name of a part of a page, with an optional `note` under it, an `aside` or a
    `trailing` widget beside it, and `serif: true` for a reading page. It is a heading to a screen
    reader.
  - `Notice`: something worth knowing on this page, in one of the five `ChipTone`s, with room for
    one action and a way to put it away. One sentence is set plain; a strong first line appears
    only when there is more to read under it.
  - `Meter`: a thin bar for a share of something. Out-of-range values are held to its ends.
  - `ChoiceCard`: one of a few ways to go, with a line of explanation and optional chips. The one
    in force is marked by a check and a sunken fill, and is announced as selected.
  - `PaperDialog` and `dialogScrim`: a dialog that is a sheet of paper, with a serif title, the main
    button last and every button at least 84 wide. It scrolls in a small window.
  - `fieldBox` and `fieldEdge`: one hairline round a text field, darker when it has the focus, and
    no underline.
  - `StartupProblem`: the page shown when an app cannot start, with the detail for whoever is asked
    to help in a form that can be selected and copied.
- The README's "Shared surfaces" section (which piece to use when), "Voice" (nine rules for how an
  app speaks, with examples) and "paper_clay first" (how an app builds on the package, for people
  and assistants working on Imprint, Folio, Platen and Ember).

### What an app will see when it moves its own widgets to these

- Ember: the choice in force is a sunken card with a check, in place of an accent border. Meters
  are 4 high unless given `height:`. Its two confirmations become paper dialogs.
- Imprint: a notice with one sentence is set in plain weight, where it was semibold.
  `NoticeTone.info` becomes `ChipTone.neutral`, on the sunken fill it had. `SectionHeading` becomes
  `SectionTitle(…, serif: true)`.
- Folio: its dialogs become paper dialogs on the warm scrim, with hairline fields in them. Its chip
  was already this one.
- Anywhere: a `PaperDialog` given a `maxHeight` is still held inside the window.

### Housekeeping

- `test/api/names_0.4.txt` holds what 0.4.0 published. The lock test calls every piece of
  `surfaces.dart` with its fewest and with all of its arguments.

## 0.3.0 — 2026-12-18

One look for the work an assistant does in an app. Nothing 0.2.0 published has changed: an app that
does not import the new library builds and looks exactly as it did.

### Added

- `agent.dart`, imported by name (`import 'package:paper_clay/agent.dart';`). The barrel does not
  export it.
  - `AgentMark` and `agentGlyph`: the one glyph for an assistant, in its gold.
  - `AgentPresence`, `AgentPresenceDot` and `AgentPresenceChip`: whether one is connected, and a
    status-bar line for who it is and what it is doing.
  - `AgentAsk`: an assistant asks to connect or asks a question. It says what a yes allows, and it
    is announced to a screen reader when it appears.
  - `AgentWork` (working, done, waiting, refused, failed, ended), `AgentWorkChip` and
    `AgentWorkRow`: where a piece of work stands, and a line for the list of what was done. A line
    with details opens on a press.
  - `AgentTouched`: marks what the assistant is working on, without moving it.
  - `AgentTag`: says an assistant had a hand in something, as a pill or as a small round mark.
  - `AgentProposal`: a suggested change with its Accept and Dismiss buttons, which go under the
    words when the card is narrow.
- The README's "Assistant work" section: which piece to use when, and the four rules behind them.

### What an app will see when it moves its own widgets to these

- Finished assistant work is gold, not green. Green stays for what the owner accepted.
- A finished line in an activity list no longer repeats "Done"; other states say theirs in words.
- An ask to connect is a gold banner with the assistant's glyph, in place of a system warning bar.

### Housekeeping

- `test/api/names_0.3.txt` holds what 0.3.0 published, beside `names_0.2.txt`. The names test now
  checks every such list, and that a later one keeps everything an earlier one had.
- The lock test calls every piece of `agent.dart` with its fewest and with all of its arguments.

## 0.2.0 — 2026-12-18

The public API is frozen from here. The README says what that covers and how the package still
grows ("Stability and how it grows"); `test/api/` holds it.

### Breaking, once, before the freeze

Moving an app from 0.1.0 means these four things and nothing else.

- `context.paper` is now `context.sheet`. It is the sheet under a scan or a print, and the old name
  read as "the app's paper background", which is `context.chrome`. Folio uses it in three places;
  the other apps do not use it.
- `context.layer` is removed. It was the same colour as `context.pageFill`, under a second name. No
  app used it.
- `context.tagKey` is removed. No app or widget used it.
- `FieldLabel` is removed. No app used it.

### Fixed

- **`AskBox`:** the go button now follows the text. It was built to listen to the controller and
  then ignored what it heard, so it looked ready on an empty box. It is off until there is
  something to send (pass `submitWhenEmpty: true` for a box where an empty go means something), and
  Enter on an empty box does nothing.
- **Command palette:** the list follows the selection when the arrow keys take it past the edge.
  The selection starts again at the top when the query changes. A pointer resting on the list no
  longer steals the selection from the keyboard: a row is picked when the pointer moves. An empty
  list says "Nothing to search yet." and a query with no match says what was asked for. The state
  is no longer changed during build.
- **Messages:** a toast or a problem stays while the pointer rests on it, and a problem stays for as
  long as its details are open. It used to leave after its five seconds with the details half read.
- **`showSettingsDialog`:** every pane is wrapped in `PlainSettings`, so a `SettingsCard` in a pane
  is a plain row and not a box inside the dialog's box. An app does not wrap its panes itself any
  more (doing so is harmless). No panes is an assertion that says so, where it was a range error
  deep in the dialog. An `initial` out of range opens the nearest pane. The rail of sections
  scrolls when there are more than fit. Under 520 px wide the sections go across the top.
- **`SplitWithPanel`:** no overflow in a narrow window. The work keeps at least 160 px and the panel
  240 px; under about 400 px the panel takes the whole width and the work waits behind it, laid out but
  not shown. The work keeps its state (scroll position, text, focus) when the panel opens or
  closes; it used to be rebuilt from nothing.
- **`SideOrBelow`:** it can be measured (`IntrinsicHeight`, `IntrinsicWidth`, a dry layout, a
  baseline), it lays out with no width to fill, and the wrong number of children is an assertion
  that names the widget, where it was a null check.
- **Messages again:** a message that is up when its window goes away leaves no overlay entry and no
  timer behind.

### Changed, visibly

- `AskBox` shows a stronger border while the text has the focus, and the go button dims when
  pressed.
- The handle of `SplitWithPanel` shows a short grab mark, which grows and darkens under the pointer.
- `Toast` takes its two colours from the theme (the ink, and the colour of text on the accent). The
  pixels are the same in both modes today; they now follow the theme if it changes. Its action
  shows a focus ring drawn in the toast's own text colour.
- Small changes of state take 140 ms, and none at all when Windows is set to show no animations.

### Added

All optional, with defaults that keep the old behaviour.

- `dismissMessage()`: takes away whatever `showMessage`, `showToast` or `showProblem` put up. For a
  page that makes its own message stale, and for tests.
- `AskBox`: `focusNode`, `autofocus`, `minLines`, `maxLines` and `submitWhenEmpty`. With
  `maxLines` above 1 the box grows as a composer does: Enter sends, Shift+Enter (or any modifier)
  makes a new line, and Enter while an input method is composing belongs to the input method.

### For screen readers

- Every button the kit draws itself (`SideRow`, `SideItem`, `Segmented`, the go button, the
  settings sections, a palette row, a toast's action) is one stop that says its name, that it is a
  button, and whether it is selected. They used to be read as a nameless button followed by its
  own text.
- A message is announced when it appears. The split handle has a name.

### Housekeeping

- Widget tests for the kit: 58 tests where there were 12.
- The README's install snippet names the real repository.
- CI on every push: format, analyze, test.

## 0.1.0 — 2026-12-15

First version, split out of Imprint, Folio and Ember.

- `theme.dart` and `kit.dart` as the apps had them. The theme is Imprint's, which was ahead of the
  others: rounder corners (control 8, card 12, overlay 16), a toggle that is on sits a step down in
  ink instead of a clay tint, a soft-edged checkbox, and dialog buttons on the plain sheet instead of
  a band. Folio and Ember change to this when they move to the package.
- `common.dart`: the page widgets that were the same in the apps, plus Imprint's `SettingsCard`
  with `PlainSettings` (without `PlainSettings` it is Folio's card).
- `window_frame.dart`: `WindowFrameTheme` now takes the app's method channel (`channel:`), since
  each app's runner listens on its own name.
- The Phosphor icon font is bundled here; apps point their `IconData` at it with
  `fontFamily: iconFont` (`packages/paper_clay/Phosphor`).
