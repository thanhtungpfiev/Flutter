import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';

/// `null` for a level of which nothing usable is saved.
typedef SavedLogLevels = ({LogThreshold? file, LogThreshold? console});

/// What the user has picked and the app remembers.
abstract interface class SettingsRepository {
  /// The currency picked last time; `null` when nothing usable is saved.
  ResultFuture<String?> getSelectedCurrency();

  ResultVoid saveSelectedCurrency(String currency);

  ResultFuture<SavedLogLevels> getLogLevels();

  ResultVoid saveFileLogLevel(LogThreshold level);

  ResultVoid saveConsoleLogLevel(LogThreshold level);

  /// `null` when nothing usable is saved.
  ResultFuture<ThemeChoice?> getThemeChoice();

  ResultVoid saveThemeChoice(ThemeChoice choice);
}
