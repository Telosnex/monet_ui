import 'package:flutter/widgets.dart';

import 'package:monet_ui/fonts/text_metrics.dart';

/// Moves one line of text down so it is centred optically on whatever it
/// sits beside, such as an icon in a [Row].
///
/// A row centres the line box of the text, and the letters do not sit in the
/// middle of that box. This moves the text by [centering], the same amount
/// that MonetRichText moves its own text. See [OpticalCentering] for each
/// value and where to use it.
///
/// Use it for text that MonetRichText does not draw, such as a [Text] or a
/// TextField. For text that can wrap beside an icon, put the icon in
/// MonetRichText's leading or trailing widgets instead. This moves the whole
/// block, so the icon would be centred on the block and not on the first
/// line.
///
/// Only the paint moves. The size and the layout of [child] do not change, so
/// the text does not move its neighbours.
///
/// [style] is the style that [child] uses. It is merged on top of the
/// [DefaultTextStyle]. When it is null and [child] is a [Text], the [Text]'s
/// style is used. The shift is calculated from the style alone, so the
/// child's text must be in one font.
class OpticalCenter extends StatelessWidget {
  const OpticalCenter({
    super.key,
    this.style,
    this.centering = OpticalCentering.mixedCase,
    required this.child,
  });

  final TextStyle? style;
  final OpticalCentering centering;
  final Widget child;

  /// Distance to move text with [style] down by [centering], in logical
  /// pixels, with the ambient text style, text scale and bold-text setting.
  static double shiftOf(
    BuildContext context,
    TextStyle? style, {
    OpticalCentering centering = OpticalCentering.mixedCase,
  }) {
    final effectiveStyle = DefaultTextStyle.of(context).style
        .merge(style)
        .merge(
          MediaQuery.boldTextOf(context)
              ? const TextStyle(fontWeight: FontWeight.bold)
              : null,
        );
    return capHeightShiftForTextStyle(
      effectiveStyle,
      textScaler: MediaQuery.textScalerOf(context),
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
      centering: centering,
    );
  }

  @override
  Widget build(BuildContext context) {
    final child = this.child;
    final childStyle = child is Text
        ? (child.style ?? child.textSpan?.style)
        : null;
    return Transform.translate(
      offset: Offset(
        0,
        shiftOf(context, style ?? childStyle, centering: centering),
      ),
      child: child,
    );
  }
}
