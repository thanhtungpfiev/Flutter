import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_remote_data_source.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rate_model.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../../fixtures/fixture_reader.dart';
import '../../../../helpers/fake_app_logger.dart';

void main() {
  final logger = FakeAppLogger();

  setUp(logger.events.clear);

  CoinRateRemoteDataSourceImpl dataSourceReturning(
    int statusCode, {
    String body = '',
    void Function(http.Request request)? onRequest,
  }) => CoinRateRemoteDataSourceImpl(
    MockClient((request) async {
      onRequest?.call(request);
      return http.Response(body, statusCode);
    }),
    logger: logger,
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
        logger: logger,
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
      logger: logger,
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
      logger: logger,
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
      logger: logger,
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
      logger: logger,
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
      logger: logger,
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

  group('F15 original error', () {
    Future<Object> thrownBy(
      CoinRateRemoteDataSourceImpl dataSource, {
      List<String> cryptos = const ['BTC'],
    }) async {
      try {
        await dataSource.getCoinRates(cryptos: cryptos, currency: 'USD');
      } on ServerException catch (e) {
        return e;
      } on NetworkException catch (e) {
        return e;
      }
      fail('the load did not throw');
    }

    ErrorOrigin originOf(Object thrown) => switch (thrown) {
      ServerException(:final origin?) => origin,
      NetworkException(:final origin?) => origin,
      _ => fail('$thrown carries no original error'),
    };

    CoinRateRemoteDataSourceImpl answering(http.Response response) =>
        CoinRateRemoteDataSourceImpl(
          MockClient((_) async => response),
          logger: logger,
        );

    CoinRateRemoteDataSourceImpl throwing(Object error) =>
        CoinRateRemoteDataSourceImpl(
          MockClient((_) => Future<http.Response>.error(error)),
          logger: logger,
        );

    String described(int status, String body) =>
        'status $status, content type unknown, '
        'length ${body.length} bytes, body "$body"';

    const failed = ServerException(message: 'Failed to load coin rates');
    const unexpected = ServerException(
      message: 'Unexpected response from CoinGecko',
    );
    const offline = NetworkException(message: 'No internet connection');
    final lost = http.ClientException('Failed host lookup');
    const socket = SocketException('Failed host lookup');
    final bug = StateError('internal detail');

    Matcher unusable(String message) =>
        isA<FormatException>().having((e) => e.message, 'message', message);
    Matcher status(int code) => isA<HttpException>().having(
      (e) => e.message,
      'message',
      'Unexpected status $code',
    );

    final cases =
        <
          String,
          (CoinRateRemoteDataSourceImpl, Object, Matcher, String? response)
        >{
          '429': (
            answering(http.Response('slow down', 429)),
            const ServerException(
              message: 'Too many requests, try again in a minute',
              statusCode: '429',
            ),
            status(429),
            described(429, 'slow down'),
          ),
          '503': (
            answering(http.Response('', 503)),
            const ServerException(
              message: 'Failed to load coin rates',
              statusCode: '503',
            ),
            status(503),
            described(503, ''),
          ),
          'ClientException': (throwing(lost), offline, same(lost), null),
          'SocketException': (throwing(socket), offline, same(socket), null),
          'timeout': (
            CoinRateRemoteDataSourceImpl(
              MockClient((_) => Completer<http.Response>().future),
              timeout: Duration.zero,
              logger: logger,
            ),
            const NetworkException(message: 'Request timed out'),
            isA<TimeoutException>(),
            null,
          ),
          'an unforeseen error': (throwing(bug), failed, same(bug), null),
          for (final MapEntry(key: body, value: reason) in {
            '[]': unusable('Not a JSON object'),
            '{}': unusable('No BTC price for bitcoin'),
            '{"bitcoin": 1}': unusable('No BTC price for bitcoin'),
            '{"bitcoin": {}}': unusable('No BTC price for bitcoin'),
            '{"bitcoin": {"usd": "46942.5"}}': unusable(
              'No BTC price for bitcoin',
            ),
            '<html>Bad gateway</html>': isA<FormatException>(),
          }.entries)
            '200 $body': (
              answering(http.Response(body, 200)),
              unexpected,
              reason,
              described(200, body),
            ),
        };

    for (final MapEntry(key: name, value: (source, thrown, error, response))
        in cases.entries) {
      test('throws the same message as before with the original error and its '
          'stack trace: $name', () async {
        final result = await thrownBy(source);

        expect(result, thrown);
        final origin = originOf(result);
        expect(origin.error, error);
        expect('${origin.stackTrace}', contains('.dart'));
        expect(origin.response, response);
      });
    }

    test('throws the same message as before with the original error and its '
        'stack trace: an unknown coin', () async {
      final result = await thrownBy(
        answering(http.Response('', 200)),
        cryptos: ['DOGE'],
      );

      expect(result, const ServerException(message: 'Unsupported coin: DOGE'));
      final origin = originOf(result);
      expect(
        '${origin.error}',
        'Invalid argument (crypto): Not in coinGeckoIds: "DOGE"',
      );
      expect('${origin.stackTrace}', contains('.dart'));
      expect(origin.response, isNull);
    });

    http.Response utf8Response(String body) => http.Response.bytes(
      utf8.encode(body),
      502,
      headers: {'content-type': 'text/html; charset=utf-8'},
    );

    final bodies = {
      '199 characters': ('a' * 199, 'a' * 199),
      '200 characters': ('a' * 200, 'a' * 200),
      '201 characters': ('${'a' * 200}b', 'a' * 200),
      'an emoji as the 200th character': ('${'a' * 199}😀b', '${'a' * 199}😀'),
      'an empty body': ('', ''),
      'line breaks, which the log joins': ('a\r\n"b"', 'a\r\n"b"'),
    };
    for (final MapEntry(key: name, value: (body, start)) in bodies.entries) {
      test('describes an unusable response with status, content type, length '
          'and exactly 200 characters: $name', () async {
        final result = await thrownBy(answering(utf8Response(body)));

        expect(
          originOf(result).response,
          'status 502, content type text/html; charset=utf-8, '
          'length ${utf8.encode(body).length} bytes, body "$start"',
        );
      });
    }

    final undecodable = {
      'the body': 'text/html; charset=utf-8',
      'the content type': 'no type at all;;',
    };
    for (final MapEntry(key: name, value: type) in undecodable.entries) {
      test('keeps the 429 message when $name cannot be decoded', () async {
        final result = await thrownBy(
          answering(
            http.Response.bytes(
              [0xff, 0x41],
              429,
              headers: {'content-type': type},
            ),
          ),
        );

        expect(
          result,
          const ServerException(
            message: 'Too many requests, try again in a minute',
            statusCode: '429',
          ),
        );
        expect(
          originOf(result).response,
          'status 429, content type $type, length 2 bytes, body "\uFFFDA"',
        );
      });

      test('calls a 200 whose $name cannot be decoded unexpected', () async {
        final result = await thrownBy(
          answering(
            http.Response.bytes(
              [0xff, 0x41],
              200,
              headers: {'content-type': type},
            ),
          ),
        );

        expect(
          result,
          const ServerException(message: 'Unexpected response from CoinGecko'),
        );
        expect(originOf(result).error, isA<FormatException>());
        expect('${originOf(result).stackTrace}', contains('.dart'));
        expect(
          originOf(result).response,
          'status 200, content type $type, length 2 bytes, body "\uFFFDA"',
        );
      });
    }

    CoinRateRemoteDataSourceImpl streaming(
      Stream<List<int>> body, {
      Duration timeout = const Duration(seconds: 30),
    }) => CoinRateRemoteDataSourceImpl(
      MockClient.streaming((_, _) async => http.StreamedResponse(body, 200)),
      timeout: timeout,
      logger: logger,
    );

    test('keeps the status when the body stops halfway: it hangs', () async {
      final body = StreamController<List<int>>();

      final result = await thrownBy(
        streaming(body.stream, timeout: Duration.zero),
      );

      expect(result, const NetworkException(message: 'Request timed out'));
      expect(originOf(result).response, 'status 200');
    });

    test('keeps the status when the body stops halfway: it breaks', () async {
      final broken = http.ClientException('Connection closed');

      final result = await thrownBy(streaming(Stream.error(broken)));

      expect(result, offline);
      expect(originOf(result).error, same(broken));
      expect(originOf(result).response, 'status 200');
    });

    test('has no response when nothing came back', () async {
      final result = await thrownBy(throwing(lost));

      expect(originOf(result).response, isNull);
    });
  });

  group('F15 debug lines', () {
    List<(LogLevel, String)> lines() => [
      for (final event in logger.events) (event.level, event.message),
    ];
    const url =
        'https://api.coingecko.com/api/v3/simple/price?'
        'ids=bitcoin%2Cethereum&vs_currencies=eur';

    Future<void> load(CoinRateRemoteDataSourceImpl dataSource) =>
        dataSource.getCoinRates(cryptos: ['BTC', 'ETH'], currency: 'EUR');

    test('logs the URL before the request', () async {
      late List<(LogLevel, String)> atRequest;
      final dataSource = CoinRateRemoteDataSourceImpl(
        MockClient((_) {
          atRequest = lines();
          throw http.ClientException('Failed host lookup');
        }),
        logger: logger,
      );

      await expectLater(load(dataSource), throwsA(isA<NetworkException>()));

      expect(atRequest, [(LogLevel.debug, 'GET $url')]);
      expect(lines(), atRequest);
    });

    const usable = '{"bitcoin":{"eur":46942.5},"ethereum":{"eur":1466}}';

    test('logs status and length of a usable response only', () async {
      await load(dataSourceReturning(200, body: usable));

      expect(lines(), [
        (LogLevel.debug, 'GET $url'),
        (LogLevel.debug, 'Response status 200, length ${usable.length} bytes'),
      ]);
    });

    for (final (status, body) in [(200, '{}'), (503, '')]) {
      test('logs no response line for an unusable one: $status', () async {
        final dataSource = dataSourceReturning(status, body: body);

        await expectLater(load(dataSource), throwsA(isA<ServerException>()));

        expect(lines(), [(LogLevel.debug, 'GET $url')]);
      });
    }
  });
}
