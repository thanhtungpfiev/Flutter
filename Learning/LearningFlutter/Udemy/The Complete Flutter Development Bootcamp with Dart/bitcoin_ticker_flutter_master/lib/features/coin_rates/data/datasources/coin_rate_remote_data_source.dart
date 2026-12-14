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

      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode != 200) {
        throw ServerException(
          message: response.statusCode == 429
              ? 'Too many requests, try again in a minute'
              : 'Failed to load coin rates',
          statusCode: '${response.statusCode}',
        );
      }

      final json = jsonDecode(response.body) as DataMap;
      return [
        for (var i = 0; i < cryptos.length; i++)
          CoinRateModel.fromJson(
            json[coinIds[i]] as DataMap,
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
    } catch (e) {
      throw ServerException(message: e.toString(), statusCode: '500');
    }
  }

  String _coinIdOf(String crypto) =>
      coinGeckoIds[crypto] ??
      (throw ServerException(message: 'Unsupported coin: $crypto'));
}
