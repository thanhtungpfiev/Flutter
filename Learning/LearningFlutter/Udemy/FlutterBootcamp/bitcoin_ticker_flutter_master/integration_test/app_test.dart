import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/load_time_formatter.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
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
  final number = RegExp(r'^\d{1,3}(,\d{3})*(\.\d+)?$');

  testWidgets('shows a numeric BTC price from CoinGecko after start', (
    tester,
  ) async {
    // F12: every price on screen carries its load time, so a new price is
    // one whose time is not before this second.
    final now = DateTime.now();
    final start = now.subtract(
      Duration(milliseconds: now.millisecond, microseconds: now.microsecond),
    );

    await app.main();

    final btcCard = find.byWidgetPredicate(
      (widget) => widget is CryptoCard && widget.cryptoCurrency == 'BTC',
    );
    List<String> btcTexts() => [
      for (final element
          in find
              .descendant(of: btcCard, matching: find.byType(Text))
              .evaluate())
        if (element.widget case Text(:final data?)) data,
    ];
    // Any currency of the picker: this machine may have saved another one (F6).
    bool hasPrice() {
      final texts = btcTexts();
      return texts.any(number.hasMatch) && texts.any(currenciesList.contains);
    }

    final errorNotice = find.byType(ErrorNotice);
    bool loadedSinceStart() {
      final shown = {
        for (final element in find.textContaining('Prices from').evaluate())
          if (element.widget case Text(:final data?))
            data.replaceAll('\n', ' '),
      };
      for (
        var time = start;
        !time.isAfter(DateTime.now());
        time = time.add(const Duration(seconds: 1))
      ) {
        final expected = formatPricesFrom(
          time,
          gmtOffset: machineGmtOffsetAt(time),
        );
        if (shown.contains(expected)) return true;
      }
      return false;
    }

    final clock = Stopwatch()..start();
    while (clock.elapsed < deadline) {
      await tester.pump(step);

      // F7: prices saved on this machine show even when the API is broken,
      // so a price only counts once its label shows a load of this run.
      if (hasPrice() && loadedSinceStart()) {
        expect(btcCard, findsOneWidget);
        return;
      }
      if (errorNotice.evaluate().isNotEmpty) {
        final message = tester.widget<ErrorNotice>(errorNotice.first).message;
        fail(
          'CoinGecko call failed after ${clock.elapsed.inSeconds} s; '
          'the app shows: "$message"',
        );
      }
    }

    final shown = btcTexts().join(', ');
    fail(
      'No new numeric BTC price within ${deadline.inSeconds} s; '
      'the BTC card shows: "$shown"',
    );
  });
}
