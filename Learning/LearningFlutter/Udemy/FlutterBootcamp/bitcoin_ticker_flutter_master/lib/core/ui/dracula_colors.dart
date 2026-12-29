import 'package:material_ui/material_ui.dart';

/// The Dracula palette (F13). No other file holds a colour code.
abstract final class DraculaColors {
  static const background = Color(0xFF282A36);
  static const backgroundDark = Color(0xFF21222C);
  static const backgroundDarker = Color(0xFF191A21);
  static const currentLine = Color(0xFF44475A);
  static const foreground = Color(0xFFF8F8F2);
  static const purple = Color(0xFFBD93F9);
  static const pink = Color(0xFFFF79C6);
  static const cyan = Color(0xFF8BE9FD);
  static const green = Color(0xFF50FA7B);
  static const orange = Color(0xFFFFB86C);
  static const red = Color(0xFFFF5555);

  /// [red] at 80% on [foreground]: [red] itself, as text on glass, is below
  /// 4.5:1.
  static const lightRed = Color(0xFFFE7674);

  /// [foreground] at 8% on [backgroundDarker].
  static const raised = Color(0xFF2B2C32);

  /// The shadow under glass.
  static const shadow = Color(0xFF0F0F14);

  /// [foreground] at 80% on [background].
  static const mutedForeground = Color(0xFFCECFCC);
}
