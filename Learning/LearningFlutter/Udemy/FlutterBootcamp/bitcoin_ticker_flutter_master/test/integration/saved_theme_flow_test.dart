import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:bitcoin_ticker/core/usecase/usecase.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/get_log_levels.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/get_theme_choice.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/save_console_log_level.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/save_file_log_level.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/save_theme_choice.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart' show FileSystem;
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fixture_reader.dart';
import '../helpers/currency_panel.dart';
import '../helpers/faulty_file_system.dart';
import '../helpers/price_card.dart';

/// The saving and reading half of "remember the choice" of F14: real DI graph
/// from `init()`, only `http.Client`, `FileSystem` and `Clock` are replaced.
/// Nothing on screen shows the theme yet, so the choice goes through the two
/// use cases. One [MemoryFileSystem] lives for the whole test, so reopening
/// the app is `sl.reset()`, `init()` and a new `createApp()` on the same disk.
void main() {
  final localAppData = Platform.environment['LOCALAPPDATA']!;
  final appFolder = '$localAppData\\bitcoin_ticker';
  final storeFile = '$appFolder\\local_store.json';

  late MemoryFileSystem disk;
  late FaultyFileSystem faulty;
  late bool offline;

  String body(String currency) => switch (currency) {
    'usd' => fixture('coin_rates_usd.json'),
    _ =>
      '{"bitcoin":{"$currency":43210.75},"ethereum":{"$currency":1350.5},'
          '"litecoin":{"$currency":36.25}}',
  };

  Future<void> bootApp() async {
    await init();
    await sl.unregister<FileSystem>();
    sl.registerLazySingleton<FileSystem>(() => faulty);
    await sl.unregister<Clock>();
    sl.registerLazySingleton<Clock>(
      () =>
          () => DateTime(2026, 12, 29, 9, 30),
    );
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient((request) async {
        if (offline) throw http.ClientException('Failed host lookup');
        final currency = request.url.queryParameters['vs_currencies']!;
        return http.Response(body(currency), 200);
      }),
    );
  }

  setUp(() async {
    disk = MemoryFileSystem(style: FileSystemStyle.windows);
    faulty = FaultyFileSystem(disk, folder: storeFile);
    offline = false;
    await bootApp();
  });

  tearDown(() => sl.reset());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  /// Waits for [future] while the test clock runs.
  Future<T> run<T>(WidgetTester tester, Future<T> future) async {
    var done = false;
    Object? thrown;
    late T value;
    unawaited(
      future.then(
        (result) {
          value = result;
          done = true;
        },
        onError: (Object error) {
          thrown = error;
          done = true;
        },
      ),
    );
    await settle(tester);
    expect(done, isTrue, reason: 'the operation never finished');
    expect(thrown, isNull, reason: 'the operation threw');
    return value;
  }

  Future<void> openApp(WidgetTester tester) async {
    final app = await run(tester, createApp());
    await tester.pumpWidget(app);
    await settle(tester);
  }

  /// Closes the app and opens it again on the same disk.
  Future<void> reopenApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
    await sl.reset();
    await bootApp();
    await openApp(tester);
  }

  /// Saves [choice] and tells whether the save succeeded.
  Future<bool> saveTheme(WidgetTester tester, ThemeChoice choice) async {
    final result = await run(tester, sl<SaveThemeChoice>()(choice));
    return result.isRight();
  }

  /// The theme the app has to use. `GetThemeChoice` never returns `Left`, not
  /// even when the file cannot be read, so a failure here fails the test.
  Future<ThemeChoice> readTheme(WidgetTester tester) async {
    final result = await run(tester, sl<GetThemeChoice>()(const NoParams()));
    return result.getOrElse((failure) => fail('theme: ${failure.message}'));
  }

  Future<(LogThreshold, LogThreshold)> readLevels(WidgetTester tester) async {
    final result = await run(tester, sl<GetLogLevels>()(const NoParams()));
    final levels = result.getOrElse(
      (failure) => fail('levels: ${failure.message}'),
    );
    return (levels.file, levels.console);
  }

  void writeStore(String content) {
    disk.file(storeFile)
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
  }

  Map<String, Object?> store() =>
      jsonDecode(disk.file(storeFile).readAsStringSync())
          as Map<String, Object?>;

  const savedRates = {
    'SGD': {
      'loaded_at': '2026-12-27T03:00:00.000Z',
      'prices': {'BTC': 41000.5, 'ETH': 1300.5, 'LTC': 33.5},
    },
  };

  /// The file as 1.3.0 wrote it: the currency and the prices, nothing else.
  final file130 = jsonEncode({'selected_currency': 'SGD', 'rates': savedRates});

  void expectSavedSgdPrices() {
    expect(
      find.descendant(of: currencyButton, matching: find.text('SGD')),
      findsOneWidget,
    );
    expect(priceCard('BTC', '41,000.50', 'SGD'), findsOneWidget);
    expect(priceCard('ETH', '1,300.50', 'SGD'), findsOneWidget);
    expect(priceCard('LTC', '33.50', 'SGD'), findsOneWidget);
  }

  group('F14 saved theme choice is read back', () {
    for (final choice in ThemeChoice.values) {
      testWidgets('reads ${choice.name} after the app is reopened', (
        tester,
      ) async {
        await openApp(tester);
        // Start from another choice, so that reading the default back cannot
        // pass for System.
        final other = choice == ThemeChoice.dark
            ? ThemeChoice.light
            : ThemeChoice.dark;
        expect(await saveTheme(tester, other), isTrue);
        expect(await saveTheme(tester, choice), isTrue);

        await reopenApp(tester);

        expect(await readTheme(tester), choice);
        expect(store()['theme'], choice.name);
      });
    }

    testWidgets('reads the new choice without reopening the app', (
      tester,
    ) async {
      await openApp(tester);
      expect(await readTheme(tester), ThemeChoice.system);

      await saveTheme(tester, ThemeChoice.light);

      expect(await readTheme(tester), ThemeChoice.light);
    });

    testWidgets('keeps the last of several saves made without waiting', (
      tester,
    ) async {
      await openApp(tester);
      final save = sl<SaveThemeChoice>();

      await run(
        tester,
        Future.wait([
          save(ThemeChoice.light),
          save(ThemeChoice.system),
          save(ThemeChoice.dark),
        ]),
      );
      await reopenApp(tester);

      expect(await readTheme(tester), ThemeChoice.dark);
    });
  });

  group('F14 theme falls back to System', () {
    testWidgets('when nothing was ever saved', (tester) async {
      await openApp(tester);

      expect(defaultThemeChoice, ThemeChoice.system);
      expect(await readTheme(tester), ThemeChoice.system);
    });

    testWidgets('after upgrading from 1.3.0', (tester) async {
      writeStore(file130);
      offline = true;
      await openApp(tester);

      expect(await readTheme(tester), ThemeChoice.system);
    });

    const unusable = {
      'an unknown word': '"blue"',
      'a capitalised name': '"Dark"',
      'an upper case name': '"LIGHT"',
      'an empty string': '""',
      'a name with spaces': '" dark "',
      'a number': '2',
      'a boolean': 'true',
      'null': 'null',
      'a list': '["dark"]',
      'an object': '{"mode":"dark"}',
    };

    for (final MapEntry(key: description, value: json) in unusable.entries) {
      testWidgets('when the saved theme is $description', (tester) async {
        writeStore('{"selected_currency":"SGD","theme":$json}');
        await openApp(tester);

        expect(await readTheme(tester), ThemeChoice.system);
        // The bad value spoils nothing else.
        expect(
          find.descendant(of: currencyButton, matching: find.text('SGD')),
          findsOneWidget,
        );
        expect(find.byType(ErrorNotice), findsNothing);
      });
    }

    const damaged = {
      'is not JSON': 'dark',
      'is truncated': '{"theme":"dark"',
      'is empty': '',
      'holds a list': '["dark"]',
    };

    for (final MapEntry(key: description, value: content) in damaged.entries) {
      testWidgets('when the saved file $description', (tester) async {
        writeStore(content);
        // Offline, so that no saved price rewrites the file before it is read.
        offline = true;
        await openApp(tester);

        expect(await readTheme(tester), ThemeChoice.system);
        expect(disk.file(storeFile).readAsStringSync(), content);
      });
    }

    testWidgets('when a file stands where the settings folder should be', (
      tester,
    ) async {
      // The saved file then counts as absent: nothing is saved yet.
      disk.file(appFolder).createSync(recursive: true);
      await openApp(tester);

      expect(await readTheme(tester), ThemeChoice.system);
      expect(find.byType(ErrorNotice), findsNothing);
    });

    testWidgets('until a new save repairs a damaged file', (tester) async {
      writeStore('not json at all');
      // Offline, so that the theme is the first thing to rewrite the file.
      offline = true;
      await openApp(tester);

      expect(await saveTheme(tester, ThemeChoice.dark), isTrue);
      await reopenApp(tester);

      expect(await readTheme(tester), ThemeChoice.dark);
    });
  });

  group('F14 failed save of the theme', () {
    testWidgets('reports a failure without throwing and shows no error', (
      tester,
    ) async {
      await openApp(tester);
      faulty.fault = DiskFault.writeFails;

      expect(await saveTheme(tester, ThemeChoice.dark), isFalse);

      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorNotice), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(Dialog), findsNothing);
      expect(priceCard('BTC', '46,942.50', 'USD'), findsOneWidget);
    });

    testWidgets('leaves the earlier choice for the next start', (tester) async {
      await openApp(tester);
      await saveTheme(tester, ThemeChoice.light);
      faulty.fault = DiskFault.writeFails;
      await saveTheme(tester, ThemeChoice.dark);

      faulty.fault = DiskFault.none;
      await reopenApp(tester);

      expect(await readTheme(tester), ThemeChoice.light);
    });

    testWidgets('does not stop a later save once the disk works again', (
      tester,
    ) async {
      await openApp(tester);
      faulty.fault = DiskFault.writeFails;
      expect(await saveTheme(tester, ThemeChoice.light), isFalse);

      faulty.fault = DiskFault.none;
      expect(await saveTheme(tester, ThemeChoice.dark), isTrue);
      await reopenApp(tester);

      expect(await readTheme(tester), ThemeChoice.dark);
    });
  });

  group('F14 saving the theme keeps the other saved data', () {
    testWidgets('a 1.3.0 file still gives its currency and prices, before and '
        'after a theme is saved', (tester) async {
      writeStore(file130);
      offline = true;
      await openApp(tester);
      expectSavedSgdPrices();

      expect(await saveTheme(tester, ThemeChoice.dark), isTrue);

      expect(store(), {
        'selected_currency': 'SGD',
        'rates': savedRates,
        'theme': 'dark',
      });
      await reopenApp(tester);
      expectSavedSgdPrices();
      expect(await readTheme(tester), ThemeChoice.dark);
    });

    testWidgets('keeps both log levels', (tester) async {
      writeStore(file130);
      offline = true;
      await openApp(tester);
      await run(tester, sl<SaveFileLogLevel>()(LogThreshold.error));
      await run(tester, sl<SaveConsoleLogLevel>()(LogThreshold.debug));

      await saveTheme(tester, ThemeChoice.light);
      await reopenApp(tester);

      expect(await readLevels(tester), (
        LogThreshold.error,
        LogThreshold.debug,
      ));
      expect(await readTheme(tester), ThemeChoice.light);
      expectSavedSgdPrices();
    });

    testWidgets('is kept when a log level is saved afterwards', (tester) async {
      await openApp(tester);
      await saveTheme(tester, ThemeChoice.dark);

      await run(tester, sl<SaveFileLogLevel>()(LogThreshold.warning));
      expect(await readTheme(tester), ThemeChoice.dark);
      await run(tester, sl<SaveConsoleLogLevel>()(LogThreshold.off));
      await reopenApp(tester);

      expect(await readTheme(tester), ThemeChoice.dark);
      expect(await readLevels(tester), (
        LogThreshold.warning,
        LogThreshold.off,
      ));
    });

    testWidgets('is kept when another currency is picked and its prices are '
        'saved', (tester) async {
      await openApp(tester);
      await saveTheme(tester, ThemeChoice.light);

      await pickCurrency(tester, 'SGD');
      await settle(tester);
      expect(priceCard('BTC', '43,210.75', 'SGD'), findsOneWidget);
      offline = true;
      await reopenApp(tester);

      expect(await readTheme(tester), ThemeChoice.light);
      expect(priceCard('BTC', '43,210.75', 'SGD'), findsOneWidget);
    });

    testWidgets('survives being saved at the same moment as the log levels', (
      tester,
    ) async {
      writeStore(file130);
      offline = true;
      await openApp(tester);

      await run(
        tester,
        Future.wait<Object?>([
          sl<SaveFileLogLevel>()(LogThreshold.error),
          sl<SaveThemeChoice>()(ThemeChoice.dark),
          sl<SaveConsoleLogLevel>()(LogThreshold.warning),
        ]),
      );
      await reopenApp(tester);

      expect(await readTheme(tester), ThemeChoice.dark);
      expect(await readLevels(tester), (
        LogThreshold.error,
        LogThreshold.warning,
      ));
      expectSavedSgdPrices();
    });

    testWidgets('keeps the currency and prices when the theme is saved right '
        'after a pick', (tester) async {
      await openApp(tester);

      await pickCurrency(tester, 'SGD');
      await run(tester, sl<SaveThemeChoice>()(ThemeChoice.dark));
      offline = true;
      await reopenApp(tester);

      expect(await readTheme(tester), ThemeChoice.dark);
      expect(priceCard('BTC', '43,210.75', 'SGD'), findsOneWidget);
    });
  });
}
