import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monet_ui/theming/monet_theme.dart';
import 'package:monet_ui/theming/monet_theme_data.dart';
import 'package:monet_ui/widgets/menu/menu_button.dart';
import 'package:monet_ui/widgets/menu/menu_entry.dart';
import 'package:monet_ui/widgets/menu/monet_menu_overlay.dart';
import 'package:monet_ui/widgets/monet_dropdown.dart';

void main() {
  MenuEntry entry(String title) =>
      MenuEntry.create(title: title, icon: null, action: () {});

  /// Opens the menu of [button] and returns its opacity on each frame.
  Future<List<double>> openingOpacities(
    WidgetTester tester,
    Widget button,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MonetTheme(
          monetThemeData: MonetThemeData.fromColor(
            color: const Color(0xff3366cc),
            backgroundTone: 95,
            brightness: Brightness.light,
          ),
          child: Scaffold(body: Center(child: button)),
        ),
      ),
    );
    await tester.tap(find.byWidget(button));
    await tester.pump();
    final fade = find
        .ancestor(
          of: find.byKey(MonetMenuOverlayController.kMenuBodyKey),
          matching: find.descendant(
            of: find.byType(AnimatedOpacity),
            matching: find.byType(FadeTransition),
          ),
        )
        .last;
    final opacities = <double>[];
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      opacities.add(tester.widget<FadeTransition>(fade).opacity.value);
    }
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    return opacities;
  }

  testWidgets('a dropdown opens with the same animation as a menu button', (
    tester,
  ) async {
    final menu = await openingOpacities(
      tester,
      MenuButton(items: [entry('a')], child: const Text('Open')),
    );
    final dropdown = await openingOpacities(
      tester,
      MonetDropdown<String>(
        items: const ['a', 'b'],
        selectedLabel: 'a',
        selectedValue: 'a',
        onChanged: (_) {},
        menuItemBuilder: (_, item) => entry(item),
      ),
    );

    expect(dropdown.where((o) => o > 0.05 && o < 0.95), isNotEmpty);
    expect(dropdown, menu);
  });
}
