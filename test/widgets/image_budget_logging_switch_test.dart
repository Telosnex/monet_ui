import 'package:flutter_test/flutter_test.dart';

import 'package:monet_ui/widgets/monet_perf_debug_switches.dart';
import 'package:monet_ui/widgets/raster_mask_image_budget.dart';

void main() {
  tearDown(() => MonetPerfDebugSwitches.logImageBudgets = false);

  test('image budget logs are off by default', () {
    expect(MonetPerfDebugSwitches.logImageBudgets, isFalse);
  });

  testWidgets('toggling the switch with live budgets leaves no timers', (
    tester,
  ) async {
    final budget = RasterMaskImageBudget(
      debugLabel: 'TestBudget',
      maxBytes: RasterMaskImageCacheConfig.unlimited,
      maxImageBytes: RasterMaskImageCacheConfig.maxImageBytes,
    );
    addTearDown(budget.dispose);

    MonetPerfDebugSwitches.logImageBudgets = true;
    expect(MonetPerfDebugSwitches.logImageBudgets, isTrue);
    MonetPerfDebugSwitches.logImageBudgets = false;
    expect(MonetPerfDebugSwitches.logImageBudgets, isFalse);
    // Fake-async tests fail on pending timers, so this also checks that the
    // widget-test binding never starts the periodic stats log.
    MonetPerfDebugSwitches.logImageBudgets = true;
  });
}
