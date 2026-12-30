import 'package:bitcoin_ticker/core/ui/app_colors.dart';
import 'package:bitcoin_ticker/core/ui/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Written here, not read from the app.
  const foreground = Color(0xFFF8F8F2);
  const ink = Color(0xFF1F1F1F);

  void expectTheme(
    ThemeData theme, {
    required Color surface,
    required Color text,
    required Color primary,
    required Color onAccent,
    required Color secondary,
    required Color error,
    required Color progress,
    required Color tooltip,
  }) {
    final scheme = theme.colorScheme;
    expect(
      [
        scheme.surface,
        scheme.onSurface,
        scheme.primary,
        scheme.onPrimary,
        scheme.secondary,
        scheme.onSecondary,
        scheme.error,
        scheme.onError,
      ],
      [surface, text, primary, onAccent, secondary, onAccent, error, onAccent],
    );
    expect(theme.progressIndicatorTheme.color, progress);
    // No track: the line lies on the glass of the bottom bar.
    expect(theme.progressIndicatorTheme.linearTrackColor, Colors.transparent);
    expect(
      theme.tooltipTheme.decoration,
      BoxDecoration(
        color: tooltip,
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
    );
    expect(theme.tooltipTheme.textStyle, TextStyle(color: text, fontSize: 12));
    expect(theme.disabledColor, text.withValues(alpha: 0.38));
    expect(theme.hoverColor, text.withValues(alpha: 0.04));
    for (final color in [
      theme.focusColor,
      theme.highlightColor,
      theme.splashColor,
    ]) {
      expect(color, text.withValues(alpha: 0.12));
    }
  }

  test('keeps the dark theme of 1.3.0', () {
    final theme = appTheme(Brightness.dark);

    expect(theme.brightness, Brightness.dark);
    expect(theme.extension<AppColors>(), same(AppColors.dark));
    expectTheme(
      theme,
      surface: const Color(0xFF191A21),
      text: foreground,
      primary: const Color(0xFFBD93F9),
      onAccent: const Color(0xFF21222C),
      secondary: const Color(0xFFFF79C6),
      error: const Color(0xFFFF5555),
      progress: const Color(0xFF50FA7B),
      tooltip: const Color(0xFF44475A),
    );
  });

  test('is a light theme with the Alucard colours', () {
    final theme = appTheme(Brightness.light);

    // The default scrollbar is fainter in a light theme.
    expect(theme.brightness, Brightness.light);
    expect(theme.extension<AppColors>(), same(AppColors.light));
    expectTheme(
      theme,
      surface: const Color(0xFFFFFBEB),
      text: ink,
      primary: const Color(0xFF644AC9),
      onAccent: const Color(0xFFFFFBEB),
      secondary: const Color(0xFFA3144D),
      error: const Color(0xFFCB3A2A),
      progress: const Color(0xFF14710A),
      tooltip: const Color(0xFFCFCFDE),
    );
  });

  // F14: a change of theme is one frame, also for the buttons, which otherwise
  // fade their colours over 200 ms on their own.
  for (final brightness in Brightness.values) {
    test(
      'gives no button a colour animation of its own, ${brightness.name}',
      () {
        final theme = appTheme(brightness);

        expect(theme.iconButtonTheme.style?.animationDuration, Duration.zero);
        expect(theme.textButtonTheme.style?.animationDuration, Duration.zero);
      },
    );
  }
}
