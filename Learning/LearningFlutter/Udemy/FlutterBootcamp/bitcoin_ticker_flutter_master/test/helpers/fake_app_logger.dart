import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';

typedef LogCall = ({
  LogLevel level,
  String message,
  Object? error,
  StackTrace? trace,
});

/// Keeps what was logged.
class FakeAppLogger implements AppLogger {
  final events = <LogCall>[];

  /// What a load wrote, without the lines about the states.
  List<LogCall> get loads => [
    for (final event in events)
      if (!event.message.startsWith('State changed to ')) event,
  ];

  @override
  void start([LogLevels levels = defaultLogLevels]) {}

  @override
  void setFileLevel(LogThreshold level) {}

  @override
  void setConsoleLevel(LogThreshold level) {}

  @override
  void logUncaught(Object error, StackTrace? stackTrace) {}

  @override
  void log(
    LogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
    bool forCaller = false,
  }) => events.add((
    level: level,
    message: message,
    error: error,
    trace: stackTrace,
  ));
}
