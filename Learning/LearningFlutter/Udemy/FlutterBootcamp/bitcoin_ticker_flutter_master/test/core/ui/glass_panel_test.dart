import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bitcoin_ticker/core/ui/app_theme.dart';
import 'package:bitcoin_ticker/core/ui/glass_panel.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The one glass recipe of F13, in both themes. The colours are written here,
/// not read from the app.
void main() {
  const lightest = Color(0xFFF8F8F2);
  const ink = Color(0xFF1F1F1F);
  const purple = Color(0xFFBD93F9);

  /// Puts a panel over [behind] and reads the picture of the screen.
  Future<Color Function(Offset at)> pumpPanel(
    WidgetTester tester,
    Brightness brightness,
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
          child: Theme(
            data: appTheme(brightness),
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

  double contrast(Color text, Color background) {
    final a = text.computeLuminance();
    final b = background.computeLuminance();
    return (max(a, b) + 0.05) / (min(a, b) + 0.05);
  }

  for (final (brightness, tint, shadow, worst, edgeStep, texts) in [
    (
      Brightness.dark,
      const Color(0xFF21222C),
      const Color(0xFF0F0F14).withValues(alpha: 0.45),
      lightest,
      // How far apart the two sides of a blurred edge may be in luminance: the
      // app measures 0.010, an edge that is not blurred 0.031.
      0.015,
      // Name, text, and the fill of a button under it.
      const [
        ('the time label and the error', lightest, 0.0),
        ('the warning time label', Color(0xFFFFB86C), 0.0),
        ('Retry', Color(0xFF8BE9FD), 0.08),
        ('Retry under the mouse', lightest, 0.12),
      ],
    ),
    (
      Brightness.light,
      const Color(0xFFFFFBEB),
      ink.withValues(alpha: 0.16),
      ink,
      // Light glass spreads the same blur over a wider range: a sharp edge
      // would leave about 0.34; the app measures 0.118.
      0.14,
      const [
        ('the time label and the error', ink, 0.0),
        ('the warning time label', Color(0xFF7B3F17), 0.0),
        ('Retry and Open log folder', Color(0xFF0E4C66), 0.08),
        ('Retry and Open log folder under the mouse', ink, 0.12),
        ('the muted text', Color(0xFF595440), 0.0),
        ('the sentence of Info', Color(0xFF175D0F), 0.0),
        ('the sentence of Warning', Color(0xFF7B3F17), 0.0),
        ('the sentence of Error', Color(0xFF992536), 0.0),
      ],
    ),
  ]) {
    group('the ${brightness.name} theme', () {
      // The colour a button mixes into its fill is that of its texts.
      final fill = brightness == Brightness.dark ? lightest : ink;

      testWidgets('blurs and tints what lies behind it', (tester) async {
        // A sharp edge in the middle of the panel.
        final edge = await pumpPanel(
          tester,
          brightness,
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
        expect(left - right, lessThan(edgeStep));

        // Tinted by 78%, with the colour behind 1.7 times as saturated.
        final flat = await pumpPanel(
          tester,
          brightness,
          const ColoredBox(color: purple),
        );
        // The shadow of the panel also lies under the glass, so what is behind
        // the middle is darker than the backdrop by the shadow.
        final shaded = Color.alphaBlend(shadow, purple);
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
          Color.alphaBlend(tint.withValues(alpha: 0.78), behind),
        );
      });

      testWidgets('keeps every text colour at its contrast over the worst '
          'colour behind', (tester) async {
        final read = await pumpPanel(
          tester,
          brightness,
          ColoredBox(color: worst),
        );
        final glass = read(const Offset(200, 150));

        for (final (name, text, button) in texts) {
          final background = Color.alphaBlend(
            fill.withValues(alpha: button),
            glass,
          );
          expect(
            contrast(text, background),
            greaterThanOrEqualTo(4.5),
            reason: '$name on $background',
          );
        }
      });
    });
  }

  testWidgets('is darkest over #1F1F1F among all Alucard colours', (
    tester,
  ) async {
    const alucard = [
      Color(0xFFFFFBEB),
      Color(0xFFEFEDDC),
      Color(0xFFECE9DF),
      Color(0xFFDEDCCF),
      Color(0xFFCECCC0),
      Color(0xFFBCBAB3),
      Color(0xFFCFCFDE),
      ink,
      Color(0xFF6C664B),
      Color(0xFF644AC9),
      Color(0xFFA3144D),
      Color(0xFF036A96),
      Color(0xFF14710A),
      Color(0xFFA34D14),
      Color(0xFF846E15),
      Color(0xFFCB3A2A),
    ];
    final luminance = <Color, double>{};
    late Color overInk;
    for (final colour in alucard) {
      final read = await pumpPanel(
        tester,
        Brightness.light,
        ColoredBox(color: colour),
      );
      final glass = read(const Offset(200, 150));
      luminance[colour] = glass.computeLuminance();
      if (colour == ink) overInk = glass;
    }

    expect(luminance.values.reduce(min), luminance[ink]);
    expectColour(overInk, const Color(0xFFCECBBE));
  });
}
