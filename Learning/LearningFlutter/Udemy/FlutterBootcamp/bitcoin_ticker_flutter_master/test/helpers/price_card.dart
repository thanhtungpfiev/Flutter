import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The price card that shows [coin]'s code, [price] and [currency], each as a
/// text of its own.
///
/// One walk over each card's texts: nesting `find.ancestor` instead makes the
/// test suite many times slower.
Finder priceCard(String coin, String price, String currency) =>
    find.byElementPredicate((element) {
      if (element.widget is! CryptoCard) return false;
      final texts = <String>{};
      void visit(Element child) {
        if (child.widget case Text(:final data?)) texts.add(data);
        child.visitChildren(visit);
      }

      element.visitChildren(visit);
      return texts.containsAll([coin, price, currency]);
    }, description: '$coin card showing $price $currency');
