import 'package:flutter_test/flutter_test.dart';
import 'package:monet_ui/theming/monet_theme.dart';
import 'package:monet_ui/theming/monet_theme_data.dart';
import 'package:monet_ui/widgets/auto_save_text_field.dart';
import 'package:monet_ui/widgets/monet_text_field.dart';
import 'package:monet_ui/widgets/text_field_entry_type.dart';
import 'package:monet_ui/widgets/text_field_row.dart';
import 'package:pixel_snap_fork/material.dart';

Widget _app(Widget child) => MaterialApp(
  home: MonetTheme(
    monetThemeData: MonetThemeData.fromColor(
      color: const Color(0xff1177AA),
      brightness: .light,
      backgroundTone: 93,
    ),
    child: Material(
      child: Center(child: SizedBox(width: 500, child: child)),
    ),
  ),
);

TextField _field(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField));

void main() {
  test('text autocorrects; the other entry types keep text as typed', () {
    expect(TextFieldEntryType.text.isAutocorrectEnabled, isTrue);
    expect(TextFieldEntryType.textNoAutocorrect.isAutocorrectEnabled, isFalse);
    expect(TextFieldEntryType.url.isAutocorrectEnabled, isFalse);
    expect(TextFieldEntryType.integer.isAutocorrectEnabled, isFalse);
  });

  testWidgets('TextFieldRow is a MonetTextField with its entry type', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        TextFieldRow(
          textFieldKey: const Key('row'),
          label: 'Model ID',
          tooltip: 'Model ID',
          value: 'gpt',
          hintText: 'Example',
          entryType: .textNoAutocorrect,
          onChanged: (_) {},
        ),
      ),
    );
    expect(find.byKey(const Key('row')), findsOneWidget);
    expect(tester.widget(find.byKey(const Key('row'))), isA<MonetTextField>());
    expect(_field(tester).autocorrect, isFalse);
    final palette = MonetTheme.of(tester.element(find.byType(TextField)))
        .primary;
    expect(_field(tester).decoration!.hintStyle!.color, palette.backgroundFill);
  });

  testWidgets('AutoSaveTextField saves keystrokes through MonetTextField', (
    tester,
  ) async {
    final saved = <String>[];
    await tester.pumpWidget(
      _app(
        AutoSaveTextField(
          externalText: '',
          hintText: 'Notes',
          onTextChanged: saved.add,
        ),
      ),
    );
    expect(find.byType(MonetTextField), findsOneWidget);
    expect(_field(tester).autocorrect, isTrue);
    await tester.enterText(find.byType(TextField), 'abc');
    expect(saved, ['abc']);
  });

  testWidgets('AutoSaveTextField with a decoration keeps the plain field', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        AutoSaveTextField(
          externalText: '',
          // ignore: deprecated_member_use_from_same_package
          decoration: const InputDecoration(hintText: 'Old'),
          onTextChanged: (_) {},
        ),
      ),
    );
    expect(find.byType(MonetTextField), findsNothing);
    expect(_field(tester).decoration!.hintText, 'Old');
  });
}
