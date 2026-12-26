import 'dart:ui';

import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/dracula_colors.dart';
import 'package:material_ui/material_ui.dart';

/// The one glass recipe (F13): what lies behind is blurred and more saturated,
/// under a dark layer with a light edge and a shadow.
class GlassPanel extends StatelessWidget {
  const GlassPanel({super.key, required this.radius, required this.child});

  final double radius;
  final Widget child;

  /// `saturate(1.7)` of CSS.
  static const _saturate = ColorFilter.matrix(<double>[
    1.5509, -0.5005, -0.0504, 0, 0, //
    -0.1491, 1.1995, -0.0504, 0, 0, //
    -0.1491, -0.5005, 1.6496, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: DraculaColors.shadow.withValues(alpha: 0.45),
            offset: const Offset(0, 18),
            blurRadius: 40,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.compose(
            inner: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            outer: _saturate,
          ),
          child: DecoratedBox(
            // Under 78% the warning time label drops below 4.5:1.
            decoration: BoxDecoration(
              color: DraculaColors.backgroundDark.withValues(alpha: 0.78),
              border: Border.all(
                color: DraculaColors.foreground.withValues(alpha: 0.2),
              ),
              borderRadius: borderRadius,
            ),
            child: Material(type: MaterialType.transparency, child: child),
          ),
        ),
      ),
    );
  }
}

/// The ring of the control that has the focus, 2 px away from it.
const BorderSide focusRingSide = BorderSide(
  color: DraculaColors.cyan,
  width: 2,
  strokeAlign: 3,
);

/// [focusRingSide] for `ButtonStyle.side`.
final WidgetStateProperty<BorderSide?> focusRing =
    WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.focused) ? focusRingSide : null,
    );
