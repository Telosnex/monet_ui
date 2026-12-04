/// Lays out text with the fonts that a test loads, in the browser too.
///
/// On the web, flutter_test replaces every font with its test font
/// (`TestEnvironment.flutterTester()` sets `forceTestFonts`), so a font that
/// a test loads with FontLoader has no effect. Call [useRealFonts] in a test
/// file that measures a real font. The VM always uses the loaded fonts.
library;

export 'real_fonts_io.dart' if (dart.library.js_interop) 'real_fonts_web.dart';
