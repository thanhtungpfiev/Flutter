import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

/// End-to-end: the real app on Windows against the real CoinGecko API.
/// Nothing is replaced, so this can go red because of the network or the
/// API's rate limit; rerun once after a minute before blaming the app.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // `app.main()` registers everything in `sl`; without a reset the next
  // test's `app.main()` throws `Type Client is already registered`.
  tearDown(() => sl.reset());

  // The first request through a corporate proxy can take more than 10 s and
  // the data source gives up after 30 s; waiting longer than that lets a
  // timeout surface as the app's own error message instead of a silent wait.
  const deadline = Duration(seconds: 45);
  const step = Duration(milliseconds: 250);

  // A number with thousands separators and optional decimals, never `?`.
  // Any currency of the picker: this machine may have saved another one (F6).
  final btcPrice = RegExp(
    '^1 BTC = \\d{1,3}(,\\d{3})*(\\.\\d+)? (${currenciesList.join('|')})\$',
  );

  testWidgets('shows a numeric BTC price from CoinGecko after start', (
    tester,
  ) async {
    await app.main();

    final price = find.byWidgetPredicate(
      (widget) => widget is Text && btcPrice.hasMatch(widget.data ?? ''),
    );
    final snackBar = find.byType(SnackBar);

    final clock = Stopwatch()..start();
    while (clock.elapsed < deadline) {
      await tester.pump(step);

      // F7: prices saved on this machine show even when the API is broken,
      // so a price only counts once no `Prices from` label is left.
      if (price.evaluate().isNotEmpty &&
          find.textContaining('Prices from').evaluate().isEmpty) {
        expect(price, findsOneWidget);
        return;
      }
      if (snackBar.evaluate().isNotEmpty) {
        final content = tester.widget<SnackBar>(snackBar.first).content;
        final message = content is Text ? content.data : '$content';
        fail(
          'CoinGecko call failed after ${clock.elapsed.inSeconds} s; '
          'the app shows: "$message"',
        );
      }
    }

    final shown = find
        .textContaining('1 BTC')
        .evaluate()
        .map((element) => element.widget)
        .whereType<Text>()
        .map((text) => text.data)
        .join(', ');
    fail(
      'No new numeric BTC price within ${deadline.inSeconds} s; '
      'the BTC card shows: "$shown"',
    );
  });
}
