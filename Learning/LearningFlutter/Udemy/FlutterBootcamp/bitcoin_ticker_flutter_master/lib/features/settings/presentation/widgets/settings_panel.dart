import 'dart:async';
import 'dart:math';

import 'package:bitcoin_ticker/core/ui/app_colors.dart';
import 'package:bitcoin_ticker/core/ui/glass_panel.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:bitcoin_ticker/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:bitcoin_ticker/features/settings/presentation/formatters/settings_formatter.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/log_level_picker.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/panel_frame.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/theme_picker.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

const _cannotWrite = 'Cannot write to the log folder';

/// The settings of the app (F16): the theme (F14), the level of the log file,
/// and what there is to know about the files.
class SettingsPanel extends StatefulWidget {
  const SettingsPanel({
    super.key,
    required this.isSmall,
    required this.showsRing,
    required this.onClosed,
  });

  final bool isSmall;
  final bool showsRing;
  final VoidCallback onClosed;

  @override
  State<SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<SettingsPanel> {
  final _openFocus = FocusNode();

  @override
  void dispose() {
    _openFocus.dispose();
    super.dispose();
  }

  void _onCannotWrite(BuildContext context, SettingsState state) {
    if (!state.cannotWrite) return;
    // The button is about to be locked. It is the last stop, so the next one
    // is the close button.
    if (_openFocus.enclosingScope?.focusedChild == _openFocus) {
      _openFocus.nextFocus();
    }
    // Flutter ignores `liveRegion` on Windows.
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        _cannotWrite,
        TextDirection.ltr,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SettingsCubit, SettingsState>(
      listenWhen: (previous, current) =>
          previous.cannotWrite != current.cannotWrite,
      listener: _onCannotWrite,
      builder: (context, state) => PanelFrame(
        title: 'Settings',
        isSmall: widget.isSmall,
        showsRing: widget.showsRing,
        onClosed: widget.onClosed,
        children: [
          BlocBuilder<ThemeCubit, ThemeChoice>(
            builder: (context, theme) => ThemePicker(
              selected: theme,
              isSmall: widget.isSmall,
              showsRing: widget.showsRing,
              onSelected: context.read<ThemeCubit>().select,
            ),
          ),
          LogLevelPicker(
            name: 'Log level',
            showsLabel: true,
            offDescription: 'Nothing is written to the log',
            selected: state.fileLevel,
            isSmall: widget.isSmall,
            showsRing: widget.showsRing,
            onSelected: context.read<SettingsCubit>().selectFileLevel,
          ),
          // Under the glass, so its texts are measured with their own style.
          Builder(builder: (context) => _info(context, state)),
          Align(
            alignment: Alignment.centerLeft,
            child: _openButton(context, isLocked: state.cannotWrite),
          ),
        ],
      ),
    );
  }

  TextStyle _style(Color color) => TextStyle(
    color: color,
    fontSize: widget.isSmall ? 13 : 14,
    letterSpacing: 0,
    height: kTextHeightNone,
  );

  Widget _info(BuildContext context, SettingsState state) {
    final colors = AppColors.of(context);
    final size = state.size;
    final lines = [
      ('Version', formatVersion(context.read<SettingsCubit>().version)),
      ('Log file', state.logFileName ?? 'None'),
      ('Folder', r'%LOCALAPPDATA%\bitcoin_ticker\logs'),
      (
        'Size',
        state.cannotWrite
            ? 'Unknown'
            : state.isReadingSize
            ? ''
            : size == null
            ? 'Unknown'
            : formatLogSize(size),
      ),
    ];
    // Too large for one row of levels is too large for two columns here.
    final isStacked = stacksLogLevels(context, isSmall: widget.isSmall);
    final labelWidth = isStacked
        ? null
        : _widestOf(context, colors, [for (final (label, _) in lines) label]);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        if (state.cannotWrite) _warning(colors),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: isStacked
              ? 6
              : widget.isSmall
              ? 3
              : 5,
          children: [
            for (final (label, value) in lines)
              _line(colors, label, value, labelWidth: labelWidth),
          ],
        ),
      ],
    );
  }

  double _widestOf(
    BuildContext context,
    AppColors colors,
    List<String> labels,
  ) {
    final style = DefaultTextStyle.of(
      context,
    ).style.merge(_style(colors.mutedText));
    var widest = 0.0;
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      widest = max(widest, painter.width);
      painter.dispose();
    }
    return widest.ceilToDouble();
  }

  /// Read as one by a screen reader. With no [labelWidth] the label lies above
  /// the value.
  Widget _line(
    AppColors colors,
    String label,
    String value, {
    required double? labelWidth,
  }) {
    final name = Text(label, style: _style(colors.mutedText));
    final text = Text(value, style: _style(colors.text));
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '$label, $value',
      child: labelWidth == null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [name, text],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: widget.isSmall ? 8 : 14,
              children: [
                SizedBox(width: labelWidth, child: name),
                Expanded(child: text),
              ],
            ),
    );
  }

  Widget _warning(AppColors colors) {
    return Row(
      spacing: 8,
      children: [
        Icon(Icons.warning_amber_rounded, size: 16, color: colors.warning),
        Expanded(
          child: Text(
            _cannotWrite,
            style: _style(colors.warning).copyWith(fontSize: 14),
          ),
        ),
      ],
    );
  }

  Widget _openButton(BuildContext context, {required bool isLocked}) {
    final colors = AppColors.of(context);
    final color = WidgetStateProperty.resolveWith(
      (states) =>
          states.contains(WidgetState.hovered) ? colors.text : colors.action,
    );
    return Opacity(
      opacity: isLocked ? 0.45 : 1,
      child: TextButton(
        focusNode: _openFocus,
        style: ButtonStyle(
          foregroundColor: color,
          iconColor: color,
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.hovered)
                ? colors.controlFillHovered
                : colors.controlFill,
          ),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 18),
          ),
          side: widget.showsRing ? focusRing(colors) : null,
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: isLocked
            ? null
            : () => unawaited(context.read<SettingsCubit>().openLogFolder()),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Icon(Icons.folder_open, size: 18),
            Flexible(
              // On the Text: a ButtonStyle text style loses the font family.
              child: Text(
                'Open log folder',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                  height: kTextHeightNone,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
