import 'package:bitcoin_ticker/main.dart';
import 'package:material_ui/material_ui.dart';

/// The app as [createApp] builds it, in the light theme, which it cannot be
/// switched to yet (B50). Call it where `createApp()` would be called.
Future<MyApp> createLightApp() async {
  final app = await createApp();
  return MyApp(
    startCurrency: app.startCurrency,
    hasConsole: app.hasConsole,
    themeMode: ThemeMode.light,
  );
}
