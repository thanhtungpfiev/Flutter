import 'package:bitcoin_ticker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/log_level_picker.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/panel_frame.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The level of the console, only in an app run from source code (F16).
class ConsoleLevelPanel extends StatelessWidget {
  const ConsoleLevelPanel({
    super.key,
    required this.isSmall,
    required this.showsRing,
    required this.onClosed,
  });

  final bool isSmall;
  final bool showsRing;
  final VoidCallback onClosed;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) => PanelFrame(
        title: 'Console log level',
        isSmall: isSmall,
        showsRing: showsRing,
        onClosed: onClosed,
        children: [
          LogLevelPicker(
            name: 'Console log level',
            showsLabel: false,
            offDescription: 'Nothing is printed to the console',
            selected: state.consoleLevel,
            isSmall: isSmall,
            showsRing: showsRing,
            onSelected: context.read<SettingsCubit>().selectConsoleLevel,
          ),
        ],
      ),
    );
  }
}
