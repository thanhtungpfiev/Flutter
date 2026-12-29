import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/core/usecase/usecase.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/features/settings/domain/repositories/settings_repository.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/get_theme_choice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  final cases = <String, (Either<Failure, ThemeChoice?>, ThemeChoice)>{
    for (final choice in ThemeChoice.values)
      'returns the saved choice: ${choice.name}': (Right(choice), choice),
    'uses System when nothing usable is saved': (
      const Right(null),
      ThemeChoice.system,
    ),
    'uses System when the storage cannot be read': (
      const Left(CacheFailure(message: 'Could not read saved settings')),
      ThemeChoice.system,
    ),
  };

  for (final MapEntry(key: title, value: (saved, expected)) in cases.entries) {
    test(title, () async {
      final repository = MockSettingsRepository();
      when(() => repository.getThemeChoice()).thenAnswer((_) async => saved);

      final result = await GetThemeChoice(repository)(const NoParams());

      expect(result, Right<Failure, ThemeChoice>(expected));
    });
  }
}
