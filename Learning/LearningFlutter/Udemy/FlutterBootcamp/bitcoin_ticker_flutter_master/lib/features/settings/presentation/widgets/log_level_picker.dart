import 'package:bitcoin_ticker/core/ui/dracula_colors.dart';
import 'package:bitcoin_ticker/core/ui/glass_panel.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/panel_frame.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Whether a panel is too narrow, at this text size, for the five levels in one
/// row: a segment must hold `Warning` with 2 to spare on each side.
bool stacksSegments(BuildContext context, {required bool isSmall}) {
  final inner = panelWidth(context) - panelPadding(isSmall: isSmall).horizontal;
  final segment = (inner - 4 * 4) / 5;
  return segment <
      MediaQuery.textScalerOf(context).scale(isSmall ? 50.1 : 57.8) + 4;
}

/// The five log levels and a sentence about the selected one, for both panels.
/// The segments are one Tab stop; the arrows move between them, and only Enter,
/// Space or a click picks.
class LogLevelPicker extends StatefulWidget {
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

  @override
  State<LogLevelPicker> createState() => _LogLevelPickerState();
}

class _LogLevelPickerState extends State<LogLevelPicker> {
  final _nodes = [for (final _ in LogThreshold.values) FocusNode()];

  @override
  void dispose() {
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  String get _description => switch (widget.selected) {
    LogThreshold.debug => 'Everything, including requests and file access',
    LogThreshold.info => 'App start, price loads and all problems',
    LogThreshold.warning => 'Problems the app recovered from, and errors',
    LogThreshold.error => 'Only failures',
    LogThreshold.off => widget.offDescription,
  };

  /// Close to the console colors of F17; `Debug` and `Off` look like labels.
  Color get _descriptionColor => switch (widget.selected) {
    LogThreshold.debug || LogThreshold.off => DraculaColors.mutedForeground,
    LogThreshold.info => DraculaColors.green,
    LogThreshold.warning => DraculaColors.orange,
    LogThreshold.error => DraculaColors.lightRed,
  };

  KeyEventResult _onArrow(FocusNode _, KeyEvent event) {
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.arrowUp => -1,
      LogicalKeyboardKey.arrowRight || LogicalKeyboardKey.arrowDown => 1,
      _ => null,
    };
    if (step == null || event is KeyUpEvent) return KeyEventResult.ignored;
    final focused = _nodes.indexWhere((node) => node.hasFocus);
    if (focused >= 0) {
      focusInPanel(_nodes[(focused + step).clamp(0, _nodes.length - 1)]);
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final gap = widget.isSmall ? 4.0 : 6.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        if (widget.showsLabel)
          // The group carries the name.
          ExcludeSemantics(
            child: Text(
              widget.name,
              style: _style(13, DraculaColors.mutedForeground, FontWeight.w600),
            ),
          ),
        Semantics(
          container: true,
          explicitChildNodes: true,
          label: widget.name,
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onKeyEvent: _onArrow,
            child: ListenableBuilder(
              listenable: Listenable.merge(_nodes),
              builder: (context, _) => _segments(context),
            ),
          ),
        ),
        Text(
          _description,
          style: _style(widget.isSmall ? 13 : 14, _descriptionColor),
        ),
      ],
    );
  }

  Widget _segments(BuildContext context) {
    // One stop for Tab: the segment with the focus, else the selected one. Set
    // while building: a focus listener may run while Flutter walks its nodes.
    final focused = _nodes.indexWhere((node) => node.hasFocus);
    final stop = focused >= 0 ? focused : widget.selected.index;
    for (var i = 0; i < _nodes.length; i++) {
      _nodes[i].skipTraversal = i != stop;
    }
    final columns = stacksSegments(context, isSmall: widget.isSmall)
        ? 2
        : LogThreshold.values.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        for (var row = 0; row < LogThreshold.values.length; row += columns)
          Row(
            spacing: 4,
            children: [
              for (var i = row; i < row + columns; i++)
                Expanded(
                  child: i < LogThreshold.values.length
                      ? _segment(LogThreshold.values[i])
                      : const SizedBox(),
                ),
            ],
          ),
      ],
    );
  }

  /// Not a button to a screen reader: it is one choice of a group.
  Widget _segment(LogThreshold level) {
    final isSelected = level == widget.selected;
    final node = _nodes[level.index];
    final radius = BorderRadius.circular(14);
    final overlay = isSelected ? Colors.transparent : null;
    final name = level.name;
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: widget.showsRing && node.hasFocus
              ? const Border.fromBorderSide(focusRingSide)
              : null,
        ),
        child: Material(
          color: isSelected
              ? DraculaColors.purple
              : DraculaColors.foreground.withValues(alpha: 0.08),
          borderRadius: radius,
          child: InkWell(
            focusNode: node,
            borderRadius: radius,
            // The ring shows the focus; a tint would fade the text.
            focusColor: Colors.transparent,
            hoverColor: overlay,
            highlightColor: overlay,
            splashColor: overlay,
            onTap: () => widget.onSelected(level),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Center(
                heightFactor: 1,
                child: Text(
                  '${name[0].toUpperCase()}${name.substring(1)}',
                  style: _style(
                    widget.isSmall ? 13 : 15,
                    isSelected
                        ? DraculaColors.backgroundDark
                        : DraculaColors.foreground,
                    FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static TextStyle _style(double size, Color color, [FontWeight? weight]) =>
      TextStyle(
        color: color,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: 0,
        height: kTextHeightNone,
      );
}
