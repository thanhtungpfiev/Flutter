import 'package:bitcoin_ticker/core/ui/app_colors.dart';
import 'package:bitcoin_ticker/core/ui/glass_panel.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/panel_frame.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// One choice of a [SegmentPicker].
typedef Segment<T> = ({T value, String label, IconData? icon});

/// Whether [count] segments are too many for one row of a panel at this text
/// size: a segment must hold [textWidth], scaled, and [iconWidth] with 2 to
/// spare on each side.
bool stacksInTwo(
  BuildContext context, {
  required bool isSmall,
  required int count,
  required double textWidth,
  double iconWidth = 0,
}) {
  final inner = panelWidth(context) - panelPadding(isSmall: isSmall).horizontal;
  final segment = (inner - 4 * (count - 1)) / count;
  return segment <
      MediaQuery.textScalerOf(context).scale(textWidth) + iconWidth + 4;
}

/// A group of segments of which one is selected. The segments are one Tab
/// stop; the arrows move between them, and only Enter, Space or a click picks.
class SegmentPicker<T> extends StatefulWidget {
  const SegmentPicker({
    super.key,
    required this.name,
    required this.showsLabel,
    required this.segments,
    required this.selected,
    required this.isStacked,
    required this.isSmall,
    required this.showsRing,
    required this.onSelected,
  });

  /// What the group of segments is called.
  final String name;

  /// Whether [name] is also written above the segments.
  final bool showsLabel;

  /// The same number of them for as long as the picker lives.
  final List<Segment<T>> segments;

  final T selected;

  /// Two segments in a row, not all of them.
  final bool isStacked;

  final bool isSmall;
  final bool showsRing;
  final ValueChanged<T> onSelected;

  @override
  State<SegmentPicker<T>> createState() => _SegmentPickerState<T>();
}

class _SegmentPickerState<T> extends State<SegmentPicker<T>> {
  late final _nodes = [for (final _ in widget.segments) FocusNode()];

  @override
  void dispose() {
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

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
    final colors = AppColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: widget.isSmall ? 4 : 6,
      children: [
        if (widget.showsLabel)
          // The group carries the name.
          ExcludeSemantics(
            child: Text(
              widget.name,
              style: _style(13, colors.mutedText, FontWeight.w600),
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
      ],
    );
  }

  Widget _segments(BuildContext context) {
    // One stop for Tab: the segment with the focus, else the selected one. Set
    // while building: a focus listener may run while Flutter walks its nodes.
    final focused = _nodes.indexWhere((node) => node.hasFocus);
    final stop = focused >= 0
        ? focused
        : widget.segments.indexWhere(
            (segment) => segment.value == widget.selected,
          );
    for (var i = 0; i < _nodes.length; i++) {
      _nodes[i].skipTraversal = i != stop;
    }
    final columns = widget.isStacked ? 2 : widget.segments.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        for (var row = 0; row < widget.segments.length; row += columns)
          Row(
            spacing: 4,
            children: [
              for (var i = row; i < row + columns; i++)
                Expanded(
                  child: i < widget.segments.length
                      ? _segment(widget.segments[i], _nodes[i])
                      : const SizedBox(),
                ),
            ],
          ),
      ],
    );
  }

  /// Not a button to a screen reader: it is one choice of a group.
  Widget _segment(Segment<T> segment, FocusNode node) {
    final colors = AppColors.of(context);
    final isSelected = segment.value == widget.selected;
    final radius = BorderRadius.circular(14);
    final overlay = isSelected ? Colors.transparent : null;
    final contentColor = isSelected ? colors.onAccent : colors.text;
    final label = Text(
      segment.label,
      style: _style(widget.isSmall ? 13 : 15, contentColor, FontWeight.w600),
    );
    final icon = segment.icon;
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: widget.showsRing && node.hasFocus
              ? Border.fromBorderSide(focusRingSide(colors))
              : null,
        ),
        child: Material(
          color: isSelected ? colors.accent : colors.controlFill,
          borderRadius: radius,
          child: InkWell(
            focusNode: node,
            borderRadius: radius,
            // The ring shows the focus; a tint would fade the text.
            focusColor: Colors.transparent,
            hoverColor: overlay,
            highlightColor: overlay,
            splashColor: overlay,
            onTap: () => widget.onSelected(segment.value),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Center(
                heightFactor: 1,
                child: icon == null
                    ? label
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 8,
                        children: [
                          Icon(icon, size: 18, color: contentColor),
                          // A text wider than its segment wraps, not spills.
                          Flexible(child: label),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static TextStyle _style(double size, Color color, FontWeight weight) =>
      TextStyle(
        color: color,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: 0,
        height: kTextHeightNone,
      );
}
