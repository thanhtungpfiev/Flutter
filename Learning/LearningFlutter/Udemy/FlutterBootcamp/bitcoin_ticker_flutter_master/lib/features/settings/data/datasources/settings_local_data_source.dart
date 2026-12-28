import 'package:bitcoin_ticker/core/storage/local_store.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/features/settings/domain/repositories/settings_repository.dart';

/// The settings saved on this machine. Every failure is thrown as
/// `CacheException`, and `LocalStore` logs the error behind it.
abstract interface class SettingsLocalDataSource {
  /// `null` when nothing usable is saved.
  Future<String?> getSelectedCurrency();

  Future<void> saveSelectedCurrency(String currency);

  Future<SavedLogLevels> getLogLevels();

  Future<void> saveFileLogLevel(LogThreshold level);

  Future<void> saveConsoleLogLevel(LogThreshold level);
}

class SettingsLocalDataSourceImpl implements SettingsLocalDataSource {
  const SettingsLocalDataSourceImpl(this._store);

  final LocalStore _store;

  static const _selectedCurrencyKey = 'selected_currency';
  static const _fileLevelKey = 'log_level';
  static const _consoleLevelKey = 'console_log_level';

  @override
  Future<String?> getSelectedCurrency() async =>
      switch ((await _store.read())[_selectedCurrencyKey]) {
        final String currency => currency,
        _ => null,
      };

  @override
  Future<void> saveSelectedCurrency(String currency) =>
      _store.update((json) => json[_selectedCurrencyKey] = currency);

  @override
  Future<SavedLogLevels> getLogLevels() async {
    final json = await _store.read();
    return (
      file: _levelNamed(json[_fileLevelKey]),
      console: _levelNamed(json[_consoleLevelKey]),
    );
  }

  @override
  Future<void> saveFileLogLevel(LogThreshold level) =>
      _store.update((json) => json[_fileLevelKey] = level.name);

  @override
  Future<void> saveConsoleLogLevel(LogThreshold level) =>
      _store.update((json) => json[_consoleLevelKey] = level.name);

  /// `null` unless [value] is exactly the name of a level.
  static LogThreshold? _levelNamed(Object? value) {
    for (final level in LogThreshold.values) {
      if (level.name == value) return level;
    }
    return null;
  }
}
