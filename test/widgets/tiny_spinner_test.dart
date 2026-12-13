import 'package:flutter_test/flutter_test.dart';
import 'package:monet_ui/theming/monet_theme.dart';
import 'package:monet_ui/theming/monet_theme_data.dart';
import 'package:monet_ui/widgets/tiny_spinner.dart';
import 'package:pixel_snap_fork/material.dart';

final _theme = MonetThemeData.fromColor(
  color: const Color(0xff4477aa),
  brightness: .light,
  backgroundTone: 90,
);

Widget _host(Widget child) => MaterialApp(
  home: MonetTheme(
    monetThemeData: _theme,
    child: Center(child: child),
  ),
);

RenderTinySpinner _spinner(WidgetTester tester) => tester.renderObject(
  find.byElementPredicate((e) => e.renderObject is RenderTinySpinner),
);

void main() {
  const delay = RenderTinySpinner.repaintDelay;

  testWidgets('no vsync loop and no catch-up burst after a late frame', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const TinySpinner()));
    await tester.pump();
    final spinner = _spinner(tester);
    var frames = 0;
    void countNext() {
      tester.binding.addPostFrameCallback((_) {
        frames++;
        if (frames < 2) countNext();
      });
    }

    countNext();
    // 120 Hz: no scheduling before the deadline, then at most one frame.
    await tester.pump(const Duration(milliseconds: 8));
    await tester.pump(const Duration(milliseconds: 8));
    await tester.pump(const Duration(milliseconds: 8));
    expect(frames, 0);
    await tester.pump(const Duration(milliseconds: 8));
    expect(frames, 1);
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(seconds: 1));
    expect(frames, 2);
    expect(spinner.hasPendingRepaint, isTrue);
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a frame that skips paint does not end scheduling', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const TinySpinner()));
    await tester.pump();
    final spinner = _spinner(tester);
    await tester.pump(delay, EnginePhase.layout);
    expect(spinner.debugNeedsPaint, isTrue);
    expect(tester.binding.hasScheduledFrame, isFalse);
    // No input, parent paint or rebuild to wake the spinner up.
    await tester.pump(delay);
    expect(spinner.debugNeedsPaint, isFalse);
    expect(spinner.hasPendingRepaint, isTrue);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('moving a retained layer restarts its cancelled timer', (
    tester,
  ) async {
    final child = TinySpinner(key: GlobalKey());
    await tester.pumpWidget(_host(Align(child: child)));
    final spinner = _spinner(tester);
    await tester.pumpWidget(_host(Center(child: child)));
    expect(_spinner(tester), same(spinner));
    await tester.pump(delay);
    expect(spinner.hasPendingRepaint, isTrue);
  });

  testWidgets('a hidden layer sleeps until it is attached again', (
    tester,
  ) async {
    Widget build(bool visible) => _host(
      Visibility.maintain(visible: visible, child: const TinySpinner()),
    );
    await tester.pumpWidget(build(true));
    final spinner = _spinner(tester);
    await tester.pumpWidget(build(false));
    await tester.pump(delay);
    expect(spinner.hasPendingRepaint, isFalse);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pump(const Duration(hours: 1));
    await tester.pumpWidget(build(true));
    expect(_spinner(tester), same(spinner));
    await tester.pump(delay);
    expect(spinner.hasPendingRepaint, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(spinner.hasPendingRepaint, isFalse);
    expect(tester.binding.transientCallbackCount, 0);
  });
}
