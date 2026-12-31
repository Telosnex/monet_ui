import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monet_ui/widgets/animated_expandable.dart';

const _kBoundary = Key('boundary');

/// The content is 100x40 at (20, 30). It paints 4 px outside each side, as a
/// shadow does.
class _BleedPainter extends CustomPainter {
  const _BleedPainter();

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    (Offset.zero & size).inflate(4),
    Paint()..color = const Color(0xffff0000),
  );

  @override
  bool shouldRepaint(_BleedPainter oldDelegate) => false;
}

Widget _app({required bool isExpanded}) => Directionality(
  textDirection: .ltr,
  child: Align(
    alignment: .topLeft,
    child: RepaintBoundary(
      key: _kBoundary,
      child: SizedBox(
        width: 140,
        height: 120,
        child: Padding(
          padding: const .all(20),
          child: Align(
            alignment: .topLeft,
            child: AnimatedExpandable(
              isExpanded: isExpanded,
              persistentChild: const SizedBox(height: 10),
              expandedChild: const SizedBox(
                width: 100,
                height: 40,
                child: CustomPaint(painter: _BleedPainter()),
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

/// Whether the content painted at each of [points].
Future<List<bool>> _painted(WidgetTester tester, List<Offset> points) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_kBoundary),
  );
  final result = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final width = image.width;
    image.dispose();
    return [
      for (final p in points)
        bytes.getUint8((p.dy.toInt() * width + p.dx.toInt()) * 4 + 3) > 0,
    ];
  });
  return result!;
}

void main() {
  testWidgets('does not clip the content when expanded', (tester) async {
    await tester.pumpWidget(_app(isExpanded: true));

    expect(
      await _painted(tester, const [
        Offset(18, 50), // left
        Offset(122, 50), // right
        Offset(70, 72), // bottom
      ]),
      [true, true, true],
    );

    // Also after it animates open, not only when it starts open.
    await tester.pumpWidget(_app(isExpanded: false));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AnimatedExpandable)).height, 10);
    await tester.pumpWidget(_app(isExpanded: true));
    await tester.pumpAndSettle();
    expect(await _painted(tester, const [Offset(18, 50), Offset(70, 72)]), [
      true,
      true,
    ]);
  });

  testWidgets('clips only the bottom while it animates', (tester) async {
    for (final expand in [true, false]) {
      await tester.pumpWidget(_app(isExpanded: !expand));
      await tester.pumpAndSettle();
      await tester.pumpWidget(_app(isExpanded: expand));
      await tester.pump();
      double bottom() => tester.getRect(find.byType(AnimatedExpandable)).bottom;
      for (var i = 0; i < 200 && (bottom() < 40 || bottom() > 60); i++) {
        await tester.pump(const Duration(milliseconds: 8));
      }
      final edge = bottom();
      expect(edge, inInclusiveRange(40, 60), reason: 'expand: $expand');

      expect(
        await _painted(tester, [
          const Offset(18, 35),
          const Offset(122, 35),
          Offset(70, edge.ceilToDouble() + 1),
        ]),
        [true, true, false],
        reason: 'expand: $expand',
      );
    }
  });
}
