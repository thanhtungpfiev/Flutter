import 'package:material_ui/material_ui.dart';

/// Alucard Classic, the light palette of Dracula (F14): only the colours the
/// app uses, and the mixes it makes of them. `text` below is [foreground], and
/// a mix is stated as the share of the first colour.
abstract final class AlucardColors {
  static const background = Color(0xFFFFFBEB);
  static const card = Color(0xFFEFEDDC);
  static const selection = Color(0xFFCFCFDE);
  static const foreground = Color(0xFF1F1F1F);
  static const purple = Color(0xFF644AC9);
  static const pink = Color(0xFFA3144D);
  static const cyan = Color(0xFF036A96);
  static const green = Color(0xFF14710A);
  static const red = Color(0xFFCB3A2A);

  /// The comment colour `#6C664B` at 75% with text.
  static const mutedForeground = Color(0xFF595440);

  /// The orange `#A34D14` at 70% with text.
  static const darkOrange = Color(0xFF7B3F17);

  /// [cyan] at 60% with text: as the text of a button on glass, [cyan] itself
  /// is too faint.
  static const darkCyan = Color(0xFF0E4C66);

  /// [green] at 75% with text.
  static const darkGreen = Color(0xFF175D0F);

  /// [red] 40%, [pink] 40% and text 20%. Without the pink it turns into a
  /// brown too close to [darkOrange].
  static const darkRed = Color(0xFF992536);

  /// Text at 8% on [background].
  static const raised = Color(0xFFEDE9DB);
}
