import 'package:bitcoin_ticker/core/storage/local_store.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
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

  /// `null` when nothing usable is saved.
  Future<ThemeChoice?> getThemeChoice();

  Future<void> saveThemeChoice(ThemeChoice choice);
}

class SettingsLocalDataSourceImpl implements SettingsLocalDataSource {
  const SettingsLocalDataSourceImpl(this._store);

  final LocalStore _store;

  static const _selectedCurrencyKey = 'selected_currency';
  static const _fileLevelKey = 'log_level';
  static const _consoleLevelKey = 'console_log_level';
  static const _themeKey = 'theme';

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
    // Only the exact name of a level is one; anything else is not found.
    final levels = LogThreshold.values.asNameMap();
    return (
      file: levels[json[_fileLevelKey]],
      console: levels[json[_consoleLevelKey]],
    );
  }

  @override
  Future<void> saveFileLogLevel(LogThreshold level) =>
      _store.update((json) => json[_fileLevelKey] = level.name);

  @override
  Future<void> saveConsoleLogLevel(LogThreshold level) =>
      _store.update((json) => json[_consoleLevelKey] = level.name);

  @override
  Future<ThemeChoice?> getThemeChoice() async =>
      ThemeChoice.values.asNameMap()[(await _store.read())[_themeKey]];

  @override
  Future<void> saveThemeChoice(ThemeChoice choice) =>
      _store.update((json) => json[_themeKey] = choice.name);
}
