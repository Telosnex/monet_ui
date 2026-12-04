import 'dart:ui_web' as ui_web;

import 'package:flutter_test/flutter_test.dart';

/// The test environment of flutter_test, except that text uses the fonts
/// that the test loads. For the rest of the file, then the default again.
void useRealFonts() {
  setUpAll(() {
    ui_web.TestEnvironment.setUp(
      const ui_web.TestEnvironment(
        ignorePlatformMessages: true,
        disableFontFallbacks: true,
        keepSemanticsDisabledOnUpdate: true,
        defaultToTestUrlStrategy: true,
      ),
    );
  });
  tearDownAll(() {
    ui_web.TestEnvironment.setUp(const ui_web.TestEnvironment.flutterTester());
  });
}
