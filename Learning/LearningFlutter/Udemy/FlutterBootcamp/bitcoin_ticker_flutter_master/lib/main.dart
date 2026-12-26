import 'package:bitcoin_ticker/core/usecase/usecase.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_selected_currency.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/pages/price_screen.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/dracula_colors.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await init();
  runApp(await createApp());
}

/// Reads the saved currency before the first frame, so the app opens on the
/// currency picked last time and never flashes [defaultCurrency] (F6).
Future<MyApp> createApp() async {
  final startCurrency = await sl<GetSelectedCurrency>()(const NoParams());
  return MyApp(startCurrency: startCurrency.getOrElse((_) => defaultCurrency));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.startCurrency});

  final String startCurrency;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: _draculaTheme(),
      home: BlocProvider(
        create: (_) => sl<CoinRatesCubit>()..fetchRates(startCurrency),
        child: const PriceScreen(),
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
      // The background, text and action of a SnackBar.
      inverseSurface: DraculaColors.currentLine,
      onInverseSurface: foreground,
      inversePrimary: DraculaColors.cyan,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: DraculaColors.backgroundDark,
      foregroundColor: foreground,
      // The same colour while content scrolls under it.
      scrolledUnderElevation: 0,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: DraculaColors.green,
      linearTrackColor: DraculaColors.currentLine,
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
