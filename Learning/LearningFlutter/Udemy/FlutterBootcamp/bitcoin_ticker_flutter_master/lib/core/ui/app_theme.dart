import 'package:bitcoin_ticker/core/ui/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// The theme of the app, dark (F13) or light (F14). Built on every call, not
/// kept in a top-level variable: the theme picks its font for the platform at
/// the time it is made.
ThemeData appTheme(Brightness brightness) {
  final colors = switch (brightness) {
    Brightness.dark => AppColors.dark,
    Brightness.light => AppColors.light,
  };
  final overlay = colors.text.withValues(alpha: 0.12);
  return ThemeData(
    extensions: [colors],
    colorScheme: ColorScheme(
      // Also the strength of the default scrollbar.
      brightness: brightness,
      surface: colors.window,
      onSurface: colors.text,
      primary: colors.accent,
      onPrimary: colors.onAccent,
      secondary: colors.coinEth,
      onSecondary: colors.onAccent,
      error: colors.errorDot,
      onError: colors.onAccent,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: colors.progress,
      // No track: the line lies on the glass of the bottom bar.
      linearTrackColor: Colors.transparent,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: colors.tooltipFill,
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      textStyle: TextStyle(color: colors.text, fontSize: 12),
    ),
    disabledColor: colors.text.withValues(alpha: 0.38),
    hoverColor: colors.text.withValues(alpha: 0.04),
    focusColor: overlay,
    highlightColor: overlay,
    splashColor: overlay,
  );
}
