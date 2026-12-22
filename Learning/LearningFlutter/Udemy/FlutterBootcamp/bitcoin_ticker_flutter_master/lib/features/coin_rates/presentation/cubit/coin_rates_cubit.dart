import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_coin_rates.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'coin_rates_state.dart';

class CoinRatesCubit extends Cubit<CoinRatesState> {
  CoinRatesCubit({required GetCoinRates getCoinRates})
    : _getCoinRates = getCoinRates,
      super(const CoinRatesInitial(defaultCurrency));

  final GetCoinRates _getCoinRates;

  Future<void> fetchRates(String currency) async {
    // F10: one load at a time. Every load (start, Refresh, Retry, currency
    // picker, later the auto-refresh timer) must come through here.
    if (state is CoinRatesLoading) return;
    emit(CoinRatesLoading(currency));
    final result = await _getCoinRates(
      GetCoinRatesParams(cryptos: cryptoList, currency: currency),
    );
    // Safety net required by CONVENTIONS; the check at the top already
    // keeps another currency from being picked meanwhile.
    if (isClosed || state.currency != currency) return;
    emit(
      result.fold(
        (failure) => CoinRatesError(currency, failure.message),
        (rates) => CoinRatesLoaded(currency, rates),
      ),
    );
  }
}
