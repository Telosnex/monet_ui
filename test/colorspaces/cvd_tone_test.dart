import 'package:monet_ui/colorspaces/cvd_tone.dart';
import 'package:monet_ui/core/argb_srgb_xyz_lab.dart';
import 'package:monet_ui/colorspaces/color_model.dart';
import 'package:monet_ui/colorspaces/hct_solver.dart';
import 'package:monet_ui/contrast/apca.dart';
import 'package:monet_ui/contrast/contrast.dart';
import 'package:test/test.dart';

/// One color and its tone for each vision.
///
/// Each value is from DaltonLens-Python at commit 3cba5e6a7c8f: its full
/// 3×3 simulation matrix in linear RGB, no clipping, then the sRGB Y row and
/// L*. The script does not use the weights in cvd_tone.dart, so these values
/// check them.
///
/// The Machado values use DaltonLens's copy of Table 1, blended halfway
/// between the 0.5 and 0.6 rows. They do not use DaltonLens's
/// `Simulator_Machado2009`: through 3cba5e6a7c8f its blend factor is
/// `severity - lower / 10`, not `severity * 10 - lower`. So between rows it
/// moves only a tenth of the way, then jumps at the next row.
class _Reference {
  const _Reference(
    this.argb,
    this.tone,
    this.vienotProtan,
    this.vienotDeutan,
    this.machadoProtan055,
    this.machadoDeutan055,
  );

  final int argb;
  final double tone;
  final double vienotProtan;
  final double vienotDeutan;
  final double machadoProtan055;
  final double machadoDeutan055;
}

const _kReferences = [
  _Reference(0xFFFF0000, 53.2329, 38.6483, 58.9744, 46.7446, 56.9586),
  _Reference(0xFFE53935, 51.6573, 40.9252, 56.1918, 46.7059, 54.5896),
  _Reference(0xFF0000FF, 32.3026, 32.3026, 32.3026, 35.9440, 30.2233),
  _Reference(0xFF13C9FF, 75.5332, 79.2550, 73.4263, 77.8763, 73.9778),
  _Reference(0xFFFFB5FF, 82.6616, 79.4519, 84.2852, 81.5933, 83.4397),
  _Reference(0xFF00FF00, 87.7370, 92.7178, 84.8840, 89.4845, 86.4013),
];

const _kTolerance = 0.005;

void main() {
  group('cvdToneFromArgb (Viénot 1999)', () {
    for (final r in _kReferences) {
      final hex = r.argb.toRadixString(16);
      test('matches DaltonLens for $hex', () {
        expect(lstarFromArgb(r.argb), closeTo(r.tone, _kTolerance));
        expect(
          cvdToneFromArgb(r.argb, ColorVisionDeficiency.protan),
          closeTo(r.vienotProtan, _kTolerance),
        );
        expect(
          cvdToneFromArgb(r.argb, ColorVisionDeficiency.deutan),
          closeTo(r.vienotDeutan, _kTolerance),
        );
      });
    }

    test('grays keep their tone', () {
      for (var v = 0; v <= 255; v += 15) {
        final argb = argbFromRgb(v, v, v);
        for (final cvd in ColorVisionDeficiency.values) {
          expect(
            cvdToneFromArgb(argb, cvd),
            closeTo(lstarFromArgb(argb), 1e-6),
          );
        }
      }
    });

    test('weights sum to 1 and differ from normal only by (R − G)', () {
      for (final w in [kVienotProtanYFromLinrgb, kVienotDeutanYFromLinrgb]) {
        expect(w[0] + w[1] + w[2], closeTo(1, 1e-9));
        expect(w[2], kSrgbToXyz[1][2]);
        expect(
          w[0] - kSrgbToXyz[1][0],
          closeTo(-(w[1] - kSrgbToXyz[1][1]), 1e-9),
        );
      }
    });

    test('red is darker for protans and lighter for deutans', () {
      const red = 0xFFFF0000;
      final tone = lstarFromArgb(red);
      expect(
        cvdToneFromArgb(red, ColorVisionDeficiency.protan),
        lessThan(tone - 10),
      );
      expect(
        cvdToneFromArgb(red, ColorVisionDeficiency.deutan),
        greaterThan(tone + 5),
      );
    });
  });

  group('cvdToneFromArgbWithSeverity (Machado 2009)', () {
    for (final r in _kReferences) {
      final hex = r.argb.toRadixString(16);
      test('matches DaltonLens at severity 0.55 for $hex', () {
        expect(
          cvdToneFromArgbWithSeverity(
            r.argb,
            ColorVisionDeficiency.protan,
            0.55,
          ),
          closeTo(r.machadoProtan055, _kTolerance),
        );
        expect(
          cvdToneFromArgbWithSeverity(
            r.argb,
            ColorVisionDeficiency.deutan,
            0.55,
          ),
          closeTo(r.machadoDeutan055, _kTolerance),
        );
      });
    }

    test('severity 0 is normal tone', () {
      for (final r in _kReferences) {
        for (final cvd in ColorVisionDeficiency.values) {
          expect(
            cvdToneFromArgbWithSeverity(r.argb, cvd, 0),
            closeTo(lstarFromArgb(r.argb), 1e-3),
          );
        }
      }
    });

    test('severity 1 uses the last row', () {
      const red = 0xFFFF0000;
      final w = kMachadoProtanYFromLinrgb.last;
      final expected = lstarFromY(w[0] * linear(255));
      expect(
        cvdToneFromArgbWithSeverity(red, ColorVisionDeficiency.protan, 1),
        closeTo(expected, 1e-9),
      );
    });

    test(
      'blends rows as the authors describe: 0.873 is 0.8 and 0.9 at 0.73',
      () {
        const red = 0xFFFF0000;
        final a = kMachadoDeutanYFromLinrgb[8];
        final b = kMachadoDeutanYFromLinrgb[9];
        final wr = a[0] + (b[0] - a[0]) * 0.73;
        expect(
          cvdToneFromArgbWithSeverity(red, ColorVisionDeficiency.deutan, 0.873),
          closeTo(lstarFromY(wr * linear(255)), 1e-9),
        );
      },
    );

    test('rejects severity outside 0–1', () {
      for (final s in [-0.1, 1.1, double.nan, double.infinity]) {
        expect(
          () => cvdToneFromArgbWithSeverity(
            0xFFFF0000,
            ColorVisionDeficiency.protan,
            s,
          ),
          throwsArgumentError,
        );
      }
    });

    test('every row sums to 1', () {
      for (final table in [
        kMachadoProtanYFromLinrgb,
        kMachadoDeutanYFromLinrgb,
      ]) {
        expect(table, hasLength(11));
        for (final w in table) {
          expect(w[0] + w[1] + w[2], closeTo(1, 2e-6));
        }
      }
    });
  });

  group('simulateCvdArgb', () {
    test('keeps grays and alpha', () {
      expect(
        simulateCvdArgb(0x80777777, ColorVisionDeficiency.protan),
        0x80777777,
      );
    });

    test('tone of the simulated color matches cvdToneFromArgb', () {
      for (final r in _kReferences) {
        for (final cvd in ColorVisionDeficiency.values) {
          // 8-bit rounding and clipping: within 0.5 tone.
          expect(
            lstarFromArgb(simulateCvdArgb(r.argb, cvd)),
            closeTo(cvdToneFromArgb(r.argb, cvd), 0.5),
          );
        }
      }
    });
  });

  group('contrastingTone cvdSafe', () {
    double lc(int fg, int bg) =>
        apcaContrastOfApcaY(apcaYFromArgb(fg), apcaYFromArgb(bg)).abs();

    test('magenta text on black reaches Lc 60 for protans too', () {
      const bg = 0xFF000000;
      double solve({required bool safe}) => contrastingTone(
        withArgb: bg,
        withTone: 0,
        targetHue: 340,
        targetChroma: 48,
        usage: Usage.text,
        contrast: 0.5,
        forceDirection: ContrastDirection.lighter,
        cvdSafe: safe,
      );
      int fgAt(double t) =>
          HctSolver.solveToIntForModel(340, 48, t, model: ColorModel.kDefault);
      final normal = fgAt(solve(safe: false));
      final safe = fgAt(solve(safe: true));
      final protan = ColorVisionDeficiency.protan;
      expect(lc(simulateCvdArgb(normal, protan), bg), lessThan(55));
      for (final seen in [
        safe,
        simulateCvdArgb(safe, protan),
        simulateCvdArgb(safe, ColorVisionDeficiency.deutan),
      ]) {
        expect(lc(seen, bg), greaterThanOrEqualTo(59.5));
      }
    });
  });
}
