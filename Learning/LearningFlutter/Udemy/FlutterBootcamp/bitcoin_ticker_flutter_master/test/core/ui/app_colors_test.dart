import 'package:bitcoin_ticker/core/ui/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Every role, by name.
Map<String, Color> _rolesOf(AppColors c) => {
  'window': c.window,
  'card': c.card,
  'text': c.text,
  'mutedText': c.mutedText,
  'coinBtc': c.coinBtc,
  'coinEth': c.coinEth,
  'coinLtc': c.coinLtc,
  'accent': c.accent,
  'onAccent': c.onAccent,
  'glassTint': c.glassTint,
  'glassEdge': c.glassEdge,
  'glassShadow': c.glassShadow,
  'controlFill': c.controlFill,
  'controlFillHovered': c.controlFillHovered,
  'gearFill': c.gearFill,
  'action': c.action,
  'focusRing': c.focusRing,
  'warning': c.warning,
  'levelInfo': c.levelInfo,
  'levelError': c.levelError,
  'progress': c.progress,
  'errorDot': c.errorDot,
  'scrim': c.scrim,
  'tooltipFill': c.tooltipFill,
};

void main() {
  // Written here, not read from the app.
  const foreground = Color(0xFFF8F8F2);
  const ink = Color(0xFF1F1F1F);
  const paper = Color(0xFFFFFBEB);

  final dark = <String, Color>{
    'window': const Color(0xFF191A21),
    'card': const Color(0xFF282A36),
    'text': foreground,
    'mutedText': const Color(0xFFCECFCC),
    'coinBtc': const Color(0xFFBD93F9),
    'coinEth': const Color(0xFFFF79C6),
    'coinLtc': const Color(0xFF8BE9FD),
    'accent': const Color(0xFFBD93F9),
    'onAccent': const Color(0xFF21222C),
    'glassTint': const Color(0xFF21222C).withValues(alpha: 0.78),
    'glassEdge': foreground.withValues(alpha: 0.2),
    'glassShadow': const Color(0xFF0F0F14).withValues(alpha: 0.45),
    'controlFill': foreground.withValues(alpha: 0.08),
    'controlFillHovered': foreground.withValues(alpha: 0.12),
    'gearFill': const Color(0xFF2B2C32),
    'action': const Color(0xFF8BE9FD),
    'focusRing': const Color(0xFF8BE9FD),
    'warning': const Color(0xFFFFB86C),
    'levelInfo': const Color(0xFF50FA7B),
    'levelError': const Color(0xFFFE7674),
    'progress': const Color(0xFF50FA7B),
    'errorDot': const Color(0xFFFF5555),
    'scrim': const Color(0xFF191A21).withValues(alpha: 0.6),
    'tooltipFill': const Color(0xFF44475A),
  };

  final light = <String, Color>{
    'window': paper,
    'card': const Color(0xFFEFEDDC),
    'text': ink,
    'mutedText': const Color(0xFF595440),
    'coinBtc': const Color(0xFF644AC9),
    'coinEth': const Color(0xFFA3144D),
    'coinLtc': const Color(0xFF036A96),
    'accent': const Color(0xFF644AC9),
    'onAccent': paper,
    'glassTint': paper.withValues(alpha: 0.78),
    'glassEdge': ink.withValues(alpha: 0.18),
    'glassShadow': ink.withValues(alpha: 0.16),
    'controlFill': ink.withValues(alpha: 0.08),
    'controlFillHovered': ink.withValues(alpha: 0.12),
    'gearFill': const Color(0xFFEDE9DB),
    'action': const Color(0xFF0E4C66),
    'focusRing': const Color(0xFF036A96),
    'warning': const Color(0xFF7B3F17),
    'levelInfo': const Color(0xFF175D0F),
    'levelError': const Color(0xFF992536),
    'progress': const Color(0xFF14710A),
    'errorDot': const Color(0xFFCB3A2A),
    'scrim': ink.withValues(alpha: 0.5),
    'tooltipFill': const Color(0xFFCFCFDE),
  };

  test('keeps every dark colour of 1.3.0', () {
    expect(_rolesOf(AppColors.dark), dark);
  });

  test('has the light colour of every role', () {
    expect(_rolesOf(AppColors.light), light);
  });

  test('fades every role from one theme to the other', () {
    expect(_rolesOf(AppColors.dark.lerp(AppColors.light, 0)), dark);
    expect(_rolesOf(AppColors.dark.lerp(AppColors.light, 1)), light);
    expect(_rolesOf(AppColors.dark.lerp(AppColors.light, 0.5)), {
      for (final name in dark.keys)
        name: Color.lerp(dark[name], light[name], 0.5),
    });
  });

  test('stays itself when there is nothing to fade to or to copy', () {
    expect(AppColors.dark.lerp(null, 0.5), same(AppColors.dark));
    expect(AppColors.dark.copyWith(), same(AppColors.dark));
  });

  testWidgets('fails at once under a theme without the colours', (
    tester,
  ) async {
    await tester.pumpWidget(
      Theme(
        data: ThemeData(),
        child: Builder(
          builder: (context) {
            AppColors.of(context);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(tester.takeException(), isNotNull);
  });
}
