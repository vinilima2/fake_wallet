import 'dart:convert';
import 'dart:io';

class MarketQuotes {
  final double? btcBrl;
  final double? usdBrl;

  const MarketQuotes({this.btcBrl, this.usdBrl});
}

class QuoteService {
  static const String _awesomeApiUrl =
      'https://economia.awesomeapi.com.br/json/last/BTC-BRL,USD-BRL';

  Future<MarketQuotes> fetchQuotes() async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.getUrl(Uri.parse(_awesomeApiUrl));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close();

      if (response.statusCode != HttpStatus.ok) {
        throw HttpException(
          'Failed to load quotes (HTTP ${response.statusCode})',
          uri: Uri.parse(_awesomeApiUrl),
        );
      }

      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body) as Map<String, dynamic>;

      final btcBid = decoded['BTCBRL']?['bid']?.toString();
      final usdBid = decoded['USDBRL']?['bid']?.toString();

      return MarketQuotes(
        btcBrl: btcBid != null ? double.tryParse(btcBid) : null,
        usdBrl: usdBid != null ? double.tryParse(usdBid) : null,
      );
    } finally {
      client.close(force: true);
    }
  }
}
