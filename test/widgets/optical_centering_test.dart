import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monet_ui/fonts/text_metrics.dart';
import 'package:monet_ui/widgets/monet_rich_text.dart';
import 'package:monet_ui/widgets/optical_center.dart';

import '../helpers/package_file.dart';
import '../helpers/real_fonts.dart';

/// ADR 039 in telosnex (docs/ADR_039_OPTICAL_TEXT_CENTRING.md), I1 to I4.
///
/// Tenali Ramakrishna has tall lowercase, so its capHeight and mixedCase
/// centres are far apart.
void main() {
  useRealFonts();
  const family = 'Tenali Ramakrishna';
  const style = TextStyle(fontFamily: family, fontSize: 20);
  const iconKey = Key('icon');
  const icon = SizedBox(key: iconKey, width: 10, height: 10);

  Future<void> loadTenali(WidgetTester tester) => tester.runAsync(() async {
    final bytes = await readPackageBytes(
      'test/assets/fonts/TenaliRamakrishna-Regular.ttf',
    );
    await (FontLoader(family)..addFont(Future.value(bytes))).load();
  });

  Widget app(Widget child) => MaterialApp(
    home: Align(alignment: Alignment.topLeft, child: child),
  );

  /// Distance from the icon's centre down to the baseline of the text in
  /// [textFinder], as painted.
  double iconToBaseline(WidgetTester tester, Finder textFinder) {
    final text = tester.renderObject<RenderBox>(textFinder);
    final baseline =
        text.localToGlobal(Offset.zero).dy +
        text.getDryBaseline(text.constraints, TextBaseline.alphabetic)!;
    return baseline - tester.getCenter(find.byKey(iconKey)).dy;
  }

  Future<double> inRichText(
    WidgetTester tester,
    OpticalCentering centering,
    String text,
  ) async {
    await tester.pumpWidget(
      app(
        MonetRichText(
          leading: const [icon],
          text: text,
          textStyle: style,
          centering: centering,
        ),
      ),
    );
    return iconToBaseline(tester, find.byType(MonetRichText));
  }

  Future<double> inOpticalCenter(
    WidgetTester tester,
    OpticalCentering centering,
  ) async {
    await tester.pumpWidget(
      app(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            OpticalCenter(
              centering: centering,
              child: const Text('Hello', style: style),
            ),
          ],
        ),
      ),
    );
    return iconToBaseline(tester, find.byType(RichText));
  }

  testWidgets('I1: OpticalCenter and MonetRichText put the icon at the same '
      'height on the text', (tester) async {
    await loadTenali(tester);
    final pixel = 1 / tester.view.devicePixelRatio;
    for (final centering in OpticalCentering.values) {
      expect(
        await inOpticalCenter(tester, centering),
        moreOrLessEquals(
          await inRichText(tester, centering, 'Hello'),
          epsilon: pixel + 1e-6,
        ),
        reason: centering.name,
      );
    }
  });

  testWidgets('the two centres differ, and mixedCase is lower on the text', (
    tester,
  ) async {
    await loadTenali(tester);
    final capHeight = await inRichText(tester, .capHeight, 'Hello');
    final mixedCase = await inRichText(tester, .mixedCase, 'Hello');
    // The icon is nearer the baseline when it is on the mixed-case centre.
    expect(mixedCase, lessThan(capHeight));
  });

  testWidgets('I2: box does not move the text', (tester) async {
    await loadTenali(tester);
    expect(
      capHeightShiftForTextStyle(
        style,
        textScaler: TextScaler.noScaling,
        devicePixelRatio: 3,
        centering: .box,
      ),
      0,
    );
    await tester.pumpWidget(
      app(
        const OpticalCenter(
          centering: .box,
          child: Text('Hello', style: style),
        ),
      ),
    );
    final transform = tester.widget<Transform>(
      find.descendant(
        of: find.byType(OpticalCenter),
        matching: find.byType(Transform),
      ),
    );
    expect(transform.transform.getTranslation().y, 0);
  });

  testWidgets('I3: the position does not depend on the characters', (
    tester,
  ) async {
    await loadTenali(tester);
    for (final centering in OpticalCentering.values) {
      final ok = await inRichText(tester, centering, 'OK');
      for (final text in ['Ok', 'ok', 'gy', '12']) {
        expect(
          await inRichText(tester, centering, text),
          ok,
          reason: '${centering.name} $text',
        );
      }
    }
  });

  testWidgets('I4: OpticalCenter has the size of its child', (tester) async {
    await loadTenali(tester);
    await tester.pumpWidget(
      app(const OpticalCenter(child: Text('Hello', style: style))),
    );
    expect(
      tester.getSize(find.byType(OpticalCenter)),
      tester.getSize(find.byType(RichText)),
    );
    final transform = tester.widget<Transform>(
      find.descendant(
        of: find.byType(OpticalCenter),
        matching: find.byType(Transform),
      ),
    );
    expect(transform.transform.getTranslation().y, isNot(0));
  });

  testWidgets('OpticalCenter uses the style of a Text child', (tester) async {
    await loadTenali(tester);
    late BuildContext captured;
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) {
            captured = context;
            return const OpticalCenter(child: Text('Hello', style: style));
          },
        ),
      ),
    );
    final transform = tester.widget<Transform>(
      find.descendant(
        of: find.byType(OpticalCenter),
        matching: find.byType(Transform),
      ),
    );
    expect(
      transform.transform.getTranslation().y,
      OpticalCenter.shiftOf(captured, style),
    );
  });
}
