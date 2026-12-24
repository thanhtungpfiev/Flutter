import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/core/usecase/usecase.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/repositories/coin_rate_repository.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_selected_currency.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockCoinRateRepository extends Mock implements CoinRateRepository {}

void main() {
  late MockCoinRateRepository repository;
  late GetSelectedCurrency usecase;

  setUp(() {
    repository = MockCoinRateRepository();
    usecase = GetSelectedCurrency(repository);
  });

  test('opens with the saved currency when it is in currenciesList', () async {
    when(
      () => repository.getSelectedCurrency(),
    ).thenAnswer((_) async => const Right('GBP'));

    final result = await usecase(const NoParams());

    expect(result, const Right<Failure, String>('GBP'));
  });

  group('falls back to defaultCurrency when', () {
    final cases = <String, Either<Failure, String?>>{
      'nothing is saved': const Right(null),
      'the code is unknown (XYZ)': const Right('XYZ'),
      'the code is lower case (gbp)': const Right('gbp'),
      'the storage cannot be read': const Left(
        CacheFailure(message: 'Could not read saved settings'),
      ),
    };
    for (final MapEntry(key: reason, value: saved) in cases.entries) {
      test(reason, () async {
        when(
          () => repository.getSelectedCurrency(),
        ).thenAnswer((_) async => saved);

        final result = await usecase(const NoParams());

        expect(result, const Right<Failure, String>(defaultCurrency));
      });
    }
  });
}
