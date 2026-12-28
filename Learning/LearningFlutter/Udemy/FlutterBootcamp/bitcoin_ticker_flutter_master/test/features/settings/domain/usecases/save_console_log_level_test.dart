import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/features/settings/domain/repositories/settings_repository.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/save_console_log_level.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  test('passes the level to the repository', () async {
    final repository = MockSettingsRepository();
    when(
      () => repository.saveConsoleLogLevel(LogThreshold.debug),
    ).thenAnswer((_) async => const Right(unit));

    final result = await SaveConsoleLogLevel(repository)(LogThreshold.debug);

    expect(result, const Right<Failure, Unit>(unit));
    verify(() => repository.saveConsoleLogLevel(LogThreshold.debug)).called(1);
    verifyNoMoreInteractions(repository);
  });
}
