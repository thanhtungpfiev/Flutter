import 'dart:io';

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/utils/gmt_offset.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/load_time_formatter.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/currency_panel.dart';

/// F15: the newest file of the real log folder is the one of this run, can be
/// read while the app is running, and its first line carries the app version.
void expectThisRunsLog(DateTime start) {
  // F16: at `Off` there is no file to check, and that is not a fault.
  expect(
    sl<AppLogger>().fileLevel,
    isNot(LogThreshold.off),
    reason:
        'this machine has saved the log level Off; pick another level in '
        'Settings and run again',
  );
  final folder = Directory(
    '${Platform.environment['LOCALAPPDATA']}\\bitcoin_ticker\\logs',
  );
  final name = RegExp(
    r'^(\d{4}-\d{2}-\d{2})_(\d{2})(\d{2})(\d{2})(?:-(\d+))?\.log$',
  );
  // Sorts by the time in the name, then by the number after it.
  final logs = <String, File>{
    for (final file in folder.listSync().whereType<File>())
      if (name.firstMatch(file.uri.pathSegments.last) case final match?)
        '${match[1]} ${match[2]}:${match[3]}:${match[4]} '
                '${(match[5] ?? '1').padLeft(6, '0')}':
            file,
  };
  expect(logs, isNotEmpty, reason: 'no log file in ${folder.path}');
  final newest = (logs.keys.toList()..sort()).last;
  expect(
    DateTime.parse(newest.substring(0, 19)).isBefore(start),
    isFalse,
    reason: 'the newest log, $newest, is older than this run',
  );

  expect(appVersion, matches(r'^\d+\.\d+\.\d+\+\d+$'));
  expect(
    logs[newest]!.readAsLinesSync().first,
    matches(
      r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{3} [+-]\d{2}:\d{2} INFO '
      'App ${RegExp.escape(appVersion)} started\$',
    ),
  );
}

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

  testWidgets('shows a numeric BTC price from CoinGecko after start and in a '
      'currency picked from the panel', (tester) async {
    // F12: every price on screen carries its load time, so a new price is
    // one whose time is not before this second.
    DateTime thisSecond() {
      final now = DateTime.now();
      return now.subtract(
        Duration(milliseconds: now.millisecond, microseconds: now.microsecond),
      );
    }

    final start = thisSecond();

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

    /// The currency of the BTC card, `null` while it has no price. This
    /// machine may have saved any of them (F6).
    String? pricedIn() {
      final texts = btcTexts();
      if (!texts.any(number.hasMatch)) return null;
      return texts.where(currenciesList.contains).firstOrNull;
    }

    final errorNotice = find.byType(ErrorNotice);
    bool loadedSince(DateTime since) {
      final shown = {
        for (final element in find.textContaining('Prices from').evaluate())
          if (element.widget case Text(:final data?))
            data.replaceAll('\n', ' '),
      };
      for (
        var time = since;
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

    /// Waits for a price loaded at [since] or later, in [currency] if one is
    /// given, and returns its currency.
    Future<String> waitForPrice(DateTime since, [String? currency]) async {
      final clock = Stopwatch()..start();
      while (clock.elapsed < deadline) {
        await tester.pump(step);

        // F7: prices saved on this machine show even when the API is broken,
        // so a price only counts once its label shows a load of this run.
        final shown = pricedIn();
        if (shown != null &&
            (currency == null || shown == currency) &&
            loadedSince(since)) {
          expect(btcCard, findsOneWidget);
          return shown;
        }
        if (errorNotice.evaluate().isNotEmpty) {
          final message = tester.widget<ErrorNotice>(errorNotice.first).message;
          fail(
            'CoinGecko call failed after ${clock.elapsed.inSeconds} s; '
            'the app shows: "$message"',
          );
        }
      }
      fail(
        'No new numeric BTC price ${currency ?? ''} within '
        '${deadline.inSeconds} s; the BTC card shows: '
        '"${btcTexts().join(', ')}"',
      );
    }

    final saved = await waitForPrice(start);
    expectThisRunsLog(start);
    final other = saved == 'EUR' ? 'GBP' : 'EUR';

    // The saved currency goes back at the end: the file is the real app's.
    for (final currency in [other, saved]) {
      // Past the second of the load before, whose label must not count.
      await tester.pump(const Duration(seconds: 1));
      final picked = thisSecond();
      await pickCurrency(tester, currency);
      await waitForPrice(picked, currency);
    }
  });
}
