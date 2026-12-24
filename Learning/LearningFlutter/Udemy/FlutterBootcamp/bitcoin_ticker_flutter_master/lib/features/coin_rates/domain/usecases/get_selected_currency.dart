import 'package:bitcoin_ticker/core/usecase/usecase.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/repositories/coin_rate_repository.dart';
import 'package:fpdart/fpdart.dart';

/// The currency the app opens with. Never returns `Left`: anything that is
/// not a code of [currenciesList] (nothing saved, unknown code, storage
/// error) opens the app with [defaultCurrency].
class GetSelectedCurrency implements UseCase<String, NoParams> {
  const GetSelectedCurrency(this._repository);

  final CoinRateRepository _repository;

  @override
  ResultFuture<String> call(NoParams params) async {
    final saved = (await _repository.getSelectedCurrency()).toNullable();
    return Right(
      saved != null && currenciesList.contains(saved) ? saved : defaultCurrency,
    );
  }
}
