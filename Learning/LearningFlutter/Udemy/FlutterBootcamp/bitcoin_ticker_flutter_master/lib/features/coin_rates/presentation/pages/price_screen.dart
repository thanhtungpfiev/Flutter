import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/price_formatter.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PriceScreen extends StatelessWidget {
  const PriceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CoinRatesCubit, CoinRatesState>(
      listener: (context, state) {
        switch (state) {
          // F10: an error from an earlier load must not sit next to a new one.
          case CoinRatesLoading():
            ScaffoldMessenger.of(context).clearSnackBars();
          case CoinRatesError(:final currency, :final message):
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
        return Scaffold(
          appBar: AppBar(
            title: const Text('🤑 Coin Ticker'),
            actions: [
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

  String _priceOf(CoinRatesState state, String crypto) => switch (state) {
    CoinRatesLoaded(:final rates, :final currency) => formatPrice(
      rates.firstWhere((rate) => rate.crypto == crypto).rate,
      currency,
    ),
    _ => '? ${state.currency}',
  };
}
