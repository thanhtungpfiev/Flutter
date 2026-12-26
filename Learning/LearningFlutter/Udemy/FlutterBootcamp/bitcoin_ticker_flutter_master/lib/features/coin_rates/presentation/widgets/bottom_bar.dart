import 'dart:async';

import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/dracula_colors.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/glass_panel.dart';
import 'package:material_ui/material_ui.dart';

/// The glass bar at the bottom of the screen: the currency button, the time of
/// the prices, Refresh and the progress of a load.
class BottomBar extends StatelessWidget {
  const BottomBar({
    super.key,
    required this.currency,
    required this.priceTime,
    required this.isFresh,
    required this.isLoading,
    required this.layout,
    required this.currencyFocus,
    required this.refreshFocus,
    required this.onCurrencyPicked,
    required this.onCurrencyListOpened,
    required this.onRefresh,
  });

  final String currency;

  /// When the prices were loaded; `null` when there are none, and then there
  /// is no label. On two lines it has a `\n`.
  final String? priceTime;

  /// The latest load brought the prices.
  final bool isFresh;

  /// Both buttons are locked while a load runs.
  final bool isLoading;

  final CryptoCardLayout layout;
  final FocusNode currencyFocus;
  final FocusNode refreshFocus;
  final ValueChanged<String> onCurrencyPicked;
  final VoidCallback onCurrencyListOpened;
  final VoidCallback onRefresh;

  bool get _isSmall =>
      layout == CryptoCardLayout.small || layout == CryptoCardLayout.stacked;

  @override
  Widget build(BuildContext context) {
    final label = priceTime == null ? null : _label(priceTime!);
    return GlassPanel(
      radius: 32,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: layout == CryptoCardLayout.stacked && label != null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [
                      Center(child: label),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [_currencyButton(), _refreshButton()],
                      ),
                    ],
                  )
                : Row(
                    // A small window: as wide as the window, so the buttons
                    // do not move when the prices and their label show up.
                    mainAxisSize: _isSmall
                        ? MainAxisSize.max
                        : MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    spacing: _isSmall ? 8 : 12,
                    children: [
                      _currencyButton(),
                      if (label != null)
                        Flexible(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: _isSmall ? 0 : 8,
                            ),
                            child: label,
                          ),
                        ),
                      _refreshButton(),
                    ],
                  ),
          ),
          // On the bottom edge, so the bar keeps its height.
          if (isLoading)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LinearProgressIndicator(minHeight: 3),
            ),
        ],
      ),
    );
  }

  /// The shape of the icon, not only the colour, tells old prices apart.
  Widget _label(String text) {
    final color = isFresh ? DraculaColors.foreground : DraculaColors.orange;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Icon(
          isFresh ? Icons.schedule : Icons.warning_amber_rounded,
          size: 16,
          color: color,
          semanticLabel: isFresh ? null : 'Not the latest prices',
        ),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: _isSmall ? 12 : 15,
              letterSpacing: 0,
              height: kTextHeightNone,
            ),
          ),
        ),
      ],
    );
  }

  Widget _currencyButton() {
    return Opacity(
      opacity: isLoading ? 0.45 : 1,
      child: ListenableBuilder(
        listenable: currencyFocus,
        // Outside the Material, which would clip the ring.
        builder: (context, child) => DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: ShapeDecoration(
            shape: StadiumBorder(
              side: currencyFocus.hasFocus ? focusRingSide : BorderSide.none,
            ),
          ),
          child: child,
        ),
        child: Material(
          color: DraculaColors.purple,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: _NoFocusAfterPointer(
            focusNode: currencyFocus,
            onTap: onCurrencyListOpened,
            builder: (onTap) => DropdownButton<String>(
              value: currency,
              focusNode: currencyFocus,
              focusColor: Colors.transparent,
              dropdownColor: DraculaColors.currentLine,
              underline: const SizedBox.shrink(),
              padding: EdgeInsets.symmetric(horizontal: _isSmall ? 14 : 20),
              icon: const Icon(Icons.keyboard_arrow_up),
              iconSize: 18,
              iconEnabledColor: DraculaColors.backgroundDark,
              iconDisabledColor: DraculaColors.backgroundDark,
              selectedItemBuilder: (context) => [
                for (final code in currenciesList)
                  Align(
                    widthFactor: 1,
                    child: Text(
                      code,
                      semanticsLabel: 'Currency $code',
                      style: TextStyle(
                        color: DraculaColors.backgroundDark,
                        fontSize: _isSmall ? 15 : 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                        // Taller lines make the button taller than 48 at 225%.
                        height: 1.2,
                      ),
                    ),
                  ),
              ],
              items: [
                for (final code in currenciesList)
                  DropdownMenuItem(value: code, child: Text(code)),
              ],
              onTap: onTap,
              onChanged: isLoading
                  ? null
                  : (code) {
                      if (code != null) onCurrencyPicked(code);
                    },
            ),
          ),
        ),
      ),
    );
  }

  Widget _refreshButton() {
    return Opacity(
      opacity: isLoading ? 0.45 : 1,
      child: IconButton(
        tooltip: 'Refresh',
        focusNode: refreshFocus,
        icon: const Icon(Icons.refresh),
        iconSize: 22,
        style: ButtonStyle(
          fixedSize: const WidgetStatePropertyAll(Size.square(48)),
          foregroundColor: const WidgetStatePropertyAll(
            DraculaColors.foreground,
          ),
          backgroundColor: WidgetStatePropertyAll(
            DraculaColors.foreground.withValues(alpha: 0.08),
          ),
          side: focusRing,
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: isLoading ? null : onRefresh,
      ),
    );
  }
}

/// `DropdownButton` focuses itself before `onTap`, also for a click. This takes
/// the focus off again, so only the keyboard leaves a focus ring. B43 removes
/// it together with the dropdown.
class _NoFocusAfterPointer extends StatefulWidget {
  const _NoFocusAfterPointer({
    required this.focusNode,
    required this.onTap,
    required this.builder,
  });

  final FocusNode focusNode;
  final VoidCallback onTap;
  final Widget Function(VoidCallback onTap) builder;

  @override
  State<_NoFocusAfterPointer> createState() => _NoFocusAfterPointerState();
}

class _NoFocusAfterPointerState extends State<_NoFocusAfterPointer> {
  bool _byPointer = false;

  /// Later than the tap of this pointer, which fires while the event is being
  /// dispatched; a press that was no tap leaves nothing for the next Enter.
  void _forget(PointerEvent _) => scheduleMicrotask(() => _byPointer = false);

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _byPointer = true,
      onPointerUp: _forget,
      onPointerCancel: _forget,
      child: widget.builder(() {
        if (_byPointer) widget.focusNode.unfocus();
        widget.onTap();
      }),
    );
  }
}
