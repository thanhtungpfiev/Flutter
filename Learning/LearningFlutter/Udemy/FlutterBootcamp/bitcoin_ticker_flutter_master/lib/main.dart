import 'dart:async';

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/logging/uncaught_errors.dart';
import 'package:bitcoin_ticker/core/ui/dracula_colors.dart';
import 'package:bitcoin_ticker/core/usecase/usecase.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_selected_currency.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/pages/price_screen.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/get_log_levels.dart';
import 'package:bitcoin_ticker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // A release build prints nothing (F16).
  await init(console: kDebugMode ? debugPrintSynchronously : null);
  logUncaughtErrors(sl<AppLogger>(), printsToConsole: kDebugMode);
  runApp(await createApp());
}

/// How long the window waits for the saved settings. A hung disk must not
/// keep it away, nor keep the log in memory for good.
const _settingsDeadline = Duration(seconds: 5);

/// Reads the saved settings before the first frame, so the app opens on the
/// currency picked last time and never flashes [defaultCurrency] (F6), and
/// the log runs at the saved levels from its first line (F16).
Future<MyApp> createApp() async {
  final logger = sl<AppLogger>();
  var levels = defaultLogLevels;
  var currency = defaultCurrency;
  try {
    const params = NoParams();
    final savedLevels = sl<GetLogLevels>()(params);
    final savedCurrency = sl<GetSelectedCurrency>()(params);
    // Not `.wait` of a record: it wraps an error in `ParallelWaitError`, and
    // the log would lose its type.
    await Future.wait<void>([
      savedLevels,
      savedCurrency,
    ], eagerError: true).timeout(_settingsDeadline);
    levels = (await savedLevels).getOrElse((_) => defaultLogLevels);
    currency = (await savedCurrency).getOrElse((_) => defaultCurrency);
  } on TimeoutException catch (e, stackTrace) {
    logger.log(
      LogLevel.warning,
      'Could not read local_store.json',
      error: e,
      stackTrace: stackTrace,
    );
  } finally {
    // On every way out: until now the events are only held in memory.
    logger.start(levels);
  }
  return MyApp(startCurrency: currency, hasConsole: logger.hasConsole);
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.startCurrency,
    required this.hasConsole,
  });

  final String startCurrency;

  /// Whether the console panel can be opened (F16).
  final bool hasConsole;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: _draculaTheme(),
      home: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => sl<CoinRatesCubit>()..fetchRates(startCurrency),
          ),
          // Lazy: built only when a panel is opened, so a run without one
          // writes no line about its state.
          BlocProvider(create: (_) => sl<SettingsCubit>()),
        ],
        child: PriceScreen(hasConsole: hasConsole),
      ),
    );
  }
}

/// Built on every call, not kept in a top-level variable: the theme picks its
/// font for the platform at the time it is made.
ThemeData _draculaTheme() {
  const foreground = DraculaColors.foreground;
  const onAccent = DraculaColors.backgroundDark;
  final overlay = foreground.withValues(alpha: 0.12);
  return ThemeData(
    colorScheme: const ColorScheme.dark(
      surface: DraculaColors.backgroundDarker,
      onSurface: foreground,
      primary: DraculaColors.purple,
      onPrimary: onAccent,
      secondary: DraculaColors.pink,
      onSecondary: onAccent,
      error: DraculaColors.red,
      onError: onAccent,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: DraculaColors.green,
      // No track: the line lies on the glass of the bottom bar.
      linearTrackColor: Colors.transparent,
    ),
    tooltipTheme: const TooltipThemeData(
      decoration: BoxDecoration(
        color: DraculaColors.currentLine,
        borderRadius: BorderRadius.all(Radius.circular(4)),
      ),
      textStyle: TextStyle(color: foreground, fontSize: 12),
    ),
    disabledColor: foreground.withValues(alpha: 0.38),
    hoverColor: foreground.withValues(alpha: 0.04),
    focusColor: overlay,
    highlightColor: overlay,
    splashColor: overlay,
  );
}
