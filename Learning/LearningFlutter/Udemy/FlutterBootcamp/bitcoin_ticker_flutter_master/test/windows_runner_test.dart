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

  // A title bar message under a wrong name is dropped in silence (F14), so
  // only reading the source catches a typo.
  test('listens to the title bar channel of the app', () {
    final runner = File('windows/runner/flutter_window.cpp').readAsStringSync();

    expect(runner, contains('"bitcoin_ticker/title_bar"'));
    expect(runner, contains('"setDark"'));
  });

  // Left to the base class, a new accent colour or wallpaper would put the
  // title bar back on the mode of Windows, over Light or Dark (F14).
  test('keeps the title bar when Windows changes its colours', () {
    final runner = File('windows/runner/flutter_window.cpp').readAsStringSync();

    expect(
      runner,
      matches(
        RegExp(
          r'case WM_DWMCOLORIZATIONCOLORCHANGED:\s*(//[^\n]*\n\s*)*return 0;',
        ),
      ),
    );
  });
}
