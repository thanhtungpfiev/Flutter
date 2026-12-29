part of 'settings_cubit.dart';

/// A few values that change on their own, so one class and no stages.
class SettingsState extends Equatable {
  const SettingsState({
    required this.fileLevel,
    required this.consoleLevel,
    required this.fileStatus,
    this.size,
    this.isReadingSize = false,
  });

  final LogThreshold fileLevel;
  final LogThreshold consoleLevel;
  final LogFileStatus fileStatus;

  /// The bytes of all log files; `null` before they are measured, while they
  /// are, and when they cannot be read.
  final int? size;
  final bool isReadingSize;

  bool get cannotWrite => fileStatus.cannotWrite;

  /// `null` when nothing is being written.
  String? get logFileName =>
      fileLevel == LogThreshold.off || cannotWrite ? null : fileStatus.fileName;

  @override
  List<Object?> get props => [
    fileLevel,
    consoleLevel,
    fileStatus,
    size,
    isReadingSize,
  ];
}
