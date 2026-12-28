import 'dart:async';

import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rates_snapshot.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_coin_rates.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_saved_coin_rates.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/save_selected_currency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';

part 'coin_rates_state.dart';

class CoinRatesCubit extends Cubit<CoinRatesState> {
  CoinRatesCubit({
    required GetCoinRates getCoinRates,
    required GetSavedCoinRates getSavedCoinRates,
    required SaveSelectedCurrency saveSelectedCurrency,
    required AppLogger logger,
    required Clock now,
    Duration refreshInterval = const Duration(seconds: 60),
  }) : _getCoinRates = getCoinRates,
       _getSavedCoinRates = getSavedCoinRates,
       _saveSelectedCurrency = saveSelectedCurrency,
       _logger = logger,
       _now = now,
       _refreshInterval = refreshInterval,
       super(const CoinRatesInitial(defaultCurrency));

  final GetCoinRates _getCoinRates;
  final GetSavedCoinRates _getSavedCoinRates;
  final SaveSelectedCurrency _saveSelectedCurrency;
  final AppLogger _logger;
  final Clock _now;

  /// F8: must stay longer than the request timeout, or the next auto refresh
  /// finds the load still running and is skipped.
  final Duration _refreshInterval;
  Timer? _autoRefresh;

  /// Counts a full interval again before the next auto refresh (F8).
  void restartAutoRefresh() {
    _autoRefresh?.cancel();
    _autoRefresh = Timer.periodic(
      _refreshInterval,
      (_) => unawaited(fetchRates(state.currency, isAutoRefresh: true)),
    );
  }

  /// Only the name: `toString()` of a state prints the prices in a debug build.
  @override
  void onChange(Change<CoinRatesState> change) {
    super.onChange(change);
    _logger.log(
      LogLevel.info,
      'State changed to ${change.nextState.runtimeType}',
      forCaller: true,
    );
  }

  @override
  Future<void> close() {
    _autoRefresh?.cancel();
    return super.close();
  }

  /// Only the auto-refresh timer passes [isAutoRefresh].
  Future<void> fetchRates(String currency, {bool isAutoRefresh = false}) async {
    final previous = state;
    // F10: one load at a time. Every load (start, Refresh, Retry, currency
    // picker, the auto-refresh timer) must come through here.
    if (previous is CoinRatesLoading) return;
    final isNewCurrency = currency != previous.currency;
    // F7: prices stay on screen while reloading, never under another currency.
    final onScreen = isNewCurrency ? null : previous.snapshot;
    emit(
      CoinRatesLoading(
        currency,
        snapshot: onScreen,
        hasFreshPrices: !isNewCurrency && previous is CoinRatesLoaded,
      ),
    );
    // F8: counted from the start of a load. After the emit, which throws on a
    // closed cubit, so no timer is created once it is closed.
    restartAutoRefresh();
    final params = GetCoinRatesParams(cryptos: cryptoList, currency: currency);
    // Not awaited, so a slow file never holds back the new prices. Asked for
    // before the save below, so the read does not queue behind it.
    final saved = onScreen == null ? _showSaved(params) : null;
    // F6: remember the pick without waiting, so a slow or failed save never
    // holds back the prices. Refresh and Retry keep the currency: no write.
    if (isNewCurrency) unawaited(_saveSelectedCurrency(currency));
    final startedAt = _now();
    final result = await _getCoinRates(params);
    // Before the check below: the load happened even if its result is dropped.
    _logLoad(
      currency,
      result,
      took: _now().difference(startedAt),
      isAutoRefresh: isAutoRefresh,
    );
    // Safety net required by CONVENTIONS; the check at the top already
    // keeps another currency from being picked meanwhile.
    if (isClosed || state.currency != currency) return;
    await result.fold((failure) async {
      // The saved prices belong to the error: one state, one error notice.
      final snapshot = onScreen ?? await saved;
      if (isClosed || state.currency != currency) return;
      emit(
        CoinRatesError(
          currency,
          failure.message,
          snapshot: snapshot,
          isSilent: isAutoRefresh,
        ),
      );
    }, (snapshot) async => emit(CoinRatesLoaded(currency, snapshot)));
  }

  /// The one line of a load, written here because only this class knows
  /// whether the user asked for it (F15).
  void _logLoad(
    String currency,
    Either<Failure, CoinRatesSnapshot> result, {
    required Duration took,
    required bool isAutoRefresh,
  }) {
    final time = '${took.inMilliseconds} ms';
    result.fold(
      (failure) {
        final origin = failure.origin;
        final response = origin?.response;
        _logger.log(
          isAutoRefresh ? LogLevel.warning : LogLevel.error,
          'Loading $currency failed after $time'
          '${response == null ? '' : ', $response'}',
          error: origin?.error,
          stackTrace: origin?.stackTrace,
          forCaller: true,
        );
      },
      (_) {
        _logger.log(
          LogLevel.info,
          'Loaded $currency in $time',
          forCaller: true,
        );
      },
    );
  }

  /// Puts the saved prices on screen if the load is still waiting for new
  /// ones, and returns them. Unreadable ones count as none.
  Future<CoinRatesSnapshot?> _showSaved(GetCoinRatesParams params) async {
    final saved = (await _getSavedCoinRates(params)).getOrElse((_) => null);
    final current = state;
    // `snapshot == null`: a late read must not replace newer prices.
    if (saved != null &&
        !isClosed &&
        current is CoinRatesLoading &&
        current.currency == params.currency &&
        current.snapshot == null) {
      emit(CoinRatesLoading(params.currency, snapshot: saved));
    }
    return saved;
  }
}
