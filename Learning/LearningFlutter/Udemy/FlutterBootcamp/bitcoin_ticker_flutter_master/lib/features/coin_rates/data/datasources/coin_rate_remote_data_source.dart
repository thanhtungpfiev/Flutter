import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rate_model.dart';
import 'package:http/http.dart' as http;

abstract interface class CoinRateRemoteDataSource {
  Future<List<CoinRateModel>> getCoinRates({
    required List<String> cryptos,
    required String currency,
  });
}

class CoinRateRemoteDataSourceImpl implements CoinRateRemoteDataSource {
  const CoinRateRemoteDataSourceImpl(
    this._client, {
    required AppLogger logger,
    // The first request behind a corporate proxy can take >10s.
    Duration timeout = const Duration(seconds: 30),
  }) : _logger = logger,
       _timeout = timeout;

  final http.Client _client;
  final AppLogger _logger;
  final Duration _timeout;

  static const _offlineMessage = 'No internet connection';
  static const _failedMessage = 'Failed to load coin rates';

  // CoinGecko identifies coins by id rather than ticker symbol.
  static const Map<String, String> coinGeckoIds = {
    'BTC': 'bitcoin',
    'ETH': 'ethereum',
    'LTC': 'litecoin',
  };

  @override
  Future<List<CoinRateModel>> getCoinRates({
    required List<String> cryptos,
    required String currency,
  }) async {
    // What has come back so far, for the log.
    int? status;
    http.Response? response;
    ErrorOrigin origin(Object error, StackTrace stackTrace) => (
      error: error,
      stackTrace: stackTrace,
      response: switch ((response, status)) {
        (final http.Response whole, _) => _describe(whole),
        (_, final int code) => 'status $code',
        _ => null,
      },
    );

    try {
      final coinIds = cryptos.map(_coinIdOf).toList();
      // One request for every coin keeps us within the free rate limit.
      final uri = Uri.https('api.coingecko.com', '/api/v3/simple/price', {
        'ids': coinIds.join(','),
        'vs_currencies': currency.toLowerCase(),
      });

      _logger.log(LogLevel.debug, 'GET $uri');
      final received = await _get(uri, onStatus: (code) => status = code);
      response = received;
      if (received.statusCode != 200) {
        throw ServerException(
          message: received.statusCode == 429
              ? 'Too many requests, try again in a minute'
              : _failedMessage,
          statusCode: '${received.statusCode}',
          origin: origin(
            HttpException('Unexpected status ${received.statusCode}'),
            StackTrace.current,
          ),
        );
      }

      // Outside the `try` below: a body that cannot be decoded at all is left
      // to the last `catch`.
      final body = received.body;
      try {
        final json = _decodeObject(body);
        final rates = [
          for (var i = 0; i < cryptos.length; i++)
            CoinRateModel.fromJson(
              _coinEntry(json, coinIds[i], cryptos[i], currency),
              crypto: cryptos[i],
              currency: currency,
            ),
        ];
        // Not the body: it holds the prices.
        _logger.log(
          LogLevel.debug,
          'Response status 200, length ${received.bodyBytes.length} bytes',
        );
        return rates;
      } on FormatException catch (e, stackTrace) {
        // No status code: the request itself succeeded, only its body is
        // unusable.
        throw ServerException(
          message: 'Unexpected response from CoinGecko',
          origin: origin(e, stackTrace),
        );
      }
    } on ServerException {
      rethrow;
    } on http.ClientException catch (e, stackTrace) {
      throw NetworkException(
        message: _offlineMessage,
        origin: origin(e, stackTrace),
      );
    } on SocketException catch (e, stackTrace) {
      throw NetworkException(
        message: _offlineMessage,
        origin: origin(e, stackTrace),
      );
    } on TimeoutException catch (e, stackTrace) {
      throw NetworkException(
        message: 'Request timed out',
        origin: origin(e, stackTrace),
      );
    } catch (e, stackTrace) {
      // Last line of defence: anything unforeseen still ends as a Failure
      // instead of leaving the Cubit stuck in Loading, and its details
      // stay out of the UI.
      throw ServerException(
        message: _failedMessage,
        origin: origin(e, stackTrace),
      );
    }
  }

  /// Like `_client.get`, but the request is aborted once [_timeout] is over,
  /// so a hung one does not stay alive next to the next load. The timeout
  /// covers the body too. [onStatus] is called as soon as the headers are in,
  /// so the status is known even if the body never ends.
  Future<http.Response> _get(
    Uri uri, {
    required void Function(int status) onStatus,
  }) {
    final abort = Completer<void>();
    final request = http.AbortableRequest(
      'GET',
      uri,
      abortTrigger: abort.future,
    );
    return _client
        .send(request)
        .then((response) {
          onStatus(response.statusCode);
          return http.Response.fromStream(response);
        })
        .timeout(
          _timeout,
          onTimeout: () {
            abort.complete();
            // Not RequestAbortedException: it is a ClientException, which
            // would read as being offline.
            throw TimeoutException('Request timed out', _timeout);
          },
        );
  }

  /// The response on one line of the log, once the log has joined the lines of
  /// the body. It must not throw, or the message of a 429 would be lost.
  static String _describe(http.Response response) {
    String body;
    try {
      body = response.body;
    } catch (_) {
      // Wrong encoding, or a content type that cannot be read.
      body = utf8.decode(response.bodyBytes, allowMalformed: true);
    }
    // Runes, so that a character outside the BMP is never cut in two.
    final start = String.fromCharCodes(body.runes.take(200));
    return 'status ${response.statusCode}, '
        'content type ${response.headers['content-type'] ?? 'unknown'}, '
        'length ${response.bodyBytes.length} bytes, body "$start"';
  }

  /// Throws [FormatException] for a body that is not a JSON object, e.g. an
  /// HTML page from a proxy.
  DataMap _decodeObject(String body) {
    if (jsonDecode(body) case final DataMap json) return json;
    throw const FormatException('Not a JSON object');
  }

  /// Returns `json[coinId]` only if it holds a numeric rate for [currency];
  /// CoinGecko answers 200 with `{}` for unknown coins and currencies.
  DataMap _coinEntry(
    DataMap json,
    String coinId,
    String crypto,
    String currency,
  ) => switch (json[coinId]) {
    final DataMap entry when entry[currency.toLowerCase()] is num => entry,
    _ => throw FormatException('No $crypto price for $coinId'),
  };

  String _coinIdOf(String crypto) =>
      coinGeckoIds[crypto] ??
      (throw ServerException(
        message: 'Unsupported coin: $crypto',
        origin: (
          error: ArgumentError.value(crypto, 'crypto', 'Not in coinGeckoIds'),
          stackTrace: StackTrace.current,
          response: null,
        ),
      ));
}
