import 'dart:async';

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
  LogThreshold fileLevel = defaultLogLevels.file;

  @override
  LogThreshold consoleLevel = defaultLogLevels.console;

  @override
  bool hasConsole = false;

  @override
  LogFileStatus fileStatus = (fileName: null, cannotWrite: false);

  /// Sends a new [fileStatus] as the real log does.
  final statusChanges = StreamController<LogFileStatus>.broadcast(sync: true);

  @override
  Stream<LogFileStatus> get fileStatusChanges => statusChanges.stream;

  void report(LogFileStatus status) {
    fileStatus = status;
    statusChanges.add(status);
  }

  /// What the next measuring answers.
  Future<int?> Function() measure = () async => 0;
  int measurings = 0;

  @override
  Future<int?> measureFiles() {
    measurings++;
    return measure();
  }

  /// What preparing the folder answers.
  Future<String?> Function() prepare = () async => r'C:\logs';

  @override
  Future<String?> prepareFolder() => prepare();

  @override
  void start([LogLevels levels = defaultLogLevels]) {}

  @override
  void setFileLevel(LogThreshold level) => fileLevel = level;

  @override
  void setConsoleLevel(LogThreshold level) => consoleLevel = level;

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
