import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:bitcoin_ticker/core/ui/dracula_colors.dart';
import 'package:bitcoin_ticker/core/ui/glass_panel.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The width of a panel in the current window.
double panelWidth(BuildContext context) =>
    min(524, MediaQuery.sizeOf(context).width - 24);

/// Between the edge of a panel, its border included, and what is in it.
EdgeInsets panelPadding({required bool isSmall}) => isSmall
    ? const EdgeInsets.fromLTRB(15, 9, 15, 13)
    : const EdgeInsets.fromLTRB(21, 17, 21, 21);

final _pressKeys = {
  LogicalKeyboardKey.enter,
  LogicalKeyboardKey.numpadEnter,
  LogicalKeyboardKey.space,
};

/// For `Focus.onKeyEvent`: Enter or Space still held presses nothing, or the
/// press that opened a panel would close it at once.
KeyEventResult ignoreHeldPress(FocusNode node, KeyEvent event) =>
    event is KeyRepeatEvent && _pressKeys.contains(event.logicalKey)
    ? KeyEventResult.handled
    : KeyEventResult.ignored;

/// Focuses [node] and scrolls it into view, whichever way it lies: Tab wraps
/// from the last control back to the first. The signature is that of
/// `TraversalRequestFocusCallback`.
void focusInPanel(
  FocusNode node, {
  ScrollPositionAlignmentPolicy? alignmentPolicy,
  double? alignment,
  Duration? duration,
  Curve? curve,
}) {
  node.requestFocus();
  for (final policy in const [
    ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
  ]) {
    unawaited(Scrollable.ensureVisible(node.context!, alignmentPolicy: policy));
  }
}

/// What the two panels of this feature share: glass, a title and a close
/// button, scrolling, a focus that stays inside and Esc.
class PanelFrame extends StatefulWidget {
  const PanelFrame({
    super.key,
    required this.title,
    required this.isSmall,
    required this.showsRing,
    required this.onClosed,
    required this.children,
  });

  final String title;

  /// The small window, stacked cards included.
  final bool isSmall;

  /// The last input was a key: only then the controls show their focus.
  final bool showsRing;

  final VoidCallback onClosed;
  final List<Widget> children;

  @override
  State<PanelFrame> createState() => _PanelFrameState();
}

class _PanelFrameState extends State<PanelFrame> {
  final _closeFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _closeFocus.requestFocus();
  }

  @override
  void dispose() {
    _closeFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: panelWidth(context),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height - 24,
        ),
        child: Semantics(
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          role: SemanticsRole.dialog,
          label: widget.title,
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): widget.onClosed,
            },
            child: Focus(
              canRequestFocus: false,
              skipTraversal: true,
              onKeyEvent: ignoreHeldPress,
              child: FocusTraversalGroup(
                policy: ReadingOrderTraversalPolicy(
                  requestFocusCallback: focusInPanel,
                ),
                child: FocusScope(
                  child: GlassPanel(
                    radius: 28,
                    child: SingleChildScrollView(
                      padding: panelPadding(isSmall: widget.isSmall),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: widget.isSmall ? 9 : 12,
                        children: [_titleRow(), ...widget.children],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _titleRow() {
    return Row(
      children: [
        Expanded(
          // The dialog already carries the title.
          child: ExcludeSemantics(
            child: Text(
              widget.title,
              style: const TextStyle(
                color: DraculaColors.foreground,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
                height: kTextHeightNone,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Close',
          focusNode: _closeFocus,
          icon: const Icon(Icons.close, semanticLabel: 'Close'),
          iconSize: 18,
          style: ButtonStyle(
            fixedSize: const WidgetStatePropertyAll(Size.square(40)),
            minimumSize: const WidgetStatePropertyAll(Size.square(40)),
            padding: const WidgetStatePropertyAll(EdgeInsets.zero),
            foregroundColor: const WidgetStatePropertyAll(
              DraculaColors.foreground,
            ),
            backgroundColor: WidgetStatePropertyAll(
              DraculaColors.foreground.withValues(alpha: 0.08),
            ),
            side: widget.showsRing ? focusRing : null,
            visualDensity: VisualDensity.standard,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: widget.onClosed,
        ),
      ],
    );
  }
}
