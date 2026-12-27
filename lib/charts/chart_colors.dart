import 'dart:math' as math;
import 'dart:ui' show Brightness, Color;

import 'package:monet_ui/colorspaces/cam16/cam16.dart';
import 'package:monet_ui/colorspaces/color_model.dart';
import 'package:monet_ui/colorspaces/cvd_tone.dart';
import 'package:monet_ui/colorspaces/hct.dart';
import 'package:monet_ui/contrast/apca.dart';
import 'package:monet_ui/contrast/contrast.dart';
import 'package:monet_ui/core/argb_srgb_xyz_lab.dart';
import 'package:monet_ui/core/hex_codes.dart';
import 'package:monet_ui/effects/uv_harmony.dart';

/// Chart colors derived from a seed color and a real chart background.
///
/// All colors live in a *visible tone band* solved against the background
/// with the library's [contrast] dial and [Algo] (APCA by default):
///
///  - ramps begin at a border-visible **near** edge ([Usage.border]) so they
///    retain enough tone span to encode magnitude;
///  - categorical fills use a stronger near edge anchored near
///    [Usage.large], because every series must remain distinct from the chart
///    background while retaining enough tone span for sibling separation;
///  - the band's **far** edge is the tone of maximum separation that the
///    dial requests ([Usage.text]), forced to the same polarity.
///
/// Hue comes from the u'v' harmony system: categorical series spread evenly
/// around the white point from the seed's chromatic direction (the same
/// angles as [harmony]); diverging ramps use the afterimage complement when
/// the two seeds are too close in direction.
///
/// Every color is checked in normal, protan, and deutan vision, with
/// [simulateCvdArgb]; there is no mode parameter. Tone alone does not
/// survive color vision deficiency: a protan sees a saturated red up to
/// about 15 tone darker. So band edges are solved with `cvdSafe` (APCA
/// only; WCAG edges use normal vision), and [categorical] and
/// [divergingWith] measure distance in all three visions.
///
/// Tritanopia does not change tone and is not checked. At high series counts
/// colors become grouping cues rather than identifiers; per the chart brief,
/// labels, boundaries, shapes, and patterns carry identification there.
class ChartColors {
  /// Chart colors against a synthesized near-neutral background of
  /// [backgroundTone], mirroring [Palette.from]'s background treatment.
  factory ChartColors.from(
    Color seed, {
    required double backgroundTone,
    double contrast = 0.5,
    Algo algo = Algo.apca,
    ColorModel colorModel = ColorModel.kDefault,
  }) {
    final seedHct = Hct.fromColor(seed, model: colorModel);
    final background = Hct.colorFrom(
      seedHct.hue,
      math.min(seedHct.chroma, 16.0),
      backgroundTone,
      model: colorModel,
    );
    return ChartColors.fromColorAndBackground(
      seed,
      background,
      contrast: contrast,
      algo: algo,
      colorModel: colorModel,
    );
  }

  ChartColors.fromColorAndBackground(
    this.seed,
    this.background, {
    this.contrast = 0.5,
    this.algo = Algo.apca,
    this.colorModel = ColorModel.kDefault,
  });

  final Color seed;
  final Color background;
  final double contrast;
  final Algo algo;
  final ColorModel colorModel;

  /// Golden angle: prefix-stable hue sequence; the three-distance theorem
  /// bounds how uneven the gaps can get at any n.
  static const _goldenAngle = 137.50776405003785;

  late final Hct _seedHct = Hct.fromColor(seed, model: colorModel);
  late final Hct _backgroundHct = Hct.fromColor(background, model: colorModel);

  /// Same polarity for every chart tone: siblings solved against the same
  /// background must land on the same side of it.
  late final ContrastDirection _direction =
      lstarPrefersLighterPair(_backgroundHct.tone)
      ? ContrastDirection.lighter
      : ContrastDirection.darker;

  double _solveTone(Usage usage, {double? atContrast}) {
    return contrastingTone(
      withArgb: background.argb,
      withTone: _backgroundHct.tone,
      targetHue: _seedHct.hue,
      targetChroma: _seedHct.chroma,
      usage: usage,
      by: algo,
      contrast: atContrast ?? contrast,
      forceDirection: _direction,
      colorModel: colorModel,
      cvdSafe: true,
    );
  }

  /// Edge of the ramp tone band closest to the background: just visibly
  /// distinct from it ([Usage.border]).
  ///
  /// Raising the [contrast] dial pushes both band edges away from the
  /// background — but the far edge saturates at the gamut ceiling, so a
  /// naively solved band *narrows* as the dial rises, collapsing to zero
  /// width at 100% (every ramp value rendering as white on dark
  /// backgrounds). Charts encode data in the band's interior, so its width
  /// is load-bearing: the near edge cedes ground back toward the dial-0.5
  /// visibility floor as needed to keep the band at least as wide as the
  /// default-dial band. At dials ≤ 0.5 this is a no-op.
  late final double nearTone = () {
    final ideal = _solveTone(Usage.border);
    final floor = _solveTone(Usage.border, atContrast: 0.5);
    final defaultWidth = (_solveTone(Usage.text, atContrast: 0.5) - floor)
        .abs();
    if (_direction == ContrastDirection.lighter) {
      return math.min(ideal, math.max(floor, farTone - defaultWidth));
    }
    return math.max(ideal, math.min(floor, farTone + defaultWidth));
  }();

  /// Edge of the visible tone band farthest from the background at this
  /// [contrast] dial ([Usage.text]), same polarity as [nearTone].
  late final double farTone = _solveTone(Usage.text);

  /// Closest categorical-fill tone to the background. This is deliberately
  /// stronger than [nearTone]: ramps need range, while a nominal series must
  /// be visibly foreground even at the near end of its band.
  ///
  /// It sits 75% of the way from the border-visible edge to [Usage.large].
  /// The remaining 25% preserves tone span between many series.
  late final double categoricalNearTone =
      _solveTone(Usage.large) * 0.75 + nearTone * 0.25;

  /// Below this u'v' distance from the white point, hue is a numerical
  /// default rather than a direction; do not treat it as data.
  static const _achromaticUvChroma = 0.01;

  late final bool _seedIsChromatic = _seedHct.uvChroma >= _achromaticUvChroma;

  /// The chromatic strength (u'v' distance from white) categorical series
  /// aim for. Near-neutral seeds get a floor so series remain tellable
  /// apart by color at all; very vivid seeds get a ceiling, because at
  /// maximal strength many hue directions clamp to the same corner of the
  /// gamut (requested 20° gaps can render 7° apart), collapsing the hue
  /// wheel the palette depends on.
  late final double _uvStrength = _seedHct.uvChroma
      .clamp(0.07, 0.12)
      .toDouble();

  /// [argb] as seen in normal, protan, and deutan vision, in that order.
  static List<int> _seen(int argb) => [
    argb,
    for (final cvd in ColorVisionDeficiency.values) simulateCvdArgb(argb, cvd),
  ];

  double _contrastOf(int foreground, int background) => switch (algo) {
    Algo.apca => apcaFromArgbs(foreground, background).abs(),
    Algo.wcag21 => contrastRatioOfLstars(
      lstarFromArgb(foreground),
      lstarFromArgb(background),
    ),
  };

  late final List<int> _backgroundSeen = _seen(background.argb);

  /// The contrast of a gray at [nearTone], the border-visible edge. A gray
  /// looks the same in every vision, so every series must reach this in
  /// every vision.
  late final double _visibleContrast = _contrastOf(
    Hct.colorFrom(0, 0, nearTone, model: colorModel).argb,
    background.argb,
  );

  /// Whether [color] is at least as visible against [background] as a gray
  /// at [nearTone], in normal, protan, and deutan vision. Every
  /// [categorical] color passes. Use it to decide whether a color from
  /// elsewhere, such as a fixed scheme, needs an outline to stand out.
  bool isVisible(Color color) => _isVisibleInEveryVision(_seen(color.argb));

  bool _isVisibleInEveryVision(List<int> seen) {
    for (var i = 0; i < seen.length; i++) {
      if (_contrastOf(seen[i], _backgroundSeen[i]) < _visibleContrast) {
        return false;
      }
    }
    return true;
  }

  /// [n] deterministic series colors. `categorical(n)` is a prefix of
  /// `categorical(n + 1)`: adding a series never changes earlier colors.
  ///
  /// Hue: series i points in u'v' direction seed + i × 137.5° (the golden
  /// angle), which keeps hues spread at every n.
  ///
  /// Tone: series 0 is at [farTone], maximum separation from the background,
  /// because it is the color of every single-series chart. Each later series
  /// takes a tone from [categoricalNearTone] to [farTone] that is far from
  /// every earlier series: the smallest CAM16-UCS distance to any earlier
  /// series, in normal, protan, or deutan vision, is large. That tone is an
  /// edge of the band or the middle of a gap between earlier series, so it is
  /// calculated, not searched for; see [_gapCenters]. A color is only used if
  /// it is at least as visible against the background as a gray at
  /// [nearTone], in every vision, and not the same ARGB as an earlier series.
  ///
  /// Scoring uses the *rendered* colors: gamut clamping can pull two
  /// requested directions 40° apart to within ≃10° of each other for vivid
  /// seeds, and golden-angle hues return near each other (indices 8 apart
  /// are 20° apart), so tone carries the difference there.
  ///
  /// Identification (matching an arbitrary mark to a legend by color alone)
  /// degrades as n grows; see class docs.
  ///
  /// Achromatic seeds still yield a fully chromatic palette. Unlike
  /// [sequential] and [divergingWith] — where hue *identity* carries meaning
  /// and inventing one would mislead — categorical color only relies on hue
  /// *distinctness*, and any rotation of the wheel is equally correct. The
  /// wheel starts at the u'v' zero direction; a gray-only palette would cap
  /// the distinguishable series at roughly three.
  List<Color> categorical(int n) {
    if (n < 0) throw RangeError.range(n, 0, null, 'n');
    _growSeriesTo(n);
    return List.unmodifiable([for (final s in _series.take(n)) s.color]);
  }

  /// The color of series [index], the same as `categorical(index + 1).last`.
  ///
  /// Use this to look up colors one at a time: [categorical] copies every
  /// color up to its count on each call, and this copies none.
  Color categoricalAt(int index) {
    if (index < 0) throw RangeError.range(index, 0, null, 'index');
    _growSeriesTo(index + 1);
    return _series[index].color;
  }

  final List<_Series> _series = [];

  void _growSeriesTo(int length) {
    while (_series.length < length) {
      _series.add(_nextSeries());
    }
  }

  _Series _nextSeries() {
    final direction = sanitizeDegreesDouble(
      _seedHct.uvHue + _series.length * _goldenAngle,
    );
    _Series at(double fraction) => _Series(
      hctFromUv(
        categoricalNearTone + (farTone - categoricalNearTone) * fraction,
        direction,
        _uvStrength,
        model: colorModel,
      ).color,
    );
    if (_series.isEmpty) return at(1.0);

    _Series? best;
    var bestDistance = double.negativeInfinity;
    // The solved colors, in tone order.
    final path = <({double fraction, _Series color, bool visible})>[];
    void solve(double fraction) {
      final color = at(fraction);
      final visible = _isVisibleInEveryVision(color.seen);
      final index = path.indexWhere((p) => p.fraction > fraction);
      path.insert(index < 0 ? path.length : index, (
        fraction: fraction,
        color: color,
        visible: visible,
      ));
      if (!visible) return;
      if (_series.any((s) => s.color.argb == color.color.argb)) return;
      var nearest = double.infinity;
      for (final other in _series) {
        nearest = math.min(nearest, color.distanceTo(other));
      }
      if (nearest > bestDistance) {
        bestDistance = nearest;
        best = color;
      }
    }

    [0.0, 0.5, 1.0].forEach(solve);

    // If part of the band is not visible enough, the usable band ends where
    // visibility does. Bisect to that edge.
    for (var step = 0; step < 4; step++) {
      for (var i = path.length - 1; i > 0; i--) {
        if (path[i - 1].visible != path[i].visible) {
          solve((path[i - 1].fraction + path[i].fraction) / 2);
        }
      }
    }

    // Solve the widest gap. The path between solved colors is not quite
    // straight, so a gap can be narrower than calculated. The solved color
    // then splits the path there, and the next pass is more accurate. Stop
    // when no gap promises 5% more than the best color.
    for (var step = 0; step < 8; step++) {
      var widest = (distance: bestDistance * 1.05, fraction: -1.0);
      for (var i = 1; i < path.length; i++) {
        final from = path[i - 1];
        final to = path[i];
        final width = to.fraction - from.fraction;
        if (!from.visible || !to.visible || width < 0.02) continue;
        for (final gap in _gapCenters(from.color, to.color)) {
          if (gap.distance > widest.distance) {
            widest = (
              distance: gap.distance,
              fraction: from.fraction + gap.fraction * width,
            );
          }
        }
      }
      if (widest.fraction < 0) break;
      solve(widest.fraction);
    }

    // Narrow bands, for example at a high contrast dial, can leave no color.
    if (best == null) {
      for (var k = 1; k < 20; k++) {
        solve(k / 20.0);
      }
    }
    return best ?? path.last.color;
  }

  /// Where a color that moves from [from] to [to] is midway between its two
  /// nearest earlier series, with its distance to them there.
  ///
  /// The path is taken as a straight line in CAM16-UCS. The squared distance
  /// to each earlier series is then a parabola in the fraction, and all
  /// parabolas for one vision have the same curvature. The distance to the
  /// nearest series is their lower envelope, which can only peak at an end of
  /// the path or where two parabolas cross. This walks the envelope from
  /// crossing to crossing.
  List<({double distance, double fraction})> _gapCenters(
    _Series from,
    _Series to,
  ) {
    // Squared distance = (a * fraction + b) * fraction + c.
    final parabolas = <({double a, double b, double c})>[];
    for (var vision = 0; vision < from.cams.length; vision++) {
      final start = from.cams[vision];
      final end = to.cams[vision];
      final dJ = end.jstar - start.jstar;
      final dA = end.astar - start.astar;
      final dB = end.bstar - start.bstar;
      for (final other in _series) {
        final cam = other.cams[vision];
        final j = start.jstar - cam.jstar;
        final a = start.astar - cam.astar;
        final b = start.bstar - cam.bstar;
        parabolas.add((
          a: dJ * dJ + dA * dA + dB * dB,
          b: 2 * (dJ * j + dA * a + dB * b),
          c: j * j + a * a + b * b,
        ));
      }
    }

    final result = <({double distance, double fraction})>[];
    var lowest = parabolas.reduce((x, y) => y.c < x.c ? y : x);
    var fraction = 0.0;
    // Two parabolas cross at most twice, which bounds the number of steps.
    for (var step = 0; step < 2 * parabolas.length; step++) {
      var next = 1.0;
      ({double a, double b, double c})? nextLowest;
      for (final other in parabolas) {
        final a = other.a - lowest.a;
        final b = other.b - lowest.b;
        final c = other.c - lowest.c;
        final double crossing;
        if (a.abs() < 1e-9) {
          if (b >= 0) continue;
          crossing = -c / b;
        } else {
          final discriminant = b * b - 4 * a * c;
          if (discriminant <= 0) continue;
          // Of the two roots, the one where [other] becomes the lower.
          crossing = (-b - math.sqrt(discriminant)) / (2 * a);
        }
        if (crossing > fraction + 1e-9 && crossing < next) {
          next = crossing;
          nextLowest = other;
        }
      }
      if (nextLowest == null) break;
      lowest = nextLowest;
      fraction = next;
      final squared = (lowest.a * fraction + lowest.b) * fraction + lowest.c;
      result.add((
        // [Cam16.distance]'s scale, from the squared distance.
        distance: 1.41 * math.pow(math.max(squared, 0.0), 0.63 / 2),
        fraction: fraction,
      ));
    }
    return result;
  }

  /// Ordered low → high ramp at the seed's hue.
  ///
  /// Tone runs monotonically from [nearTone] (low values, close to the
  /// background but solved to stay visible) to [farTone]; chroma rises with
  /// value, muted → vivid. Interpolation is [Hct.lerpKeepHue] between solved
  /// anchors: perceptual tone/chroma movement with zero hue drift.
  ///
  /// An achromatic seed has no hue, so the ramp stays achromatic: pure gray
  /// from [nearTone] to [farTone], tone alone carrying the value — the same
  /// policy as [divergingWith] with two achromatic seeds, rather than
  /// inventing a hue the seed never expressed.
  late final ToneRamp sequential = () {
    if (!_seedIsChromatic) {
      final low = Hct.colorFrom(0.0, 0.0, nearTone, model: colorModel);
      final high = Hct.colorFrom(0.0, 0.0, farTone, model: colorModel);
      return ToneRamp._(
        (t) => Hct.lerpKeepHue(low, high, t, model: colorModel),
      );
    }
    final hue = _seedHct.hue;
    // Muted at the low end so small values recede; vivid at the high end so
    // large values project. Bounds keep dull seeds legible and loud seeds
    // in-gamut across tones.
    final highChroma = math.max(_seedHct.chroma, 48.0).clamp(48.0, 72.0);
    final high = Hct.from(hue, highChroma, farTone, model: colorModel);
    // The high anchor's *rendered* chroma can fall well below the request
    // when farTone sits near the gamut ceiling (vivid red at tone 82 caps
    // near chroma 17). Cap the low end below what the high end actually
    // achieved, or the muted → vivid encoding silently inverts.
    final lowChroma = math.min(
      _seedHct.chroma.clamp(8.0, 20.0),
      high.chroma * 0.6,
    );
    final low = Hct.colorFrom(hue, lowChroma, nearTone, model: colorModel);
    return ToneRamp._(
      (t) => Hct.lerpKeepHue(low, high.color, t, model: colorModel),
    );
  }();

  /// Diverging ramp: this instance's seed on the low side, [highSeed] on the
  /// high side, neutral at exactly t = 0.5.
  ///
  /// The midpoint is a pure gray at [nearTone]: semantically neutral, but
  /// solved to stay visible against the background. Both sides share one
  /// tone/chroma schedule ([nearTone] → [farTone], gray → vivid), so
  /// perceptual progression is balanced by construction. If [highSeed]'s
  /// chromatic direction is within 90° of the seed's, it is replaced by the
  /// seed's afterimage complement (`harmony(seed, 2)[1]`) so the two sides
  /// remain distinguishable. Then, if the two ends would look alike in
  /// protan or deutan vision, the high side's hue rotates in 10° steps,
  /// nearest first, until they look distinct in all three visions.
  ///
  /// An achromatic seed has no hue to diverge from, so its side stays
  /// achromatic (gray endpoint) rather than inventing a hue. When both
  /// seeds are achromatic, tone itself carries the sign: the ramp runs
  /// monotonically from [nearTone] through mid-gray to [farTone] — light
  /// through dark on light backgrounds and the reverse on dark ones — so
  /// the endpoints remain unmistakably different.
  ToneRamp divergingWith(Color highSeed) {
    final low = _seedHct;
    var high = Hct.fromColor(highSeed, model: colorModel);
    final lowIsChromatic = _seedIsChromatic;
    final highIsChromatic = high.uvChroma >= _achromaticUvChroma;
    if (!lowIsChromatic && !highIsChromatic) {
      final lowEnd = Hct.colorFrom(0.0, 0.0, nearTone, model: colorModel);
      final highEnd = Hct.colorFrom(0.0, 0.0, farTone, model: colorModel);
      return ToneRamp._(
        (t) => Hct.lerpKeepHue(lowEnd, highEnd, t, model: colorModel),
      );
    }
    if (lowIsChromatic &&
        highIsChromatic &&
        _uvHueDifference(low.uvHue, high.uvHue) < 90.0) {
      high = harmony(low, 2, tonePolicy: HarmonyTonePolicy.fitUvChroma)[1];
    }
    final neutral = Hct.colorFrom(0.0, 0.0, nearTone, model: colorModel);
    Color anchor(Hct side, {required bool isChromatic}) => Hct.colorFrom(
      isChromatic ? side.hue : 0.0,
      isChromatic ? math.max(side.chroma, 48.0).clamp(48.0, 72.0) : 0.0,
      farTone,
      model: colorModel,
    );
    final lowAnchor = anchor(low, isChromatic: lowIsChromatic);
    var highAnchor = anchor(high, isChromatic: highIsChromatic);
    if (highIsChromatic) {
      highAnchor = _distinctHighAnchor(lowAnchor, high, anchor);
    }
    return ToneRamp._((t) {
      if (t == 0.5) return neutral;
      final amount = (t - 0.5).abs() * 2.0;
      final side = t < 0.5 ? lowAnchor : highAnchor;
      return Hct.lerpKeepHue(neutral, side, amount, model: colorModel);
    });
  }

  /// CAM16-UCS distance between two grays 35% of the categorical band apart,
  /// around its middle. Diverging ends must be this far apart in every
  /// vision.
  late final double _distinctDistance = () {
    final band = (farTone - categoricalNearTone).abs();
    final middle = (farTone + categoricalNearTone) / 2;
    final a = Hct.colorFrom(0, 0, middle - band * 0.175, model: colorModel);
    final b = Hct.colorFrom(0, 0, middle + band * 0.175, model: colorModel);
    return math.max(
      Cam16.fromInt(a.argb).distance(Cam16.fromInt(b.argb)),
      1e-6,
    );
  }();

  /// The anchor for [high], or for the nearest rotation of its hue (10°
  /// steps, either way) whose ends look distinct from [lowAnchor] in normal,
  /// protan, and deutan vision: CAM16-UCS distance ≥ [_distinctDistance].
  /// If no rotation reaches it, the most distinct one.
  Color _distinctHighAnchor(
    Color lowAnchor,
    Hct high,
    Color Function(Hct, {required bool isChromatic}) anchor,
  ) {
    final lowSeen = [for (final a in _seen(lowAnchor.argb)) Cam16.fromInt(a)];
    double worst(Color candidate) {
      final seen = _seen(candidate.argb);
      var result = double.infinity;
      for (var i = 0; i < seen.length; i++) {
        final d = lowSeen[i].distance(Cam16.fromInt(seen[i]));
        result = math.min(result, d / _distinctDistance);
      }
      return result;
    }

    Color? best;
    var bestScore = double.negativeInfinity;
    for (var step = 0; step <= 36; step++) {
      final offset = (step.isOdd ? 1.0 : -1.0) * ((step + 1) ~/ 2) * 10.0;
      final candidate = anchor(
        Hct.from(
          sanitizeDegreesDouble(high.hue + offset),
          high.chroma,
          high.tone,
          model: colorModel,
        ),
        isChromatic: true,
      );
      final score = worst(candidate);
      if (score >= 1.0) return candidate;
      if (score > bestScore) {
        bestScore = score;
        best = candidate;
      }
    }
    return best ?? anchor(high, isChromatic: true);
  }

  static double _uvHueDifference(double a, double b) =>
      180.0 - ((a - b).abs() - 180.0).abs();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChartColors &&
          other.seed.argb == seed.argb &&
          other.background.argb == background.argb &&
          other.contrast == contrast &&
          other.algo == algo &&
          other.colorModel == colorModel;

  @override
  int get hashCode =>
      Object.hash(seed.argb, background.argb, contrast, algo, colorModel);
}

/// A categorical series color, and that color in normal, protan, and deutan
/// vision, in CAM16.
class _Series {
  _Series(this.color) : seen = ChartColors._seen(color.argb) {
    cams = [for (final argb in seen) Cam16.fromInt(argb)];
  }

  final Color color;
  final List<int> seen;
  late final List<Cam16> cams;

  /// The smallest CAM16-UCS distance to [other] across the three visions.
  double distanceTo(_Series other) {
    var result = double.infinity;
    for (var i = 0; i < cams.length; i++) {
      result = math.min(result, cams[i].distance(other.cams[i]));
    }
    return result;
  }
}

/// A reusable chart color ramp; see [ChartColors.sequential] and
/// [ChartColors.divergingWith]. Bins and legends should share one ramp so
/// they agree on colors.
class ToneRamp {
  const ToneRamp._(this._at);

  final Color Function(double t) _at;

  /// Color at [t] in 0–1.
  Color at(double t) {
    if (!t.isFinite || t < 0.0 || t > 1.0) {
      throw ArgumentError.value(t, 't', 'must be finite and between 0 and 1');
    }
    return _at(t);
  }

  /// [count] colors evenly spaced along the ramp, endpoints included.
  List<Color> discretize(int count) {
    if (count < 1) throw RangeError.range(count, 1, null, 'count');
    if (count == 1) return [at(0.5)];
    return [for (var i = 0; i < count; i++) at(i / (count - 1))];
  }
}

Color _defaultBackground(Brightness brightness) => switch (brightness) {
  Brightness.light => const Color(0xffffffff),
  Brightness.dark => const Color(0xff000000),
};

ChartColors _chartColors(
  Color seed,
  Brightness brightness,
  Color? background,
  double contrast,
  Algo algo,
) {
  return ChartColors.fromColorAndBackground(
    seed,
    background ?? _defaultBackground(brightness),
    contrast: contrast,
    algo: algo,
  );
}

/// [count] categorical series colors; see [ChartColors.categorical].
///
/// Prefer holding a [ChartColors] when generating many colors for one chart.
List<Color> categoricalChartPalette({
  required Color seed,
  required Brightness brightness,
  required int count,
  Color? background,
  double contrast = 0.5,
  Algo algo = Algo.apca,
}) {
  return _chartColors(
    seed,
    brightness,
    background,
    contrast,
    algo,
  ).categorical(count);
}

/// Sequential (low → high) chart color at [t] in 0–1; see
/// [ChartColors.sequential].
Color sequentialChartColor({
  required Color seed,
  required Brightness brightness,
  required double t,
  Color? background,
  double contrast = 0.5,
  Algo algo = Algo.apca,
}) {
  return _chartColors(
    seed,
    brightness,
    background,
    contrast,
    algo,
  ).sequential.at(t);
}

/// Diverging chart color at [t] in 0–1, neutral at exactly 0.5; see
/// [ChartColors.divergingWith].
Color divergingChartColor({
  required Color lowSeed,
  required Color highSeed,
  required Brightness brightness,
  required double t,
  Color? background,
  double contrast = 0.5,
  Algo algo = Algo.apca,
}) {
  return _chartColors(
    lowSeed,
    brightness,
    background,
    contrast,
    algo,
  ).divergingWith(highSeed).at(t);
}
