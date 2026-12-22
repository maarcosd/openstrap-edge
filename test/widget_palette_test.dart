// The palette the app publishes to the Android home-screen widgets
// (`WidgetService.widgetPalette`, read by StrapWidgets.pal): the app's hero
// card, so every word and number on it must still clear WCAG AA on that tint.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openstrap_edge/ui2/theme.dart';
import 'package:openstrap_edge/widget/widget_service.dart';

void main() {
  // The app's green (no wallpaper colour) and wallpaper accents across the wheel.
  const seeds = <Color?>[
    null, Color(0xFF6750A4), Color(0xFFB3261E), Color(0xFF006A6A),
    Color(0xFFFFB300), Color(0xFF1E88E5), Color(0xFF9E9E9E),
  ];
  for (final dark in [false, true]) {
    for (final seed in seeds) {
      test('text on the widget clears AA: dark=$dark seed=$seed', () {
        final pal = WidgetService.widgetPalette(dark, seed);
        final bg = Color(pal['pal_bg']!);
        // The surface is the hero card's, not the plain card's.
        expect(pal['pal_bg'],
            P.from(P.hero(P.seeded(dark, seed ?? C.green))).card.toARGB32());
        for (final k in [
          'pal_ink', 'pal_ink2', 'pal_ink3', 'pal_good', 'pal_warn',
          'pal_bad', 'pal_sleep', 'pal_move',
        ]) {
          expect(P.contrast(Color(pal[k]!), bg), greaterThanOrEqualTo(4.5),
              reason: k);
        }
      });
    }
  }
}
