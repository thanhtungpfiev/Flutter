import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/load_time_formatter.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/price_formatter.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/dracula_colors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PriceScreen extends StatelessWidget {
  const PriceScreen({super.key, this.gmtOffsetAt = machineGmtOffsetAt});

  /// The machine's time zone, injected so tests can fix it.
  final Duration Function(DateTime time) gmtOffsetAt;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CoinRatesCubit, CoinRatesState>(
      listener: (context, state) {
        switch (state) {
          // F10: an error from an earlier load must not sit next to a new one.
          case CoinRatesLoading():
            ScaffoldMessenger.of(context).clearSnackBars();
          // F8: a failed auto refresh is silent.
          case CoinRatesError(isSilent: false, :final currency, :final message):
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(message),
                  action: SnackBarAction(
                    label: 'Retry',
                    onPressed: () => _fetch(context, currency),
                  ),
                ),
              );
          default:
        }
      },
      builder: (context, state) {
        final isLoading = state is CoinRatesLoading;
        final snapshot = state.snapshot;
        // F12: whether the latest load brought these prices.
        final isFresh = switch (state) {
          CoinRatesLoaded() => true,
          CoinRatesLoading(:final hasFreshPrices) => hasFreshPrices,
          _ => false,
        };
        // On one line the longest label fits beside the app name from 415 px.
        // Larger Windows text needs that much more room, or the label pushes
        // Refresh out of the window.
        final twoLines =
            MediaQuery.sizeOf(context).width <
            MediaQuery.textScalerOf(context).scale(420);
        final layout = _cardLayout(context);
        final isWide = layout == CryptoCardLayout.wide;
        return Scaffold(
          appBar: AppBar(
            title: const Text('🤑 Coin Ticker'),
            actions: [
              if (snapshot != null)
                Text(
                  formatPricesFrom(
                    snapshot.loadedAt,
                    gmtOffset: gmtOffsetAt(snapshot.loadedAt),
                    twoLines: twoLines,
                  ),
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    // `null` keeps the colour of the app bar's text.
                    color: isFresh ? null : DraculaColors.orange,
                    fontSize: 11,
                    letterSpacing: 0,
                    // With the default line height, two lines are taller than
                    // the toolbar from 200% Windows text size and get cut.
                    height: 1.1,
                  ),
                ),
              IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh),
                onPressed: isLoading
                    ? null
                    : () => _fetch(context, state.currency),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(4),
              // Keeps the AppBar height fixed whether or not the bar shows.
              child: isLoading
                  ? const LinearProgressIndicator()
                  : const SizedBox(height: 4),
            ),
          ),
          // Fills the window and pins the picker to the bottom when there is
          // room; scrolls instead of overflowing when the window is shorter.
          body: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // The cards share what the picker leaves. No
                    // LayoutBuilder below here: the sliver asks for the
                    // natural height of its child, which it cannot give.
                    Expanded(
                      child: Padding(
                        padding: isWide
                            ? const EdgeInsets.all(20)
                            : const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                        child: Flex(
                          direction: isWide ? Axis.horizontal : Axis.vertical,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: isWide ? 16 : 8,
                          children: [
                            for (final crypto in cryptoList)
                              Expanded(
                                child: CryptoCard(
                                  cryptoCurrency: crypto,
                                  price: _priceOf(state, crypto),
                                  currency: state.currency,
                                  layout: layout,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      height: 150.0,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.only(bottom: 30.0),
                      color: DraculaColors.backgroundDark,
                      child: DropdownButton<String>(
                        value: state.currency,
                        dropdownColor: DraculaColors.currentLine,
                        underline: Container(
                          height: 1,
                          color: DraculaColors.currentLine,
                        ),
                        // The default arrows are white, outside the palette.
                        iconEnabledColor: DraculaColors.foreground,
                        iconDisabledColor: DraculaColors.foreground.withValues(
                          alpha: 0.38,
                        ),
                        items: [
                          for (final currency in currenciesList)
                            DropdownMenuItem(
                              value: currency,
                              child: Text(currency),
                            ),
                        ],
                        // F8: no auto refresh while the user is choosing; a
                        // pick made during a load is dropped.
                        onTap: () =>
                            context.read<CoinRatesCubit>().restartAutoRefresh(),
                        onChanged: isLoading
                            ? null
                            : (currency) {
                                if (currency != null) _fetch(context, currency);
                              },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// The widths are sums of measured parts, `S(x)` being `x` at the Windows
  /// text size:
  ///
  /// * three columns, from `212 + S(948)`: margins, gaps and card padding,
  ///   plus three of the longest price at 50 px;
  /// * small price, below `230 + S(310)`: margins, padding and the gap between
  ///   the two blocks of a row, plus `Ethereum` and the longest price at 36 px;
  /// * stacked card, below `72 + S(238)`: 24 of margins, 36 of padding and 12
  ///   between the blocks, plus `Ethereum` and the longest price at 26 px.
  CryptoCardLayout _cardLayout(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final textScaler = MediaQuery.textScalerOf(context);
    if (width >= 212 + textScaler.scale(948)) return CryptoCardLayout.wide;
    if (width < 72 + textScaler.scale(238)) return CryptoCardLayout.stacked;
    if (width < 230 + textScaler.scale(310)) return CryptoCardLayout.small;
    return CryptoCardLayout.medium;
  }

  void _fetch(BuildContext context, String currency) =>
      context.read<CoinRatesCubit>().fetchRates(currency);

  String _priceOf(CoinRatesState state, String crypto) {
    final snapshot = state.snapshot;
    if (snapshot == null) return '?';
    final rate = snapshot.rates.firstWhere((rate) => rate.crypto == crypto);
    return formatPrice(rate.rate, state.currency);
  }
}
