import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/glass_panel.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The one glass recipe of F13. The colours are written here, not read from
/// the app.
void main() {
  const lightest = Color(0xFFF8F8F2);
  const overlay = Color(0xFF21222C);
  const purple = Color(0xFFBD93F9);

  /// Puts a panel over [behind] and reads the picture of the screen.
  Future<Color Function(Offset at)> pumpPanel(
    WidgetTester tester,
    Widget behind,
  ) async {
    tester.view
      ..physicalSize = const Size(400, 300)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    debugDisableShadows = false;
    late ByteData pixels;
    try {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              Positioned.fill(child: behind),
              const Center(
                child: GlassPanel(
                  radius: 32,
                  child: SizedBox(width: 300, height: 200),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.runAsync(() async {
        final layer =
            tester.binding.renderViews.single.debugLayer! as OffsetLayer;
        final image = await layer.toImage(Offset.zero & const Size(400, 300));
        pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        image.dispose();
      });
    } finally {
      debugDisableShadows = true;
    }
    return (Offset at) {
      final rgba = pixels.getUint32((at.dy.toInt() * 400 + at.dx.toInt()) * 4);
      return Color(0xFF000000 | (rgba >> 8));
    };
  }

  void expectColour(Color actual, Color expected) {
    for (final (a, e) in [
      (actual.r, expected.r),
      (actual.g, expected.g),
      (actual.b, expected.b),
    ]) {
      expect(a * 255, closeTo(e * 255, 4), reason: '$actual, not $expected');
    }
  }

  testWidgets('blurs and tints what lies behind it', (tester) async {
    // A sharp edge in the middle of the panel.
    final edge = await pumpPanel(
      tester,
      const Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: ColoredBox(color: lightest)),
          Expanded(child: ColoredBox(color: Colors.black)),
        ],
      ),
    );
    final left = edge(const Offset(190, 150)).computeLuminance();
    final right = edge(const Offset(210, 150)).computeLuminance();
    // Blurred: both sides of the edge are close to each other.
    expect(left, greaterThan(right));
    expect(left - right, lessThan(0.04));

    // Tinted by 78%, with the colour behind 1.7 times as saturated.
    final flat = await pumpPanel(tester, const ColoredBox(color: purple));
    // The shadow of the panel also lies under the glass, so what is behind
    // the middle is darker than the backdrop by the shadow.
    final shaded = Color.alphaBlend(
      const Color(0xFF0F0F14).withValues(alpha: 0.45),
      purple,
    );
    double saturated(double r, double g, double b) =>
        (r * shaded.r + g * shaded.g + b * shaded.b).clamp(0, 1);
    final behind = Color.from(
      alpha: 1,
      red: saturated(1.5509, -0.5005, -0.0504),
      green: saturated(-0.1491, 1.1995, -0.0504),
      blue: saturated(-0.1491, -0.5005, 1.6496),
    );
    expectColour(
      flat(const Offset(200, 150)),
      Color.alphaBlend(overlay.withValues(alpha: 0.78), behind),
    );
  });

  testWidgets('keeps every text colour at its contrast over the lightest '
      'colour behind', (tester) async {
    final read = await pumpPanel(tester, const ColoredBox(color: lightest));
    final glass = read(const Offset(200, 150));

    double contrast(Color text, Color background) {
      final a = text.computeLuminance();
      final b = background.computeLuminance();
      return (max(a, b) + 0.05) / (min(a, b) + 0.05);
    }

    for (final (name, text, button) in const [
      ('the time label and the error', lightest, 0.0),
      ('the warning time label', Color(0xFFFFB86C), 0.0),
      ('Retry', Color(0xFF8BE9FD), 0.08),
      ('Retry under the mouse', lightest, 0.12),
    ]) {
      final background = Color.alphaBlend(
        lightest.withValues(alpha: button),
        glass,
      );
      expect(
        contrast(text, background),
        greaterThanOrEqualTo(4.5),
        reason: '$name on $background',
      );
    }
  });
}
