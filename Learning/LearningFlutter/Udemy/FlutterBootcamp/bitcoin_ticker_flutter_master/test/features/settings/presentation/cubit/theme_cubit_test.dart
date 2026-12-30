import 'dart:async';

import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/save_theme_choice.dart';
import 'package:bitcoin_ticker/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fake_app_logger.dart';
import '../../../../helpers/faulty_file_system.dart';
import '../../../../helpers/log_disk.dart';

class MockSaveThemeChoice extends Mock implements SaveThemeChoice {}

void main() {
  late MockSaveThemeChoice save;
  late FakeAppLogger logger;

  setUpAll(() => registerFallbackValue(ThemeChoice.system));

  setUp(() {
    save = MockSaveThemeChoice();
    logger = FakeAppLogger();
    when(() => save(any())).thenAnswer((_) async => const Right(unit));
  });

  ThemeCubit build([ThemeChoice initial = ThemeChoice.system]) =>
      ThemeCubit(initial, saveThemeChoice: save, logger: logger);

  group('F14 ThemeCubit', () {
    test('starts with the given choice', () {
      for (final choice in ThemeChoice.values) {
        expect(build(choice).state, choice);
      }
      verifyNever(() => save(any()));
      expect(logger.events, isEmpty);
    });

    test('emits the picked choice and saves it', () async {
      final cubit = build();
      final states = <ThemeChoice>[];
      final subscription = cubit.stream.listen(states.add);

      cubit.select(ThemeChoice.dark);
      cubit.select(ThemeChoice.light);
      await Future<void>.delayed(Duration.zero);

      expect(states, [ThemeChoice.dark, ThemeChoice.light]);
      verifyInOrder([
        () => save(ThemeChoice.dark),
        () => save(ThemeChoice.light),
      ]);
      await subscription.cancel();
    });

    test('keeps the choice when saving fails', () async {
      when(
        () => save(any()),
      ).thenAnswer((_) async => const Left(CacheFailure(message: 'no disk')));
      final cubit = build();

      cubit.select(ThemeChoice.light);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state, ThemeChoice.light);
    });

    test('does nothing when the choice is already selected', () {
      final cubit = build(ThemeChoice.dark);

      cubit.select(ThemeChoice.dark);

      verifyNever(() => save(any()));
      expect(logger.events, isEmpty);
    });

    testWidgets('writes one line about the state, located at select', (
      tester,
    ) async {
      const path = 'lib/features/settings/presentation/cubit/theme_cubit.dart';
      final disk = FaultyFileSystem(memoryDisk(), folder: logFolder);
      final log = buildLogger(disk, TestClock())
        ..start((file: LogThreshold.info, console: LogThreshold.info));
      await settle(tester);
      final cubit = ThemeCubit(
        ThemeChoice.system,
        saveThemeChoice: save,
        logger: log,
      );

      cubit.select(ThemeChoice.dark);
      await settle(tester);

      final lines = [
        for (final name in logNames(disk)) ...logLines(disk, name),
      ].where((line) => line.contains('State changed to')).toList();
      expect(lines, hasLength(1));
      expect(
        lines.single,
        endsWith(
          'INFO [theme_cubit.dart:${lineOf(path, 'emit(')} ThemeCubit.select] '
          'State changed to ThemeChoice',
        ),
      );
      unawaited(cubit.close());
    });
  });
}
