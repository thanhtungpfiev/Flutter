import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // The window has no app name inside it, so the title bar of Windows is the
  // only place that shows it. It must be the name the user manual uses.
  test('names the window Coin Ticker', () {
    final runner = File('windows/runner/main.cpp').readAsStringSync();
    final titles = RegExp(
      r'^  if \(!window\.Create\(L"([^"]*)",',
      multiLine: true,
    ).allMatches(runner).map((match) => match.group(1));

    expect(titles, ['Coin Ticker']);
  });
}
