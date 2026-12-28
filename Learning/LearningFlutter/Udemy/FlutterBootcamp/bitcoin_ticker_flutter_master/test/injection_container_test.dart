import 'dart:io';

import 'package:bitcoin_ticker/injection_container.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the app version is the version of pubspec.yaml', () {
    final declared = RegExp(
      r'^version:\s*(\S+)',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1);

    expect(appVersion, declared);
  });
}
