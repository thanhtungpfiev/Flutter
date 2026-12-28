import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/core/usecase/usecase.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/features/settings/domain/repositories/settings_repository.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/get_log_levels.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  const info = LogThreshold.info;

  final cases = <String, (Either<Failure, SavedLogLevels>, LogLevels)>{
    'returns the saved levels': (
      const Right((file: LogThreshold.debug, console: LogThreshold.off)),
      (file: LogThreshold.debug, console: LogThreshold.off),
    ),
    'uses Info for a file level that is not saved': (
      const Right((file: null, console: LogThreshold.error)),
      (file: info, console: LogThreshold.error),
    ),
    'uses Info for a console level that is not saved': (
      const Right((file: LogThreshold.warning, console: null)),
      (file: LogThreshold.warning, console: info),
    ),
    'uses Info for both when the storage cannot be read': (
      const Left(CacheFailure(message: 'Could not read saved settings')),
      (file: info, console: info),
    ),
  };

  for (final MapEntry(key: title, value: (saved, expected)) in cases.entries) {
    test(title, () async {
      final repository = MockSettingsRepository();
      when(() => repository.getLogLevels()).thenAnswer((_) async => saved);

      final result = await GetLogLevels(repository)(const NoParams());

      expect(result, Right<Failure, LogLevels>(expected));
    });
  }
}
