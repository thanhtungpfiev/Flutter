import 'dart:async';
import 'dart:io' show Platform;
import 'dart:io' as io;

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/pages/price_screen.dart';
import 'package:bitcoin_ticker/features/settings/domain/repositories/settings_repository.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart' show Right;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/faulty_file_system.dart';
import 'helpers/log_disk.dart';
import 'helpers/settings_panel.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  // `main()` cannot run in a test: both error handlers are global and it opens
  // the real disk. So its source is read, as windows_runner_test.dart does.
  test('main prints to the console in a debug run only', () {
    final source = io.File('lib/main.dart').readAsStringSync();
    final main = source.substring(
      source.indexOf('Future<void> main()'),
      source.indexOf('runApp('),
    );

    expect(
      main,
      contains(
        'await init(console: kDebugMode ? debugPrintSynchronously : null);',
      ),
    );
    expect(
      main,
      contains(
        'logUncaughtErrors(sl<AppLogger>(), printsToConsole: kDebugMode);',
      ),
    );
    expect('kDebugMode'.allMatches(source), hasLength(2));
  });

  group('F16 createApp', () {
    late MemoryFileSystem disk;

    final root = Platform.environment['LOCALAPPDATA']!;

    Future<void> build(FileSystem fileSystem) async {
      await init();
      await sl.unregister<FileSystem>();
      sl.registerLazySingleton<FileSystem>(() => fileSystem);
    }

    String log() => [
      for (final file
          in disk
              .directory(disk.path.join(root, 'bitcoin_ticker', 'logs'))
              .listSync()
              .whereType<File>())
        withoutLocation(file.readAsStringSync()),
    ].join();

    setUp(() => disk = MemoryFileSystem(style: FileSystemStyle.windows));
    tearDown(() => sl.reset());

    testWidgets(
      'starts the log and rethrows when reading the settings throws',
      (tester) async {
        await build(disk);
        final repository = MockSettingsRepository();
        final error = StateError('broken settings');
        when(repository.getLogLevels).thenAnswer((_) async => throw error);
        when(
          repository.getSelectedCurrency,
        ).thenAnswer((_) async => const Right(null));
        await sl.unregister<SettingsRepository>();
        sl.registerLazySingleton<SettingsRepository>(() => repository);
        Object? thrown;

        unawaited(
          createApp().then<void>((_) {}, onError: (Object e) => thrown = e),
        );
        await settle(tester);

        expect(thrown, same(error));
        sl<AppLogger>().logUncaught(error, null);
        await settle(tester);
        expect(log(), contains('INFO App $appVersion started'));
        expect(log(), contains('ERROR Uncaught error: StateError'));
      },
    );

    testWidgets('opens with the defaults after 5 seconds when the store hangs, '
        'keeps the saved choice, and logs it once', (tester) async {
      final storePath = disk.path.join(
        root,
        'bitcoin_ticker',
        'local_store.json',
      );
      const saved = '{"selected_currency":"GBP","log_level":"debug"}';
      disk.file(storePath)
        ..createSync(recursive: true)
        ..writeAsStringSync(saved);
      final faulty = FaultyFileSystem(disk, folder: storePath)
        ..fault = DiskFault.hangs;
      await build(faulty);
      MyApp? app;

      unawaited(createApp().then((value) => app = value));
      await tester.pump(const Duration(milliseconds: 4900));
      expect(app, isNull);
      await tester.pump(const Duration(milliseconds: 200));
      await settle(tester);

      expect(app?.startCurrency, defaultCurrency);
      expect(disk.file(storePath).readAsStringSync(), saved);
      expect(
        'WARNING Could not read local_store.json: TimeoutException'.allMatches(
          log(),
        ),
        hasLength(1),
      );
      faulty
        ..fault = DiskFault.none
        ..releaseHung();
      await settle(tester);
    });
  });

  testWidgets('F14 opens dark when Windows is light and the saved theme is '
      'light', (tester) async {
    final disk = MemoryFileSystem(style: FileSystemStyle.windows);
    disk.file(
        disk.path.join(
          Platform.environment['LOCALAPPDATA']!,
          'bitcoin_ticker',
          'local_store.json',
        ),
      )
      ..createSync(recursive: true)
      ..writeAsStringSync('{"theme":"light"}');
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await init();
    await sl.unregister<FileSystem>();
    await sl.unregister<http.Client>();
    sl
      ..registerLazySingleton<FileSystem>(() => disk)
      ..registerLazySingleton<http.Client>(
        () => MockClient((_) async => http.Response('', 500)),
      );
    addTearDown(sl.reset);
    MyApp? app;
    unawaited(createApp().then((value) => app = value));
    await settle(tester);
    await tester.pumpWidget(app!);
    await settle(tester);

    expect(
      Theme.of(tester.element(find.byType(PriceScreen))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('F16 Ctrl+Shift+L without a console leaves no trace in the log', (
    tester,
  ) async {
    final disk = MemoryFileSystem(style: FileSystemStyle.windows);
    var now = DateTime(2026, 12, 29, 10);
    await init();
    await sl.unregister<FileSystem>();
    await sl.unregister<Clock>();
    await sl.unregister<http.Client>();
    sl
      ..registerLazySingleton<FileSystem>(() => disk)
      ..registerLazySingleton<Clock>(
        () =>
            () => now,
      )
      ..registerLazySingleton<http.Client>(
        () => MockClient((_) async => http.Response('', 500)),
      );
    addTearDown(sl.reset);
    MyApp? app;
    unawaited(createApp().then((value) => app = value));
    await settle(tester);
    await tester.pumpWidget(app!);
    await settle(tester);

    await pressConsoleShortcut(tester);
    await settle(tester);
    // A new day: the next lines go to a new file, which changes what the log
    // says about its writing.
    now = now.add(const Duration(days: 1));
    await tester.tap(find.widgetWithIcon(IconButton, Icons.refresh));
    await settle(tester);
    await settle(tester);

    final files = disk
        .directory(
          disk.path.join(
            Platform.environment['LOCALAPPDATA']!,
            'bitcoin_ticker',
            'logs',
          ),
        )
        .listSync()
        .whereType<File>()
        .toList();
    final log = [for (final file in files) file.readAsStringSync()].join();
    expect(files, hasLength(2));
    expect(log, contains('State changed to CoinRatesError'));
    expect(log, isNot(contains('State changed to SettingsState')));
  });

  test('main sends uncaught errors to the log before the app runs', () {
    final source = io.File('lib/main.dart').readAsStringSync();
    int at(String statement) {
      final match = RegExp(
        '^  ${RegExp.escape(statement)}',
        multiLine: true,
      ).firstMatch(source);
      expect(match, isNotNull, reason: 'main() has no `$statement`');
      return match!.start;
    }

    final init = at('await init(');
    final logging = at('logUncaughtErrors(');
    final run = at('runApp(');

    expect(logging, inExclusiveRange(init, run));
  });
}
