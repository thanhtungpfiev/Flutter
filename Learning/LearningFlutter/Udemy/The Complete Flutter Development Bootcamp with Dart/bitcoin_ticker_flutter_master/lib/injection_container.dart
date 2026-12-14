import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_remote_data_source.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/repositories/coin_rate_repository_impl.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/repositories/coin_rate_repository.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_coin_rates.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

final sl = GetIt.instance;

Future<void> init() async {
  // external
  sl.registerLazySingleton<http.Client>(http.Client.new);
  _initCoinRates();
}

void _initCoinRates() {
  sl
    // presentation
    ..registerFactory(() => CoinRatesCubit(getCoinRates: sl()))
    // domain
    ..registerLazySingleton(() => GetCoinRates(sl()))
    // data
    ..registerLazySingleton<CoinRateRepository>(
      () => CoinRateRepositoryImpl(sl()),
    )
    ..registerLazySingleton<CoinRateRemoteDataSource>(
      () => CoinRateRemoteDataSourceImpl(sl()),
    );
}
