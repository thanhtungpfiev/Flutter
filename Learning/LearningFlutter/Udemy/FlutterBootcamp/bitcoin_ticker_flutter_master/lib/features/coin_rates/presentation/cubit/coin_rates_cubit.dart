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
    emit(CoinRatesLoading(currency));
    final result = await _getCoinRates(
      GetCoinRatesParams(cryptos: cryptoList, currency: currency),
    );
    // Drop stale results when the user picked another currency meanwhile.
    if (isClosed || state.currency != currency) return;
    emit(
      result.fold(
        (failure) => CoinRatesError(currency, failure.errorMessage),
        (rates) => CoinRatesLoaded(currency, rates),
      ),
    );
  }
}
