import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:bitcoin_ticker/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:bitcoin_ticker/features/settings/domain/repositories/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockSettingsLocalDataSource extends Mock
    implements SettingsLocalDataSource {}

void main() {
  late MockSettingsLocalDataSource local;
  late SettingsRepositoryImpl repository;

  const readFailed = CacheException(message: 'Could not read saved settings');
  const saveFailed = CacheException(message: 'Could not save settings');
  const readFailure = CacheFailure(message: 'Could not read saved settings');
  const saveFailure = CacheFailure(message: 'Could not save settings');

  setUp(() {
    local = MockSettingsLocalDataSource();
    repository = SettingsRepositoryImpl(local);
  });

  group('selected currency', () {
    test('returns the saved currency from the local data source', () async {
      when(() => local.getSelectedCurrency()).thenAnswer((_) async => 'GBP');

      final result = await repository.getSelectedCurrency();

      expect(result, const Right<Failure, String?>('GBP'));
    });

    test('saves the currency through the local data source', () async {
      when(() => local.saveSelectedCurrency('SEK')).thenAnswer((_) async {});

      final result = await repository.saveSelectedCurrency('SEK');

      expect(result, const Right<Failure, Unit>(unit));
      verify(() => local.saveSelectedCurrency('SEK')).called(1);
    });

    test('turns CacheException into CacheFailure when reading', () async {
      when(() => local.getSelectedCurrency()).thenThrow(readFailed);

      final result = await repository.getSelectedCurrency();

      expect(result, const Left<Failure, String?>(readFailure));
    });

    test('turns CacheException into CacheFailure when saving', () async {
      when(() => local.saveSelectedCurrency('SEK')).thenThrow(saveFailed);

      final result = await repository.saveSelectedCurrency('SEK');

      expect(result, const Left<Failure, Unit>(saveFailure));
    });
  });

  group('log levels', () {
    const saved = (file: LogThreshold.debug, console: null);

    test('returns the saved levels', () async {
      when(() => local.getLogLevels()).thenAnswer((_) async => saved);

      final result = await repository.getLogLevels();

      expect(result, const Right<Failure, SavedLogLevels>(saved));
    });

    test('turns CacheException into CacheFailure when reading', () async {
      when(() => local.getLogLevels()).thenThrow(readFailed);

      final result = await repository.getLogLevels();

      expect(result, const Left<Failure, SavedLogLevels>(readFailure));
    });

    test('saves the level of the file', () async {
      when(
        () => local.saveFileLogLevel(LogThreshold.off),
      ).thenAnswer((_) async {});

      final result = await repository.saveFileLogLevel(LogThreshold.off);

      expect(result, const Right<Failure, Unit>(unit));
      verify(() => local.saveFileLogLevel(LogThreshold.off)).called(1);
    });

    test('saves the level of the console', () async {
      when(
        () => local.saveConsoleLogLevel(LogThreshold.error),
      ).thenAnswer((_) async {});

      final result = await repository.saveConsoleLogLevel(LogThreshold.error);

      expect(result, const Right<Failure, Unit>(unit));
      verify(() => local.saveConsoleLogLevel(LogThreshold.error)).called(1);
    });

    test(
      'turns CacheException into CacheFailure when saving the file level',
      () async {
        when(
          () => local.saveFileLogLevel(LogThreshold.off),
        ).thenThrow(saveFailed);

        final result = await repository.saveFileLogLevel(LogThreshold.off);

        expect(result, const Left<Failure, Unit>(saveFailure));
      },
    );

    test(
      'turns CacheException into CacheFailure when saving the console level',
      () async {
        when(
          () => local.saveConsoleLogLevel(LogThreshold.off),
        ).thenThrow(saveFailed);

        final result = await repository.saveConsoleLogLevel(LogThreshold.off);

        expect(result, const Left<Failure, Unit>(saveFailure));
      },
    );
  });

  group('theme', () {
    test('returns the saved choice', () async {
      when(
        () => local.getThemeChoice(),
      ).thenAnswer((_) async => ThemeChoice.light);

      final result = await repository.getThemeChoice();

      expect(result, const Right<Failure, ThemeChoice?>(ThemeChoice.light));
    });

    test('saves the choice', () async {
      when(
        () => local.saveThemeChoice(ThemeChoice.dark),
      ).thenAnswer((_) async {});

      final result = await repository.saveThemeChoice(ThemeChoice.dark);

      expect(result, const Right<Failure, Unit>(unit));
      verify(() => local.saveThemeChoice(ThemeChoice.dark)).called(1);
    });

    test('turns CacheException into CacheFailure when reading', () async {
      when(() => local.getThemeChoice()).thenThrow(readFailed);

      final result = await repository.getThemeChoice();

      expect(result, const Left<Failure, ThemeChoice?>(readFailure));
    });

    test('turns CacheException into CacheFailure when saving', () async {
      when(() => local.saveThemeChoice(ThemeChoice.dark)).thenThrow(saveFailed);

      final result = await repository.saveThemeChoice(ThemeChoice.dark);

      expect(result, const Left<Failure, Unit>(saveFailure));
    });
  });
}
