part of 'coin_rates_cubit.dart';

sealed class CoinRatesState extends Equatable {
  const CoinRatesState(this.currency, {this.snapshot});

  /// Currency currently selected in the dropdown.
  final String currency;

  /// The prices to show, always of [currency]; `null` when there are none.
  final CoinRatesSnapshot? snapshot;

  @override
  List<Object?> get props => [currency, snapshot];
}

final class CoinRatesInitial extends CoinRatesState {
  const CoinRatesInitial(super.currency);
}

final class CoinRatesLoading extends CoinRatesState {
  const CoinRatesLoading(
    super.currency, {
    super.snapshot,
    this.hasFreshPrices = false,
  });

  /// The load right before this one brought [snapshot].
  final bool hasFreshPrices;

  @override
  List<Object?> get props => [...super.props, hasFreshPrices];
}

final class CoinRatesLoaded extends CoinRatesState {
  const CoinRatesLoaded(super.currency, CoinRatesSnapshot snapshot)
    : super(snapshot: snapshot);
}

final class CoinRatesError extends CoinRatesState {
  const CoinRatesError(
    super.currency,
    this.message, {
    super.snapshot,
    this.isSilent = false,
  });

  final String message;

  /// An auto refresh failed: the UI stays quiet.
  final bool isSilent;

  @override
  List<Object?> get props => [...super.props, message, isSilent];
}
