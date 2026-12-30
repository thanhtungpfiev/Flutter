import 'dart:ui';

import 'package:bitcoin_ticker/core/ui/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// The one glass recipe (F13): what lies behind is blurred and more saturated,
/// under a layer of the window's tone with an edge and a shadow.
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
    final colors = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: colors.glassShadow,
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
            // The tint is 78% in both themes; contrast depends on it.
            decoration: BoxDecoration(
              color: colors.glassTint,
              border: Border.all(color: colors.glassEdge),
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
BorderSide focusRingSide(AppColors colors) =>
    BorderSide(color: colors.focusRing, width: 2, strokeAlign: 3);

/// [focusRingSide] for `ButtonStyle.side`.
WidgetStateProperty<BorderSide?> focusRing(AppColors colors) =>
    WidgetStateProperty.resolveWith(
      (states) =>
          states.contains(WidgetState.focused) ? focusRingSide(colors) : null,
    );
