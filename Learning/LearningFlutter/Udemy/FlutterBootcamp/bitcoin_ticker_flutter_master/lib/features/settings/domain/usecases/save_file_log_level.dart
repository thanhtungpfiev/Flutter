import 'package:bitcoin_ticker/core/usecase/usecase.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/settings/domain/repositories/settings_repository.dart';
import 'package:fpdart/fpdart.dart';

class SaveFileLogLevel implements UseCase<Unit, LogThreshold> {
  const SaveFileLogLevel(this._repository);

  final SettingsRepository _repository;

  @override
  ResultVoid call(LogThreshold level) => _repository.saveFileLogLevel(level);
}
