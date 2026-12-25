import 'dart:async';
import 'dart:io';

import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_remote_data_source.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rate_model.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../../fixtures/fixture_reader.dart';

void main() {
  CoinRateRemoteDataSourceImpl dataSourceReturning(
    int statusCode, {
    String body = '',
    void Function(http.Request request)? onRequest,
  }) => CoinRateRemoteDataSourceImpl(
    MockClient((request) async {
      onRequest?.call(request);
      return http.Response(body, statusCode);
    }),
  );

  // cryptoList (domain) and coinGeckoIds (data) are kept by hand in two
  // places; a coin added to one only fails at runtime, on every fetch.
  test('knows the CoinGecko id of every coin the app shows', () {
    expect(
      cryptoList.where(
        (coin) => !CoinRateRemoteDataSourceImpl.coinGeckoIds.containsKey(coin),
      ),
      isEmpty,
      reason:
          'add the missing coins to CoinRateRemoteDataSourceImpl.coinGeckoIds',
    );
  });

  test(
    'requests every coin at once and returns models in request order',
    () async {
      late http.Request sent;
      final dataSource = dataSourceReturning(
        200,
        body: fixture('coin_rates_usd.json'),
        onRequest: (request) => sent = request,
      );

      final result = await dataSource.getCoinRates(
        cryptos: ['LTC', 'BTC', 'ETH'],
        currency: 'USD',
      );

      expect(sent.url.host, 'api.coingecko.com');
      expect(sent.url.path, '/api/v3/simple/price');
      expect(sent.url.queryParameters, {
        'ids': 'litecoin,bitcoin,ethereum',
        'vs_currencies': 'usd',
      });
      expect(result, const [
        CoinRateModel(crypto: 'LTC', currency: 'USD', rate: 39.36),
        CoinRateModel(crypto: 'BTC', currency: 'USD', rate: 46942.5),
        CoinRateModel(crypto: 'ETH', currency: 'USD', rate: 1466),
      ]);
    },
  );

  test('throws a rate-limit ServerException on 429', () {
    final dataSource = dataSourceReturning(429);

    expect(
      () => dataSource.getCoinRates(cryptos: ['BTC'], currency: 'USD'),
      throwsA(
        const ServerException(
          message: 'Too many requests, try again in a minute',
          statusCode: '429',
        ),
      ),
    );
  });

  test('throws ServerException on other non-200 responses', () {
    final dataSource = dataSourceReturning(503);

    expect(
      () => dataSource.getCoinRates(cryptos: ['BTC'], currency: 'USD'),
      throwsA(
        const ServerException(
          message: 'Failed to load coin rates',
          statusCode: '503',
        ),
      ),
    );
  });

  test(
    'throws ServerException for an unsupported coin without calling the API',
    () {
      var called = false;
      final dataSource = dataSourceReturning(
        200,
        onRequest: (_) => called = true,
      );

      expect(
        () => dataSource.getCoinRates(cryptos: ['DOGE'], currency: 'USD'),
        throwsA(const ServerException(message: 'Unsupported coin: DOGE')),
      );
      expect(called, isFalse);
    },
  );

  group('throws a plain "unexpected response" ServerException when', () {
    // No status code: the request succeeded, so a fake one would mislead,
    // and the raw TypeError/FormatException text must not reach the UI.
    const unexpected = ServerException(
      message: 'Unexpected response from CoinGecko',
    );

    final cases = {
      'the body is not JSON': '<html>Bad gateway</html>',
      'the body is not a JSON object': '[]',
      'the coin is missing': '{}',
      'the coin entry is not an object': '{"bitcoin": 1}',
      // CoinGecko answers an unsupported currency this way.
      'the currency is missing': '{"bitcoin": {}}',
      'the rate is not a number': '{"bitcoin": {"usd": "46942.5"}}',
    };

    for (final MapEntry(key: description, value: body) in cases.entries) {
      test(description, () {
        final dataSource = dataSourceReturning(200, body: body);

        expect(
          () => dataSource.getCoinRates(cryptos: ['BTC'], currency: 'USD'),
          throwsA(unexpected),
        );
      });
    }
  });

  test(
    'hides details of unforeseen errors behind a generic ServerException',
    () {
      final dataSource = CoinRateRemoteDataSourceImpl(
        MockClient((_) => throw StateError('internal detail')),
      );

      expect(
        () => dataSource.getCoinRates(cryptos: ['BTC'], currency: 'USD'),
        throwsA(const ServerException(message: 'Failed to load coin rates')),
      );
    },
  );

  test('throws NetworkException when the request cannot be sent', () {
    final dataSource = CoinRateRemoteDataSourceImpl(
      MockClient((_) => throw http.ClientException('Failed host lookup')),
    );

    expect(
      () => dataSource.getCoinRates(cryptos: ['BTC'], currency: 'USD'),
      throwsA(const NetworkException(message: 'No internet connection')),
    );
  });

  // IOClient wraps SocketException in a ClientException, so only another
  // client can raise a bare one; MockClient passes it through unwrapped.
  test('throws NetworkException on a bare SocketException', () {
    final dataSource = CoinRateRemoteDataSourceImpl(
      MockClient((_) => throw const SocketException('Failed host lookup')),
    );

    expect(
      () => dataSource.getCoinRates(cryptos: ['BTC'], currency: 'USD'),
      throwsA(const NetworkException(message: 'No internet connection')),
    );
  });

  test('throws NetworkException when the request times out', () {
    final dataSource = CoinRateRemoteDataSourceImpl(
      MockClient((_) => Completer<http.Response>().future),
      timeout: Duration.zero,
    );

    expect(
      () => dataSource.getCoinRates(cryptos: ['BTC'], currency: 'USD'),
      throwsA(const NetworkException(message: 'Request timed out')),
    );
  });

  test('aborts the request when it times out', () async {
    late http.BaseRequest sent;
    final dataSource = CoinRateRemoteDataSourceImpl(
      MockClient.streaming((request, _) {
        sent = request;
        return Completer<http.StreamedResponse>().future;
      }),
      timeout: Duration.zero,
    );
    await expectLater(
      dataSource.getCoinRates(cryptos: ['BTC'], currency: 'USD'),
      throwsA(const NetworkException(message: 'Request timed out')),
    );

    var aborted = false;
    unawaited(
      (sent as http.Abortable).abortTrigger!.then((_) => aborted = true),
    );
    await pumpEventQueue();

    expect(aborted, isTrue);
  });

  // The headers arrive, the body never ends: the timeout must cover the body
  // too. A short real timeout: nothing here waits on anything else.
  test('times out and aborts when the body stops halfway', () async {
    final body = StreamController<List<int>>();
    late http.BaseRequest sent;
    final dataSource = CoinRateRemoteDataSourceImpl(
      MockClient.streaming((request, _) async {
        sent = request;
        return http.StreamedResponse(body.stream, 200);
      }),
      timeout: Duration.zero,
    );
    await expectLater(
      dataSource.getCoinRates(cryptos: ['BTC'], currency: 'USD'),
      throwsA(const NetworkException(message: 'Request timed out')),
    );

    var aborted = false;
    unawaited(
      (sent as http.Abortable).abortTrigger!.then((_) => aborted = true),
    );
    await pumpEventQueue();

    expect(aborted, isTrue);
  });
}
