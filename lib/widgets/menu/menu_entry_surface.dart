// ignore_for_file: prefer-single-widget-per-file

import 'dart:async';

import 'package:monet_ui/theming/button_style.dart';
import 'package:monet_ui/theming/monet_theme.dart';
import 'package:monet_ui/theming/palette.dart';
import 'package:monet_ui/widgets/menu/menu_entry.dart';
import 'package:pixel_snap_fork/material.dart';

/// The colors of a menu row in one interaction state.
@immutable
final class MenuEntryColors {
  const MenuEntryColors({
    required this.background,
    required this.text,
    required this.icon,
  });

  /// The colors of a row in [palette] for [states].
  ///
  /// A [selected] row rests in the splashed state. Hover and press look the
  /// same on every row.
  factory MenuEntryColors.resolve(
    Palette palette,
    Set<WidgetState> states, {
    bool selected = false,
  }) {
    final splashed = MenuEntryColors(
      background: palette.backgroundSplashed,
      text: palette.backgroundSplashedText,
      icon: palette.backgroundSplashedFill,
    );
    return widgetPropertyByState(
      normal: () => selected
          ? splashed
          : MenuEntryColors(
              background: palette.background,
              text: palette.backgroundText,
              icon: palette.fill,
            ),
      hover: () => MenuEntryColors(
        background: palette.backgroundHovered,
        text: palette.backgroundHoveredText,
        icon: palette.backgroundHoveredFill,
      ),
      splash: () => splashed,
    ).resolve(states);
  }

  /// The color behind the content. Build other colors, for example those of
  /// `SemanticColors`, against it.
  final Color background;
  final Color text;
  final Color icon;

  @override
  bool operator ==(Object other) =>
      other is MenuEntryColors &&
      other.background == background &&
      other.text == text &&
      other.icon == icon;

  @override
  int get hashCode => Object.hash(background, text, icon);
}

typedef MenuEntryContentBuilder = Widget Function(
  BuildContext context,
  MenuEntryColors colors,
);

/// The tappable surface of a menu row with custom content.
///
/// It gives custom content the hover, focus, press and selected states of
/// [MenuEntry.create]. Text and icons without a color of their own follow the
/// state. [builder] gets the colors for the rest. Put it in a
/// [MenuEntryWidget], or use it in a list outside a menu.
///
/// It does not close the menu.
class MenuEntrySurface extends StatefulWidget {
  const MenuEntrySurface({
    super.key,
    required this.onTap,
    required this.builder,
    this.selected = false,
    this.palette,
  });

  /// Null disables the row: it keeps its resting colors.
  final VoidCallback? onTap;
  final MenuEntryContentBuilder builder;
  final bool selected;

  /// Null uses the theme's primary palette.
  final Palette? palette;

  @override
  State<MenuEntrySurface> createState() => _MenuEntrySurfaceState();
}

class _MenuEntrySurfaceState extends State<MenuEntrySurface> {
  final _statesController = WidgetStatesController();
  Set<WidgetState> _states = const {};

  @override
  void initState() {
    super.initState();
    _statesController.addListener(_onStatesChanged);
  }

  @override
  void dispose() {
    _statesController.dispose();
    super.dispose();
  }

  // An InkWell that becomes disabled changes its controller during build.
  void _onStatesChanged() => scheduleMicrotask(() {
    if (mounted) setState(() => _states = {..._statesController.value});
  });

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette ?? MonetTheme.of(context).primary;
    final colors = MenuEntryColors.resolve(
      palette,
      widget.onTap == null ? const {} : _states,
      selected: widget.selected,
    );
    return Material(
      color: widget.selected ? palette.backgroundSplashed : Colors.transparent,
      child: InkWell(
        statesController: _statesController,
        onTap: widget.onTap,
        hoverColor: palette.backgroundHovered,
        focusColor: palette.backgroundHovered,
        highlightColor: palette.backgroundSplashed,
        splashColor: palette.backgroundSplashed,
        child: DefaultTextStyle.merge(
          style: TextStyle(color: colors.text),
          child: IconTheme.merge(
            data: IconThemeData(color: colors.icon),
            child: Builder(
              builder: (context) => widget.builder(context, colors),
            ),
          ),
        ),
      ),
    );
  }
}
