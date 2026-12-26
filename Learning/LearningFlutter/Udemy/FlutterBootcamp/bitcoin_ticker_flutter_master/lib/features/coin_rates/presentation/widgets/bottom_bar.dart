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
    required this.isPanelOpen,
    required this.showsCurrencyRing,
    required this.onCurrencyPressed,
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

  /// The currency panel is open, so the arrow of the button points down.
  final bool isPanelOpen;

  /// The last input was a key: only then the currency button shows its focus.
  final bool showsCurrencyRing;

  final VoidCallback onCurrencyPressed;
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
      child: TextButton(
        focusNode: currencyFocus,
        style: ButtonStyle(
          foregroundColor: const WidgetStatePropertyAll(
            DraculaColors.backgroundDark,
          ),
          iconColor: const WidgetStatePropertyAll(DraculaColors.backgroundDark),
          backgroundColor: const WidgetStatePropertyAll(DraculaColors.purple),
          minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
          padding: WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: _isSmall ? 14 : 20),
          ),
          side: showsCurrencyRing ? focusRing : null,
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: isLoading ? null : onCurrencyPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // On the Text: a ButtonStyle text style loses the font family.
            Text(
              currency,
              semanticsLabel: 'Currency $currency',
              style: TextStyle(
                fontSize: _isSmall ? 15 : 17,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
                // Taller lines make the button taller than 48 at 225%.
                height: 1.2,
              ),
            ),
            Icon(
              isPanelOpen ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up,
              size: 18,
            ),
          ],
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
