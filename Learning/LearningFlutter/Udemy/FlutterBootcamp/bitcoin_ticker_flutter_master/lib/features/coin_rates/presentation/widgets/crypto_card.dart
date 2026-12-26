import 'dart:math';

import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/dracula_colors.dart';
import 'package:material_ui/material_ui.dart';

/// How a card arranges its texts; the screen picks one from the window width
/// and the Windows text size.
enum CryptoCardLayout {
  /// Three columns.
  wide,

  /// Three rows.
  medium,

  /// Three rows with a smaller price.
  small,

  /// Three rows too narrow for two blocks side by side.
  stacked,
}

const Map<String, ({String name, String symbol, Color color})> _coins = {
  'BTC': (name: 'Bitcoin', symbol: '₿', color: DraculaColors.purple),
  'ETH': (name: 'Ethereum', symbol: 'Ξ', color: DraculaColors.pink),
  'LTC': (name: 'Litecoin', symbol: 'Ł', color: DraculaColors.cyan),
};

/// The price of one coin. It fills the space it is given.
class CryptoCard extends StatelessWidget {
  const CryptoCard({
    super.key,
    required this.cryptoCurrency,
    required this.price,
    required this.currency,
    required this.layout,
  });

  final String cryptoCurrency;

  /// Already formatted, without the currency code: `41,080.00` or `?`.
  final String price;

  final String currency;

  final CryptoCardLayout layout;

  bool get _isWide => layout == CryptoCardLayout.wide;

  @override
  Widget build(BuildContext context) {
    final coin = _coins[cryptoCurrency]!;
    final symbol = CustomSingleChildLayout(
      delegate: _SymbolLayout(isWide: _isWide),
      child: Text(
        coin.symbol,
        // Decoration, so it does not grow with the Windows text size.
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          color: coin.color.withValues(alpha: _isWide ? 0.5 : 0.12),
          fontSize: _isWide ? 460 : 150,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
    return Semantics(
      container: true,
      label: '${coin.name}, $cryptoCurrency, $price, $currency',
      child: ExcludeSemantics(
        child: Material(
          color: DraculaColors.background,
          borderRadius: BorderRadius.circular(_isWide ? 28 : 22),
          clipBehavior: Clip.antiAlias,
          // The theme's line height would make the rows 3 px taller than the
          // minimum window has room for.
          child: DefaultTextStyle.merge(
            style: const TextStyle(height: kTextHeightNone, letterSpacing: 0),
            maxLines: 1,
            softWrap: false,
            child: _isWide ? _column(coin, symbol) : _row(coin, symbol),
          ),
        ),
      ),
    );
  }

  /// The symbol takes what is left under the currency, so it is never behind
  /// a text: at 50% opacity it would make them unreadable.
  Widget _column(
    ({String name, String symbol, Color color}) coin,
    Widget symbol,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(30, 32, 30, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [_name(coin.name), _code(coin.color)],
          ),
          const SizedBox(height: 28),
          _price(Alignment.centerLeft),
          const SizedBox(height: 4),
          _currency(),
          const SizedBox(height: 16),
          Expanded(child: symbol),
        ],
      ),
    );
  }

  Widget _row(({String name, String symbol, Color color}) coin, Widget symbol) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(child: symbol),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: layout == CryptoCardLayout.stacked
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [_name(coin.name), _code(coin.color)],
                    ),
                    _price(Alignment.centerLeft),
                    _currency(),
                  ],
                )
              : Row(
                  spacing: 12,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [_name(coin.name), _code(coin.color)],
                    ),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        spacing: 2,
                        children: [_price(Alignment.centerRight), _currency()],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _name(String name) => Text(
    name,
    style: TextStyle(
      color: DraculaColors.foreground,
      fontSize: _isWide ? 24 : 17,
      fontWeight: FontWeight.w600,
    ),
  );

  Widget _code(Color color) => Text(
    cryptoCurrency,
    style: TextStyle(
      color: color,
      fontSize: _isWide ? 16 : 13,
      fontWeight: FontWeight.w600,
    ),
  );

  /// One line, scaled down when it is longer than the card has room for.
  Widget _price(Alignment alignment) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: alignment,
    child: Text(
      price,
      style: TextStyle(
        color: DraculaColors.foreground,
        fontSize: switch (layout) {
          CryptoCardLayout.wide => 50,
          CryptoCardLayout.medium => 36,
          CryptoCardLayout.small || CryptoCardLayout.stacked => 26,
        },
        fontWeight: FontWeight.w600,
        height: 1.1,
        letterSpacing: _isWide ? -1 : null,
      ),
    ),
  );

  Widget _currency() => Text(
    currency,
    style: TextStyle(
      color: DraculaColors.mutedForeground,
      fontSize: _isWide ? 18 : 13,
    ),
  );
}

/// Places the symbol: in a column, centred and reaching 96 below the card but
/// never above its space; in a row, 14 past the left edge, centred vertically.
class _SymbolLayout extends SingleChildLayoutDelegate {
  const _SymbolLayout({required this.isWide});

  final bool isWide;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      const BoxConstraints();

  @override
  Offset getPositionForChild(Size size, Size childSize) => isWide
      ? Offset(
          (size.width - childSize.width) / 2,
          max(0, size.height + 96 - childSize.height),
        )
      : Offset(-14, (size.height - childSize.height) / 2);

  @override
  bool shouldRelayout(_SymbolLayout oldDelegate) =>
      isWide != oldDelegate.isWide;
}
