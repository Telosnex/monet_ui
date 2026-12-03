import 'package:flutter/painting.dart';
import 'package:monet_ui/fonts/font_height_equalizer.g.dart';
import 'package:monet_ui/fonts/line_height.dart';

/// Helpers that size and place text from the font tables.
///
/// They read only font facts, so every app of monet_ui can use them
/// (docs/design/ADR_fonts_in_monet_ui.md in telosnex, D4).

/// [size] rounded to 1/64 px, a difference no one can see.
///
/// Snap a computed (scaled or matched) font size. At other fractional sizes,
/// FreeType (Linux) rounds glyph advances to 1/64 px and CoreText (macOS)
/// does not, so the same text had different widths on each platform.
double snapFontSize(double size) => (size * 64).roundToDouble() / 64;

/// [style] with the line height of its own font family, as createTextTheme
/// sets it for its text styles (docs/design/ADR_font_line_height.md in
/// telosnex).
///
/// A style that sets a different font family than the theme must set its own
/// height. Otherwise it inherits the height of the theme font from
/// DefaultTextStyle, sized for another font.
///
/// [fit] is [MonetThemeData.compactLineHeights]: true for
/// [lineHeightForFontFamily] at [clearance], false for the font's own box.
TextStyle withFontLineHeight(
  TextStyle style, {
  required bool fit,
  required double clearance,
}) {
  final height = fit
      ? lineHeightForFontFamily(style.fontFamily, clearance: clearance)
      : naturalLineHeightForFontFamily(style.fontFamily);
  if (height == null) return style;
  return style.copyWith(
    height: height,
    leadingDistribution: TextLeadingDistribution.even,
  );
}

/// Height of one line of [style] as laid out: the font size, the text
/// scale, and the line height the theme sets per font.
///
/// Use it to size a box that holds one line of text. 1.5 is only for styles
/// with no height.
double lineHeightForTextScaler(TextScaler textScaler, TextStyle style) =>
    textScaler.scale(style.fontSize!) * (style.height ?? 1.5);

/// Which height of the letters text is centred on, so it lines up with an
/// icon or other widget beside it.
///
/// A row centres the line box of text. The letters do not sit in the middle
/// of that box: the font puts its space for accents above them and its space
/// for descenders below them, in different amounts for each font. So text
/// looks high or low next to an icon, by up to 2 px. Each value except [box]
/// moves the text so a measured part of its letters is in the middle.
///
/// The measurements are for the whole font, never for the characters of one
/// string. Two labels side by side, such as "OK" and "Ok" in two chips, then
/// move by the same amount and line up. (Centring on the ink of each string
/// was tried and removed for this reason.)
///
/// An icon beside text reads either as an object or as a letter. Most icons
/// are objects: the eye compares their middle with the middle of the text,
/// so the text uses [mixedCase]. An icon reads as a letter when it is about
/// as tall as a capital, has a flat bottom, and sits close to the text in
/// the text's colour, such as a small lock after a name. The eye then checks
/// that it stands on the baseline like a capital, so the icon is centred on
/// the capitals ([capHeight]) while its text stays on [mixedCase].
enum OpticalCentering {
  /// No correction. The line box is centred, wherever the font puts its
  /// letters in it.
  ///
  /// For text that lines up with other text by baseline, for text that
  /// another widget already places, and to opt out.
  box,

  /// The middle of the capitals, halfway between the baseline and the top
  /// of a capital or a digit.
  ///
  /// For content that is always capitals or digits: counts, badges, map pin
  /// numbers, times such as "20:05", shortcuts and tags such as "API". Also
  /// for text in a font that has only capitals. Decide by the kind of
  /// content, not by one string: a chip that says "OK" among chips with
  /// sentence-case labels uses [mixedCase], so it lines up with them.
  capHeight,

  /// Halfway between the middle of the capitals and the middle of the
  /// lowercase letters. Usual text is mostly lowercase with some capitals,
  /// and the eye puts its middle here. At 14 px this is about 1 px lower
  /// than [capHeight].
  ///
  /// The default, for usual text in sentence or title case: buttons, menus,
  /// chips, notices, headers. Fonts without a measured lowercase height use
  /// [capHeight].
  mixedCase,
}

/// Height in em of the band that [centering] centres for [fontFamily]. The
/// middle of the band is the point that is put in the middle of the line.
///
/// Null for [OpticalCentering.box], and for fonts without a measured cap
/// height.
double? opticalCentringHeightEm(
  String? fontFamily,
  OpticalCentering centering,
) {
  if (centering == OpticalCentering.box) return null;
  final capHeightEm = rasterCapHeightEmForFontFamily(fontFamily);
  if (capHeightEm == null) return null;
  final xHeightEm = centering == OpticalCentering.mixedCase
      ? rasterXHeightEmForFontFamily(fontFamily)
      : null;
  // Centring a band of height h puts its centre at baseline - h / 2, so the
  // average of the two heights centres the midpoint of the two centres.
  return xHeightEm == null ? capHeightEm : (capHeightEm + xHeightEm) / 2;
}

/// Distance to move a line down so its capitals are centred in the line.
///
/// [lineHeight] and [baseline] are measured from the top of the line.
/// Negative moves the line up.
///
/// Returns zero when [capHeight] is not positive or exceeds [ascent]: that
/// measurement is not a cap band, for example in fonts that draw guide lines.
///
/// Across the Google Fonts in the tables, the shift reaches 0.44 em
/// (Linefont) and is over 0.1 em for 261 fonts. A widget that applies it
/// must leave room for it.
double capHeightCentringShift({
  required double ascent,
  required double lineHeight,
  required double baseline,
  required double capHeight,
}) {
  if (capHeight <= 0 || capHeight > ascent) return 0;
  return lineHeight / 2 - (baseline - capHeight / 2);
}

/// Distance to move one line of [style] down so it is centred in its line
/// box by [centering], rounded to a device pixel. Negative moves it up.
///
/// For text that MonetRichText does not draw, such as a Text or a TextField
/// and its hint (see OpticalCenter). Measured from the loaded font, so it is
/// right for whatever copy of the font the app has. Zero for
/// [OpticalCentering.box] and for fonts without a measured cap height.
///
/// It lays out one letter to find the line's baseline, so it costs one small
/// paragraph layout for each call.
double capHeightShiftForTextStyle(
  TextStyle style, {
  required TextScaler textScaler,
  required double devicePixelRatio,
  required OpticalCentering centering,
}) {
  final centredHeightEm = opticalCentringHeightEm(style.fontFamily, centering);
  if (centredHeightEm == null) return 0;
  final painter = TextPainter(
    text: TextSpan(text: 'H', style: style),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
    maxLines: 1,
  )..layout();
  try {
    final line = painter.computeLineMetrics().first;
    // Glyphs are painted at the baseline rounded to a whole logical pixel.
    final paintedBaseline =
        (painter.computeDistanceToActualBaseline(TextBaseline.alphabetic) + 0.5)
            .floorToDouble();
    final shift = capHeightCentringShift(
      ascent: line.unscaledAscent,
      lineHeight: line.height,
      baseline: paintedBaseline,
      capHeight:
          centredHeightEm *
          textScaler.scale(style.fontSize ?? kDefaultFontSize),
    );
    return (shift * devicePixelRatio).roundToDouble() / devicePixelRatio;
  } finally {
    painter.dispose();
  }
}
