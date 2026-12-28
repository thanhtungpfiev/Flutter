import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/save_selected_currency.dart';
import 'package:bitcoin_ticker/features/settings/domain/repositories/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  late MockSettingsRepository repository;
  late SaveSelectedCurrency usecase;

  setUp(() {
    repository = MockSettingsRepository();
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
