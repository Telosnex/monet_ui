import 'package:flutter/services.dart';
import 'package:monet_ui/theming/monet_paint_colors.dart';
import 'package:monet_ui/theming/monet_theme.dart';
import 'package:monet_ui/theming/palette.dart';
import 'package:monet_ui/widgets/monet_icon_button.dart';
import 'package:monet_ui/widgets/monet_icons.dart';
import 'package:monet_ui/widgets/text_field_entry_type.dart';
import 'package:monet_ui/widgets/text_field_input_decoration.dart';
import 'package:monet_ui/widgets/text_field_paint_chrome.dart';
import 'package:monet_ui/widgets/theme_selection.dart';
import 'package:pixel_snap_fork/material.dart';

/// The text entry field for app UI.
///
/// Every field has the same chrome: a 1 px `backgroundBorder` border, a
/// 2 px `text` border when focused, and the Monet corner shape. Multiline
/// fields have the same border as single-line fields.
///
/// A field whose colors follow an animation, for example the wallpaper
/// colors of a Mod, sets [livePalette]. See [livePalette].
///
/// A password field sets [obscure]. The field then shows a button that
/// shows and hides the text.
///
/// A field for an email, a password, or a one-time code sets
/// [autofillHints]. Password managers and the OS use the hints to fill the
/// field. Put the fields of one sign-in form in an [AutofillGroup], so that
/// the OS offers to save the email and password together after sign-in.
class MonetTextField extends StatefulWidget {
  const MonetTextField({
    super.key,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.palette,
    this.livePalette,
    this.labelText,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.prefixText,
    this.suffixText,
    this.suffix,
    this.clearable = false,
    this.entryType,
    this.keyboardType,
    this.autocorrect,
    this.minLines,
    this.maxLines = 1,
    this.obscure = false,
    this.secretName = 'password',
    this.exactText = false,
    this.autofillHints,
    this.textInputAction,
    this.autofocus = false,
    this.enabled,
    this.readOnly = false,
    this.style,
    this.textAlign = .start,
    this.textCapitalization = .none,
    this.inputFormatters,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
    this.onEditingComplete,
    this.onTapOutside,
    this.scrollPhysics,
  }) : assert(
         !obscure || maxLines == 1,
         'A field with obscured text has one line.',
       ),
       assert(
         controller == null || initialValue == null,
         'Set the text of a controller on the controller.',
       ),
       assert(
         !clearable || (suffix == null && !obscure),
         'The clear button uses the suffix place.',
       );

  final TextEditingController? controller;

  /// The starting text of a field without a [controller]. The field then
  /// keeps its own controller.
  final String? initialValue;
  final FocusNode? focusNode;

  /// The colors. Null uses the theme's primary palette.
  final Palette? palette;

  /// Colors that change every frame. The field then ignores [palette].
  ///
  /// A palette change does not rebuild the field. [TextFieldPaintChrome]
  /// paints the border and recolors the text, hint, and cursor directly.
  final MonetPaletteBinding? livePalette;

  /// The label. It is in the field while the field is empty and unfocused,
  /// and on the border otherwise.
  final String? labelText;

  /// An example of what to type. It shows while the field is empty.
  final String? hintText;

  /// Text below the field.
  final String? helperText;

  /// An error below the field. A non-null value colors the border.
  final String? errorText;

  /// An icon at the start of the field, for example a search icon.
  final IconData? prefixIcon;

  /// Text before the value, for example `#` before a hex color.
  final String? prefixText;

  /// Text after the value, for example a unit such as `px`.
  final String? suffixText;

  /// A widget at the end of the field. A field with [obscure] or
  /// [clearable] uses this place for its own button.
  final Widget? suffix;

  /// Shows a clear button while the field has text. The button clears the
  /// field and calls [onChanged] with an empty string.
  final bool clearable;

  /// The keyboard and autocorrect settings. Null uses the [TextField]
  /// defaults for the line count.
  final TextFieldEntryType? entryType;

  /// Overrides the keyboard of [entryType], for example
  /// [TextInputType.emailAddress].
  final TextInputType? keyboardType;

  /// Overrides the autocorrect setting of [entryType].
  final bool? autocorrect;

  final int? minLines;

  /// 1 for a single line. Null lets the field grow with its text.
  final int? maxLines;

  /// Hides the text, and shows a button that shows it. The text hides again
  /// when the field becomes empty, for example after the screen clears it.
  /// An obscured field has [exactText].
  final bool obscure;

  /// The word for the hidden text in the button tooltip, for example `PIN`.
  final String secretName;

  /// The text must stay exactly as typed, for example a network name. Turns
  /// off autocorrect, suggestions, smart dashes and quotes, and keyboard
  /// learning.
  final bool exactText;

  /// For example `[AutofillHints.email]`. See [AutofillHints].
  final Iterable<String>? autofillHints;

  final TextInputAction? textInputAction;
  final bool autofocus;
  final bool? enabled;
  final bool readOnly;

  /// Merged over the text color of the palette.
  final TextStyle? style;

  final TextAlign textAlign;

  /// For example [TextCapitalization.characters] for a code.
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onEditingComplete;
  final TapRegionCallback? onTapOutside;

  /// For example [NeverScrollableScrollPhysics] for a field that grows
  /// inside a scrolling screen. Null uses the platform default.
  final ScrollPhysics? scrollPhysics;

  @override
  State<MonetTextField> createState() => _MonetTextFieldState();
}

class _MonetTextFieldState extends State<MonetTextField> {
  var _hidden = true;

  /// The focus node of a field with a [MonetTextField.livePalette] and no
  /// [MonetTextField.focusNode]. The chrome paints the focused border.
  FocusNode? _ownFocusNode;

  FocusNode? get _focusNode {
    if (widget.focusNode case final node?) return node;
    if (widget.livePalette == null) return null;
    return _ownFocusNode ??= FocusNode();
  }

  /// The controller of a field without [MonetTextField.controller].
  TextEditingController? _ownController;

  TextEditingController get _controller =>
      widget.controller ??
      (_ownController ??= TextEditingController(text: widget.initialValue));

  /// Whether the clear button shows.
  var _hasText = false;

  @override
  void initState() {
    super.initState();
    _listenForClear(null);
  }

  @override
  void didUpdateWidget(MonetTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      // Listeners were on the old controller, or on the field's own one.
      _listenForClear(oldWidget.controller ?? _ownController);
    } else if (oldWidget.clearable != widget.clearable ||
        oldWidget.obscure != widget.obscure) {
      _listenForClear(_controller);
    }
  }

  bool get _listens => widget.clearable || widget.obscure;

  void _listenForClear(TextEditingController? old) {
    old?.removeListener(_onText);
    if (!_listens) return;
    _controller.addListener(_onText);
    _hasText = _controller.text.isNotEmpty;
  }

  void _onText() {
    final hasText = _controller.text.isNotEmpty;
    final hide = widget.obscure && !hasText && !_hidden;
    if (hasText == _hasText && !hide) return;
    setState(() {
      _hasText = hasText;
      if (hide) _hidden = true;
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onText);
    _ownController?.dispose();
    _ownFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final live = widget.livePalette;
    // A live field builds once with the current value and does not
    // subscribe. The chrome below delivers the later values.
    final palette =
        live?.value ?? widget.palette ?? MonetTheme.of(context).primary;
    final field = _field(context, palette, live);
    if (live == null) return field;
    return TextFieldPaintChrome(
      repaint: live,
      focusNode: _focusNode!,
      resolveColors: () {
        final palette = live.value;
        return TextFieldPaintColors(
          content: palette.backgroundText,
          hint: palette.backgroundFill,
          cursor: palette.text,
          border: palette.backgroundBorder,
          focusedBorder: palette.text,
          fill: palette.background,
        );
      },
      child: field,
    );
  }

  Widget _field(
    BuildContext context,
    Palette palette,
    MonetPaletteBinding? live,
  ) {
    final obscured = widget.obscure && _hidden;
    final exact = widget.exactText || widget.obscure;
    final entryType = widget.entryType;
    final decoration = TFID
        .get(
          context,
          palette,
          labelText: widget.labelText,
          hintText: widget.hintText,
          hintStyle: TextStyle(color: palette.backgroundFill),
          prefixIconData: widget.prefixIcon,
          paintDrivenChrome: live != null,
        )
        .copyWith(
          helperText: widget.helperText,
          // Explanations and errors wrap instead of losing their end.
          helperMaxLines: 3,
          errorText: widget.errorText,
          errorMaxLines: 3,
          prefixText: widget.prefixText,
          suffixText: widget.suffixText,
          suffixIcon: widget.obscure
              ? _suffixButton(_revealButton(palette))
              : widget.clearable
              ? (_hasText ? _suffixButton(_clearButton(palette)) : null)
              : widget.suffix,
        );
    return ThemeSelection(
      colors: palette,
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        decoration: decoration,
        style: TextStyle(color: palette.backgroundText).merge(widget.style),
        cursorColor: palette.text,
        textAlign: widget.textAlign,
        textCapitalization: widget.textCapitalization,
        minLines: widget.minLines,
        maxLines: widget.maxLines,
        maxLength: widget.maxLength,
        obscureText: obscured,
        // Suggestions, autocorrect, and keyboard learning would change or
        // learn the text.
        enableSuggestions: !exact,
        enableIMEPersonalizedLearning: !exact,
        smartDashesType: exact ? .disabled : null,
        smartQuotesType: exact ? .disabled : null,
        autocorrect: exact
            ? false
            : widget.autocorrect ?? entryType?.isAutocorrectEnabled ?? true,
        keyboardType: widget.keyboardType ?? entryType?.keyboardType,
        autofillHints: widget.autofillHints,
        textInputAction: widget.textInputAction,
        autofocus: widget.autofocus,
        enabled: widget.enabled,
        readOnly: widget.readOnly,
        inputFormatters: widget.inputFormatters,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        onEditingComplete: widget.onEditingComplete,
        onTapOutside: widget.onTapOutside,
        scrollPhysics: widget.scrollPhysics,
      ),
    );
  }

  /// A button in the suffix place, in its own semantics node.
  ///
  /// The button's tooltip is an `OverlayPortal`. Directly in the suffix, a
  /// focused field scrolled into a list's cache area gives the button an
  /// empty semantics rect, and debug builds throw "Invisible SemanticsNodes
  /// should not be added to the tree" on each frame (Flutter 3.50).
  Widget _suffixButton(Widget button) =>
      Semantics(container: true, child: button);

  Widget _clearButton(Palette palette) => MonetIconButton(
    MonetIcons.clear,
    palette: palette,
    tooltip: 'Clear',
    onPressed: () {
      _controller.clear();
      widget.onChanged?.call('');
    },
  );

  Widget _revealButton(Palette palette) => MonetIconButton(
    _hidden ? MonetIcons.show : MonetIcons.hide,
    palette: palette,
    tooltip: _hidden
        ? 'Show ${widget.secretName}'
        : 'Hide ${widget.secretName}',
    onPressed: () => setState(() => _hidden = !_hidden),
  );
}
