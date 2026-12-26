import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/dracula_colors.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/glass_panel.dart';
import 'package:material_ui/material_ui.dart';

/// Why a load failed, with Retry, on glass above the bottom bar.
class ErrorNotice extends StatelessWidget {
  const ErrorNotice({
    super.key,
    required this.message,
    required this.layout,
    required this.retryFocus,
    required this.onRetry,
  });

  final String message;
  final CryptoCardLayout layout;
  final FocusNode retryFocus;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    // As wide as the bottom bar: the whole window when it is small.
    final isSmall =
        layout == CryptoCardLayout.small || layout == CryptoCardLayout.stacked;
    final fontSize = isSmall ? 14.0 : 16.0;
    return GlassPanel(
      radius: 28,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 6, 6),
          child: Row(
            mainAxisSize: isSmall ? MainAxisSize.max : MainAxisSize.min,
            spacing: 16,
            children: [
              // Decoration: the message says it all.
              const SizedBox.square(
                dimension: 10,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: DraculaColors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Flexible(
                fit: isSmall ? FlexFit.tight : FlexFit.loose,
                child: Text(
                  message,
                  style: TextStyle(
                    color: DraculaColors.foreground,
                    fontSize: fontSize,
                  ),
                ),
              ),
              TextButton(
                focusNode: retryFocus,
                style: ButtonStyle(
                  foregroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.hovered)
                        ? DraculaColors.foreground
                        : DraculaColors.cyan,
                  ),
                  backgroundColor: WidgetStateProperty.resolveWith(
                    (states) => DraculaColors.foreground.withValues(
                      alpha: states.contains(WidgetState.hovered) ? 0.12 : 0.08,
                    ),
                  ),
                  overlayColor: const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),
                  minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 18),
                  ),
                  side: focusRing,
                  // The default on Windows squeezes the button under 44.
                  visualDensity: VisualDensity.standard,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: onRetry,
                // On the Text: a ButtonStyle text style loses the font family.
                child: Text(
                  'Retry',
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
