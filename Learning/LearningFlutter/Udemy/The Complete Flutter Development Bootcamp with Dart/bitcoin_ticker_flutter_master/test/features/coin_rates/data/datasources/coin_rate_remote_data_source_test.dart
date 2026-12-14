import 'dart:async';

import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_remote_data_source.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rate_model.dart';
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

  test('wraps unexpected response bodies in a ServerException', () {
    final dataSource = dataSourceReturning(200, body: '{}');

    expect(
      () => dataSource.getCoinRates(cryptos: ['BTC'], currency: 'USD'),
      throwsA(
        isA<ServerException>().having((e) => e.statusCode, 'statusCode', '500'),
      ),
    );
  });

  test('throws NetworkException when the request cannot be sent', () {
    final dataSource = CoinRateRemoteDataSourceImpl(
      MockClient((_) => throw http.ClientException('Failed host lookup')),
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
}
