import 'dart:convert' as convert;

import 'package:http/http.dart' as http;

const List<String> currenciesList = [
  'AUD',
  'BRL',
  'CAD',
  'CNY',
  'EUR',
  'GBP',
  'HKD',
  'IDR',
  'ILS',
  'INR',
  'JPY',
  'MXN',
  'NOK',
  'NZD',
  'PLN',
  'RON',
  'RUB',
  'SEK',
  'SGD',
  'USD',
  'ZAR'
];

const List<String> cryptoList = [
  'BTC',
  'ETH',
  'LTC',
];

// CoinGecko identifies coins by id rather than ticker symbol.
const Map<String, String> coinGeckoIds = {
  'BTC': 'bitcoin',
  'ETH': 'ethereum',
  'LTC': 'litecoin',
};

class CoinData {
  /// Returns the rate of every coin in [cryptoList] (same order) in [quote],
  /// using a single request to stay within CoinGecko's free rate limit.
  Future<List<String>> getCoinRates(String quote) async {
    final List<String> coinIds =
        cryptoList.map((crypto) => coinGeckoIds[crypto]!).toList();
    final String currency = quote.toLowerCase();
    final Uri uri = Uri.https('api.coingecko.com', '/api/v3/simple/price', {
      'ids': coinIds.join(','),
      'vs_currencies': currency,
    });

    final response = await http.get(uri);
    if (response.statusCode == 200) {
      var jsonResponse =
          convert.jsonDecode(response.body) as Map<String, dynamic>;
      return coinIds
          .map((id) => (jsonResponse[id][currency] as num).round().toString())
          .toList();
    } else {
      print('Request failed with status: ${response.statusCode}.');
      throw 'Problem with the get request';
    }
  }
}
