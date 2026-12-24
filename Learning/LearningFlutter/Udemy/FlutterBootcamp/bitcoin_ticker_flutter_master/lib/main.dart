import 'package:bitcoin_ticker/core/usecase/usecase.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_selected_currency.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/pages/price_screen.dart';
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
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.lightBlue,
        scaffoldBackgroundColor: Colors.white,
      ),
      home: BlocProvider(
        create: (_) => sl<CoinRatesCubit>()..fetchRates(startCurrency),
        child: const PriceScreen(),
      ),
    );
  }
}
