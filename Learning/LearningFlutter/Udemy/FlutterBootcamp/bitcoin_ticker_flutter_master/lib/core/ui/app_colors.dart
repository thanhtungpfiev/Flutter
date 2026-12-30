import 'package:bitcoin_ticker/core/ui/alucard_colors.dart';
import 'package:bitcoin_ticker/core/ui/dracula_colors.dart';
import 'package:material_ui/material_ui.dart';

/// What each colour of the app is for, with one set for the dark theme (F13)
/// and one for the light theme (F14). The two sets do not split their palettes
/// the same way, so a widget takes a role, never a colour of a palette.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors._({
    required this.window,
    required this.card,
    required this.text,
    required this.mutedText,
    required this.coinBtc,
    required this.coinEth,
    required this.coinLtc,
    required this.accent,
    required this.onAccent,
    required this.glassTint,
    required this.glassEdge,
    required this.glassShadow,
    required this.controlFill,
    required this.controlFillHovered,
    required this.gearFill,
    required this.action,
    required this.focusRing,
    required this.warning,
    required this.levelInfo,
    required this.levelError,
    required this.progress,
    required this.errorDot,
    required this.scrim,
    required this.tooltipFill,
  });

  static final AppColors dark = AppColors._(
    window: DraculaColors.backgroundDarker,
    card: DraculaColors.background,
    text: DraculaColors.foreground,
    mutedText: DraculaColors.mutedForeground,
    coinBtc: DraculaColors.purple,
    coinEth: DraculaColors.pink,
    coinLtc: DraculaColors.cyan,
    accent: DraculaColors.purple,
    onAccent: DraculaColors.backgroundDark,
    // Under 78% the warning time label drops below 4.5:1.
    glassTint: DraculaColors.backgroundDark.withValues(alpha: 0.78),
    glassEdge: DraculaColors.foreground.withValues(alpha: 0.2),
    glassShadow: DraculaColors.shadow.withValues(alpha: 0.45),
    controlFill: DraculaColors.foreground.withValues(alpha: 0.08),
    controlFillHovered: DraculaColors.foreground.withValues(alpha: 0.12),
    gearFill: DraculaColors.raised,
    action: DraculaColors.cyan,
    focusRing: DraculaColors.cyan,
    warning: DraculaColors.orange,
    levelInfo: DraculaColors.green,
    levelError: DraculaColors.lightRed,
    progress: DraculaColors.green,
    errorDot: DraculaColors.red,
    scrim: DraculaColors.backgroundDarker.withValues(alpha: 0.6),
    tooltipFill: DraculaColors.currentLine,
  );

  static final AppColors light = AppColors._(
    window: AlucardColors.background,
    card: AlucardColors.card,
    text: AlucardColors.foreground,
    mutedText: AlucardColors.mutedForeground,
    coinBtc: AlucardColors.purple,
    coinEth: AlucardColors.pink,
    coinLtc: AlucardColors.cyan,
    accent: AlucardColors.purple,
    onAccent: AlucardColors.background,
    glassTint: AlucardColors.background.withValues(alpha: 0.78),
    glassEdge: AlucardColors.foreground.withValues(alpha: 0.18),
    // At 18% the `LTC` code next to the bar drops below 4.5:1.
    glassShadow: AlucardColors.foreground.withValues(alpha: 0.16),
    controlFill: AlucardColors.foreground.withValues(alpha: 0.08),
    controlFillHovered: AlucardColors.foreground.withValues(alpha: 0.12),
    gearFill: AlucardColors.raised,
    action: AlucardColors.darkCyan,
    focusRing: AlucardColors.cyan,
    warning: AlucardColors.darkOrange,
    levelInfo: AlucardColors.darkGreen,
    levelError: AlucardColors.darkRed,
    progress: AlucardColors.green,
    errorDot: AlucardColors.red,
    scrim: AlucardColors.foreground.withValues(alpha: 0.5),
    tooltipFill: AlucardColors.selection,
  );

  /// The colours of the theme above [context]. A theme without them is a
  /// mistake and throws: falling back to the dark set would hide it.
  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;

  final Color window;
  final Color card;
  final Color text;
  final Color mutedText;
  final Color coinBtc;
  final Color coinEth;
  final Color coinLtc;
  final Color accent;
  final Color onAccent;
  final Color glassTint;
  final Color glassEdge;
  final Color glassShadow;

  /// The fill of a button on glass, and of one under the mouse.
  final Color controlFill;
  final Color controlFillHovered;

  final Color gearFill;

  /// The text of `Retry` and `Open log folder`.
  final Color action;

  final Color focusRing;
  final Color warning;
  final Color levelInfo;
  final Color levelError;
  final Color progress;
  final Color errorDot;
  final Color scrim;
  final Color tooltipFill;

  /// Itself: the app never changes a single colour.
  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors._(
      window: mix(window, other.window),
      card: mix(card, other.card),
      text: mix(text, other.text),
      mutedText: mix(mutedText, other.mutedText),
      coinBtc: mix(coinBtc, other.coinBtc),
      coinEth: mix(coinEth, other.coinEth),
      coinLtc: mix(coinLtc, other.coinLtc),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      glassTint: mix(glassTint, other.glassTint),
      glassEdge: mix(glassEdge, other.glassEdge),
      glassShadow: mix(glassShadow, other.glassShadow),
      controlFill: mix(controlFill, other.controlFill),
      controlFillHovered: mix(controlFillHovered, other.controlFillHovered),
      gearFill: mix(gearFill, other.gearFill),
      action: mix(action, other.action),
      focusRing: mix(focusRing, other.focusRing),
      warning: mix(warning, other.warning),
      levelInfo: mix(levelInfo, other.levelInfo),
      levelError: mix(levelError, other.levelError),
      progress: mix(progress, other.progress),
      errorDot: mix(errorDot, other.errorDot),
      scrim: mix(scrim, other.scrim),
      tooltipFill: mix(tooltipFill, other.tooltipFill),
    );
  }
}
