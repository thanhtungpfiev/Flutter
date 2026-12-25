import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/load_time_formatter.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/price_formatter.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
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
                    color: isFresh ? null : Colors.amber,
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final crypto in cryptoList)
                          CryptoCard(
                            cryptoCurrency: crypto,
                            price: _priceOf(state, crypto),
                          ),
                      ],
                    ),
                    Container(
                      height: 150.0,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.only(bottom: 30.0),
                      color: Colors.lightBlue,
                      child: DropdownButton<String>(
                        value: state.currency,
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

  void _fetch(BuildContext context, String currency) =>
      context.read<CoinRatesCubit>().fetchRates(currency);

  String _priceOf(CoinRatesState state, String crypto) {
    final snapshot = state.snapshot;
    if (snapshot == null) return '? ${state.currency}';
    final rate = snapshot.rates.firstWhere((rate) => rate.crypto == crypto);
    return formatPrice(rate.rate, state.currency);
  }
}
