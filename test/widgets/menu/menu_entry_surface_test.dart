import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monet_ui/theming/monet_theme.dart';
import 'package:monet_ui/theming/monet_theme_data.dart';
import 'package:monet_ui/theming/palette.dart';
import 'package:monet_ui/widgets/menu/menu_entry.dart';
import 'package:monet_ui/widgets/menu/menu_entry_surface.dart';

const _icon = Key('icon');
const _text = Key('text');

/// Content without colors, as a caller writes it.
const _content = Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    SizedBox.square(key: _icon, dimension: 20),
    Text('Row', key: _text),
  ],
);

void main() {
  final theme = MonetThemeData.fromColors(
    brightness: Brightness.light,
    backgroundTone: 94,
    primary: Colors.blue,
    secondary: Colors.teal,
    tertiary: Colors.orange,
  );
  final Palette palette = theme.primary;

  Future<void> pump(WidgetTester tester, Widget row) => tester.pumpWidget(
    MaterialApp(
      home: MonetTheme(
        monetThemeData: theme,
        child: Material(child: Center(child: row)),
      ),
    ),
  );

  void expectColors(WidgetTester tester, Color text, Color icon) {
    expect(
      DefaultTextStyle.of(tester.element(find.byKey(_text))).style.color,
      text,
    );
    expect(IconTheme.of(tester.element(find.byKey(_icon))).color, icon);
  }

  Future<TestGesture> hover(WidgetTester tester) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byKey(_text)));
    await tester.pumpAndSettle();
    return mouse;
  }

  for (final selected in [false, true]) {
    testWidgets('custom content follows the state, selected: $selected', (
      tester,
    ) async {
      late MenuEntryColors colors;
      await pump(
        tester,
        MenuEntrySurface(
          onTap: () {},
          selected: selected,
          builder: (_, value) {
            colors = value;
            return _content;
          },
        ),
      );
      final restText = selected
          ? palette.backgroundSplashedText
          : palette.backgroundText;
      final restIcon = selected ? palette.backgroundSplashedFill : palette.fill;
      expectColors(tester, restText, restIcon);

      final mouse = await hover(tester);
      expectColors(
        tester,
        palette.backgroundHoveredText,
        palette.backgroundHoveredFill,
      );
      expect(colors.background, palette.backgroundHovered);

      await mouse.down(tester.getCenter(find.byKey(_text)));
      await tester.pumpAndSettle();
      expectColors(
        tester,
        palette.backgroundSplashedText,
        palette.backgroundSplashedFill,
      );
      expect(colors.background, palette.backgroundSplashed);

      await mouse.up();
      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      expectColors(tester, restText, restIcon);
    });
  }

  testWidgets('a row that becomes disabled under the mouse is at rest', (
    tester,
  ) async {
    MenuEntrySurface row(VoidCallback? onTap) =>
        MenuEntrySurface(onTap: onTap, builder: (_, _) => _content);
    await pump(tester, row(() {}));
    await hover(tester);
    await pump(tester, row(null));
    await tester.pumpAndSettle();
    expectColors(tester, palette.backgroundText, palette.fill);
  });

  testWidgets('the icon and trailing widgets of a standard entry follow it', (
    tester,
  ) async {
    await pump(
      tester,
      MenuEntry.create(
        title: 'Entry',
        icon: null,
        iconWidget: const SizedBox.square(key: _icon, dimension: 20),
        trailing: (_, _) => const Text('Row', key: _text),
        action: () {},
      ),
    );
    expectColors(tester, palette.backgroundText, palette.fill);
    await hover(tester);
    expectColors(
      tester,
      palette.backgroundHoveredText,
      palette.backgroundHoveredFill,
    );
  });
}
