import 'package:monet_ui/core/argb_srgb_xyz_lab.dart';

/// A color vision deficiency (CVD) that changes tone.
///
/// Tone (HCT T, which is L*) comes from luminance Y. Luminance is a weighted
/// sum of linear R, G and B. A dichromat is missing one type of cone, so the
/// same light gives them a different luminance. The result: a color can look
/// lighter or darker to them than its tone says.
///
/// Only [protan] and [deutan] are here. Tritanopia removes the S cones, and
/// luminance comes from the L and M cones, so tritanopia does not change
/// luminance. Brettel 1997, which DaltonLens calls the only valid tritan
/// model, gives exactly the normal weights. Use the normal tone for tritans.
/// Tritans do lose a hue difference (roughly blue against green), which tone
/// cannot show.
enum ColorVisionDeficiency {
  /// No L (long-wavelength) cones. Reds look darker: pure red loses about
  /// 14.6 tone. About 1% of men.
  protan,

  /// No M (medium-wavelength) cones. Reds look a little lighter: pure red
  /// gains about 5.7 tone. About 1% of men.
  deutan,
}

/// Luminance weights on linear sRGB for full protanopia, from Viénot,
/// Brettel & Mollon 1999.
///
/// Each weight is `kSrgbToXyz[1] · M`, where M is the Viénot protan
/// simulation matrix in linear RGB. M is built with the Smith & Pokorny 1975
/// cone fundamentals for sRGB, with the Judd-Vos correction, as
/// DaltonLens-Python builds it at commit 3cba5e6a7c8f (2021-12-03)
/// (`Simulator_Vienot1999`, `LMSModel_sRGB_SmithPokorny75`). PyPI 0.1.5
/// predates that fix and gives slightly different weights.
///
/// The weights sum to 1, so grays keep their tone. The blue weight is the
/// same as the normal one: the change is a multiple of (R − G).
const kVienotProtanYFromLinrgb = [0.1045579423, 0.8232420577, 0.0722];

/// Luminance weights on linear sRGB for full deuteranopia, from Viénot,
/// Brettel & Mollon 1999. See [kVienotProtanYFromLinrgb] for the method.
const kVienotDeutanYFromLinrgb = [0.2700008544, 0.6577991456, 0.0722];

/// Luminance weights on linear sRGB for protanomaly, from Machado, Oliveira &
/// Fernandes 2009, Table 1. Index i is severity i / 10. Index 0 is normal
/// vision and index 10 is protanopia.
///
/// Each row is `kSrgbToXyz[1] · M(severity)`, with M from the paper's table.
/// The table matches the authors' page and Chrome DevTools.
const kMachadoProtanYFromLinrgb = [
  [0.212600, 0.715200, 0.072200],
  [0.202799, 0.721687, 0.075515],
  [0.192931, 0.728300, 0.078769],
  [0.183029, 0.734999, 0.081972],
  [0.173115, 0.741755, 0.085130],
  [0.163203, 0.748548, 0.088249],
  [0.153306, 0.755363, 0.091332],
  [0.143429, 0.762188, 0.094383],
  [0.133581, 0.769016, 0.097403],
  [0.123767, 0.775839, 0.100394],
  [0.113988, 0.782653, 0.103359],
];

/// Luminance weights on linear sRGB for deuteranomaly, from Machado,
/// Oliveira & Fernandes 2009, Table 1. See [kMachadoProtanYFromLinrgb].
const kMachadoDeutanYFromLinrgb = [
  [0.212600, 0.715200, 0.072200],
  [0.219405, 0.709920, 0.070675],
  [0.226070, 0.704836, 0.069094],
  [0.232638, 0.699892, 0.067470],
  [0.239138, 0.695049, 0.065813],
  [0.245592, 0.690282, 0.064126],
  [0.252013, 0.685570, 0.062417],
  [0.258413, 0.680900, 0.060687],
  [0.264799, 0.676262, 0.058939],
  [0.271179, 0.671646, 0.057176],
  [0.277556, 0.667046, 0.055397],
];

/// The tone (L*, 0–100) of [argb] as a person with full [cvd] sees it.
///
/// This is HCT's tone with a different set of luminance weights. Compare it
/// with [lstarFromArgb], which is the tone for normal vision.
///
/// Model: Viénot, Brettel & Mollon 1999. DaltonLens's review of open-source
/// simulators calls Brettel 1997, Viénot 1999 and Machado 2009 all solid for
/// full protanopia and deuteranopia, and gives Viénot a slight edge.
///
/// The result does not clip the simulated color to the sRGB gamut. A
/// simulator that draws the color must clip. For Viénot the difference is
/// small, because its projection plane passes through sRGB blue and yellow
/// and keeps the result almost inside the gamut (at most 0.022 outside, on a
/// 0–1 scale). Pure red, deutan: 58.97 here, 59.12 when clipped.
///
/// For a milder deficiency, use [cvdToneFromArgbWithSeverity].
///
/// References:
/// * F. Viénot, H. Brettel, J. D. Mollon, "Digital video colourmaps for
///   checking the legibility of displays by dichromats", Color Research &
///   Application 24(4), 243–252, 1999.
/// * N. Burrus, "Review of Open Source Color Blindness Simulations",
///   https://daltonlens.org/opensource-cvd-simulation/
double cvdToneFromArgb(int argb, ColorVisionDeficiency cvd) {
  final weights = switch (cvd) {
    ColorVisionDeficiency.protan => kVienotProtanYFromLinrgb,
    ColorVisionDeficiency.deutan => kVienotDeutanYFromLinrgb,
  };
  return _toneFromWeights(argb, weights[0], weights[1], weights[2]);
}

/// The tone (L*, 0–100) of [argb] as a person with [cvd] at [severity]
/// sees it.
///
/// [severity] is from 0 (normal vision) to 1 (full dichromacy). Most people
/// with a red-green deficiency have a mild form: deuteranomaly alone is about
/// 5% of men.
///
/// Model: Machado, Oliveira & Fernandes 2009. It shifts the peak sensitivity
/// of the affected cone, which DaltonLens calls more principled for mild
/// forms than blending with normal vision. The paper gives matrices at steps
/// of 0.1. Between steps, this blends the two nearest rows linearly, as
/// the authors' page describes: for 0.873, rows 0.8 and 0.9 with weight
/// 0.73. (DaltonLens-Python, through 3cba5e6a7c8f, uses weight 0.073
/// there, so its values between steps differ from these.) At severity 1
/// the result is close to, but not the same as, [cvdToneFromArgb]: the two
/// models differ most on saturated blues.
///
/// Like [cvdToneFromArgb], the result does not clip to the sRGB gamut.
/// Machado can send saturated blue well outside the gamut, so a clipping
/// simulator (Chrome DevTools) can show a different tone for those colors.
///
/// Reference: G. M. Machado, M. M. Oliveira, L. A. F. Fernandes, "A
/// Physiologically-based Model for Simulation of Color Vision Deficiency",
/// IEEE Transactions on Visualization and Computer Graphics 15(6),
/// 1291–1298, 2009. Table 1:
/// https://www.inf.ufrgs.br/~oliveira/pubs_files/CVD_Simulation/CVD_Simulation.html
double cvdToneFromArgbWithSeverity(
  int argb,
  ColorVisionDeficiency cvd,
  double severity,
) {
  if (!severity.isFinite || severity < 0 || severity > 1) {
    throw ArgumentError.value(severity, 'severity', 'must be from 0 to 1');
  }
  final table = switch (cvd) {
    ColorVisionDeficiency.protan => kMachadoProtanYFromLinrgb,
    ColorVisionDeficiency.deutan => kMachadoDeutanYFromLinrgb,
  };
  final scaled = severity * 10;
  final lower = scaled.floor().clamp(0, 9);
  final t = scaled - lower;
  final a = table[lower];
  final b = table[lower + 1];
  return _toneFromWeights(
    argb,
    a[0] + (b[0] - a[0]) * t,
    a[1] + (b[1] - a[1]) * t,
    a[2] + (b[2] - a[2]) * t,
  );
}

double _toneFromWeights(int argb, double wr, double wg, double wb) {
  // linear() returns 0–100, the scale lstarFromY expects.
  final y =
      wr * linear(redFromArgb(argb)) +
      wg * linear(greenFromArgb(argb)) +
      wb * linear(blueFromArgb(argb));
  return lstarFromY(y);
}

/// Viénot 1999 protanopia simulation matrix on linear sRGB, from
/// DaltonLens-Python at commit 3cba5e6a7c8f. Row i gives output channel i.
///
/// The first two rows are equal: a protan sees red and green as one signal.
/// `kSrgbToXyz[1] · M` is [kVienotProtanYFromLinrgb].
const kVienotProtanLinrgb = [
  [0.1123827612, 0.8876172388, 0.0],
  [0.1123827612, 0.8876172388, 0.0],
  [0.0040057683, -0.0040057683, 1.0],
];

/// Viénot 1999 deuteranopia simulation matrix on linear sRGB. See
/// [kVienotProtanLinrgb].
const kVienotDeutanLinrgb = [
  [0.2927501143, 0.7072498857, 0.0],
  [0.2927501143, 0.7072498857, 0.0],
  [-0.0223365870, 0.0223365870, 1.0],
];

/// [argb] as a person with full [cvd] sees it, as an sRGB color.
///
/// Linearizes [argb], applies the Viénot 1999 matrix, and encodes the result
/// back to 8-bit sRGB, clipping to the gamut. This is what Chrome DevTools'
/// vision deficiency emulation does, with Viénot instead of Machado.
///
/// Use it to check any contrast function, such as APCA, against what a
/// colorblind person sees: pass both colors through it first. Alpha is kept.
int simulateCvdArgb(int argb, ColorVisionDeficiency cvd) {
  final m = switch (cvd) {
    ColorVisionDeficiency.protan => kVienotProtanLinrgb,
    ColorVisionDeficiency.deutan => kVienotDeutanLinrgb,
  };
  final r = linear(redFromArgb(argb));
  final g = linear(greenFromArgb(argb));
  final b = linear(blueFromArgb(argb));
  final rgb = argbFromLinrgbComponents(
    m[0][0] * r + m[0][1] * g + m[0][2] * b,
    m[1][0] * r + m[1][1] * g + m[1][2] * b,
    m[2][0] * r + m[2][1] * g + m[2][2] * b,
  );
  return (alphaFromArgb(argb) << 24) | (rgb & 0x00FFFFFF);
}
