# Changelog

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
