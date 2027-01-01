## 2.5.1

`MonetDropdown` menus now open with the same fade and scale as `MenuButton`
menus. Before, they appeared at once.

## 2.5.0

`MenuEntrySurface` gives a menu row with custom content the hover, focus, press
and selected colors of `MenuEntry.create`. Text and icons without a color of
their own follow the state, and its builder gets the colors for the rest. Use it
in a `MenuEntryWidget` instead of an `InkWell`.

In `MenuEntry.create`, an `iconWidget` or `trailing` widget without a color of
its own now follows the state too.

## 2.4.0

**Behavior change:** a tap on a submenu entry now closes every open menu, not
only the submenu. To keep the parent menus open, for example for a value picker
whose parent shows the new value, pass `dismissesParentMenus: false` to
`MenuEntry.create`. Entries with `isTapDismissal: false` still keep every menu
open. Remove code that closes the parent menu in an entry's action.

## 2.3.1

`AnimatedExpandable` no longer cuts off shadows at the edges of its content.
It does not clip when fully expanded. During the animation, it clips only the
top and bottom.

## 2.3.0

`ChartColors.categorical` calculates the tone of each series instead of trying
21 tones, which is about 5 times faster. **Colors change:** the first series
keeps its color, and later series can be lighter or darker. Series stay about
as far apart as before, on average, in normal, protan, and deutan vision.

## 2.2.0

`ChartColors.categoricalAt(index)` returns the color of one series. It is the
same color as `categorical(index + 1).last`, without a copy of the colors
before it. Use it to look up series colors one at a time.

## 2.1.1

Fixes `MenuButton`s that share a `MenuButtonController`: disposing a button, or
moving it to another controller, no longer disposes the controller or clears a
newer button's callbacks.

## 2.1.0

`ChartColors.isVisible` returns whether a color is at least as visible
against the chart background as a gray at `nearTone`, in normal, protan, and
deutan vision. Every `categorical` color passes. Use it to decide whether a
color from elsewhere, such as a fixed scheme, needs an outline.

## 2.0.0

`cvdToneFromArgb` and `cvdToneFromArgbWithSeverity` return the tone of a
color as a person with protanopia or deuteranopia sees it. Use them to check
that colors close in tone stay apart for colorblind users: saturated reds look
up to 15 tone darker to protans.

- `cvdToneFromArgb`: full deficiency, Viénot, Brettel & Mollon 1999.
- `cvdToneFromArgbWithSeverity`: severity 0–1, Machado, Oliveira & Fernandes
  2009.
- Tritanopia is not included because it does not change tone.

`simulateCvdArgb` returns a color as a protan or deutan sees it (Viénot
1999, clipped to sRGB). `contrastingTone(cvdSafe: true)` (APCA) requires the
contrast in normal, protan, and deutan vision. It is off by default.

Chart colors are checked in normal, protan, and deutan vision:

- Band edges use `cvdSafe`.
- `categorical` has one rule: each series takes the tone, from 21 in the
  band, that is farthest (CAM16-UCS) from every earlier series in the
  worst of the three visions, among tones at least as visible as a gray at
  `nearTone` in every vision. Hues are unchanged (golden angle).
- A diverging ramp rotates its high side's hue in 10° steps when its ends
  would look alike in any vision.

Breaking: `categorical`'s `isColorAtIndexStable` parameter, and the same
parameter on `categoricalChartPalette`, are removed. Colors are always
prefix-stable. The consecutive-tone rule (≥ 40% of the band) and the
hue/tone scoring are gone; the distance rule replaces them.

Categorical colors change for most seeds and backgrounds.

## 1.9.3

`MonetTextField`: the clear and show/hide buttons are each in their own
semantics node. Before, while semantics was on, a focused field scrolled just
outside a list's viewport made debug builds throw "Invisible SemanticsNodes
should not be added to the tree" on each frame. The cause is the tooltip's
`OverlayPortal` directly in the `TextField` suffix (Flutter 3.50).

## 1.9.2

`TinySpinner` keeps spinning when Flutter skips a paint or reuses a layer.
It still waits 25 ms between frame requests and stops requesting frames
when its layer is offscreen.

## 1.9.1

The image budget logs are off by default.

- `[ButtonShadowImageBudget]` and `[CachedTextImageBudget]` no longer log
  their stats every 30 seconds in debug builds.
- New `MonetPerfDebugSwitches.logImageBudgets`. Set it to `true` at run
  time, in any build mode, to log the stats of each budget every 30 seconds
  and each rejected image. Use it to examine image memory, for example on a
  Raspberry Pi.

## 1.9.0

`MonetTextField`: one text field for apps, with the same look everywhere.
Moved from telosnex.

- New `MonetTextField` (`widgets/monet_text_field.dart`). It wraps
  `TextField` with `TFID.get` and takes label, hint, helper, and error text.
  Its hint is `backgroundFill`, so it looks different from typed text.
  Options: `obscure` (one show/hide button; the text hides again when the
  field becomes empty), `clearable` (one clear button), `exactText` (no
  autocorrect, suggestions, smart dashes or quotes, or keyboard learning),
  `livePalette` (colors that change every frame, through
  `TextFieldPaintChrome`), `initialValue`, `prefixText`, `suffixText`,
  `textAlign`, and `scrollPhysics`.
- `TextFieldPaintColors` has a `hint` color. It defaults to `content`, so
  other callers do not change. New `TextFieldPaintHint` marks the hint;
  `TextFieldPaintChrome` paints text inside it in the hint color.
  `TFID.get` with `paintDrivenChrome` wraps its hint in one.
- `TFID.get` takes `labelText`.
- `TFID.getMultiline` is deprecated. Multiline fields look like single-line
  fields: use `TFID.get`.
- `TextFieldRow` and `AutoSaveTextField` are built on `MonetTextField`.
  `AutoSaveTextField` takes `palette`, `labelText`, `hintText`, `errorText`,
  and `suffix`. Its `decoration` is deprecated; a field with a decoration is
  a plain `TextField`, as before.
- `TextFieldEntryType.text` now has autocorrect on. Before, it was the same
  as `textNoAutocorrect`, so every `TextFieldRow` and `AutoSaveTextField`
  had autocorrect off. Fields with keys, IDs, or commands must set
  `textNoAutocorrect`. The key and value fields of `KeyValueTextField` do.
- The theme's `inputDecorationTheme` has the TFID borders: 1 px
  `backgroundBorder`, and 2 px `text` when focused. Before, it was 2 px
  `fill` and 3 px `text`. Its hint is `backgroundFill`, not `text`.
- New `MonetIcons.clear`, `MonetIcons.show`, and `MonetIcons.hide`.

## 1.8.1

Fixes for cache keys that were the same for every value in release builds.
Release builds remove `toString` from `dart:ui` and `package:flutter`, so
text such as `'$color'` is "Instance of 'Color'" for every color. Debug
builds and tests show the values, so the problems were in release only.

- `SvgAsset`: color substitutions shared one cache entry, so a variant kept
  the colors of the first variant loaded. For example, after a theme change
  a picture kept the old theme's colors. The cache key is now
  `SvgAssetCacheKey`, which compares the asset, brightness, substitutions in
  order, and color filter with `==`. New `SvgAsset.cacheKeyFor(brightness)`.
- `SvgAsset.debugPutCacheEntry` and `debugCacheContainsKey` take an
  `SvgAssetCacheKey` instead of a `String`. Use
  `SvgAsset(...).cacheKeyFor(brightness)` to make one.
- `safeColorsFromColor` (used by `IconChevronPill`): colors with the same
  tone and contrast shared one palette. The key now uses the color's ARGB
  value.
- `Paragrapher`: styles that differed only in font weight, font features, or
  font variations shared one cached layout. The signature now uses their
  values.

## 1.8.0

Text centring next to icons, with one setting in every widget (ADR 039 in
telosnex).

- New `OpticalCentering` (`box`, `capHeight`, `mixedCase`) selects which
  height of the letters is centred. Its documentation says where to use each
  value.
- `MonetRichText`: `centering` replaces `centerCapHeight`. The default is
  now `mixedCase`: halfway between the middle of the capitals and the middle
  of the lowercase, where usual text looks centred. Before, it centred the
  capitals. Text with lowercase letters moves up by up to 1 px next to
  icons. For content that is always capitals or digits, such as counts and
  times, set `centering: .capHeight` to keep the old position.
- New `OpticalCenter` (`widgets/optical_center.dart`), moved from telosnex.
  It moves a `Text` or other one-line text by the same amount as
  `MonetRichText`.
- `capHeightShiftForTextStyle`: the required `centering` replaces
  `mixedCase`. New `opticalCentringHeightEm`.

Migration:

| Before | After |
|---|---|
| `centerCapHeight: true` or omitted | `centering: .capHeight` to keep the position, or omit for `mixedCase` |
| `centerCapHeight: false` | `centering: .box` |
| `capHeightShiftForTextStyle(..., mixedCase: true)` | `centering: .mixedCase` |
| `capHeightShiftForTextStyle(...)` | `centering: .capHeight` |

## 1.7.7

Faster layout and paint. Output is the same.

- Snapped icons: a fit for one axis is reused when only the other axis
  changes its subpixel position.
- Text shadows: consecutive spread strokes that differ only in offset
  reuse one text layout.
- Font metrics: the normalized font family name is cached, so a line-height
  lookup does not run the same regular expressions more than once.
- One-line labels: a label that fit at its previous width is laid out at
  once, without building the truncation cache key. Labels that truncate use
  the cache as before.

## 1.7.6

- `Palette.fromColorAndBackground`: when the base color is gray, black or
  white, the palette now uses the background hue as well as its chroma.
  Before, it used hue 0, so hovered and pressed colors could turn pink or
  red on a colored background.

## 1.7.5

- Snap mirrored icon dots to the same distance from the mirror line. Small
  differences in the outline no longer make the dots round a pixel apart.

## 1.7.4

- `MonetSlider` shows keyboard focus with the hover colors that buttons
  use (`colorHovered`, `colorHoveredBorder`, `colorHoveredIcon`) and a
  border of width 2, as text fields do. Before, focus drew the border in
  the active track color. That border could have no contrast with the
  active track or the background. Focus from a pointer shows nothing until
  a key is pressed. New: `focusedActiveTrackColor`, `focusedBorderColor`,
  `focusedThumbContentColor`, `kBorderWidth` and `kFocusedBorderWidth`.
  `SliderRow` passes the hover colors of its `colors`.
- React `MonetSlider` does the same with `:focus-visible`, in place of
  its tertiary outline.

## 1.7.3

- `MonetRichText` wraps before it truncates for trailing children: when
  the last line has no room for them and a line is left, the last word
  goes down to a new line with them, or they go down alone. Before, the
  text was truncated with an ellipsis even without a line limit.

## 1.7.2

- `MonetDropdown` takes `selectedIcon`: an icon before the label of the
  standard menu button. It has the size of the label's letters and the
  color of the chevron in every state of the button.

## 1.7.1

- The menu of `MonetDropdownButton` has the same shape as every other menu:
  a border of width 1 and the `kOverlayRadius` corners. Its border was
  width 2, at the theme's radius.

## 1.7.0

- A menu entry that its parent rebuilds with a new icon, title or child now
  shows it. `MenuEntry.create`, `MenuEntryCompat`, `MenuEntryWidget` and
  `MenuEntryDivider` kept their first build, so for example a checkbox row
  in an open menu did not change when tapped.
- `MonetShapeTheme()` borders are now `RoundedSuperellipseBorder`, as
  `kMonetFallbackShapeTheme` and the Telosnex app already use. For the old
  rounded rectangles, pass `borderBuilder: RoundedRectangleBorder.new`.
  Input borders are still `OutlineInputBorder`.

## 1.6.2

- Requires pixel_snap_fork 1.0.0. It is the same code as 0.2.0.

## 1.6.1

- `InkCenteredText` no longer reports a FlutterError when the engine
  cannot read glyph pixels back (for example "Impeller context was null" on
  Windows). It keeps the layout-based position, caches the ink as unknown
  rather than empty, and logs once.

## 1.6.0

- New in `lib/widgets/`, moved from the Telosnex app: `MonetAppBar` (was
  `AppBarNx`; `AppBarNxMetrics` is now `MonetAppBarMetrics`),
  `MonetBackButton`, `MonetAlertDialog`, `AnimatedExpandable`, `MonetDropdown`,
  `DropdownRow`, the menu widgets in `lib/widgets/menu/`, settings rows
  (`SettingsRow`, `SwitchRow`, `SliderRow`, `SegmentedRow`, `TextFieldRow`,
  `KeyValueTextField`, `StringListField`), `MonetExpansion`,
  `MonetSectionHeader`, `SupportingPane` and `ScreenConstrainedHandAligned`.
- New scopes that apps provide near the root. Each has a fallback:
  `MonetHandedness`, `MonetMonoTextStyle`, `MonetScreenSize` (falls back to
  `MediaQuery`), `MonetWallpaperHeader` (falls back to no wallpaper) and
  `MonetExpansionAnimations`.
- `MonetMenuOverlayController.overlayScopeFor` lets an app wrap menu overlays,
  for example to pass its state container to menu items.
- `MenuButton.debugAnchorOffset` moves menus for screen recordings.
- New helpers: `brightnessOfColor`, `systemUiOverlayStyleFor` and
  `safelyUpdateText`.
- Flutter-derived `ExpansionTile2`, `SingleChildScrollView2` and `Switch2`
  (with `Toggleable2StateMixin`) in `lib/third_party/flutter/`.

## 1.5.0

- New in `lib/widgets/`, moved from the Telosnex app: `MonetScreen`,
  `MonetScrollbar`, `MonetListView`, `TitleTextField`,
  `AutoSizeTitleField` and `ExclusiveSelectionArea`.
- New `MonetWallpaperScrollbarColor`. An app with a wallpaper provides it
  near the root. `MonetScreen` uses its color only when
  `hasWallpaperBackground` is true.
- `MonetScrollbar` keeps the inherited scroll behavior. Apps set theirs
  once, for example with `MaterialApp.scrollBehavior`.
  `isolateScrollbarLayer` wraps that behavior and changes only vertical
  scrollbars on desktop.
- `MonetListView` uses a Flutter-derived `ListView` in
  `lib/third_party/flutter/`. New dependency: `super_sliver_list_fork`.

## 1.4.0

- New in `lib/widgets/`: `MonetIcon`, `MonetButton` and the controls built on
  them (icon buttons, chip and tooltip icons, segmented buttons, pulses,
  chevron and lock pills, `MonetSurface`, `ProgressStepList`, `TinySpinner`
  and more), and `snapped_icons/` `icon_box`, `icon_outline` and
  `icon_shadow`. They moved from the Telosnex app.
- `registerIconOutlines` adds icon outlines by font family. `MonetIcon`
  draws registered icons as paths and other icons with their font.
- `registerIconInkBounds` adds ink bounds by font family for
  `MaterialIconInk`, `MonetChipIcon` and button icons. Icons without them keep
  their square layout.
- The package registers no icon data itself. Apps register theirs before
  the first frame.
- Also corrects the 1.3.0 note: `lib/widgets/` gained 69 files, not 69
  controls; some are helpers.

## 1.3.0

- New `lib/widgets/`: 69 Monet controls (buttons, fields, sliders, switches,
  menus, tooltips, layout helpers and more) that moved from the Telosnex app.
  They do not import the app; a test checks this.
- New `lib/util/` helpers the controls use: `is_web`, `blur_radius`,
  `deep_json_equals`, `throttled_publisher`, `list_view_padding_calculator`,
  `use_animation_controller2`, `custom_cupertino_page_route` and
  `color_deprecated`.
- `lib/flux/`: adds `hooks.dart`, `flux_spring_controller.dart` and
  `spring_frame_clock.dart`; `flux.dart` exports them. Comments match the
  original port. No change to spring results.
- New dependencies: `clock`, `flutter_hooks`, `flutter_svg`, `loggy`,
  `pixel_snap_fork` and `vector_graphics`.

## 1.2.3

- Longer package description.
- Generated files turn `dart format` off, so pub.dev's format check passes. No code changes.

## 1.2.2

- The package no longer includes Python bytecode from `lib/fonts/`. No code
  changes.

## 1.2.1

- `AnyBackground.sharedBorder`: removed a tiebreak that never applied.
  1.1.2 and 1.2.0 said ties go to a tone outside every surface's tone, then
  to the darker; tied tones mirror each other around the surfaces' midpoint,
  so both are outside or both inside, and the darker always won. No change
  in results.

## 1.2.0

- `MonetThemeData.transitionProgress`: how far through a theme transition a
  theme is, 0..1, 1 at rest. The shared progress that lerps
  `backgroundTone`, `contrast` and `scale`. Lerp values solved once per
  endpoint by it, instead of solving each frame.
- `AnyBackground.sharedBorder` is fast again uncached: it checks tones in
  order of preference and stops at the first that works, with the same
  answers as 1.1.2. 1.1.2 checked all 101 and was 3 to 20 times slower than
  1.1.1. Same in the JS port.
- `AnyBackground.clearAnswerCaches`, for benchmarks (`@visibleForTesting`).

## 1.1.2

- `AnyBackground.sharedBorder`: of the tones that work, picks the one
  nearest its farthest surface, instead of the first working tone darker
  than every surface, then lighter, then between. Surfaces far apart in tone
  no longer get a near-white or near-black border when a tone between them
  works: Telosnex's T84, T53 and T17 colors went from T94 to T38. Ties go to
  the darker. Same in the JS port.

## 1.1.1

- Fit Latin line heights to A-Z and a-z, excluding accented letters. This
  tightens many line heights and changes vertical placement in single-line
  controls too. The font-metrics patch centres this smaller envelope even
  when compact line heights are disabled; natural line heights keep their
  original total height. Accents, punctuation, and other scripts can extend
  outside the measured envelope. Increase line-height clearance if needed
  to avoid overlap. The default clearance stays at 0.08 and the minimum
  baseline distance stays at 1.0 times the requested size.

## 1.1.0

- Size adjust (docs/design/ADR_font_size_adjust.md in telosnex), off by
  default: `MonetFonts.install(sizeAdjust: true)` scales each Google Font's
  letters to the reference size in its bytes (`head.unitsPerEm`), like CSS
  `size-adjust`, instead of in its font size. Fallback fonts, such as emoji,
  then keep their own size. With it on, `visualHeightScaleForFontFamily` is
  1.0 for adjusted fonts, and the em accessors (`rasterCapHeightEmForFontFamily`,
  `latinInkForFontFamily`, ...) give values in the em of the loaded font.
  New: `font_size_adjust.dart` (`fontSizeAdjustEnabled`,
  `isFontSizeAdjusted`, `fontEmScale`, `adjustedUnitsPerEm`),
  `rasterVisualHeightScaleForFontFamily`,
  `kFontSizeAdjustExcludedFontFamilies` (Bytesized), and the `unitsPerEm`
  argument of `patchFontAscentDescent`. The generator fails on a CFF font.
- Font code from telosnex (docs/design/ADR_fonts_in_monet_ui.md there):
  - `font_file.dart`: `fontTableRecords`, `cmapCodePoints`, `colorTables`,
    `unitsPerEm`, `fontOutlines`, `hasLatinLetters`.
  - `text_metrics.dart`: `snapFontSize`, `withFontLineHeight`,
    `lineHeightForTextScaler`, `capHeightCentringShift`,
    `capHeightShiftForTextStyle`.
  - `monet_fonts.dart`: `MonetFonts.install()`, the one font transform, and
    `loadMonetFont` for tests.
  - `fonts/tooling/google_fonts_source.dart` (not exported; dart:io): the
    reader of the google_fonts package, from `tool/generate_fonts.dart`.
  - `crypto` is now a dependency.
- Font data: the font's `cmap` decides whether it has Latin letters, not the
  catalog's `latin` subset. 111 more families get a line height, among them
  the 104 Playwrite families and the math fonts.
- Font data: a font that maps an accented letter to an empty glyph is
  measured from A–Z and a–z (Knewave).
- Font data: a family with only italics is measured from its italic (Molle).
  It gets a visual-height scale.

## 1.0.1

- Add `MonetGdtRule20261030` (`extract/monet_gdt_rule_2026_10_30.dart`):
  the color rule that monet_gdt 2026.10.30 is trained on. It chooses
  colorful colors before large areas, and needs 128 `QuantizerCelebi`
  clusters. It is slower than `ScorerTriad` and can pick small colorful
  areas; see the file header.

## 1.0.0

- First release on pub.dev, as monet_ui (the repository was libmonet).
  Its library is package:monet_ui/monet_ui.dart.
