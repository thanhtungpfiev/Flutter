import 'package:bitcoin_ticker/core/usecase/usecase.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/repositories/coin_rate_repository.dart';
import 'package:fpdart/fpdart.dart';

class SaveSelectedCurrency implements UseCase<Unit, String> {
  const SaveSelectedCurrency(this._repository);

  final CoinRateRepository _repository;

  @override
  ResultVoid call(String currency) =>
      _repository.saveSelectedCurrency(currency);
}
