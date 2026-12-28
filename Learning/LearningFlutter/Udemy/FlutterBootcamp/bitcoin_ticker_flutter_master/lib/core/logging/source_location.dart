/// Reads the `<file>:<line> <function>` of a log line (F17) out of the text of
/// a stack trace. A release build writes no column; a line that is not a frame
/// (an asynchronous gap, a stripped trace) is skipped.
library;

typedef _Frame = ({String uri, String line, String function});

final _framePattern = RegExp(
  r'^#\d+ +(.+) \((.+?):(\d+)(?::\d+)?\)$',
  multiLine: true,
);

const _loggerUri = 'package:bitcoin_ticker/core/logging/app_logger.dart';

/// Where the event being logged comes from, read from the `StackTrace.current`
/// taken inside `AppLogger`: the first frame outside it. With [forCaller] that
/// function only writes for another, so the answer is the next function of the
/// app; `null` when there is none, as naming the writer would point wrong.
String? callSiteIn(String stackTrace, {bool forCaller = false}) {
  final frames = _framesIn(
    stackTrace,
  ).skipWhile((frame) => frame.uri == _loggerUri).toList();
  if (frames.isEmpty) return null;
  final writer = frames.first;
  if (!forCaller) return _locationOf(writer);
  for (final frame in frames) {
    // By name, so the closures of the writer are passed over too.
    if (_isApp(frame) && frame.function != writer.function) {
      return _locationOf(frame);
    }
  }
  return null;
}

/// Where the stack trace of an error nobody caught enters the app's code, or
/// where it starts when it never does.
String? errorSiteIn(String stackTrace) {
  final frames = _framesIn(stackTrace).toList();
  if (frames.isEmpty) return null;
  return _locationOf(frames.firstWhere(_isApp, orElse: () => frames.first));
}

Iterable<_Frame> _framesIn(String stackTrace) => _framePattern
    .allMatches(stackTrace)
    .map(
      (match) =>
          (uri: match[2]!, line: match[3]!, function: _functionOf(match[1]!)),
    );

/// `file:` is the code of `test/`; the app that runs has none.
bool _isApp(_Frame frame) =>
    frame.uri.startsWith('package:bitcoin_ticker/') ||
    frame.uri.startsWith('file:');

/// A closure counts as the function around it, and a constructor is written
/// like any other member.
String _functionOf(String member) {
  final closure = member.indexOf('.<anonymous closure>');
  final name = closure < 0 ? member : member.substring(0, closure);
  if (!name.startsWith('new ')) return name;
  final constructor = name.substring('new '.length);
  return constructor.contains('.') ? constructor : '$constructor.new';
}

String _locationOf(_Frame frame) =>
    '${frame.uri.split('/').last}:${frame.line} ${frame.function}';
