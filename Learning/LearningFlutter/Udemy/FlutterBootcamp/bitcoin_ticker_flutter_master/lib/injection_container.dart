import 'dart:io' show Platform;

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_local_data_source.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_remote_data_source.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/repositories/coin_rate_repository_impl.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/repositories/coin_rate_repository.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_coin_rates.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_saved_coin_rates.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_selected_currency.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/save_selected_currency.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:flutter/services.dart' show appBuildName, appBuildNumber;
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

final sl = GetIt.instance;

/// The `version` of pubspec.yaml, which the build tool copies into the two
/// constants of Flutter.
const String appVersion = appBuildName == null
    ? 'unknown'
    : '$appBuildName'
          '${appBuildNumber == null ? '' : '+$appBuildNumber'}';

Future<void> init() async {
  // external: lazy, so tests can replace them before their first use.
  sl
    ..registerLazySingleton<http.Client>(http.Client.new)
    ..registerLazySingleton<FileSystem>(() => const LocalFileSystem())
    ..registerLazySingleton<Clock>(() => DateTime.now);
  _initLogging();
  _initCoinRates();
}

void _initLogging() {
  // A singleton: it owns the queue and the file of this run. Lazy, so that
  // tests can replace the disk and the clock first.
  sl.registerLazySingleton<AppLogger>(() {
    final variable = Platform.environment['LOCALAPPDATA'];
    final root = variable == null || variable.isEmpty ? null : variable;
    return AppLogger(
      fileSystem: sl(),
      folderPath: root == null
          ? null
          : sl<FileSystem>().path.join(root, 'bitcoin_ticker', 'logs'),
      localAppDataPath: root,
      appVersion: appVersion,
      now: sl(),
    );
  });
}

void _initCoinRates() {
  sl
    // presentation
    ..registerFactory(
      () => CoinRatesCubit(
        getCoinRates: sl(),
        getSavedCoinRates: sl(),
        saveSelectedCurrency: sl(),
        logger: sl(),
        now: sl(),
      ),
    )
    // domain
    ..registerLazySingleton(() => GetCoinRates(sl()))
    ..registerLazySingleton(() => GetSavedCoinRates(sl()))
    ..registerLazySingleton(() => GetSelectedCurrency(sl()))
    ..registerLazySingleton(() => SaveSelectedCurrency(sl()))
    // data
    ..registerLazySingleton<CoinRateRepository>(
      () => CoinRateRepositoryImpl(sl(), sl(), now: sl()),
    )
    ..registerLazySingleton<CoinRateRemoteDataSource>(
      () => CoinRateRemoteDataSourceImpl(sl()),
    )
    // A singleton: it owns the queue of reads and writes of its file.
    ..registerLazySingleton<CoinRateLocalDataSource>(
      () => CoinRateLocalDataSourceImpl(
        fileSystem: sl(),
        localAppDataPath: Platform.environment['LOCALAPPDATA'],
        logger: sl(),
      ),
    );
}
