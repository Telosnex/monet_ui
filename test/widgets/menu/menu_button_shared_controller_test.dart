import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monet_ui/theming/monet_theme.dart';
import 'package:monet_ui/theming/monet_theme_data.dart';
import 'package:monet_ui/widgets/menu/menu_button.dart';
import 'package:monet_ui/widgets/menu/menu_controller.dart';
import 'package:monet_ui/widgets/menu/menu_entry.dart';

/// A button that is disposed, or moves to another controller, must not clear
/// the callbacks of a newer button on the same controller.
void main() {
  Widget host(List<Widget> children) => MaterialApp(
    home: MonetTheme(
      monetThemeData: MonetThemeData.fromColors(
        brightness: Brightness.light,
        backgroundTone: 94,
        primary: Colors.blue,
        secondary: Colors.teal,
        tertiary: Colors.orange,
      ),
      child: Material(child: Column(children: children)),
    ),
  );

  Widget button(String name, MenuButtonController controller) => MenuButton(
    key: ValueKey(name),
    controller: controller,
    items: [MenuEntryWidget(child: Text('$name entry'))],
    child: Text(name),
  );

  Future<void> expectOpens(
    WidgetTester tester,
    MenuButtonController controller,
    String name, {
    Offset? position,
  }) async {
    if (position == null) {
      controller.show();
    } else {
      controller.showFromPosition(position);
    }
    await tester.pumpAndSettle();
    expect(find.text('$name entry'), findsOneWidget);
    await tester.tapAt(const Offset(790, 590));
    await tester.pumpAndSettle();
    expect(find.text('$name entry'), findsNothing);
  }

  testWidgets('a replaced button leaves the new one attached', (tester) async {
    final controller = MenuButtonController();
    await tester.pumpWidget(host([button('old', controller)]));
    await tester.pumpWidget(host([button('new', controller)]));

    await expectOpens(tester, controller, 'new');
    await expectOpens(
      tester,
      controller,
      'new',
      position: const Offset(100, 100),
    );
  });

  testWidgets(
    'a button that changes controller leaves the other one attached',
    (tester) async {
      final shared = MenuButtonController();
      final other = MenuButtonController();
      await tester.pumpWidget(host([button('a', shared)]));
      await tester.pumpWidget(host([button('a', shared), button('b', shared)]));
      await tester.pumpWidget(host([button('a', other), button('b', shared)]));

      await expectOpens(tester, shared, 'b');
      await expectOpens(tester, shared, 'b', position: const Offset(100, 100));
      await expectOpens(tester, other, 'a');
    },
  );

  testWidgets('a disposed button clears its own callbacks', (tester) async {
    final controller = MenuButtonController();
    await tester.pumpWidget(host([button('only', controller)]));
    await tester.pumpWidget(host([]));

    controller.show();
    controller.showFromPosition(const Offset(100, 100));
    await tester.pumpAndSettle();
    expect(find.text('only entry'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
