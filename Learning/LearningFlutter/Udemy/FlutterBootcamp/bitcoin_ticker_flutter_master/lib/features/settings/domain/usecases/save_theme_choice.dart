import 'package:bitcoin_ticker/core/usecase/usecase.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/settings/domain/repositories/settings_repository.dart';
import 'package:fpdart/fpdart.dart';

class SaveThemeChoice implements UseCase<Unit, ThemeChoice> {
  const SaveThemeChoice(this._repository);

  final SettingsRepository _repository;

  @override
  ResultVoid call(ThemeChoice choice) => _repository.saveThemeChoice(choice);
}
