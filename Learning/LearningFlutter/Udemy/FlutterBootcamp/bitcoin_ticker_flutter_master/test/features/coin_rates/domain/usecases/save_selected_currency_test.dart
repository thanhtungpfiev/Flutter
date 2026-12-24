import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/repositories/coin_rate_repository.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/save_selected_currency.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockCoinRateRepository extends Mock implements CoinRateRepository {}

void main() {
  late MockCoinRateRepository repository;
  late SaveSelectedCurrency usecase;

  setUp(() {
    repository = MockCoinRateRepository();
    usecase = SaveSelectedCurrency(repository);
  });

  test('passes the currency to the repository', () async {
    when(
      () => repository.saveSelectedCurrency(any()),
    ).thenAnswer((_) async => const Right(unit));

    final result = await usecase('SEK');

    expect(result, const Right<Failure, Unit>(unit));
    verify(() => repository.saveSelectedCurrency('SEK')).called(1);
    verifyNoMoreInteractions(repository);
  });
}
