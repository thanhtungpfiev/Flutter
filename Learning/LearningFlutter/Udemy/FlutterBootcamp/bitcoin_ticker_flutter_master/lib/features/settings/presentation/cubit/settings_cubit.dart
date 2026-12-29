import 'dart:async';

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/platform/folder_opener.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/save_console_log_level.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/save_file_log_level.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'settings_state.dart';

/// What the settings and the console level panels show and do (F16).
///
/// Each method emits for itself: the line about the state names the method
/// that called `emit` (F17).
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({
    required AppLogger logger,
    required SaveFileLogLevel saveFileLogLevel,
    required SaveConsoleLogLevel saveConsoleLogLevel,
    required FolderOpener openFolder,
    required this.version,
  }) : _logger = logger,
       _saveFileLogLevel = saveFileLogLevel,
       _saveConsoleLogLevel = saveConsoleLogLevel,
       _openFolder = openFolder,
       super(
         SettingsState(
           fileLevel: logger.fileLevel,
           consoleLevel: logger.consoleLevel,
           fileStatus: logger.fileStatus,
         ),
       ) {
    // A method, not a closure here: that is what the log line then names.
    _statusChanges = logger.fileStatusChanges.listen(_onFileStatus);
  }

  final AppLogger _logger;
  final SaveFileLogLevel _saveFileLogLevel;
  final SaveConsoleLogLevel _saveConsoleLogLevel;
  final FolderOpener _openFolder;

  /// The whole `appVersion`; the panel shows it without the build number.
  final String version;

  late final StreamSubscription<LogFileStatus> _statusChanges;

  /// Which measuring is the latest one.
  int _sizeRead = 0;
  bool _isOpeningFolder = false;

  bool get hasConsole => _logger.hasConsole;

  void selectFileLevel(LogThreshold level) {
    if (level == state.fileLevel) return;
    // The log first: it writes the change at the old level.
    _logger.setFileLevel(level);
    emit(
      SettingsState(
        fileLevel: level,
        consoleLevel: state.consoleLevel,
        fileStatus: state.fileStatus,
        size: state.size,
        isReadingSize: state.isReadingSize,
      ),
    );
    unawaited(_saveFileLogLevel(level));
  }

  void selectConsoleLevel(LogThreshold level) {
    if (level == state.consoleLevel) return;
    _logger.setConsoleLevel(level);
    emit(
      SettingsState(
        fileLevel: state.fileLevel,
        consoleLevel: level,
        fileStatus: state.fileStatus,
        size: state.size,
        isReadingSize: state.isReadingSize,
      ),
    );
    unawaited(_saveConsoleLogLevel(level));
  }

  /// Measures the log files; nothing to measure while they cannot be written.
  Future<void> readLogSize() async {
    if (state.cannotWrite) return;
    final read = ++_sizeRead;
    emit(
      SettingsState(
        fileLevel: state.fileLevel,
        consoleLevel: state.consoleLevel,
        fileStatus: state.fileStatus,
        isReadingSize: true,
      ),
    );
    final size = await _logger.measureFiles();
    if (isClosed || read != _sizeRead) return;
    emit(
      SettingsState(
        fileLevel: state.fileLevel,
        consoleLevel: state.consoleLevel,
        fileStatus: state.fileStatus,
        size: size,
      ),
    );
  }

  Future<void> openLogFolder() async {
    if (_isOpeningFolder) return;
    _isOpeningFolder = true;
    try {
      // A folder that cannot be created shows through the file status.
      final path = await _logger.prepareFolder();
      if (path != null) await _openFolder(path);
    } catch (e, stackTrace) {
      _logger.log(
        LogLevel.warning,
        'Could not open the log folder',
        error: e,
        stackTrace: stackTrace,
      );
    } finally {
      _isOpeningFolder = false;
    }
  }

  @override
  void onChange(Change<SettingsState> change) {
    super.onChange(change);
    _logger.log(
      LogLevel.info,
      'State changed to ${change.nextState.runtimeType}',
      forCaller: true,
    );
  }

  @override
  Future<void> close() {
    // Not awaited: the future of a broadcast subscription belongs to the root
    // zone, which the fake time of a widget test never runs.
    unawaited(_statusChanges.cancel());
    return super.close();
  }

  void _onFileStatus(LogFileStatus status) {
    final isBack = state.cannotWrite && !status.cannotWrite;
    emit(
      SettingsState(
        fileLevel: state.fileLevel,
        consoleLevel: state.consoleLevel,
        fileStatus: status,
        size: state.size,
        isReadingSize: state.isReadingSize,
      ),
    );
    if (isBack) unawaited(readLogSize());
  }
}
