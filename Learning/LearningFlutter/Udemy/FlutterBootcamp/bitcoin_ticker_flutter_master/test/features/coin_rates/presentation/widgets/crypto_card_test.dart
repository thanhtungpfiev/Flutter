import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpCard(WidgetTester tester, {required String price}) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CryptoCard(cryptoCurrency: 'BTC', price: price),
        ),
      ),
    );
  }

  testWidgets('shows "1 <coin> = <price>"', (tester) async {
    await pumpCard(tester, price: '41,080.00 EUR');

    expect(find.text('1 BTC = 41,080.00 EUR'), findsOneWidget);
  });

  testWidgets('shows the placeholder price unchanged', (tester) async {
    await pumpCard(tester, price: '? EUR');

    expect(find.text('1 BTC = ? EUR'), findsOneWidget);
  });
}
