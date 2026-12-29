import 'dart:async';

import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/platform/folder_opener.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/save_console_log_level.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/save_file_log_level.dart';
import 'package:bitcoin_ticker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fake_app_logger.dart';
import '../../../../helpers/faulty_file_system.dart';
import '../../../../helpers/log_disk.dart';

class MockSaveFileLogLevel extends Mock implements SaveFileLogLevel {}

class MockSaveConsoleLogLevel extends Mock implements SaveConsoleLogLevel {}

void main() {
  late FakeAppLogger logger;
  late MockSaveFileLogLevel saveFile;
  late MockSaveConsoleLogLevel saveConsole;
  late List<String> opened;
  const written = (fileName: 'a.log', cannotWrite: false);
  const failed = (fileName: null, cannotWrite: true);

  setUpAll(() => registerFallbackValue(LogThreshold.info));

  setUp(() {
    logger = FakeAppLogger()..fileStatus = written;
    saveFile = MockSaveFileLogLevel();
    saveConsole = MockSaveConsoleLogLevel();
    opened = [];
    when(() => saveFile(any())).thenAnswer((_) async => const Right(unit));
    when(() => saveConsole(any())).thenAnswer((_) async => const Right(unit));
  });

  SettingsCubit build({AppLogger? log, FolderOpener? openFolder}) {
    final cubit = SettingsCubit(
      logger: log ?? logger,
      saveFileLogLevel: saveFile,
      saveConsoleLogLevel: saveConsole,
      openFolder: openFolder ?? (path) async => opened.add(path),
      version: '1.4.0+5',
    );
    addTearDown(cubit.close);
    return cubit;
  }

  group('levels', () {
    test('starts with what the log is using', () {
      logger
        ..fileLevel = LogThreshold.warning
        ..consoleLevel = LogThreshold.off
        ..hasConsole = true;

      final cubit = build();

      expect(cubit.state.fileLevel, LogThreshold.warning);
      expect(cubit.state.consoleLevel, LogThreshold.off);
      expect(cubit.state.fileStatus, written);
      expect(cubit.state.size, isNull);
      expect(cubit.state.isReadingSize, isFalse);
      expect(cubit.hasConsole, isTrue);
      expect(cubit.version, '1.4.0+5');
    });

    test('changes the log before it saves the picked file level', () {
      final cubit = build();
      final atSave = <LogThreshold>[];
      when(() => saveFile(any())).thenAnswer((_) async {
        atSave.add(logger.fileLevel);
        return const Right(unit);
      });

      cubit.selectFileLevel(LogThreshold.debug);

      expect(atSave, [LogThreshold.debug]);
      expect(cubit.state.fileLevel, LogThreshold.debug);
      verify(() => saveFile(LogThreshold.debug)).called(1);
      verifyNever(() => saveConsole(any()));
    });

    test('keeps the console level apart from the file level', () {
      final cubit = build()..selectConsoleLevel(LogThreshold.error);

      expect(logger.consoleLevel, LogThreshold.error);
      expect(logger.fileLevel, LogThreshold.info);
      expect(cubit.state.consoleLevel, LogThreshold.error);
      verify(() => saveConsole(LogThreshold.error)).called(1);
      verifyNever(() => saveFile(any()));
    });

    test('does nothing for the level already in use', () {
      build()
        ..selectFileLevel(LogThreshold.info)
        ..selectConsoleLevel(LogThreshold.info);

      verifyNever(() => saveFile(any()));
      verifyNever(() => saveConsole(any()));
      expect(logger.events, isEmpty);
    });

    test('keeps the new level and says nothing when saving fails', () async {
      when(
        () => saveFile(any()),
      ).thenAnswer((_) async => const Left(CacheFailure(message: 'no')));
      final cubit = build()..selectFileLevel(LogThreshold.off);
      await pumpEventQueue();

      expect(cubit.state.fileLevel, LogThreshold.off);
      expect(logger.fileLevel, LogThreshold.off);
      expect(logger.events.map((e) => e.message), [
        'State changed to SettingsState',
      ]);
    });
  });

  group('what it shows of the files', () {
    test('has no file name at Off, or when the log cannot be written', () {
      final cubit = build();
      expect(cubit.state.logFileName, 'a.log');

      cubit.selectFileLevel(LogThreshold.off);
      expect(cubit.state.logFileName, isNull);
      cubit.selectFileLevel(LogThreshold.error);
      expect(cubit.state.logFileName, 'a.log');

      logger.report(failed);
      expect(cubit.state.cannotWrite, isTrue);
      expect(cubit.state.logFileName, isNull);
    });

    test('measures the logs, saying so meanwhile', () async {
      final answer = Completer<int?>();
      logger.measure = () => answer.future;
      final cubit = build();

      final done = cubit.readLogSize();
      expect(cubit.state.isReadingSize, isTrue);
      expect(cubit.state.size, isNull);

      answer.complete(42);
      await done;
      expect(cubit.state.isReadingSize, isFalse);
      expect(cubit.state.size, 42);
    });

    test('does not measure when the log cannot be written', () async {
      logger.fileStatus = failed;

      await build().readLogSize();

      expect(logger.measurings, 0);
    });

    test('drops the answer of a measuring that a newer one replaced', () async {
      final answers = [Completer<int?>(), Completer<int?>()];
      logger.measure = () => answers[logger.measurings - 1].future;
      final cubit = build();

      final first = cubit.readLogSize();
      final second = cubit.readLogSize();
      answers[1].complete(2);
      answers[0].complete(1);
      await Future.wait([first, second]);

      expect(cubit.state.size, 2);
    });

    test('does not emit when the answer comes after it is closed', () async {
      final answer = Completer<int?>();
      logger.measure = () => answer.future;
      final cubit = build();
      final done = cubit.readLogSize();

      await cubit.close();
      answer.complete(1);

      await done;
    });

    test('measures again once the log can be written again, only then', () {
      build();

      logger.report(failed);
      expect(logger.measurings, 0);

      logger.report(written);
      expect(logger.measurings, 1);

      logger.report((fileName: 'b.log', cannotWrite: false));
      expect(logger.measurings, 1);
    });

    test('stops listening to the log when closed', () async {
      await build().close();

      expect(logger.statusChanges.hasListener, isFalse);
    });
  });

  group('the log folder', () {
    test(
      'opens the folder the log prepared, once for presses in a row',
      () async {
        final done = Completer<void>();
        final cubit = build(
          openFolder: (path) {
            opened.add(path);
            return done.future;
          },
        );

        final first = cubit.openLogFolder();
        final second = cubit.openLogFolder();
        await pumpEventQueue();
        expect(opened, [r'C:\logs']);

        done.complete();
        await Future.wait([first, second]);
        await cubit.openLogFolder();
        expect(opened, hasLength(2));
      },
    );

    test('opens nothing when the folder cannot be prepared', () async {
      logger.prepare = () async => null;

      await build().openLogFolder();

      expect(opened, isEmpty);
      expect(logger.events, isEmpty);
    });

    test('writes one warning, and changes nothing, when the folder cannot be '
        'opened', () async {
      const error = FormatException('no explorer');
      final cubit = build(openFolder: (_) async => throw error);
      final before = cubit.state;

      await cubit.openLogFolder();

      final event = logger.events.single;
      expect(event.level, LogLevel.warning);
      expect(event.message, 'Could not open the log folder');
      expect(event.error, error);
      expect(event.trace, isNotNull);
      expect(cubit.state, before);
    });
  });

  group('lines about the state, on the real log', () {
    const path = 'lib/features/settings/presentation/cubit/settings_cubit.dart';
    const stateLine = 'State changed to SettingsState';

    /// A started log and the cubit on it.
    Future<(AppLogger, FaultyFileSystem, TestClock, SettingsCubit)> open(
      WidgetTester tester, {
      LogThreshold level = LogThreshold.info,
    }) async {
      final disk = FaultyFileSystem(memoryDisk(), folder: logFolder);
      final clock = TestClock();
      final log = buildLogger(disk, clock)
        ..start((file: level, console: LogThreshold.info));
      await settle(tester);
      final cubit = build(log: log);
      await settle(tester);
      return (log, disk, clock, cubit);
    }

    /// The lines of all the log files, oldest first.
    List<String> lines(FaultyFileSystem disk) => [
      for (final name in logNames(disk)) ...logLines(disk, name),
    ];

    /// The message of each line but the first one of a file.
    List<String> messages(FaultyFileSystem disk) => [
      for (final line in lines(disk))
        if (!line.contains(' INFO App ')) withoutLocation(line).substring(36),
    ];

    int stateLines(FaultyFileSystem disk) =>
        lines(disk).where((line) => line.endsWith(stateLine)).length;

    /// Each state line must end with `INFO [<file>:<line> <method>]`.
    void expectFrom(String line, String method, String emitAfter) {
      expect(
        line,
        endsWith(
          'INFO [settings_cubit.dart:${lineOf(path, 'emit(', after: emitAfter)} '
          'SettingsCubit.$method] $stateLine',
        ),
      );
    }

    testWidgets('writes none when it is built', (tester) async {
      final (_, disk, _, _) = await open(tester);

      expect(messages(disk), isEmpty);
    });

    testWidgets('names the method that changed the state', (tester) async {
      final (_, disk, clock, cubit) = await open(tester);

      cubit.selectFileLevel(LogThreshold.debug);
      await settle(tester);
      expectFrom(lines(disk).last, 'selectFileLevel', 'void selectFileLevel(');

      cubit.selectConsoleLevel(LogThreshold.error);
      await settle(tester);
      expectFrom(
        lines(disk).last,
        'selectConsoleLevel',
        'void selectConsoleLevel(',
      );

      unawaited(cubit.readLogSize());
      await settle(tester);
      final read = lines(disk).where((l) => l.endsWith(stateLine)).toList();
      expectFrom(
        read[read.length - 2],
        'readLogSize',
        'Future<void> readLogSize(',
      );
      expect(read.last, contains('SettingsCubit.readLogSize]'));

      clock.now = startTime.add(const Duration(days: 1));
      final log = lines(disk).length;
      cubit.selectConsoleLevel(LogThreshold.info);
      await settle(tester);
      expect(lines(disk).length, greaterThan(log));
      expectFrom(lines(disk).last, '_onFileStatus', 'void _onFileStatus(');
    });

    testWidgets('adds one line for the new file of a new day', (tester) async {
      final (log, disk, clock, _) = await open(tester);

      clock.now = startTime.add(const Duration(days: 1));
      log.log(LogLevel.info, 'next day');
      await settle(tester);
      await settle(tester);

      expect(messages(disk), ['next day', stateLine]);
    });

    for (final fault in [DiskFault.writeFails, DiskFault.hangs]) {
      testWidgets('does not feed itself while the disk ${fault.name}, and adds '
          'three lines when it is back', (tester) async {
        final (log, disk, _, cubit) = await open(tester);
        disk.fault = fault;

        log.log(LogLevel.info, 'lost for now');
        await settle(tester);
        await tester.pump(const Duration(minutes: 2));
        await settle(tester);
        expect(cubit.state.cannotWrite, isTrue);

        disk
          ..fault = DiskFault.none
          ..releaseHung();
        await settle(tester);
        log.log(LogLevel.info, 'back');
        await settle(tester);
        await settle(tester);
        final count = stateLines(disk);
        await tester.pump(const Duration(minutes: 2));
        await settle(tester);

        expect(cubit.state.cannotWrite, isFalse);
        expect(stateLines(disk), count);
        // Broken, back, and the two of measuring again.
        expect(count, 4);
        expect(messages(disk).where((m) => m == 'lost for now'), hasLength(1));
      });
    }

    testWidgets('keeps the change line before the state line', (tester) async {
      final (_, disk, _, cubit) = await open(tester);

      cubit.selectFileLevel(LogThreshold.debug);
      await settle(tester);

      expect(messages(disk), [
        'Log level changed from Info to Debug',
        stateLine,
      ]);
    });

    testWidgets('leaves the change line last on the way to Off', (
      tester,
    ) async {
      final (_, disk, _, cubit) = await open(tester);

      cubit.selectFileLevel(LogThreshold.off);
      await settle(tester);

      expect(messages(disk), ['Log level changed from Info to Off']);
    });

    testWidgets('writes the change line before any state line on the way from '
        'Off', (tester) async {
      final (_, disk, _, cubit) = await open(tester, level: LogThreshold.off);

      cubit.selectFileLevel(LogThreshold.info);
      await settle(tester);

      expect(messages(disk).first, 'Log level changed from Off to Info');
      expect(messages(disk).skip(1), everyElement(stateLine));
    });

    testWidgets('writes only the change line on the way to Error', (
      tester,
    ) async {
      final (_, disk, _, cubit) = await open(tester, level: LogThreshold.off);

      cubit.selectFileLevel(LogThreshold.error);
      await settle(tester);

      expect(messages(disk), ['Log level changed from Off to Error']);
    });
  });
}
