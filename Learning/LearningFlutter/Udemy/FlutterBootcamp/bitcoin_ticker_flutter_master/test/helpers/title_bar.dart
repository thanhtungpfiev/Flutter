import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _channel = MethodChannel('bitcoin_ticker/title_bar');

/// The window of the app as far as its title bar goes (F14): gives back the
/// argument of every `setDark` the app sends, added as it is sent. With
/// [refuses] each one is still recorded, but answered with a
/// [PlatformException]. Removed when the test ends; calling it again starts a
/// new list.
List<bool> recordTitleBar(WidgetTester tester, {bool refuses = false}) {
  final sent = <bool>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_channel, (call) async {
    if (call.method == 'setDark') sent.add(call.arguments as bool);
    if (refuses) throw PlatformException(code: 'refused');
    return null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
  return sent;
}
