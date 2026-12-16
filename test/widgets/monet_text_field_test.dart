import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:monet_ui/theming/monet_paint_colors.dart';
import 'package:monet_ui/theming/monet_theme.dart';
import 'package:monet_ui/theming/monet_theme_data.dart';
import 'package:monet_ui/widgets/monet_icon_button.dart';
import 'package:monet_ui/widgets/monet_icons.dart';
import 'package:monet_ui/widgets/monet_text_field.dart';
import 'package:monet_ui/widgets/text_field_paint_chrome.dart';
import 'package:pixel_snap_fork/material.dart';

Widget wrapInMaterialApp(Widget child) => MaterialApp(
  home: MonetTheme(
    monetThemeData: MonetThemeData.fromColor(
      color: const Color(0xff1177AA),
      brightness: .light,
      backgroundTone: 93,
    ),
    child: Material(
      child: Center(child: SizedBox(width: 300, child: child)),
    ),
  ),
);

void main() {
  TextField field(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField));

  testWidgets('a single-line and a multiline field have the same border', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapInMaterialApp(
        const Column(
          children: [
            MonetTextField(key: Key('single')),
            MonetTextField(key: Key('multi'), maxLines: null, minLines: 3),
          ],
        ),
      ),
    );
    final fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .toList();
    final single = fields[0].decoration!;
    final multi = fields[1].decoration!;
    expect(multi.enabledBorder, single.enabledBorder);
    expect(multi.focusedBorder, single.focusedBorder);
    expect(single.enabledBorder!.borderSide.width, 1);
    expect(single.focusedBorder!.borderSide.width, 2);
  });

  testWidgets('the hint is backgroundFill, not the typed text color', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapInMaterialApp(const MonetTextField(hintText: 'Example')),
    );
    final palette = MonetTheme.of(tester.element(find.byType(TextField)))
        .primary;
    expect(field(tester).decoration!.hintStyle!.color, palette.backgroundFill);
  });

  testWidgets('obscure hides the text until the button shows it', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapInMaterialApp(
        const MonetTextField(
          obscure: true,
          autofillHints: [AutofillHints.password],
        ),
      ),
    );
    expect(field(tester).obscureText, isTrue);
    expect(field(tester).autocorrect, isFalse);
    expect(field(tester).enableSuggestions, isFalse);
    expect(field(tester).autofillHints, [AutofillHints.password]);

    await tester.tap(find.byIcon(MonetIcons.show));
    await tester.pump();
    expect(field(tester).obscureText, isFalse);
    expect(
      tester.widget<MonetIconButton>(find.byType(MonetIconButton)).tooltip,
      'Hide password',
    );

    await tester.tap(find.byIcon(MonetIcons.hide));
    await tester.pump();
    expect(field(tester).obscureText, isTrue);
  });

  testWidgets('a plain field autocorrects and has no reveal button', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapInMaterialApp(const MonetTextField(labelText: 'Name')),
    );
    expect(field(tester).obscureText, isFalse);
    expect(field(tester).autocorrect, isTrue);
    expect(find.byIcon(MonetIcons.show), findsNothing);
    expect(find.text('Name'), findsOneWidget);
  });

  testWidgets('textAlign reaches the field', (tester) async {
    await tester.pumpWidget(
      wrapInMaterialApp(const MonetTextField(textAlign: .center)),
    );
    expect(field(tester).textAlign, TextAlign.center);
  });

  testWidgets('a live palette repaints the field without a rebuild', (
    tester,
  ) async {
    MonetThemeData theme(Color seed) => MonetThemeData.fromColor(
      color: seed,
      brightness: .light,
      backgroundTone: 93,
    );
    final bus = MonetPaintColors(
      theme(Colors.blue),
      animateUnboundRoles: false,
    );
    addTearDown(bus.dispose);
    final binding = bus.bindThemePalette(.primary);
    addTearDown(binding.dispose);

    await tester.pumpWidget(
      wrapInMaterialApp(MonetTextField(livePalette: binding, hintText: 'Hi')),
    );
    final chrome = tester.widget<TextFieldPaintChrome>(
      find.byType(TextFieldPaintChrome),
    );
    final before = field(tester);
    expect(chrome.resolveColors().border, binding.value.backgroundBorder);
    // The chrome paints the border, so the decoration has none.
    expect(before.decoration!.enabledBorder!.borderSide.color.a, 0);

    final next = theme(Colors.red);
    bus.value = next;
    await tester.pump();
    expect(field(tester), same(before));
    expect(chrome.resolveColors().border, next.primary.backgroundBorder);
    expect(chrome.resolveColors().content, next.primary.backgroundText);
    expect(chrome.resolveColors().hint, next.primary.backgroundFill);
  });

  testWidgets('a live field paints its hint in the hint color', (tester) async {
    MonetThemeData theme(Color seed) => MonetThemeData.fromColor(
      color: seed,
      brightness: .light,
      backgroundTone: 93,
    );
    final bus = MonetPaintColors(
      theme(Colors.blue),
      animateUnboundRoles: false,
    );
    addTearDown(bus.dispose);
    final binding = bus.bindThemePalette(.primary);
    addTearDown(binding.dispose);
    await tester.pumpWidget(
      wrapInMaterialApp(MonetTextField(livePalette: binding, hintText: 'Hi')),
    );
    Color? hintColor() {
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byType(TextFieldPaintHint),
          matching: find.byType(RichText),
        ),
      );
      return paragraph.text.style?.color;
    }

    expect(hintColor(), binding.value.backgroundFill);
    final next = theme(Colors.red);
    bus.value = next;
    await tester.pump();
    await tester.pump();
    expect(hintColor(), next.primary.backgroundFill);
    expect(hintColor(), isNot(next.primary.backgroundText));
  });

  testWidgets('a live field without a focus node gets its own', (tester) async {
    final bus = MonetPaintColors(
      MonetThemeData.fromColor(
        color: Colors.blue,
        brightness: .light,
        backgroundTone: 93,
      ),
      animateUnboundRoles: false,
    );
    addTearDown(bus.dispose);
    final binding = bus.bindThemePalette(.primary);
    addTearDown(binding.dispose);
    await tester.pumpWidget(
      wrapInMaterialApp(MonetTextField(livePalette: binding)),
    );
    final chrome = tester.widget<TextFieldPaintChrome>(
      find.byType(TextFieldPaintChrome),
    );
    expect(field(tester).focusNode, same(chrome.focusNode));
  });

  testWidgets('clearable shows a clear button while there is text', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final changes = <String>[];
    await tester.pumpWidget(
      wrapInMaterialApp(
        MonetTextField(
          controller: controller,
          clearable: true,
          onChanged: changes.add,
        ),
      ),
    );
    expect(find.byIcon(MonetIcons.clear), findsNothing);

    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump();
    expect(find.byIcon(MonetIcons.clear), findsOneWidget);

    await tester.tap(find.byIcon(MonetIcons.clear));
    await tester.pump();
    expect(controller.text, isEmpty);
    expect(changes, ['abc', '']);
    expect(find.byIcon(MonetIcons.clear), findsNothing);

    // A change from code shows the button too.
    controller.text = 'set';
    await tester.pump();
    expect(find.byIcon(MonetIcons.clear), findsOneWidget);
  });

  for (final obscure in [false, true]) {
    testWidgets('the ${obscure ? 'reveal' : 'clear'} button stays visible to '
        'semantics while a focused field scrolls off', (tester) async {
      final handle = tester.ensureSemantics();
      const key = Key('field');
      await tester.pumpWidget(
        MaterialApp(
          home: MonetTheme(
            monetThemeData: MonetThemeData.fromColor(
              color: const Color(0xff1177AA),
              brightness: .light,
              backgroundTone: 93,
            ),
            child: Material(
              child: ListView(
                children: [
                  const SizedBox(height: 200),
                  // A tall section keeps the focused field alive above
                  // the viewport.
                  Column(
                    children: [
                      MonetTextField(
                        key: key,
                        clearable: !obscure,
                        obscure: obscure,
                      ),
                      const SizedBox(height: 3600),
                    ],
                  ),
                  const SizedBox(height: 4000),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.enterText(find.byKey(key), 'abc');
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -250));
        await tester.pump();
      }
      handle.dispose();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('exactText turns off every text change and learning', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapInMaterialApp(const MonetTextField(exactText: true)),
    );
    final f = field(tester);
    expect(f.autocorrect, isFalse);
    expect(f.enableSuggestions, isFalse);
    expect(f.enableIMEPersonalizedLearning, isFalse);
    expect(f.smartDashesType, SmartDashesType.disabled);
    expect(f.smartQuotesType, SmartQuotesType.disabled);
  });

  testWidgets('a revealed secret hides again when the field is cleared', (
    tester,
  ) async {
    final controller = TextEditingController(text: '1234');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      wrapInMaterialApp(
        MonetTextField(
          controller: controller,
          obscure: true,
          secretName: 'PIN',
        ),
      ),
    );
    expect(
      tester.widget<MonetIconButton>(find.byType(MonetIconButton)).tooltip,
      'Show PIN',
    );
    // Revealed text stays shown while it changes.
    await tester.tap(find.byIcon(MonetIcons.show));
    await tester.pump();
    controller.text = '12345';
    await tester.pump();
    expect(field(tester).obscureText, isFalse);
    expect(field(tester).smartQuotesType, SmartQuotesType.disabled);

    controller.clear();
    await tester.pump();
    expect(field(tester).obscureText, isTrue);
  });

  testWidgets('initialValue fills a field without a controller', (
    tester,
  ) async {
    final changes = <String>[];
    await tester.pumpWidget(
      wrapInMaterialApp(
        MonetTextField(
          initialValue: 'start',
          clearable: true,
          onChanged: changes.add,
        ),
      ),
    );
    expect(find.text('start'), findsOneWidget);
    await tester.tap(find.byIcon(MonetIcons.clear));
    await tester.pump();
    expect(field(tester).controller!.text, isEmpty);
    expect(changes, ['']);
  });
}
