import 'package:bitcoin_ticker/core/logging/uncaught_errors.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/faulty_file_system.dart';
import '../../helpers/log_disk.dart';

void main() {
  const first = '2026-12-28_140532.log';

  /// Runs [body] and puts both global handlers back before the test ends, as
  /// the test framework requires.
  Future<void> withHandlers(Future<void> Function() body) async {
    final framework = FlutterError.onError;
    final platform = PlatformDispatcher.instance.onError;
    try {
      await body();
    } finally {
      FlutterError.onError = framework;
      PlatformDispatcher.instance.onError = platform;
    }
  }

  group('F15 errors nobody caught', () {
    testWidgets('logs a framework error once and still calls the previous '
        'handler once', (tester) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock())..start();
      final passedOn = <FlutterErrorDetails>[];

      await withHandlers(() async {
        FlutterError.onError = passedOn.add;
        logUncaughtErrors(logger);
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: StateError('broken build'),
            stack: StackTrace.fromString('#0 build'),
          ),
        );
        await settle(tester);
      });

      expect(passedOn, hasLength(1));
      expect(logLines(disk, first).skip(1), [
        endsWith('ERROR Uncaught error: StateError: Bad state: broken build'),
        '#0 build',
      ]);
    });

    testWidgets('logs an asynchronous error once and still calls the previous '
        'handler once', (tester) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock())..start();
      final passedOn = <Object>[];

      await withHandlers(() async {
        PlatformDispatcher.instance.onError = (error, stack) {
          passedOn.add(error);
          return true;
        };
        logUncaughtErrors(logger);
        PlatformDispatcher.instance.onError!(
          const FormatException('bad'),
          StackTrace.fromString('#0 later'),
        );
        await settle(tester);
      });

      expect(passedOn, hasLength(1));
      expect(logLines(disk, first).skip(1), [
        endsWith('ERROR Uncaught error: FormatException: FormatException: bad'),
        '#0 later',
      ]);
    });

    for (final previous in [true, false, null]) {
      testWidgets('returns what the previous handler returned, false without '
          'one: $previous', (tester) async {
        final logger = buildLogger(memoryDisk(), TestClock())..start();
        late bool handled;

        await withHandlers(() async {
          PlatformDispatcher.instance.onError = previous == null
              ? null
              : (_, _) => previous;
          logUncaughtErrors(logger);
          handled = PlatformDispatcher.instance.onError!(
            'error',
            StackTrace.empty,
          );
          await settle(tester);
        });

        expect(handled, previous ?? false);
      });
    }

    testWidgets('a failing disk raises no further error', (tester) async {
      final disk = FaultyFileSystem(memoryDisk(), folder: logFolder)
        ..fault = DiskFault.writeFails;
      final logger = buildLogger(disk, TestClock())..start();
      final passedOn = <Object>[];

      await withHandlers(() async {
        PlatformDispatcher.instance.onError = (error, stack) {
          passedOn.add(error);
          return false;
        };
        FlutterError.onError = (details) => passedOn.add(details.exception);
        logUncaughtErrors(logger);
        PlatformDispatcher.instance.onError!('only one', StackTrace.empty);
        await settle(tester);
      });

      expect(passedOn, ['only one']);
      expect(tester.takeException(), isNull);
    });
  });

  group('F16 errors nobody caught', () {
    for (final level in LogThreshold.values) {
      testWidgets('leaves an uncaught error to the previous handler, once, at '
          'every level: ${level.name}', (tester) async {
        final disk = memoryDisk();
        final printed = <String>[];
        final logger = buildLogger(disk, TestClock(), console: printed.add)
          ..start((file: level, console: level));
        printed.clear();
        final passedOn = <Object>[];

        await withHandlers(() async {
          FlutterError.onError = (details) => passedOn.add(details.exception);
          PlatformDispatcher.instance.onError = (error, stack) {
            passedOn.add(error);
            return false;
          };
          logUncaughtErrors(logger);
          FlutterError.reportError(
            const FlutterErrorDetails(exception: 'build'),
          );
          PlatformDispatcher.instance.onError!('later', StackTrace.empty);
          await settle(tester);
        });

        expect(passedOn, ['build', 'later']);
        // Flutter prints it; the logger must not print it a second time.
        expect(printed, isEmpty);
        final written = logNames(disk).isEmpty ? '' : readLog(disk, first);
        expect(
          'ERROR Uncaught error'.allMatches(written),
          hasLength(level == LogThreshold.off ? 0 : 2),
        );
      });
    }

    testWidgets(
      'hands nothing on and reports the error as handled in release',
      (tester) async {
        final disk = memoryDisk();
        final logger = buildLogger(disk, TestClock())..start();
        final passedOn = <Object>[];
        late bool handled;

        await withHandlers(() async {
          FlutterError.onError = (details) => passedOn.add(details.exception);
          PlatformDispatcher.instance.onError = (error, stack) {
            passedOn.add(error);
            return false;
          };
          logUncaughtErrors(logger, printsToConsole: false);
          FlutterError.reportError(
            const FlutterErrorDetails(exception: 'build'),
          );
          handled = PlatformDispatcher.instance.onError!(
            'later',
            StackTrace.empty,
          );
          await settle(tester);
        });

        expect(passedOn, isEmpty);
        expect(handled, isTrue);
        expect(
          'ERROR Uncaught error'.allMatches(readLog(disk, first)),
          hasLength(2),
        );
      },
    );
  });
}
