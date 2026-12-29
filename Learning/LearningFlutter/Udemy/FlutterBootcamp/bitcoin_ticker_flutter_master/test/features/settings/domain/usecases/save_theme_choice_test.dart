import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/features/settings/domain/repositories/settings_repository.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/save_theme_choice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  late MockSettingsRepository repository;

  setUp(() => repository = MockSettingsRepository());

  test('passes the choice to the repository', () async {
    when(
      () => repository.saveThemeChoice(ThemeChoice.dark),
    ).thenAnswer((_) async => const Right(unit));

    final result = await SaveThemeChoice(repository)(ThemeChoice.dark);

    expect(result, const Right<Failure, Unit>(unit));
    verify(() => repository.saveThemeChoice(ThemeChoice.dark)).called(1);
    verifyNoMoreInteractions(repository);
  });

  test('returns the failure when saving fails', () async {
    const failure = CacheFailure(message: 'Could not save settings');
    when(
      () => repository.saveThemeChoice(ThemeChoice.light),
    ).thenAnswer((_) async => const Left(failure));

    final result = await SaveThemeChoice(repository)(ThemeChoice.light);

    expect(result, const Left<Failure, Unit>(failure));
  });
}
