import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bitcoin_ticker/core/error/exceptions.dart';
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
    // The first request behind a corporate proxy can take >10s.
    Duration timeout = const Duration(seconds: 30),
  }) : _timeout = timeout;

  final http.Client _client;
  final Duration _timeout;

  static const _offlineMessage = 'No internet connection';
  static const _failedMessage = 'Failed to load coin rates';

  // No status code: the request itself succeeded, only its body is unusable.
  static const _unexpectedResponse = ServerException(
    message: 'Unexpected response from CoinGecko',
  );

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
    try {
      final coinIds = cryptos.map(_coinIdOf).toList();
      // One request for every coin keeps us within the free rate limit.
      final uri = Uri.https('api.coingecko.com', '/api/v3/simple/price', {
        'ids': coinIds.join(','),
        'vs_currencies': currency.toLowerCase(),
      });

      final response = await _get(uri);
      if (response.statusCode != 200) {
        throw ServerException(
          message: response.statusCode == 429
              ? 'Too many requests, try again in a minute'
              : _failedMessage,
          statusCode: '${response.statusCode}',
        );
      }

      final json = _decodeObject(response.body);
      return [
        for (var i = 0; i < cryptos.length; i++)
          CoinRateModel.fromJson(
            _coinEntry(json, coinIds[i], currency),
            crypto: cryptos[i],
            currency: currency,
          ),
      ];
    } on ServerException {
      rethrow;
    } on http.ClientException {
      throw const NetworkException(message: _offlineMessage);
    } on SocketException {
      throw const NetworkException(message: _offlineMessage);
    } on TimeoutException {
      throw const NetworkException(message: 'Request timed out');
    } catch (_) {
      // Last line of defence: anything unforeseen still ends as a Failure
      // instead of leaving the Cubit stuck in Loading, and its details
      // stay out of the UI.
      throw const ServerException(message: _failedMessage);
    }
  }

  /// Like `_client.get`, but the request is aborted once [_timeout] is over,
  /// so a hung one does not stay alive next to the next load. The timeout
  /// covers the body too.
  Future<http.Response> _get(Uri uri) {
    final abort = Completer<void>();
    final request = http.AbortableRequest(
      'GET',
      uri,
      abortTrigger: abort.future,
    );
    return _client
        .send(request)
        .then(http.Response.fromStream)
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

  DataMap _decodeObject(String body) {
    try {
      if (jsonDecode(body) case final DataMap json) return json;
    } on FormatException {
      // Not JSON at all, e.g. an HTML error page from a proxy.
    }
    throw _unexpectedResponse;
  }

  /// Returns `json[coinId]` only if it holds a numeric rate for [currency];
  /// CoinGecko answers 200 with `{}` for unknown coins and currencies.
  DataMap _coinEntry(DataMap json, String coinId, String currency) =>
      switch (json[coinId]) {
        final DataMap entry when entry[currency.toLowerCase()] is num => entry,
        _ => throw _unexpectedResponse,
      };

  String _coinIdOf(String crypto) =>
      coinGeckoIds[crypto] ??
      (throw ServerException(message: 'Unsupported coin: $crypto'));
}
