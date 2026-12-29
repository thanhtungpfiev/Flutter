import 'dart:convert';

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/storage/local_store.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_local_data_source.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rate_model.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rates_snapshot_model.dart';
import 'package:bitcoin_ticker/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_app_logger.dart';

void main() {
  const localAppData = r'C:\Users\u\AppData\Local';
  const storePath = '$localAppData\\bitcoin_ticker\\local_store.json';

  late MemoryFileSystem fileSystem;
  late FakeAppLogger logger;

  LocalStore store() => LocalStore(
    fileSystem: fileSystem,
    localAppDataPath: localAppData,
    logger: logger,
  );

  /// A value of the wrong kind counts as not saved: it is no failure.
  void expectNothingAboveDebug() => expect(
    logger.events.where((event) => event.level != LogLevel.debug),
    isEmpty,
  );

  SettingsLocalDataSourceImpl dataSource() =>
      SettingsLocalDataSourceImpl(store());

  void writeStore(String content) => fileSystem.file(storePath)
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  Object? savedJson() =>
      jsonDecode(fileSystem.file(storePath).readAsStringSync());

  setUp(() {
    fileSystem = MemoryFileSystem(style: FileSystemStyle.windows);
    logger = FakeAppLogger();
  });

  group('F6 selected currency', () {
    test('returns the currency it saved', () async {
      await dataSource().saveSelectedCurrency('GBP');

      expect(await dataSource().getSelectedCurrency(), 'GBP');
    });

    test('returns null when no currency is saved', () async {
      expect(await dataSource().getSelectedCurrency(), isNull);
    });

    test('returns null when the saved value is not a string', () async {
      writeStore('{"selected_currency": 42}');

      expect(await dataSource().getSelectedCurrency(), isNull);
      expectNothingAboveDebug();
    });

    test('reads the currency of a save that is still running', () async {
      final local = dataSource();

      final save = local.saveSelectedCurrency('GBP');
      final read = local.getSelectedCurrency();

      expect(await read, 'GBP');
      await save;
    });
  });

  group('F16 log levels', () {
    test('returns no level when none is saved', () async {
      expect(await dataSource().getLogLevels(), (file: null, console: null));
    });

    for (final level in LogThreshold.values) {
      test('reads back each level: ${level.name}', () async {
        await dataSource().saveFileLogLevel(level);

        expect(await dataSource().getLogLevels(), (file: level, console: null));

        await dataSource().saveConsoleLogLevel(level);

        expect(await dataSource().getLogLevels(), (
          file: level,
          console: level,
        ));
        expect(savedJson(), {
          'log_level': level.name,
          'console_log_level': level.name,
        });
      });
    }

    for (final value in ['"verbose"', '42', 'null', '"DEBUG"']) {
      test(
        'a strange value is no level and leaves the other: $value',
        () async {
          writeStore('{"log_level": $value, "console_log_level": "error"}');

          expect(await dataSource().getLogLevels(), (
            file: null,
            console: LogThreshold.error,
          ));

          writeStore('{"log_level": "debug", "console_log_level": $value}');

          expect(await dataSource().getLogLevels(), (
            file: LogThreshold.debug,
            console: null,
          ));
          expectNothingAboveDebug();
        },
      );
    }
  });

  group('F14 theme', () {
    test('returns no choice when none is saved', () async {
      expect(await dataSource().getThemeChoice(), isNull);
    });

    for (final choice in ThemeChoice.values) {
      test('reads back each choice: ${choice.name}', () async {
        await dataSource().saveThemeChoice(choice);

        expect(await dataSource().getThemeChoice(), choice);
        expect(savedJson(), {'theme': choice.name});
      });
    }

    for (final value in ['"sepia"', '"Dark"', '42', 'null', '["dark"]']) {
      test(
        'a strange value is no choice and leaves the other keys: $value',
        () async {
          writeStore(
            '{"theme": $value, "selected_currency": "GBP", '
            '"log_level": "error"}',
          );

          expect(await dataSource().getThemeChoice(), isNull);
          expect(await dataSource().getSelectedCurrency(), 'GBP');
          expect(await dataSource().getLogLevels(), (
            file: LogThreshold.error,
            console: null,
          ));
          expectNothingAboveDebug();
        },
      );
    }
  });

  final usd = CoinRatesSnapshotModel(
    rates: const [CoinRateModel(crypto: 'BTC', currency: 'USD', rate: 46942.5)],
    loadedAt: DateTime.utc(2026, 12, 24, 7, 5),
  );

  Future<CoinRatesSnapshotModel?> savedRates(CoinRateLocalDataSource local) =>
      local.getSavedRates(cryptos: ['BTC'], currency: 'USD');

  // Every order in which five saves can be made.
  List<List<int>> orders(List<int> left) => left.isEmpty
      ? [[]]
      : [
          for (final first in left)
            for (final rest in orders([...left]..remove(first)))
              [first, ...rest],
        ];

  test('keeps currency, prices, both levels and the theme when all are saved '
      'at once', () async {
    for (final order in orders([0, 1, 2, 3, 4])) {
      fileSystem = MemoryFileSystem(style: FileSystemStyle.windows);
      final shared = store();
      final settings = SettingsLocalDataSourceImpl(shared);
      final rates = CoinRateLocalDataSourceImpl(shared);
      final saves = [
        () => settings.saveSelectedCurrency('GBP'),
        () => rates.saveRates(usd, currency: 'USD'),
        () => settings.saveFileLogLevel(LogThreshold.debug),
        () => settings.saveConsoleLogLevel(LogThreshold.off),
        () => settings.saveThemeChoice(ThemeChoice.light),
      ];

      await Future.wait([for (final index in order) saves[index]()]);

      expect(await settings.getSelectedCurrency(), 'GBP', reason: '$order');
      expect(await savedRates(rates), usd, reason: '$order');
      expect(await settings.getLogLevels(), (
        file: LogThreshold.debug,
        console: LogThreshold.off,
      ), reason: '$order');
      expect(
        await settings.getThemeChoice(),
        ThemeChoice.light,
        reason: '$order',
      );
    }
  });

  test(
    'reads the file written by 1.3.0 and keeps it when a level is saved',
    () async {
      const written =
          '{"selected_currency":"GBP","rates":{"USD":{"loaded_at":'
          '"2026-12-24T07:05:00.000Z","prices":{"BTC":46942.5}}}}';
      writeStore(written);

      expect(await dataSource().getSelectedCurrency(), 'GBP');
      expect(await dataSource().getLogLevels(), (file: null, console: null));
      expect(await savedRates(CoinRateLocalDataSourceImpl(store())), usd);

      await dataSource().saveFileLogLevel(LogThreshold.warning);

      expect(savedJson(), {
        ...jsonDecode(written) as Map<String, dynamic>,
        'log_level': 'warning',
      });
    },
  );

  test(
    'reads the file written by 1.3.0 and keeps it when the theme is saved',
    () async {
      const written =
          '{"selected_currency":"GBP","rates":{"USD":{"loaded_at":'
          '"2026-12-24T07:05:00.000Z","prices":{"BTC":46942.5}}}}';
      writeStore(written);

      expect(await dataSource().getThemeChoice(), isNull);
      expect(await dataSource().getSelectedCurrency(), 'GBP');
      expect(await savedRates(CoinRateLocalDataSourceImpl(store())), usd);

      await dataSource().saveThemeChoice(ThemeChoice.dark);

      expect(savedJson(), {
        ...jsonDecode(written) as Map<String, dynamic>,
        'theme': 'dark',
      });
      expect(await dataSource().getSelectedCurrency(), 'GBP');
      expect(await savedRates(CoinRateLocalDataSourceImpl(store())), usd);
    },
  );
}
