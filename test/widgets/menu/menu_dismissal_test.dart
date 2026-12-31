import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monet_ui/theming/monet_theme.dart';
import 'package:monet_ui/theming/monet_theme_data.dart';
import 'package:monet_ui/widgets/menu/menu_button.dart';
import 'package:monet_ui/widgets/menu/menu_entry.dart';
import 'package:monet_ui/widgets/menu/menu_submenu_entry.dart';

Finder _row(String title) => find.byWidgetPredicate(
  (widget) => widget is MenuEntryImpl && widget.title == title,
);

/// Opens Root, then Mid, then taps Leaf in the third menu.
Future<void> _tapLeaf(WidgetTester tester, MenuEntry leaf) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MonetTheme(
        monetThemeData: MonetThemeData.fromColors(
          brightness: Brightness.light,
          backgroundTone: 94,
          primary: Colors.blue,
          secondary: Colors.teal,
          tertiary: Colors.orange,
        ),
        child: Material(
          child: Center(
            child: MenuButton(
              items: [
                MenuSubmenuEntry(
                  title: 'Root',
                  icon: null,
                  textStyle: null,
                  submenuEntries: [
                    MenuSubmenuEntry(
                      title: 'Mid',
                      icon: null,
                      textStyle: null,
                      submenuEntries: [leaf],
                    ),
                  ],
                ),
              ],
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  for (final title in ['Root', 'Mid', 'Leaf']) {
    await tester.tap(_row(title));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets("dismissesParentMenus false closes only the entry's own menu", (
    tester,
  ) async {
    var taps = 0;
    await _tapLeaf(
      tester,
      MenuEntry.create(
        title: 'Leaf',
        icon: null,
        dismissesParentMenus: false,
        action: () => taps++,
      ),
    );
    expect(taps, 1);
    expect(_row('Leaf'), findsNothing);
    expect(_row('Mid'), findsOneWidget);
    expect(_row('Root'), findsOneWidget);
  });

  testWidgets('an entry closes every menu by default', (tester) async {
    var taps = 0;
    await _tapLeaf(
      tester,
      MenuEntry.create(title: 'Leaf', icon: null, action: () => taps++),
    );
    expect(taps, 1);
    expect(_row('Leaf'), findsNothing);
    expect(_row('Mid'), findsNothing);
    expect(_row('Root'), findsNothing);

    // The menu opens again.
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(_row('Root'), findsOneWidget);
    expect(_row('Mid'), findsNothing);
  });

  testWidgets('isTapDismissal false keeps every menu open', (tester) async {
    await _tapLeaf(
      tester,
      MenuEntry.create(
        title: 'Leaf',
        icon: null,
        isTapDismissal: false,
        action: () {},
      ),
    );
    expect(_row('Leaf'), findsOneWidget);
    expect(_row('Mid'), findsOneWidget);
    expect(_row('Root'), findsOneWidget);
  });
}
