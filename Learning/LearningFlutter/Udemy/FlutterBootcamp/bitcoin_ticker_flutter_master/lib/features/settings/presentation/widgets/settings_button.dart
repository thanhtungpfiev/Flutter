import 'package:bitcoin_ticker/core/ui/dracula_colors.dart';
import 'package:bitcoin_ticker/core/ui/glass_panel.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/panel_frame.dart';
import 'package:material_ui/material_ui.dart';

/// The round gear that opens the settings. Its ground is solid: cards scroll
/// under it when the text is large.
class SettingsButton extends StatelessWidget {
  const SettingsButton({
    super.key,
    required this.focusNode,
    required this.showsRing,
    required this.onPressed,
  });

  final FocusNode focusNode;

  /// The last input was a key: only then the button shows its focus.
  final bool showsRing;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: ignoreHeldPress,
      // On its own here: it lies outside the Scaffold.
      child: Material(
        type: MaterialType.transparency,
        child: IconButton(
          tooltip: 'Settings',
          focusNode: focusNode,
          icon: const Icon(Icons.settings_outlined, semanticLabel: 'Settings'),
          iconSize: 22,
          style: ButtonStyle(
            fixedSize: const WidgetStatePropertyAll(Size.square(44)),
            padding: const WidgetStatePropertyAll(EdgeInsets.zero),
            foregroundColor: const WidgetStatePropertyAll(
              DraculaColors.foreground,
            ),
            backgroundColor: const WidgetStatePropertyAll(DraculaColors.raised),
            side: showsRing ? focusRing : null,
            visualDensity: VisualDensity.standard,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: onPressed,
        ),
      ),
    );
  }
}
