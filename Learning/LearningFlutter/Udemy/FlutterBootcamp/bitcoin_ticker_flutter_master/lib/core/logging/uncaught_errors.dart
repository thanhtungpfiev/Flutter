import 'dart:ui' show PlatformDispatcher;

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:flutter/foundation.dart' show FlutterError;

/// Sends the errors nobody caught to [logger] (F15). The handlers that were
/// there still run, so a debug run prints to the console as before.
///
/// Call it once per process: both handlers are global.
void logUncaughtErrors(AppLogger logger) {
  final previousFramework = FlutterError.onError;
  FlutterError.onError = (details) {
    logger.log(
      LogLevel.error,
      'Uncaught error',
      error: details.exception,
      stackTrace: details.stack,
    );
    previousFramework?.call(details);
  };

  final previousPlatform = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    logger.log(
      LogLevel.error,
      'Uncaught error',
      error: error,
      stackTrace: stackTrace,
    );
    // `false` makes the engine print the error itself.
    return previousPlatform?.call(error, stackTrace) ?? false;
  };
}
