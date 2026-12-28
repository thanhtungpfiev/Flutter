import 'package:bitcoin_ticker/core/logging/source_location.dart';
import 'package:flutter_test/flutter_test.dart';

const _logger =
    '#0      AppLogger._record '
    '(package:bitcoin_ticker/core/logging/app_logger.dart:10:5)\n'
    '#1      AppLogger.log '
    '(package:bitcoin_ticker/core/logging/app_logger.dart:20:3)\n';

void main() {
  group('F17 the location in a stack trace', () {
    final frames = <String, (String, String, String)>{
      'a method of a class': (
        'LocalStore.read',
        'core/storage/local_store.dart',
        'local_store.dart:24 LocalStore.read',
      ),
      'a top level function': (
        'createApp',
        'main.dart',
        'main.dart:24 createApp',
      ),
      'nested closures': (
        'LocalStore.read.<anonymous closure>.<anonymous closure>',
        'core/storage/local_store.dart',
        'local_store.dart:24 LocalStore.read',
      ),
      'a constructor': (
        'new LocalStore',
        'core/storage/local_store.dart',
        'local_store.dart:24 LocalStore.new',
      ),
      'a named constructor': (
        'new LogEntry.appStarted',
        'core/logging/log_entry.dart',
        'log_entry.dart:24 LogEntry.appStarted',
      ),
      'an extension': (
        'CoinMapper.toEntity',
        'a/coin_mapper.dart',
        'coin_mapper.dart:24 CoinMapper.toEntity',
      ),
    };
    for (final MapEntry(key: kind, value: (member, path, expected))
        in frames.entries) {
      // The release build writes no column.
      for (final column in [':47', '']) {
        test('reads file, line and function: $kind, column "$column"', () {
          expect(
            callSiteIn(
              '$_logger#2      $member '
              '(package:bitcoin_ticker/$path:24$column)\n',
            ),
            expected,
          );
        });
      }
    }

    test('skips lines that are not frames', () {
      expect(
        callSiteIn(
          'Warning: not a frame\n'
          '$_logger'
          '<asynchronous suspension>\n'
          '#2      noLine (package:bitcoin_ticker/a.dart)\n'
          '#3      real (package:bitcoin_ticker/b.dart:7:1)\n',
        ),
        'b.dart:7 real',
      );
    });

    const writer =
        '#2      Store._warn.<anonymous closure> '
        '(package:bitcoin_ticker/core/store.dart:90:5)\n'
        '#3      Either.fold (package:fpdart/src/either.dart:1:1)\n'
        '#4      Store._warn (package:bitcoin_ticker/core/store.dart:88:5)\n';

    test('forCaller skips the writer, its closures and other packages', () {
      const trace =
          '$_logger$writer'
          '#5      Cubit.emit (package:bloc/src/cubit.dart:2:2)\n'
          '#6      Store.read.<anonymous closure> '
          '(package:bitcoin_ticker/core/store.dart:40:7)\n';

      expect(callSiteIn(trace, forCaller: true), 'store.dart:40 Store.read');
      expect(callSiteIn(trace), 'store.dart:90 Store._warn');
    });

    test('forCaller takes a function of a test file for one of the app', () {
      expect(
        callSiteIn(
          '$_logger$writer'
          '#5      main.work (file:///C:/p/test/a_test.dart:3:1)\n',
          forCaller: true,
        ),
        'a_test.dart:3 main.work',
      );
    });

    test('forCaller gives nothing when no other function of the app is on the '
        'stack', () {
      expect(
        callSiteIn(
          '$_logger$writer'
          '#5      Zone.run (dart:async/zone.dart:1:1)\n',
          forCaller: true,
        ),
        isNull,
      );
    });

    final unreadable = {
      'empty': '',
      'stripped':
          'Warning: This VM has been configured to produce stack traces\n'
          '*** *** ***\n'
          '    #00 abs 00007ff6 virt 0000000000001234 _kDartSnapshot+0x12\n',
      'unreadable': '#0 one\n#1 two',
    };
    for (final MapEntry(key: kind, value: trace) in unreadable.entries) {
      test('gives nothing for a stack trace that is $kind', () {
        expect(callSiteIn(trace), isNull);
        expect(callSiteIn(trace, forCaller: true), isNull);
        expect(errorSiteIn(trace), isNull);
      });
    }

    test('takes the first frame of the app for an error, else the first '
        'frame', () {
      const framework =
          '#0      State.setState (package:flutter/src/framework.dart:12:3)\n';
      const app =
          '#1      Price.build (package:bitcoin_ticker/a/price.dart:5:2)\n';

      expect(errorSiteIn('$framework$app'), 'price.dart:5 Price.build');
      expect(errorSiteIn(framework), 'framework.dart:12 State.setState');
    });
  });
}
