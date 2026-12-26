import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart' show FileSystem;
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fixture_reader.dart';
import '../helpers/currency_panel.dart';
import '../helpers/price_card.dart';

/// Real DI graph from `init()`; only `http.Client` and `FileSystem` are
/// replaced, so a wrong registration or a message lost between layers turns
/// these red.
void main() {
  // Answers per `vs_currencies`; a test swaps it to simulate the API state.
  late http.Response Function(String currency) respond;

  final sekBody =
      '{"bitcoin":{"sek":512345.6},"ethereum":{"sek":16001.25},'
      '"litecoin":{"sek":420.5}}';

  http.Response ok(String currency) => switch (currency) {
    'usd' => http.Response(fixture('coin_rates_usd.json'), 200),
    'sek' => http.Response(sekBody, 200),
    _ => http.Response('{}', 200),
  };

  setUp(() async {
    respond = ok;
    await init();
    await sl.unregister<FileSystem>();
    sl.registerLazySingleton<FileSystem>(
      () => MemoryFileSystem(style: FileSystemStyle.windows),
    );
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient(
        (request) async =>
            respond(request.url.queryParameters['vs_currencies'] ?? ''),
      ),
    );
  });

  tearDown(() => sl.reset());

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(await createApp());
    await tester.pumpAndSettle();
  }

  group('F1-F5 price flow', () {
    testWidgets('shows USD prices when the app opens', (tester) async {
      await openApp(tester);

      expect(priceCard('BTC', '46,942.50', 'USD'), findsOneWidget);
      expect(priceCard('ETH', '1,466.00', 'USD'), findsOneWidget);
      expect(priceCard('LTC', '39.36', 'USD'), findsOneWidget);
    });

    testWidgets('shows prices in the currency the user picks', (tester) async {
      await openApp(tester);

      await tester.tap(currencyButton);
      await tester.pumpAndSettle();
      await tester.tap(currencyTile('SEK'));
      await tester.pumpAndSettle();

      expect(priceCard('BTC', '512,345.60', 'SEK'), findsOneWidget);
      expect(priceCard('ETH', '16,001.25', 'SEK'), findsOneWidget);
      expect(priceCard('LTC', '420.50', 'SEK'), findsOneWidget);
      expect(find.textContaining('USD'), findsNothing);
    });

    testWidgets('shows new prices after Refresh', (tester) async {
      await openApp(tester);

      respond = (_) => http.Response(
        '{"bitcoin":{"usd":50001.5},"ethereum":{"usd":2002.25},'
        '"litecoin":{"usd":80.75}}',
        200,
      );
      await tester.tap(find.byTooltip('Refresh'));
      await tester.pumpAndSettle();

      expect(priceCard('BTC', '50,001.50', 'USD'), findsOneWidget);
      expect(priceCard('ETH', '2,002.25', 'USD'), findsOneWidget);
      expect(priceCard('LTC', '80.75', 'USD'), findsOneWidget);
      expect(priceCard('BTC', '46,942.50', 'USD'), findsNothing);
    });

    testWidgets('shows the rate limit message with Retry when the API '
        'answers 429', (tester) async {
      respond = (_) => http.Response('Too Many Requests', 429);

      await openApp(tester);

      expect(
        find.text('Too many requests, try again in a minute'),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextButton, 'Retry'), findsOneWidget);
      expect(priceCard('BTC', '?', 'USD'), findsOneWidget);
      expect(find.textContaining('429'), findsNothing);
    });

    testWidgets('shows prices after Retry once the API recovers', (
      tester,
    ) async {
      respond = (_) => http.Response('Too Many Requests', 429);
      await openApp(tester);

      respond = ok;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(priceCard('BTC', '46,942.50', 'USD'), findsOneWidget);
      expect(
        find.text('Too many requests, try again in a minute'),
        findsNothing,
      );
    });
  });
}
