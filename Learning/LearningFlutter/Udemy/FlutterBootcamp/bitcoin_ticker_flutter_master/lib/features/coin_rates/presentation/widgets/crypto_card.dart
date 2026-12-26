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
    this.barOverlap = 0,
    this.minSymbolHeight = 0,
  });

  final String cryptoCurrency;

  /// Already formatted, without the currency code: `41,080.00` or `?`.
  final String price;

  final String currency;

  final CryptoCardLayout layout;

  /// Three columns only: how much of the foot of the card lies under the
  /// bottom bar. Nothing is drawn there.
  final double barOverlap;

  /// Three columns only: the screen scrolls before the symbol gets less.
  final double minSymbolHeight;

  bool get _isWide => layout == CryptoCardLayout.wide;

  @override
  Widget build(BuildContext context) {
    final coin = _coins[cryptoCurrency]!;
    // The delegate sets the height, and with it the font size. The screen
    // asks this card for its natural height, which rules out LayoutBuilder.
    final symbol = CustomSingleChildLayout(
      delegate: _SymbolLayout(layout),
      child: FittedBox(
        child: Text(
          coin.symbol,
          // Decoration, so it does not grow with the Windows text size.
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            color: coin.color.withValues(alpha: _isWide ? 0.5 : 0.25),
            // The largest size of any card; FittedBox only scales down.
            fontSize: _SymbolLayout.maxWideFontSize,
            fontWeight: FontWeight.w700,
            height: 1,
          ),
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

  /// The symbol gets only what is left under the currency, so it is never
  /// behind a text: at 50% opacity it would make them unreadable.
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
          // The minimum changes only the natural height the screen asks for,
          // not the layout of a card that has room.
          Expanded(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minSymbolHeight),
              child: symbol,
            ),
          ),
          SizedBox(height: barOverlap),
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

/// Sizes and places the symbol so that all its strokes stay in the card. The
/// space it is given is what is left under the currency in a column, and the
/// whole card in a row.
class _SymbolLayout extends SingleChildLayoutDelegate {
  const _SymbolLayout(this.layout);

  final CryptoCardLayout layout;

  static const double maxWideFontSize = 320;
  static const double _maxRowFontSize = 160;

  /// Under this height a column has room for no more than a dot.
  static const double _minWideHeight = 35;

  // Top and bottom of the strokes of the bitcoin sign in Segoe UI Bold, in
  // font sizes from the top of its line: they end below the line. It is the
  // tallest of the three symbols, the other two lie within it.
  static const double _inkTop = 0.125;
  static const double _inkBottom = 1.016;

  bool get _isWide => layout == CryptoCardLayout.wide;

  /// The strokes take 70% of the height: 0.7 / (1.016 - 0.125) = 0.785.
  double _fontSize(double height) {
    if (_isWide && height < _minWideHeight) return 0;
    return min(0.785 * height, _isWide ? maxWideFontSize : _maxRowFontSize);
  }

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tightFor(height: _fontSize(constraints.maxHeight));

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final fontSize = childSize.height;
    // In a column the strokes end 24 above the bottom of the card, less in a
    // low one; in a row they are centred.
    final top = _isWide
        ? size.height - min(24, 0.15 * size.height) - _inkBottom * fontSize
        : size.height / 2 - (_inkTop + _inkBottom) / 2 * fontSize;
    // Side by side, the gap between the name and the price is left of the
    // middle of the card.
    final shift = switch (layout) {
      CryptoCardLayout.medium || CryptoCardLayout.small => 46,
      CryptoCardLayout.wide || CryptoCardLayout.stacked => 0,
    };
    return Offset((size.width - childSize.width) / 2 - shift, top);
  }

  @override
  bool shouldRelayout(_SymbolLayout oldDelegate) =>
      layout != oldDelegate.layout;
}
