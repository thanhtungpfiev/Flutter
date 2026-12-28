import 'dart:ui' show PlatformDispatcher;

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:flutter/foundation.dart' show FlutterError;

/// Sends the errors nobody caught to [logger] (F15). With [printsToConsole],
/// a debug run, the handlers that were there still run, so Flutter prints the
/// error as before; without it nothing is printed (F16).
///
/// Call it once per process: both handlers are global.
void logUncaughtErrors(AppLogger logger, {bool printsToConsole = true}) {
  final previousFramework = FlutterError.onError;
  FlutterError.onError = (details) {
    logger.logUncaught(details.exception, details.stack);
    if (printsToConsole) previousFramework?.call(details);
  };

  final previousPlatform = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    logger.logUncaught(error, stackTrace);
    // `true`: handled, so the engine does not print it either.
    if (!printsToConsole) return true;
    // `false` makes the engine print the error itself.
    return previousPlatform?.call(error, stackTrace) ?? false;
  };
}
