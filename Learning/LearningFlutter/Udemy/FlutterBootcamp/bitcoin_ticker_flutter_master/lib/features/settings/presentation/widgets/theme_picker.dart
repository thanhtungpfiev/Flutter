import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/segment_picker.dart';
import 'package:material_ui/material_ui.dart';

/// The three themes of F14, in the `Settings` panel.
class ThemePicker extends StatelessWidget {
  const ThemePicker({
    super.key,
    required this.selected,
    required this.isSmall,
    required this.showsRing,
    required this.onSelected,
  });

  final ThemeChoice selected;
  final bool isSmall;
  final bool showsRing;
  final ValueChanged<ThemeChoice> onSelected;

  static const List<Segment<ThemeChoice>> _segments = [
    (
      value: ThemeChoice.system,
      label: 'System',
      icon: Icons.desktop_windows_outlined,
    ),
    (value: ThemeChoice.light, label: 'Light', icon: Icons.light_mode_outlined),
    (value: ThemeChoice.dark, label: 'Dark', icon: Icons.dark_mode_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return SegmentPicker<ThemeChoice>(
      name: 'Theme',
      showsLabel: true,
      segments: _segments,
      selected: selected,
      // The widest name is `System`; 26 is the icon and the gap after it.
      isStacked: stacksInTwo(
        context,
        isSmall: isSmall,
        count: _segments.length,
        textWidth: isSmall ? 42.1 : 48.6,
        iconWidth: 26,
      ),
      isSmall: isSmall,
      showsRing: showsRing,
      onSelected: onSelected,
    );
  }
}
