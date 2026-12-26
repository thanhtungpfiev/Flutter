import 'dart:math';

import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/dracula_colors.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/glass_panel.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Every currency at once, on glass above the bottom bar.
class CurrencyPanel extends StatefulWidget {
  const CurrencyPanel({
    super.key,
    required this.currency,
    required this.isLocked,
    required this.layout,
    required this.onPicked,
    required this.onDismissed,
  });

  /// The currency in use, which has the focus when the panel opens.
  final String currency;

  /// Nothing can be picked while a load runs; the focus still moves.
  final bool isLocked;

  final CryptoCardLayout layout;
  final ValueChanged<String> onPicked;
  final VoidCallback onDismissed;

  @override
  State<CurrencyPanel> createState() => _CurrencyPanelState();
}

class _CurrencyPanelState extends State<CurrencyPanel> {
  final _nodes = [for (final _ in currenciesList) FocusNode()];

  bool get _isSmall =>
      widget.layout == CryptoCardLayout.small ||
      widget.layout == CryptoCardLayout.stacked;

  int get _columns => _isSmall ? 5 : 7;

  @override
  void initState() {
    super.initState();
    _nodes[currenciesList.indexOf(widget.currency)].requestFocus();
  }

  @override
  void dispose() {
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  int get _focused => _nodes.indexWhere((node) => node.hasFocus);

  void _moveTo(int index) =>
      _nodes[index.clamp(0, _nodes.length - 1)].requestFocus();

  void _up() {
    final index = _focused;
    if (index >= _columns) _moveTo(index - _columns);
  }

  /// A row above a shorter last row goes down to its end.
  void _down() {
    final index = _focused;
    final lastRow = (_nodes.length - 1) ~/ _columns;
    if (index ~/ _columns < lastRow) _moveTo(index + _columns);
  }

  void _pick(String code) {
    if (!widget.isLocked) widget.onPicked(code);
  }

  void _pickFocused() {
    final index = _focused;
    if (index >= 0) _pick(currenciesList[index]);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _isSmall ? min(524, MediaQuery.sizeOf(context).width - 24) : 524,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
              _moveTo(_focused - 1),
          const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
              _moveTo(_focused + 1),
          const SingleActivator(LogicalKeyboardKey.arrowUp): _up,
          const SingleActivator(LogicalKeyboardKey.arrowDown): _down,
          const SingleActivator(LogicalKeyboardKey.escape): widget.onDismissed,
          // No repeats: the Enter that opened the panel may still be held.
          for (final key in [
            LogicalKeyboardKey.enter,
            LogicalKeyboardKey.numpadEnter,
            LogicalKeyboardKey.space,
          ])
            SingleActivator(key, includeRepeats: false): _pickFocused,
        },
        child: FocusScope(
          child: GlassPanel(
            radius: 28,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Opacity(
                opacity: widget.isLocked ? 0.45 : 1,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    for (var i = 0; i < currenciesList.length; i += _columns)
                      _row(i),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Empty cells keep the tiles of a shorter row under their columns.
  Widget _row(int start) {
    return Row(
      spacing: 4,
      children: [
        for (var i = start; i < start + _columns; i++)
          Expanded(
            child: i < currenciesList.length ? _tile(i) : const SizedBox(),
          ),
      ],
    );
  }

  Widget _tile(int index) {
    final code = currenciesList[index];
    final node = _nodes[index];
    final isCurrent = code == widget.currency;
    Widget text = Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          code,
          style: TextStyle(
            color: isCurrent
                ? DraculaColors.backgroundDark
                : DraculaColors.foreground,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
            height: 1.2,
          ),
        ),
      ),
    );
    if (isCurrent) {
      // Inside the ring, which would be faint against the purple.
      text = Padding(
        padding: const EdgeInsets.all(4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: DraculaColors.purple,
            borderRadius: BorderRadius.circular(12),
          ),
          child: text,
        ),
      );
    }
    return SizedBox(
      height: _isSmall ? 44 : 48,
      child: Semantics(
        button: true,
        selected: isCurrent,
        enabled: !widget.isLocked,
        // Around the InkWell: a disabled one gives its focus up, and Esc
        // would go with it.
        child: Focus(
          focusNode: node,
          child: ListenableBuilder(
            listenable: node,
            builder: (context, child) => DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: node.hasFocus
                    ? Border.all(color: DraculaColors.cyan, width: 2)
                    : null,
              ),
              child: child,
            ),
            child: InkWell(
              canRequestFocus: false,
              borderRadius: BorderRadius.circular(16),
              onTap: widget.isLocked ? null : () => _pick(code),
              child: text,
            ),
          ),
        ),
      ),
    );
  }
}
