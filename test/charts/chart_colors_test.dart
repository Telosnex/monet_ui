import 'dart:ui';

import 'package:monet_ui/charts/chart_colors.dart';
import 'package:monet_ui/colorspaces/cam16/cam16.dart';
import 'package:monet_ui/colorspaces/cvd_tone.dart';
import 'package:monet_ui/contrast/apca.dart';
import 'package:monet_ui/colorspaces/hct.dart';
import 'package:monet_ui/contrast/contrast.dart';
import 'package:monet_ui/core/argb_srgb_xyz_lab.dart';
import 'package:monet_ui/core/hex_codes.dart';
import 'package:monet_ui/effects/uv_harmony.dart';
import 'package:test/test.dart';

import 'dart:math' as math;

// ---------------------------------------------------------------------------
// CVD cross-check: Machado et al. 2009 100% severity matrices, applied in
// linear RGB. The library checks colors with Viénot 1999 (simulateCvdArgb);
// these tests use a second model so they do not only confirm the library's.
// ---------------------------------------------------------------------------

const _protanopia = [
  [0.152286, 1.052583, -0.204868],
  [0.114503, 0.786281, 0.099216],
  [-0.003882, -0.048116, 1.051998],
];
const _deuteranopia = [
  [0.367322, 0.860646, -0.227968],
  [0.280085, 0.672501, 0.047413],
  [-0.011820, 0.042940, 0.968881],
];
const _tritanopia = [
  [1.255528, -0.076749, -0.178779],
  [-0.078411, 0.930809, 0.147602],
  [0.004733, 0.691367, 0.303900],
];

int _simulate(int argb, List<List<double>> m) {
  final r = linear(redFromArgb(argb));
  final g = linear(greenFromArgb(argb));
  final b = linear(blueFromArgb(argb));
  double ch(int row) =>
      (m[row][0] * r + m[row][1] * g + m[row][2] * b).clamp(0.0, 100.0);
  return argbFromLinrgbComponents(ch(0), ch(1), ch(2));
}

double _worstCaseDistance(Color a, Color b) {
  var result = Cam16.fromInt(a.argb).distance(Cam16.fromInt(b.argb));
  for (final m in [_protanopia, _deuteranopia, _tritanopia]) {
    final d = Cam16.fromInt(_simulate(a.argb, m))
        .distance(Cam16.fromInt(_simulate(b.argb, m)));
    if (d < result) result = d;
  }
  return result;
}

void main() {
  const seed = Color(0xff6750a4);
  const white = Color(0xffffffff);
  const black = Color(0xff000000);
  const tinted = Color(0xfff4eedf);

  ChartColors onLight() => ChartColors.fromColorAndBackground(seed, white);
  ChartColors onDark() => ChartColors.fromColorAndBackground(seed, black);

  group('visible tone band', () {
    test('ramp near edge is visible against its background, both algos', () {
      for (final algo in Algo.values) {
        for (final bg in [white, black, tinted]) {
          final chart = ChartColors.fromColorAndBackground(
            seed,
            bg,
            algo: algo,
          );
          final bgTone = Hct.fromColor(bg).tone;
          expect(
            (chart.nearTone - bgTone).abs(),
            greaterThan(2.0),
            reason: 'algo=$algo bg=${hexFromArgb(bg.argb)}',
          );
        }
      }
    });

    test('categorical near edge is stronger than the ramp near edge', () {
      for (final algo in Algo.values) {
        for (final bg in [white, black, tinted]) {
          final chart = ChartColors.fromColorAndBackground(
            seed,
            bg,
            algo: algo,
          );
          final bgTone = Hct.fromColor(bg).tone;
          expect(
            (chart.categoricalNearTone - bgTone).abs(),
            greaterThan(15.0),
            reason: 'algo=$algo bg=${hexFromArgb(bg.argb)}',
          );
          expect(
            (chart.categoricalNearTone - bgTone).abs(),
            greaterThan((chart.nearTone - bgTone).abs()),
          );
        }
      }
    });

    test('band is one-sided: near and far share polarity', () {
      for (final bg in [white, black, tinted]) {
        final chart = ChartColors.fromColorAndBackground(seed, bg);
        final bgTone = Hct.fromColor(bg).tone;
        expect(
          (chart.nearTone - bgTone).sign,
          (chart.farTone - bgTone).sign,
          reason: 'bg=${hexFromArgb(bg.argb)}',
        );
        expect(
          (chart.farTone - bgTone).abs(),
          greaterThan((chart.nearTone - bgTone).abs()),
        );
      }
    });
  });

  group('categorical', () {
    test('deterministic and value-equal instances share results', () {
      final a = onLight().categorical(12);
      final b = onLight().categorical(12);
      expect(a, b);
      expect(onLight(), onLight());
    });

    test(
      'first series uses the far edge for maximum background separation',
      () {
        for (final chart in [onLight(), onDark()]) {
          final first = Hct.fromColor(chart.categorical(1).single).tone;
          expect(first, closeTo(chart.farTone, 2.0));
        }
      },
    );

    test('n colors, unique, for n = 1..64', () {
      for (final chart in [
        onLight(),
        onDark(),
        ChartColors.fromColorAndBackground(const Color(0xfff40009), white),
        ChartColors.fromColorAndBackground(const Color(0xff4d9bce), tinted),
      ]) {
        for (var n = 1; n <= 64; n++) {
          final colors = chart.categorical(n);
          expect(colors, hasLength(n));
          expect(
            colors.map((c) => c.argb).toSet(),
            hasLength(n),
            reason: 'n=$n',
          );
        }
      }
    });

    test(
      'isVisible: categorical passes, the background and a near gray fail',
      () {
        for (final chart in [onLight(), onDark()]) {
          for (final color in chart.categorical(13)) {
            expect(chart.isVisible(color), isTrue);
          }
          expect(chart.isVisible(chart.background), isFalse);
        }
        // Viridis's yellow on white, which TEL-3401 outlines.
        expect(
          ChartColors.fromColorAndBackground(
            const Color(0xff1177aa),
            white,
          ).isVisible(const Color(0xfffde725)),
          isFalse,
        );
      },
    );

    test('every pair stays apart in normal, protan, and deutan vision', () {
      // The distance categorical() makes large. Probe of 375 palettes (25
      // seeds, 5 backgrounds, dials 0.3 to 0.7): worst pair CAM16-UCS 2.37 at
      // n = 8 and 1.82 at n = 13, across the three visions.
      for (final chart in [
        ChartColors.fromColorAndBackground(const Color(0xfff40009), white),
        ChartColors.fromColorAndBackground(const Color(0xff4d9bce), tinted),
        onLight(),
        onDark(),
      ]) {
        for (final n in [8, 13]) {
          final colors = chart.categorical(n);
          for (var i = 0; i < n; i++) {
            for (var j = i + 1; j < n; j++) {
              final seenA = [
                colors[i].argb,
                for (final cvd in ColorVisionDeficiency.values)
                  simulateCvdArgb(colors[i].argb, cvd),
              ];
              final seenB = [
                colors[j].argb,
                for (final cvd in ColorVisionDeficiency.values)
                  simulateCvdArgb(colors[j].argb, cvd),
              ];
              for (var v = 0; v < 3; v++) {
                expect(
                  Cam16.fromInt(seenA[v]).distance(Cam16.fromInt(seenB[v])),
                  greaterThan(n == 8 ? 2.5 : 1.9),
                  reason: 'n=$n pair $i,$j vision $v',
                );
              }
            }
          }
        }
      }
    });

    test('adjacent series are distinct under all dichromacies', () {
      for (final chart in [onLight(), onDark()]) {
        for (final n in [2, 3, 5, 8, 13, 21, 32]) {
          final colors = chart.categorical(n);
          for (var i = 0; i < n; i++) {
            final next = (i + 1) % n;
            if (i == next) continue;
            // CAM16-UCS ~1 is a JND. At high series counts the stronger
            // background floor trades a little sibling distance for mark
            // visibility; 3.5 remains clearly distinct for chart-sized marks.
            // The tone-gap test above is the structural CVD guarantee.
            expect(
              _worstCaseDistance(colors[i], colors[next]),
              greaterThan(3.5),
              reason: 'n=$n adjacent pair $i,$next',
            );
          }
        }
      }
    });

    test('hue varies: n distinct u\u2032v\u2032 directions', () {
      final colors = onLight().categorical(8);
      final hues = [for (final c in colors) Hct.fromColor(c).uvHue.round()];
      expect(hues.toSet(), hasLength(8));
    });

    test('categorical(n) is a prefix of categorical(n + 1)', () {
      final chart = onLight();
      for (var n = 1; n < 24; n++) {
        final smaller = chart.categorical(n);
        final larger = chart.categorical(n + 1);
        expect(larger.sublist(0, n), smaller, reason: 'n=$n');
      }
    });

    test('categoricalAt(i) is color i of categorical, in any order', () {
      final expected = onLight().categorical(24);

      final increasing = onLight();
      expect([
        for (var i = 0; i < 24; i++) increasing.categoricalAt(i),
      ], expected);

      final decreasing = onLight();
      expect([
        for (var i = 23; i >= 0; i--) decreasing.categoricalAt(i),
      ], expected.reversed);
      expect(decreasing.categorical(24), expected);

      expect(() => onLight().categoricalAt(-1), throwsRangeError);
    });

    test('near-neutral seeds still yield chromatic, distinct series', () {
      final chart = ChartColors.fromColorAndBackground(
        const Color(0xff888888),
        white,
      );
      final colors = chart.categorical(6);
      expect(colors.map((c) => c.argb).toSet(), hasLength(6));
      expect(
        colors.map((c) => Hct.fromColor(c).chroma).reduce(math.max),
        greaterThan(20.0),
      );
    });

    test('empty and negative counts', () {
      expect(onLight().categorical(0), isEmpty);
      expect(() => onLight().categorical(-1), throwsRangeError);
    });
  });

  group('sequential', () {
    test('tone is monotonic and spans a substantial range', () {
      for (final chart in [onLight(), onDark()]) {
        final tones = [
          for (var i = 0; i <= 20; i++)
            Hct.fromColor(chart.sequential.at(i / 20)).tone,
        ];
        final direction = (tones.last - tones.first).sign;
        for (var i = 1; i < tones.length; i++) {
          expect(
            (tones[i] - tones[i - 1]) * direction,
            greaterThanOrEqualTo(-0.5),
            reason: 'i=$i',
          );
        }
        expect((tones.last - tones.first).abs(), greaterThan(30.0));
      }
    });

    test('no hue drift', () {
      final chart = onLight();
      final anchorHue = Hct.fromColor(chart.sequential.at(1.0)).hue;
      for (var i = 1; i <= 10; i++) {
        final hct = Hct.fromColor(chart.sequential.at(i / 10));
        if (hct.chroma < 12.0) continue; // hue is noisy near gray
        final diff = 180.0 - ((hct.hue - anchorHue).abs() - 180.0).abs();
        expect(diff, lessThan(8.0), reason: 't=${i / 10}');
      }
    });

    test('low endpoint does not disappear into a tinted background', () {
      final chart = ChartColors.fromColorAndBackground(seed, tinted);
      final low = chart.sequential.at(0.0);
      expect(
        Algo.apca
            .contrastBetweenArgbs(bgArgb: tinted.argb, fgArgb: low.argb)
            .abs(),
        greaterThan(10.0),
      );
    });

    test('achromatic seed: gray ramp, tone carries the value', () {
      final chart = ChartColors.fromColorAndBackground(black, white);
      final r = chart.sequential;
      for (var i = 0; i <= 10; i++) {
        expect(
          Hct.fromColor(r.at(i / 10)).chroma,
          lessThan(4.0),
          reason: 't=${i / 10}',
        );
      }
      expect(
        (Hct.fromColor(r.at(1.0)).tone - Hct.fromColor(r.at(0.0)).tone).abs(),
        greaterThan(20.0),
      );
      // Same policy, same ramp: sequential(gray) == diverging(gray, gray).
      final d = chart.divergingWith(black);
      for (final t in [0.0, 0.3, 0.5, 0.8, 1.0]) {
        expect(r.at(t).argb, d.at(t).argb, reason: 't=$t');
      }
    });

    test('raising the contrast dial never collapses the band', () {
      // Regression: at high dials both edges race to the gamut ceiling; the
      // naive band collapsed to zero width at 100% (all values white on
      // dark). The near edge must cede toward the dial-0.5 floor instead.
      const vividRed = Color(0xfff40009);
      for (final bg in [white, black, const Color(0xff121212)]) {
        final defaultWidth =
            (ChartColors.fromColorAndBackground(vividRed, bg).farTone -
                    ChartColors.fromColorAndBackground(vividRed, bg).nearTone)
                .abs();
        for (final dial in [0.65, 0.8, 1.0]) {
          final chart = ChartColors.fromColorAndBackground(
            vividRed,
            bg,
            contrast: dial,
          );
          expect(
            (chart.farTone - chart.nearTone).abs(),
            greaterThanOrEqualTo(defaultWidth - 0.1),
            reason: 'bg=${hexFromArgb(bg.argb)} dial=$dial',
          );
          // The near edge may cede, but never below the 0.5 visibility floor.
          expect(
            Algo.apca
                .contrastBetweenArgbs(
                  bgArgb: bg.argb,
                  fgArgb: chart.sequential.at(0.0).argb,
                )
                .abs(),
            greaterThan(10.0),
            reason: 'bg=${hexFromArgb(bg.argb)} dial=$dial',
          );
        }
      }
    });

    test('muted → vivid never inverts, even at gamut-capped far tones', () {
      // Regression: vivid red on dark at dial 0.65 put the far anchor at
      // tone 82, where red caps near chroma 17 — below the low anchor's
      // requested 20, silently inverting the encoding.
      for (final dial in [0.5, 0.65, 0.8, 1.0]) {
        final ramp = ChartColors.fromColorAndBackground(
          const Color(0xfff40009),
          const Color(0xff121212),
          contrast: dial,
        ).sequential;
        final lowChroma = Hct.fromColor(ramp.at(0.0)).chroma;
        final highChroma = Hct.fromColor(ramp.at(1.0)).chroma;
        expect(
          highChroma,
          greaterThanOrEqualTo(lowChroma),
          reason: 'dial=$dial',
        );
      }
    });

    test('discretize shares the ramp and hits endpoints', () {
      final ramp = onLight().sequential;
      final bins = ramp.discretize(5);
      expect(bins, hasLength(5));
      expect(bins.first, ramp.at(0.0));
      expect(bins.last, ramp.at(1.0));
      expect(() => ramp.discretize(0), throwsRangeError);
      expect(() => ramp.at(1.01), throwsArgumentError);
    });
  });

  group('diverging', () {
    ToneRamp ramp({Color high = const Color(0xff00639b)}) =>
        ChartColors.fromColorAndBackground(
          const Color(0xffb3261e),
          white,
        ).divergingWith(high);

    test('midpoint at exactly 0.5 is neutral and visible', () {
      final mid = ramp().at(0.5);
      expect(Hct.fromColor(mid).chroma, lessThan(4.0));
      expect(
        Algo.apca
            .contrastBetweenArgbs(bgArgb: white.argb, fgArgb: mid.argb)
            .abs(),
        greaterThan(10.0),
      );
    });

    test('sides are balanced in tone', () {
      final r = ramp();
      for (final offset in [0.1, 0.25, 0.4]) {
        expect(
          Hct.fromColor(r.at(0.5 - offset)).tone,
          closeTo(Hct.fromColor(r.at(0.5 + offset)).tone, 1.5),
          reason: 'offset=$offset',
        );
      }
    });

    test('sides use distinguishable hues', () {
      final r = ramp();
      final low = Hct.fromColor(r.at(0.0));
      final high = Hct.fromColor(r.at(1.0));
      final diff = 180.0 - ((low.uvHue - high.uvHue).abs() - 180.0).abs();
      expect(diff, greaterThan(90.0));
    });

    test('both seeds achromatic: monotone gray, sign carried by tone', () {
      for (final bg in [white, black]) {
        final chart = ChartColors.fromColorAndBackground(black, bg);
        final r = chart.divergingWith(black);
        final tones = [
          for (var i = 0; i <= 10; i++) Hct.fromColor(r.at(i / 10)).tone,
        ];
        // Gray throughout; no invented hue.
        for (var i = 0; i <= 10; i++) {
          expect(
            Hct.fromColor(r.at(i / 10)).chroma,
            lessThan(4.0),
            reason: 'bg=${hexFromArgb(bg.argb)} t=${i / 10}',
          );
        }
        // Monotone from near edge to far edge: endpoints unmistakably
        // different, light→dark on light backgrounds, dark→light on dark.
        final direction = (tones.last - tones.first).sign;
        for (var i = 1; i < tones.length; i++) {
          expect(
            (tones[i] - tones[i - 1]) * direction,
            greaterThanOrEqualTo(-0.5),
            reason: 'bg=${hexFromArgb(bg.argb)} i=$i',
          );
        }
        expect((tones.last - tones.first).abs(), greaterThan(20.0));
        // Both endpoints visible against the background.
        for (final t in [0.0, 1.0]) {
          expect(
            Algo.apca
                .contrastBetweenArgbs(bgArgb: bg.argb, fgArgb: r.at(t).argb)
                .abs(),
            greaterThan(10.0),
            reason: 'bg=${hexFromArgb(bg.argb)} t=$t',
          );
        }
      }
    });

    test(
      'one achromatic side stays gray; the chromatic side keeps its hue',
      () {
        final r = ChartColors.fromColorAndBackground(
          const Color(0xffb3261e),
          white,
        ).divergingWith(black);
        expect(Hct.fromColor(r.at(0.0)).chroma, greaterThan(30.0));
        expect(Hct.fromColor(r.at(1.0)).chroma, lessThan(4.0));
      },
    );

    test('near-identical seeds get the afterimage complement', () {
      final r = ramp(high: const Color(0xffc4351f));
      final low = Hct.fromColor(r.at(0.0));
      final high = Hct.fromColor(r.at(1.0));
      final diff = 180.0 - ((low.uvHue - high.uvHue).abs() - 180.0).abs();
      expect(diff, greaterThan(120.0));
    });
  });

  group('brief wrapper signatures', () {
    test('work verbatim', () {
      final palette = categoricalChartPalette(
        seed: seed,
        brightness: Brightness.light,
        count: 5,
      );
      expect(palette, hasLength(5));
      final s = sequentialChartColor(
        seed: seed,
        brightness: Brightness.dark,
        t: 0.3,
      );
      final d = divergingChartColor(
        lowSeed: const Color(0xffb3261e),
        highSeed: const Color(0xff00639b),
        brightness: Brightness.light,
        t: 0.5,
      );
      expect(s, isA<Color>());
      expect(Hct.fromColor(d).chroma, lessThan(4.0));
    });

    test('wrappers match ChartColors output', () {
      expect(
        categoricalChartPalette(
          seed: seed,
          brightness: Brightness.light,
          count: 7,
        ),
        ChartColors.fromColorAndBackground(seed, white).categorical(7),
      );
    });
  });

  group('color vision deficiency (Viénot)', () {
    final seeds = [
      for (var h = 0; h < 360; h += 30) Hct.colorFrom(h.toDouble(), 90, 55),
    ];
    const backgrounds = [white, black, tinted, Color(0xff1f2a36)];
    List<int> seen(int argb) => [
      argb,
      for (final cvd in ColorVisionDeficiency.values)
        simulateCvdArgb(argb, cvd),
    ];

    test('every series stays border-visible in every vision', () {
      for (final seed in seeds) {
        for (final bg in backgrounds) {
          final chart = ChartColors.fromColorAndBackground(seed, bg);
          final gray = Hct.colorFrom(0, 0, chart.nearTone).argb;
          final floor = apcaFromArgbs(gray, bg.argb).abs();
          final bgSeen = seen(bg.argb);
          for (final c in chart.categorical(13)) {
            final cSeen = seen(c.argb);
            for (var v = 0; v < 3; v++) {
              expect(
                apcaFromArgbs(cSeen[v], bgSeen[v]).abs(),
                greaterThanOrEqualTo(floor - 0.01),
                reason:
                    'seed ${hexFromArgb(seed.argb)} bg ${hexFromArgb(bg.argb)} '
                    '${hexFromArgb(c.argb)} vision $v',
              );
            }
          }
        }
      }
    });

    test('series stay apart when part of the band is not visible', () {
      // At a low dial, the near edge of the band can fail the visibility
      // check. Without a search for the visible edge, the worst pair of the
      // first 5 series was CAM16-UCS 0.76.
      for (final seed in [
        ...seeds,
        const Color(0xff6750a4),
        const Color(0xfff40009),
        const Color(0xff4d9bce),
        const Color(0xff808080),
        const Color(0xff00ff00),
      ]) {
        for (final bg in [...backgrounds, const Color(0xff777777)]) {
          final chart = ChartColors.fromColorAndBackground(
            seed,
            bg,
            contrast: 0.2,
          );
          final colors = [for (final c in chart.categorical(5)) seen(c.argb)];
          for (var i = 0; i < 5; i++) {
            for (var j = i + 1; j < 5; j++) {
              for (var v = 0; v < 3; v++) {
                expect(
                  Cam16.fromInt(
                    colors[i][v],
                  ).distance(Cam16.fromInt(colors[j][v])),
                  greaterThan(2.0),
                  reason:
                      'seed ${hexFromArgb(seed.argb)} '
                      'bg ${hexFromArgb(bg.argb)} pair $i,$j vision $v',
                );
              }
            }
          }
        }
      }
    });

    test('first 8 series stay apart for protans and deutans', () {
      // Before CVD scoring: 0.4% of pairs under CAM16-UCS 2, worst 0.0.
      for (final seed in seeds) {
        for (final bg in backgrounds) {
          final colors = ChartColors.fromColorAndBackground(
            seed,
            bg,
          ).categorical(8);
          for (var i = 0; i < 8; i++) {
            for (var j = i + 1; j < 8; j++) {
              for (final cvd in ColorVisionDeficiency.values) {
                final a = Cam16.fromInt(simulateCvdArgb(colors[i].argb, cvd));
                final b = Cam16.fromInt(simulateCvdArgb(colors[j].argb, cvd));
                expect(
                  a.distance(b),
                  greaterThan(1.25),
                  reason:
                      'seed ${hexFromArgb(seed.argb)} '
                      'bg ${hexFromArgb(bg.argb)} pair $i,$j $cvd',
                );
              }
            }
          }
        }
      }
    });

    test('diverging ends stay apart when both sides are chromatic', () {
      for (final low in seeds) {
        for (final bg in [white, black]) {
          final chart = ChartColors.fromColorAndBackground(low, bg);
          for (final high in seeds.where((s) => s != low)) {
            final ramp = chart.divergingWith(high);
            final a = seen(ramp.at(0).argb);
            final b = seen(ramp.at(1).argb);
            for (var v = 0; v < 3; v++) {
              expect(
                Cam16.fromInt(a[v]).distance(Cam16.fromInt(b[v])),
                greaterThan(3.5),
                reason:
                    '${hexFromArgb(low.argb)} -> ${hexFromArgb(high.argb)} '
                    'bg ${hexFromArgb(bg.argb)} vision $v',
              );
            }
          }
        }
      }
    });

    test('red and green diverge for protans and deutans', () {
      // Before: CAM16-UCS 9.0 protan, 4.6 deutan. The green side now turns
      // slightly toward teal.
      final ramp = ChartColors.fromColorAndBackground(
        const Color(0xffd32f2f),
        white,
      ).divergingWith(const Color(0xff388e3c));
      for (final cvd in ColorVisionDeficiency.values) {
        final a = Cam16.fromInt(simulateCvdArgb(ramp.at(0).argb, cvd));
        final b = Cam16.fromInt(simulateCvdArgb(ramp.at(1).argb, cvd));
        expect(a.distance(b), greaterThan(6), reason: '$cvd');
      }
    });
  });
}
