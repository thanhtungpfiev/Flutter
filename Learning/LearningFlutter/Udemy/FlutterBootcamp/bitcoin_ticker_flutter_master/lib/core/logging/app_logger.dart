import 'dart:convert';

import 'package:bitcoin_ticker/core/logging/log_entry.dart';
import 'package:bitcoin_ticker/core/logging/log_file_writer.dart';
import 'package:bitcoin_ticker/core/logging/source_location.dart';
import 'package:bitcoin_ticker/core/utils/gmt_offset.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:file/file.dart';

export 'log_entry.dart' show LogLevel;
export 'log_file_writer.dart' show LogFileStatus;

/// The diagnostic log (F15, F16). Its calls only queue: they never throw and
/// give nothing to wait for, so the app behaves the same whatever the disk
/// does.
///
/// Events are held until [start] says which levels to take them at, so that
/// the saved level applies from the first line.
class AppLogger {
  /// [folderPath] is the folder of the log files; with `null` no file is
  /// written. [localAppDataPath] holds the Windows user name, so it is written
  /// as `%LOCALAPPDATA%`. [console] receives each event once, stack trace
  /// included; with `null` nothing is printed.
  AppLogger({
    required FileSystem fileSystem,
    required String? folderPath,
    required String? localAppDataPath,
    required String appVersion,
    required Clock now,
    Duration Function(DateTime time) gmtOffsetAt = machineGmtOffsetAt,
    Duration stuckAfter = const Duration(seconds: 30),
    void Function(String event)? console,
  }) : _appVersion = appVersion,
       _now = now,
       _gmtOffsetAt = gmtOffsetAt,
       _console = console,
       _privatePath = _patternOf(localAppDataPath) {
    if (folderPath == null) return;
    _writer = LogFileWriter(
      fileSystem: fileSystem,
      folderPath: folderPath,
      appVersion: appVersion,
      now: _time,
      stuckAfter: stuckAfter,
    );
  }

  static const maxTotalBytes = LogFileWriter.maxTotalBytes;

  final String _appVersion;
  final Clock _now;
  final Duration Function(DateTime time) _gmtOffsetAt;
  final void Function(String event)? _console;
  final RegExp? _privatePath;
  LogFileWriter? _writer;

  LogThreshold _fileLevel = defaultLogLevels.file;
  LogThreshold _consoleLevel = defaultLogLevels.console;

  /// The events from before [start]; `null` once started.
  List<({LogEntry entry, bool toConsole})>? _held = [];

  LogThreshold get fileLevel => _fileLevel;
  LogThreshold get consoleLevel => _consoleLevel;

  /// Whether the app was built with a console, as from source code (F16).
  bool get hasConsole => _console != null;

  LogFileStatus get fileStatus =>
      _writer?.fileStatus ?? (fileName: null, cannotWrite: true);

  Stream<LogFileStatus> get fileStatusChanges =>
      _writer?.fileStatusChanges ?? const Stream.empty(broadcast: true);

  Future<int?> measureFiles() async => _writer?.measureFiles();

  Future<String?> prepareFolder() async => _writer?.prepareFolder();

  /// Says that the app has just been opened, and at which levels it logs;
  /// does nothing the second time.
  void start([LogLevels levels = defaultLogLevels]) {
    final held = _held;
    if (held == null) return;
    _held = null;
    _fileLevel = levels.file;
    _consoleLevel = levels.console;
    try {
      // Not later than the events that follow it.
      final time = held.isEmpty ? _time() : held.first.entry.time;
      if (_fileLevel == LogThreshold.off) {
        _writer?.cleanUp(_time());
      } else {
        _writer?.start(time);
      }
      // The writer makes its own copy of this line, at any level but `off`.
      final started = LogEntry.appStarted(time, _appVersion);
      if (_consoleTakes(started.level)) _print(started);
    } catch (_) {
      // A log that fails must not be noticed.
    }
    for (final (:entry, :toConsole) in held) {
      _emit(entry, toConsole: toConsole);
    }
  }

  /// Only after [start]. The change itself is written whatever the two levels
  /// of the file are, so it is the last line before `off`.
  void setFileLevel(LogThreshold level) {
    final old = _fileLevel;
    if (level == old) return;
    try {
      final line = _entry(
        LogLevel.info,
        'Log level changed from ${_titleOf(old)} to ${_titleOf(level)}',
        location: callSiteIn(StackTrace.current.toString()),
      );
      _writer?.add(line);
      if (_consoleTakes(line.level)) _print(line);
    } catch (_) {
      // The new level applies even without its line.
    }
    _fileLevel = level;
  }

  /// Only after [start].
  void setConsoleLevel(LogThreshold level) => _consoleLevel = level;

  /// The line says where it was called from (F17). A function that only writes
  /// for the one that called it passes [forCaller], and the line names that
  /// one.
  void log(
    LogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
    bool forCaller = false,
  }) => _record(
    level,
    message,
    error: error,
    stackTrace: stackTrace,
    toConsole: true,
    locate: (_) =>
        callSiteIn(StackTrace.current.toString(), forCaller: forCaller),
  );

  /// For an error nobody caught: to the file only, because Flutter prints it
  /// itself.
  void logUncaught(Object error, StackTrace? stackTrace) => _record(
    LogLevel.error,
    'Uncaught error',
    error: error,
    stackTrace: stackTrace,
    toConsole: false,
    locate: errorSiteIn,
  );

  void _record(
    LogLevel level,
    String message, {
    required Object? error,
    required StackTrace? stackTrace,
    required bool toConsole,
    required String? Function(String trace) locate,
  }) {
    final held = _held;
    // Nothing is built for an event that goes nowhere.
    final wanted = held != null
        ? _writer != null || (toConsole && _console != null)
        : _fileTakes(level) || (toConsole && _consoleTakes(level));
    if (!wanted) return;
    try {
      final trace = _textOfTrace(stackTrace);
      final entry = _entry(
        level,
        message,
        location: locate(trace),
        error: error,
        trace: trace,
      );
      if (held != null) {
        held.add((entry: entry, toConsole: toConsole));
      } else {
        _emit(entry, toConsole: toConsole);
      }
    } catch (_) {
      // For example the error's own `toString()` throws.
    }
  }

  void _emit(LogEntry entry, {required bool toConsole}) {
    try {
      if (_fileTakes(entry.level)) _writer?.add(entry);
    } catch (_) {
      // A log that fails must not be noticed.
    }
    if (toConsole && _consoleTakes(entry.level)) _print(entry);
  }

  bool _fileTakes(LogLevel level) =>
      _writer != null && level.index >= _fileLevel.index;

  bool _consoleTakes(LogLevel level) =>
      _console != null && level.index >= _consoleLevel.index;

  /// Called at once, not through the writer: a disk that fails or hangs does
  /// not hold the console back.
  void _print(LogEntry entry) {
    try {
      _console?.call(_colored(entry));
    } catch (_) {
      // Nor does a console that fails stop the file.
    }
  }

  /// Each line on its own: what Flutter prints between two of them keeps its
  /// own color (F17).
  static String _colored(LogEntry entry) {
    final color = switch (entry.level) {
      LogLevel.debug => 90,
      LogLevel.info => 32,
      LogLevel.warning => 33,
      LogLevel.error => 31,
    };
    return [
      for (final line in entry.text.split('\n')) '\x1B[${color}m$line\x1B[0m',
    ].join('\n');
  }

  LogEntry _entry(
    LogLevel level,
    String message, {
    required String? location,
    Object? error,
    String trace = '',
  }) {
    final time = _time();
    // One line, so that the stack trace sits right under it and text from
    // outside cannot pass for a line of the log. Nor can it bring a color of
    // its own into the file or the console (F17).
    var text = error == null
        ? message
        : '$message: ${error.runtimeType}: ${_textOf(error)}';
    text = text.replaceAll(RegExp(r'[\r\n\x1B]+'), ' ');
    if (location != null) text = '[$location] $text';
    if (trace.isNotEmpty) text = '$text\n$trace';
    final privatePath = _privatePath;
    if (privatePath != null) {
      text = text.replaceAll(privatePath, '%LOCALAPPDATA%');
    }
    return LogEntry(time, level, text);
  }

  /// A stack trace that cannot be printed counts as none, so its event is kept.
  static String _textOfTrace(StackTrace? trace) {
    try {
      return trace?.toString().trimRight() ?? '';
    } catch (_) {
      return '';
    }
  }

  static String _titleOf(LogThreshold level) =>
      '${level.name[0].toUpperCase()}${level.name.substring(1)}';

  /// A `FormatException` prints part of what it was reading, which may hold
  /// prices, so only what went wrong and where is kept.
  static String _textOf(Object error) => error is FormatException
      ? '${FormatException(error.message, null, error.offset)}'
      : '$error';

  LogTime _time() {
    final now = _now().toUtc();
    final offset = _gmtOffsetAt(now);
    return (wall: now.add(offset), gmtOffset: offset);
  }

  /// Matches [path] however an error text or a stack trace may write it: with
  /// either separator, single, doubled or `%XX` encoded, in any case, and with
  /// any character outside ASCII letters and digits as `%XX` of its UTF-8.
  static RegExp? _patternOf(String? path) {
    final parts = [
      for (final part in (path ?? '').split(RegExp(r'[\\/]')))
        if (part.isNotEmpty) part,
    ];
    if (parts.isEmpty) return null;
    final plain = RegExp(r'[A-Za-z0-9]');
    String character(int rune) {
      final char = String.fromCharCode(rune);
      if (plain.hasMatch(char)) return char;
      final encoded = [
        for (final byte in utf8.encode(char))
          '%${byte.toRadixString(16).padLeft(2, '0')}',
      ].join();
      return '(?:${RegExp.escape(char)}|$encoded)';
    }

    return RegExp(
      [
        for (final part in parts) part.runes.map(character).join(),
      ].join(r'(?:\\|/|%5C|%2F)+'),
      caseSensitive: false,
      unicode: true,
    );
  }
}
