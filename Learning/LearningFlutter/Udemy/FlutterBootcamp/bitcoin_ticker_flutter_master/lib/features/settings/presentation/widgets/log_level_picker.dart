import 'package:bitcoin_ticker/core/ui/app_colors.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/segment_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Whether a panel is too narrow, at this text size, for the five levels in one
/// row: a segment must hold `Warning`.
bool stacksLogLevels(BuildContext context, {required bool isSmall}) =>
    stacksInTwo(
      context,
      isSmall: isSmall,
      count: LogThreshold.values.length,
      textWidth: isSmall ? 50.1 : 57.8,
    );

/// The five log levels and a sentence about the selected one, for both panels.
class LogLevelPicker extends StatelessWidget {
  const LogLevelPicker({
    super.key,
    required this.name,
    required this.showsLabel,
    required this.offDescription,
    required this.selected,
    required this.isSmall,
    required this.showsRing,
    required this.onSelected,
  });

  /// What the group of segments is called.
  final String name;

  /// Whether [name] is also written above the segments.
  final bool showsLabel;

  final String offDescription;
  final LogThreshold selected;
  final bool isSmall;
  final bool showsRing;
  final ValueChanged<LogThreshold> onSelected;

  String get _description => switch (selected) {
    LogThreshold.debug => 'Everything, including requests and file access',
    LogThreshold.info => 'App start, price loads and all problems',
    LogThreshold.warning => 'Problems the app recovered from, and errors',
    LogThreshold.error => 'Only failures',
    LogThreshold.off => offDescription,
  };

  /// Close to the console colors of F17; `Debug` and `Off` look like labels.
  Color _descriptionColor(AppColors colors) => switch (selected) {
    LogThreshold.debug || LogThreshold.off => colors.mutedText,
    LogThreshold.info => colors.levelInfo,
    LogThreshold.warning => colors.warning,
    LogThreshold.error => colors.levelError,
  };

  static String _label(LogThreshold level) =>
      '${level.name[0].toUpperCase()}${level.name.substring(1)}';

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: isSmall ? 4 : 6,
      children: [
        SegmentPicker<LogThreshold>(
          name: name,
          showsLabel: showsLabel,
          segments: [
            for (final level in LogThreshold.values)
              (value: level, label: _label(level), icon: null),
          ],
          selected: selected,
          isStacked: stacksLogLevels(context, isSmall: isSmall),
          isSmall: isSmall,
          showsRing: showsRing,
          onSelected: onSelected,
        ),
        Text(
          _description,
          style: TextStyle(
            color: _descriptionColor(colors),
            fontSize: isSmall ? 13 : 14,
            letterSpacing: 0,
            height: kTextHeightNone,
          ),
        ),
      ],
    );
  }
}
