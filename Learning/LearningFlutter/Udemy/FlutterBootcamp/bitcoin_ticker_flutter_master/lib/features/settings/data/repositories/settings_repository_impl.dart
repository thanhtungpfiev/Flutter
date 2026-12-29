import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:bitcoin_ticker/features/settings/domain/repositories/settings_repository.dart';
import 'package:fpdart/fpdart.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl(this._local);

  final SettingsLocalDataSource _local;

  @override
  ResultFuture<String?> getSelectedCurrency() =>
      _guard(_local.getSelectedCurrency);

  @override
  ResultVoid saveSelectedCurrency(String currency) =>
      _save(() => _local.saveSelectedCurrency(currency));

  @override
  ResultFuture<SavedLogLevels> getLogLevels() => _guard(_local.getLogLevels);

  @override
  ResultVoid saveFileLogLevel(LogThreshold level) =>
      _save(() => _local.saveFileLogLevel(level));

  @override
  ResultVoid saveConsoleLogLevel(LogThreshold level) =>
      _save(() => _local.saveConsoleLogLevel(level));

  @override
  ResultFuture<ThemeChoice?> getThemeChoice() => _guard(_local.getThemeChoice);

  @override
  ResultVoid saveThemeChoice(ThemeChoice choice) =>
      _save(() => _local.saveThemeChoice(choice));

  ResultVoid _save(Future<void> Function() save) => _guard(() async {
    await save();
    return unit;
  });

  ResultFuture<T> _guard<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } on CacheException catch (e) {
      return Left(CacheFailure.fromException(e));
    }
  }
}
