import 'package:flutter_test/flutter_test.dart';
import 'package:monet_ui/widgets/svg_asset.dart';
import 'package:pixel_snap_fork/material.dart';

void main() {
  // Release builds remove toString from dart:ui, so a key built from
  // '$color' is the same for every color. The key compares the values.
  SvgAssetCacheKey key({
    String asset = 'a.svg',
    Brightness brightness = .light,
    Map<String, Object?>? substitutions,
    ColorFilter? colorFilter,
  }) => SvgAsset(
    asset: asset,
    substitutions: substitutions,
    colorFilter: colorFilter,
  ).cacheKeyFor(brightness);

  test('equal values give equal keys', () {
    final a = key(
      substitutions: {'black': const Color(0xff112233), 'white': '#ffffff'},
      colorFilter: const .mode(Color(0xff445566), .srcIn),
    );
    final b = key(
      substitutions: {'black': const Color(0xff112233), 'white': '#ffffff'},
      colorFilter: const .mode(Color(0xff445566), .srcIn),
    );

    expect(a, b);
    expect(a.hashCode, b.hashCode);
  });

  test('every part of the variant changes the key', () {
    final base = key(substitutions: {'black': const Color(0xff001e31)});

    expect(key(substitutions: {'black': const Color(0xffdbedff)}), isNot(base));
    expect(key(substitutions: {'white': const Color(0xff001e31)}), isNot(base));
    expect(
      key(substitutions: {'black': const Color(0xff001e31)}, brightness: .dark),
      isNot(base),
    );
    expect(
      key(asset: 'b.svg', substitutions: {'black': const Color(0xff001e31)}),
      isNot(base),
    );
    expect(
      key(
        substitutions: {'black': const Color(0xff001e31)},
        colorFilter: const .mode(Color(0xff000000), .srcIn),
      ),
      isNot(base),
    );
  });

  test('two color filters give different keys', () {
    expect(
      key(colorFilter: const .mode(Color(0xff000000), .srcIn)),
      isNot(key(colorFilter: const .mode(Color(0xffffffff), .srcIn))),
    );
  });

  test('substitution order is part of the key', () {
    // Substitutions apply in order, so order can change the drawn result.
    expect(
      key(substitutions: {'black': 'white', 'white': 'red'}),
      isNot(key(substitutions: {'white': 'red', 'black': 'white'})),
    );
  });

  test('no substitutions and an empty map are the same plain variant', () {
    expect(key(), key(substitutions: {}));
  });

  test('a later change to the caller map does not change the key', () {
    final substitutions = <String, Object?>{'black': '#111111'};
    final before = key(substitutions: substitutions);
    substitutions['black'] = '#222222';

    expect(before, key(substitutions: {'black': '#111111'}));
  });

  test('a color substitution writes #rrggbb into the SVG', () {
    const asset = SvgAsset(
      asset: 'a.svg',
      substitutions: {'black': Color(0xff112233), 'white': Color(0x80ddeeff)},
    );

    expect(
      asset.debugApplySubstitutions('<path fill="black"/><path fill="white"/>'),
      '<path fill="#112233"/><path fill="#ddeeff"/>',
    );
  });
}
