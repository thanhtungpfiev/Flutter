import 'dart:async';

import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_coin_rates.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/save_selected_currency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'coin_rates_state.dart';

class CoinRatesCubit extends Cubit<CoinRatesState> {
  CoinRatesCubit({
    required GetCoinRates getCoinRates,
    required SaveSelectedCurrency saveSelectedCurrency,
  }) : _getCoinRates = getCoinRates,
       _saveSelectedCurrency = saveSelectedCurrency,
       super(const CoinRatesInitial(defaultCurrency));

  final GetCoinRates _getCoinRates;
  final SaveSelectedCurrency _saveSelectedCurrency;

  Future<void> fetchRates(String currency) async {
    // F10: one load at a time. Every load (start, Refresh, Retry, currency
    // picker, later the auto-refresh timer) must come through here.
    if (state is CoinRatesLoading) return;
    final isNewCurrency = currency != state.currency;
    emit(CoinRatesLoading(currency));
    // F6: remember the pick without waiting, so a slow or failed save never
    // holds back the prices. Refresh and Retry keep the currency: no write.
    if (isNewCurrency) unawaited(_saveSelectedCurrency(currency));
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
