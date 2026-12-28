import 'package:bitcoin_ticker/core/usecase/usecase.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/settings/domain/repositories/settings_repository.dart';
import 'package:fpdart/fpdart.dart';

class SaveConsoleLogLevel implements UseCase<Unit, LogThreshold> {
  const SaveConsoleLogLevel(this._repository);

  final SettingsRepository _repository;

  @override
  ResultVoid call(LogThreshold level) => _repository.saveConsoleLogLevel(level);
}
