# Changelog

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
