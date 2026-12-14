part of 'coin_rates_cubit.dart';

sealed class CoinRatesState extends Equatable {
  const CoinRatesState(this.currency);

  /// Currency currently selected in the dropdown.
  final String currency;

  @override
  List<Object?> get props => [currency];
}

final class CoinRatesInitial extends CoinRatesState {
  const CoinRatesInitial(super.currency);
}

final class CoinRatesLoading extends CoinRatesState {
  const CoinRatesLoading(super.currency);
}

final class CoinRatesLoaded extends CoinRatesState {
  const CoinRatesLoaded(super.currency, this.rates);

  final List<CoinRate> rates;

  @override
  List<Object?> get props => [currency, rates];
}

final class CoinRatesError extends CoinRatesState {
  const CoinRatesError(super.currency, this.message);

  final String message;

  @override
  List<Object?> get props => [currency, message];
}
