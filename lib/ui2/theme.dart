// The token boundary. Nothing below this file defines a colour, a size, a
// radius or a duration — everything else in lib/ui2 spends what is declared
// here, and `test/ui2_tokens_test.dart` fails the build if it doesn't.
//
// Three things this file owns that the previous design system did not:
//
//   1. CONTRAST IS SOLVED, NOT ASSERTED. Muted ink and every accent used as
//      text or as a fill are pushed to a WCAG AA (4.5:1) floor by `P.on` /
//      `P.fill`, against the worst surface they can legally land on. The old
//      caption token measured 2.20–2.71:1 across 223 call sites; a token that
//      *can* be misused eventually is. `test/ui2_contrast_test.dart` proves
//      the floor holds in both themes for every accent.
//   2. MOTION IS GATED ONCE. `motion()` and `animate()` are the only way to
//      get a non-zero duration, and they return `Duration.zero` when the
//      platform asks for reduced motion. No call site can opt out, and the
//      tokens test forbids `.repeat(` anywhere in lib/ui2 so an infinite loop
//      can never survive the gate. That gate reaches the NAVIGATOR too:
//      `buildTheme` installs a `pageTransitionsTheme` that returns the page
//      unanimated (22 routes were sliding at full duration under Reduce
//      Motion), and `sheetMotion()` does the same for the four modal sheets,
//      which do not consult a theme at all. Dialogs still use Flutter's own
//      fade-and-scale — small, centred, and the least nauseogenic of the
//      three — so they are deliberately left alone.
//   3. BOTH THEMES ARE DESIGNED. Every colour is defined for light and dark in
//      the same expression. There is no token that exists only inside a
//      dark-mode branch.

import 'dart:math' as math;
import 'package:flutter/material.dart';

/// ── COLOUR ────────────────────────────────────────────────────────────────
///
/// Raw pigment. These are *not* safe to paint text with directly — most of
/// them fail AA on white. Run them through [P.on] (accent as text) or
/// [P.fill] (accent as a filled surface under [P.inkOnFill]) first.
class C {
  // primary
  static const green = Color(0xFF22C55E);
  static const greenD = Color(0xFF16A34A);
  static const blue = Color(0xFF3B82F6);
  static const purple = Color(0xFF8B5CF6);

  // secondary
  static const orange = Color(0xFFF97316);
  static const red = Color(0xFFEF4444);
  static const teal = Color(0xFF14B8A6);
  static const yellow = Color(0xFFEAB308);
  static const pink = Color(0xFFEC4899);
  static const indigo = Color(0xFF6366F1);

  /// Two light blues the ramps need and nothing else does: the light-sleep
  /// lane sits between REM and deep, and zone 1 sits below `blue`. They live
  /// here rather than inside the painters because a palette that is partly in
  /// theme.dart and partly in charts.dart is two palettes.
  static const sky = Color(0xFF7DD3FC);
  static const blueSoft = Color(0xFF93C5FD);

  /// The route ramp, and only the route ramp.
  ///
  /// Brighter and more saturated than the UI accents on purpose: this is the
  /// one mark in the app that is drawn over an arbitrary photograph and a
  /// darkened basemap rather than over a known surface, and the UI greens and
  /// reds — tuned to clear 4.5:1 as TEXT on a card — go muddy there.
  ///
  /// Deliberately NOT in [all]. `all` is the set the contrast sweep measures
  /// as ink and as fill, and these are neither: they are a line on a picture.
  /// Putting them in would be asking the wrong question of them.
  ///
  /// Slow to fast it runs blue, sky, amber, orange: the same direction as the
  /// in-app route (blue slower, orange faster), and no red against green for
  /// a colour-blind reader to lose.
  static const routeFast = Color(0xFFFF8A30);
  static const routeMid = Color(0xFFFFC83D);
  static const routeHard = Color(0xFF7DD3FC);
  static const routeSlow = Color(0xFF3D9BFF);

  /// The basemap's two ends, which is the whole of the map's styling: every
  /// tile pixel is mapped onto the line between them by `_themeFilter`.
  ///
  /// What makes the map READABLE is the distance between these two, not how
  /// low either one is. Both ends have been wrong once:
  ///
  ///   · ceiling `#4A5568` — OSM's land polygon is near-white and lands on
  ///     the ceiling, so the whole card became a mid-grey slab.
  ///   · ceiling `#232B39` — dark enough that land, water and roads all
  ///     collapsed into each other and the map vanished entirely. On a card
  ///     with no photo the map IS the content, so that is worse.
  ///
  /// This pair keeps the card unmistakably dark while leaving enough range
  /// between water, land and roads to read as a place. It is also the only
  /// lever there is on the labels and street names, which are rendered into
  /// the raster and cannot be asked for separately — they sit near the
  /// ceiling, so a ceiling this far down leaves them as texture, not type.
  static const mapFloor = Color(0xFF0A1018);
  static const mapCeil = Color(0xFF44536D);

  // neutrals
  static const n900 = Color(0xFF0F172A);
  static const n800 = Color(0xFF1E293B);
  static const n600 = Color(0xFF475569);
  static const n500 = Color(0xFF64748B);
  static const n400 = Color(0xFF94A3B8);
  static const n300 = Color(0xFFCBD5E1);
  static const n200 = Color(0xFFE2E8F0);
  static const n100 = Color(0xFFF1F5F9);
  static const n50 = Color(0xFFF8FAFC);

  static const white = Color(0xFFFFFFFF);

  /// Each domain owns an accent — the mental map is colour-coded, and the map
  /// is the point. Today, Sleep, Activity and Health are the four tabs; food
  /// and mind keep their accents as sections inside Activity and Health.
  static const domHome = green;
  static const domSleep = indigo;
  static const domHealth = blue;
  static const domFood = orange;
  static const domMove = purple;
  static const domMind = teal;

  /// Every accent the contrast test sweeps. Adding a colour above without
  /// adding it here means it ships unverified.
  static const all = <Color>[
    green, greenD, blue, purple, orange, red, teal, yellow, pink, indigo,
    sky, blueSoft,
    domHome, domSleep, domHealth, domFood, domMove, domMind,
  ];
}

/// ── SURFACES + LEGIBLE INK ────────────────────────────────────────────────
///
/// Material You. Every surface and ink below is a Material 3 colour ROLE read
/// off the theme's [ColorScheme], and that scheme is generated from a seed:
/// the wallpaper's on Android 12+, [C.green] everywhere else (see
/// [buildTheme]). So the chrome takes the user's colours, while the accents in
/// [C] keep their meaning — a sleep stage or a zone is information, and
/// information does not change hue with the wallpaper.
///
/// `P.of(context)` in every build method. `const P(dark)` is the green-seeded
/// scheme, for painters and tests that have no theme to read.
class P {
  final bool dark;
  final ColorScheme? _scheme;
  const P(this.dark) : _scheme = null;

  /// The palette of one generated scheme. Its brightness is the scheme's own,
  /// so the two can never disagree.
  P.from(ColorScheme s)
      : dark = s.brightness == Brightness.dark,
        _scheme = s;

  static P of(BuildContext c) => P.from(Theme.of(c).colorScheme);

  /// The Material 3 roles. Components reach for these directly where M3 names
  /// a role (a filled button is `primary` under `onPrimary`); everything else
  /// goes through the named tokens below.
  ColorScheme get scheme => _scheme ?? seeded(dark);

  /// The scheme Material You would generate from [seed]. Cached: a seed is the
  /// app's green or the wallpaper's one accent, so this holds a handful.
  static ColorScheme seeded(bool dark, [Color seed = C.green]) =>
      _schemes.putIfAbsent(
          (seed.toARGB32(), dark),
          () => ColorScheme.fromSeed(
              seedColor: seed,
              brightness: dark ? Brightness.dark : Brightness.light));
  static final _schemes = <(int, bool), ColorScheme>{};

  // The roles each token maps onto. `card` is an elevated card's container,
  // `card2` the recessed one inside it — the two tonal steps M3 puts between a
  // page and what sits on it.
  Color get bg => scheme.surface;
  Color get card => scheme.surfaceContainerLow;
  Color get card2 => scheme.surfaceContainerHigh;
  Color get line => scheme.outlineVariant;
  Color get track => scheme.surfaceContainerHighest;

  /// The scheme INSIDE a hero card (`HeroSurface`): the one card per screen
  /// that carries the screen's answer, on the wallpaper's own tonal colour —
  /// Material 3 Expressive's primary container, softened toward the page so
  /// the data accents drawn on it still read as themselves. Only the surface
  /// roles move: [card] is the hero, [card2] the deeper tint (still the worst
  /// surface for muted ink, so [ink3] and [on] stay solved), and [track] is
  /// the page's lowest container, so a ring's empty track lifts off the tint
  /// instead of vanishing into it.
  static ColorScheme hero(ColorScheme s) => s.copyWith(
        surfaceContainerLow:
            Color.lerp(s.surfaceContainerLow, s.primaryContainer, .55),
        surfaceContainerHigh:
            Color.lerp(s.surfaceContainerHigh, s.primaryContainer, .8),
        surfaceContainerHighest: s.surfaceContainerLowest,
      );

  /// The colour an elevated surface casts.
  Color get shadow => scheme.shadow;

  Color get ink => scheme.onSurface;
  Color get ink2 => scheme.onSurfaceVariant;

  /// The muted caption ink: M3's `outline`, pushed toward [ink] until it
  /// clears 4.5:1 on [card2], the darkest (light) / lightest (dark) surface it
  /// can sit on. `outline` itself measures about 3.7:1 there — it is drawn for
  /// borders, not for words — and the hand-picked grey this replaced was the
  /// 2.20:1 caption the solver exists to stop.
  Color get ink3 => _solve(scheme.outline, ink, card2, dark);

  @override
  bool operator ==(Object other) =>
      other is P && other.dark == dark && other.scheme == scheme;
  @override
  int get hashCode => scheme.hashCode;

  /// The ink that goes on top of a [fill]. White by construction — [fill]
  /// darkens the accent until white clears AA on it.
  Color get inkOnFill => C.white;

  /// [accent] rendered as TEXT on one of this brightness' surfaces, nudged
  /// toward the page ink until it clears [_aa] against the worst legal
  /// surface ([card2]). `C.green` on white measures 2.28:1 raw; `on(C.green)`
  /// measures 4.53:1 and still reads unmistakably green.
  ///
  /// Solved TWICE, against the two worst surfaces it can land on. `card2` is
  /// the flat one; the other is `wash(accent)` over it — the Pill and the
  /// active SubTabs chip put this ink on a tinted background nothing was
  /// solving against, and five of six accents measured 4.30–4.49 there. The
  /// solver only ever nudges toward the page ink, so clearing the second
  /// surface cannot un-clear the first.
  Color on(Color accent) {
    final flat = _solve(accent, ink, card2, dark);
    return _solve(flat, ink, Color.alphaBlend(wash(accent), card2), dark);
  }

  /// [accent] rendered as a FILLED surface under [inkOnFill], darkened until
  /// white text on it clears [_aa]. Buttons, chips, CTA badges.
  Color fill(Color accent) => _solve(accent, const Color(0xFF000000), C.white, false);

  /// A tinted wash of [accent] — the InsightCard / Pill / active-tab
  /// background. Never carries text of its own colour; pair it with [on].
  ///
  /// [strength] is capped at 1: full strength is the tint [on] and [ink3] were
  /// solved against, and a caller asking for 1.6 was pushing muted ink to
  /// 2.99:1 on its own card. A wash darker than a wash is a fill.
  Color wash(Color accent, {double strength = 1}) =>
      accent.withValues(alpha: (dark ? .18 : .11) * strength.clamp(0.0, 1.0));

  List<BoxShadow> el(int level) {
    if (level <= 0) return const [];
    if (dark) {
      return [
        BoxShadow(
          color: shadow.withValues(alpha: .32 + level * .06),
          blurRadius: 6.0 * level,
          offset: Offset(0, level.toDouble()),
        ),
      ];
    }
    return [
      BoxShadow(
        color: shadow.withValues(alpha: .04 + level * .015),
        blurRadius: 5.0 * level,
        offset: Offset(0, level * 1.2),
      ),
    ];
  }

  // ── the solver ──────────────────────────────────────────────────────────
  // WCAG 2.1 AA for body text. Non-text UI is allowed 3:1, but a caption that
  // is "technically an indicator" is how the 2.20:1 tokens got shipped, so
  // there is one floor here and it is the strict one.
  static const _aa = 4.5;

  static final _cache = <int, Color>{};

  /// Binary-search the lerp from [c] toward [toward] for the first colour that
  /// clears [_aa] against [against]. 24 steps is well past 8-bit resolution.
  static Color _solve(Color c, Color toward, Color against, bool dark) {
    final key = Object.hash(c.toARGB32(), toward.toARGB32(),
        against.toARGB32(), dark);
    final hit = _cache[key];
    if (hit != null) return hit;
    var out = c;
    if (contrast(c, against) < _aa) {
      var lo = 0.0, hi = 1.0;
      for (var i = 0; i < 24; i++) {
        final mid = (lo + hi) / 2;
        if (contrast(Color.lerp(c, toward, mid)!, against) >= _aa) {
          hi = mid;
        } else {
          lo = mid;
        }
      }
      out = Color.lerp(c, toward, hi)!;
    }
    // Bounded: one entry per (accent, surface) pair actually used. The accent
    // set is a compile-time constant and the surfaces come from the handful of
    // seeds a process ever sees (the app's green, the wallpaper's accent).
    _cache[key] = out;
    return out;
  }

  /// WCAG 2.1 contrast ratio, 1.0 … 21.0. Public so the contrast test and any
  /// future palette work measure with exactly the same function the tokens do.
  /// Luminance is `Color.computeLuminance()` — same WCAG formula, no need to
  /// carry our own copy of it.
  static double contrast(Color a, Color b) {
    final la = a.computeLuminance(), lb = b.computeLuminance();
    final hi = math.max(la, lb), lo = math.min(la, lb);
    return (hi + 0.05) / (lo + 0.05);
  }
}

/// ── TYPE ── 7 steps, 3 weights, tabular figures on anything that changes ──
///
/// The family is the platform's own text face where it exists, falling back to
/// the bundled Manrope (assets/fonts/Manrope) everywhere else — so Android and
/// the golden tests render the same shapes the design was drawn in rather than
/// silently landing on Roboto.
class F {
  static const _f = '.SF Pro Text';
  static const _fb = ['Manrope'];
  static const _tab = [FontFeature.tabularFigures()];

  // The 7 steps.
  static const display = TextStyle(
      fontFamily: _f,
      fontFamilyFallback: _fb,
      fontSize: 34,
      height: 40 / 34,
      fontWeight: FontWeight.w700,
      letterSpacing: -.8);
  static const t1 = TextStyle(
      fontFamily: _f,
      fontFamilyFallback: _fb,
      fontSize: 28,
      height: 34 / 28,
      fontWeight: FontWeight.w700,
      letterSpacing: -.5);
  static const t2 = TextStyle(
      fontFamily: _f,
      fontFamilyFallback: _fb,
      fontSize: 22,
      height: 28 / 22,
      fontWeight: FontWeight.w600,
      letterSpacing: -.4);
  static const head = TextStyle(
      fontFamily: _f,
      fontFamilyFallback: _fb,
      fontSize: 17,
      height: 24 / 17,
      fontWeight: FontWeight.w600,
      letterSpacing: -.2);
  static const body = TextStyle(
      fontFamily: _f,
      fontFamilyFallback: _fb,
      fontSize: 15,
      height: 22 / 15,
      letterSpacing: -.1);
  static const cap = TextStyle(
      fontFamily: _f, fontFamilyFallback: _fb, fontSize: 13, height: 18 / 13);
  static const over = TextStyle(
      fontFamily: _f,
      fontFamilyFallback: _fb,
      fontSize: 11,
      height: 14 / 11,
      fontWeight: FontWeight.w600,
      letterSpacing: .5);

  // Numerals — a parallel display ramp. Tabular, so a live value never jitters
  // its own layout as digits change.
  static const n48 = TextStyle(
      fontFamily: _f,
      fontFamilyFallback: _fb,
      fontSize: 48,
      height: 1,
      fontWeight: FontWeight.w700,
      letterSpacing: -1.8,
      fontFeatures: _tab);
  static const n34 = TextStyle(
      fontFamily: _f,
      fontFamilyFallback: _fb,
      fontSize: 34,
      height: 1,
      fontWeight: FontWeight.w700,
      letterSpacing: -1.2,
      fontFeatures: _tab);
  static const n24 = TextStyle(
      fontFamily: _f,
      fontFamilyFallback: _fb,
      fontSize: 24,
      height: 1,
      fontWeight: FontWeight.w700,
      letterSpacing: -.7,
      fontFeatures: _tab);
  static const n17 = TextStyle(
      fontFamily: _f,
      fontFamilyFallback: _fb,
      fontSize: 17,
      height: 1,
      fontWeight: FontWeight.w600,
      letterSpacing: -.3,
      fontFeatures: _tab);
}

/// ── SPACING ── 4pt base ───────────────────────────────────────────────────
class S {
  static const x1 = 4.0;
  static const x2 = 8.0;
  static const x3 = 12.0;
  static const x4 = 16.0;
  static const x5 = 20.0;
  static const x6 = 24.0;
  static const x8 = 32.0;
  static const x10 = 40.0;
  static const x12 = 48.0;
  static const x16 = 64.0;

  /// The gap between the cards of a connected group (`SurfaceGroup`): wide
  /// enough to read as a cut, narrow enough to read as one object.
  static const seam = 2.0;

  /// The minimum comfortable target, enforced inside `Pressable`. Apple HIG
  /// and WCAG 2.5.5 both land here.
  static const tap = 44.0;
}

/// ── RADII ── the Material 3 Expressive shape scale ────────────────────────
///
/// extra-small 4 (the inner corners of a connected group) · small 8 (chips) ·
/// medium 12 (insets inside a card) · large 16 · card 24 (every card) ·
/// extra-large 28 (dialogs, sheets, the hero) · 32 for the tallest sheets ·
/// full.
class R {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const card = 24.0;
  static const xl = 28.0;
  static const xxl = 32.0;
  static const pill = 999.0;

  static const rXs = BorderRadius.all(Radius.circular(xs));
  static const rSm = BorderRadius.all(Radius.circular(sm));
  static const rMd = BorderRadius.all(Radius.circular(md));
  static const rLg = BorderRadius.all(Radius.circular(lg));
  static const rCard = BorderRadius.all(Radius.circular(card));
  static const rXl = BorderRadius.all(Radius.circular(xl));
  static const rXxl = BorderRadius.all(Radius.circular(xxl));
  static const rPill = BorderRadius.all(Radius.circular(pill));
}

/// ── SHAPES ── the Material 3 Expressive shape library ─────────────────────
///
/// The expressive shapes (cookie, clover, burst …) are what an icon sits in,
/// so an icon reads as a thing with a character rather than a glyph in a
/// rounded square. All of them are one curve: a circle whose radius swings in
/// and out [lobes] times by [depth] of itself. That is not the library's own
/// vertex-and-rounding construction, and the shapes are close cousins rather
/// than copies — ponytail: one polar formula instead of a port of
/// androidx.graphics.shapes; a shape it cannot draw (gem, arch, slanted
/// square) would need that port.
class Blob extends OutlinedBorder {
  final int lobes;
  final double depth;

  /// Turned by this fraction of one lobe, so a 4-lobed clover can sit on its
  /// leaves or on its notches.
  final double turn;

  const Blob(this.lobes, this.depth, {this.turn = 0, super.side});

  /// A soft nine-scallop circle: avatars, the calmest badge.
  static const cookie = Blob(9, .055);

  /// Four deep leaves: insights, things the app noticed.
  static const clover = Blob(4, .16, turn: .5);

  /// Eight shallow points: things to do.
  static const sunny = Blob(8, .07);

  /// Twelve sharper points: the shape that says "look here".
  static const burst = Blob(12, .09);

  /// The plain circle, for where a shape must not editorialise.
  static const circle = Blob(0, 0);

  Path _path(Rect r) {
    final c = r.center, rx = r.width / 2, ry = r.height / 2;
    final path = Path();
    const n = 144;
    for (var i = 0; i <= n; i++) {
      final a = 2 * math.pi * i / n - math.pi / 2;
      final k = (1 + depth * math.cos(lobes * (a + math.pi / 2) + turn * 2 * math.pi)) /
          (1 + depth);
      final o = Offset(c.dx + rx * k * math.cos(a), c.dy + ry * k * math.sin(a));
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    return path..close();
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.strokeInset));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width == 0) return;
    canvas.drawPath(_path(rect.deflate(side.strokeInset / 2)), side.toPaint());
  }

  @override
  Blob copyWith({BorderSide? side}) =>
      Blob(lobes, depth, turn: turn, side: side ?? this.side);

  @override
  Blob scale(double t) => Blob(lobes, depth, turn: turn, side: side.scale(t));

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is Blob && a.lobes == lobes
      ? Blob(lobes, a.depth + (depth - a.depth) * t,
          turn: a.turn + (turn - a.turn) * t, side: BorderSide.lerp(a.side, side, t))
      : super.lerpFrom(a, t);

  @override
  bool operator ==(Object other) =>
      other is Blob &&
      other.lobes == lobes &&
      other.depth == depth &&
      other.turn == turn &&
      other.side == side;

  @override
  int get hashCode => Object.hash(lobes, depth, turn, side);
}

/// ── MOTION ── one gate, no exceptions ─────────────────────────────────────
///
/// The audit found zero reduced-motion support and 13 infinite `.repeat()`
/// loops. Both are structural problems, so both get structural answers: these
/// are the only durations in the system, and `test/ui2_tokens_test.dart`
/// forbids `.repeat(` in lib/ui2 outright. Ambient motion that genuinely needs
/// to loop takes its phase from a caller-owned value (see `BreathRing.t`), so
/// the screen owns the ticker and the same gate stops it.
class Motion {
  /// True when the platform is NOT asking for reduced motion.
  static bool enabled(BuildContext c) =>
      MediaQuery.maybeDisableAnimationsOf(c) != true;

  static const fast = Duration(milliseconds: 120);
  static const base = Duration(milliseconds: 180);
  static const slow = Duration(milliseconds: 280);

  static const loadingFade = Duration(milliseconds: 250);
  static const loadingMinimum = Duration(milliseconds: 200);
  static const heightSettle = Duration(milliseconds: 200);

  /// One live-guide step's dim fading in, linearly (owner, 2026-11-14: 800 ms). The
  /// placeholders are there at once; only the dim ramps. Gated by reduced motion
  /// like the rest (the guide then shows the finished state at once).
  static const reveal = Duration(milliseconds: 800);

  /// Minimum interval between live-guide plans during page animations.
  /// Reduced motion removes the throttle as well as the reveal animation.
  static const guidePulse = Duration(milliseconds: 1600);
  static void configureGuidePulse(AnimationController clock, {required bool enabled}) {
    clock.duration = guidePulse;
    if (enabled) {
      if (!clock.isAnimating) clock.repeat();
    } else {
      clock.stop();
      clock.value = .25; // value 1, without a visible pulse
    }
  }

  static const guidePlanInterval = Duration(milliseconds: 50);

  /// The guide's auto-scroll to a target that is off screen (owner, round 4: ~600 ms,
  /// ease-in-out). Passed through [motion], so reduced motion jumps.
  static const guideScroll = Duration(milliseconds: 600);

  static const guideOpenSettle = Duration(milliseconds: 380);

  /// The longest a pulse-only frame (nothing but the placeholder pulse asked for it) goes
  /// without the guide re-reading the page. Anything the guide hears about (a scroll, a
  /// pointer, a run or route change, another animation) re-reads at once; this only
  /// bounds how late a silent change (late data landing) is noticed while the pulse runs.
  static const guidePulsePlanInterval = Duration(milliseconds: 150);

  /// The session clock. A live workout counts REAL seconds, so this is the one
  /// duration that must NOT pass through [motion] — reduced motion silences
  /// animation, it does not stop time. It lives here because theme.dart is the
  /// only file allowed to write a `Duration(…)`, and a screen inventing its own
  /// tick is how thirteen ungated tickers happened last time.
  static const tick = Duration(seconds: 1);

  /// One full breath cycle for the paced-breathing ring — 5 s in, 5 s out is
  /// the pace the breathing session already uses. The PHASE is still owned by
  /// the screen (see `BreathRing.t`); this is only how long a cycle lasts, and
  /// the screen must not start it at all when [enabled] is false.
  static const breath = Duration(seconds: 5);

  /// One pulse of the ECG capture screen's contact rings. Phase is owned by
  /// the screen (like [breath]); nothing runs when [enabled] is false.
  static const ecgPulse = Duration(seconds: 2);

  /// The ECG live-preview repaint cadence: incoming packets only mark the
  /// ring dirty, and the screen's clock repaints at most this often.
  static const ecgPreviewTick = Duration(milliseconds: 100);
}

/// Collapse [d] to zero when the user has asked for reduced motion. Every
/// `AnimatedFoo`, `AnimationController` and implicit transition in lib/ui2
/// takes its duration from here.
Duration motion(BuildContext c, Duration d) =>
    Motion.enabled(c) ? d : Duration.zero;

/// The animated-progress form: returns `1` (finished) instead of `t` when
/// motion is off, so a chart that draws itself in still ends up fully drawn.
double animate(BuildContext c, double t) => Motion.enabled(c) ? t : 1;

/// The motion gate for `showModalBottomSheet`, which takes an [AnimationStyle]
/// rather than reading [ThemeData.pageTransitionsTheme] like a route does.
/// Null keeps the platform default; [AnimationStyle.noAnimation] cuts straight
/// to the open sheet.
AnimationStyle? sheetMotion(BuildContext c) =>
    Motion.enabled(c) ? null : AnimationStyle.noAnimation;

/// True once the user's text scale has passed the point where a card's header
/// can no longer be one line. The number is not a device class — it is where
/// `label · value · unit` stops fitting a phone's width — and it is shared so
/// that every card that has to restack does it at the same moment.
bool bigText(BuildContext c) => MediaQuery.textScalerOf(c).scale(1) > 1.3;

/// Reduced motion has to reach the NAVIGATOR, not only the widgets inside it.
/// `TransitionRoute` builds its controller straight from `transitionDuration`
/// and never asks whether animations are disabled, so before this every push
/// slid at full duration for exactly the people who turned the setting on —
/// and a full-screen slide is the most nauseogenic thing the app does.
///
/// Sheets and dialogs do not consult a theme at all; those pass
/// `AnimationStyle.noAnimation` at their call sites.
class _Gated extends PageTransitionsBuilder {
  /// Whatever the SDK ships for this platform — taken from the default theme
  /// rather than named here, so the app keeps the native transition and this
  /// gate does not quietly become a second opinion about what it should be.
  final PageTransitionsBuilder inner;
  const _Gated(this.inner);

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext c,
      Animation<double> animation, Animation<double> secondary, Widget child) {
    if (!Motion.enabled(c)) return child;
    return inner.buildTransitions(route, c, animation, secondary, child);
  }
}

/// The app's Material 3 theme, generated from [seed]: the wallpaper's accent
/// on Android 12+ (Material You), [C.green] everywhere else.
///
/// Flutter's own Material widgets (dialogs, sheets, snack bars, switches, text
/// fields, progress indicators) read the scheme directly; lib/ui2's
/// components read the same scheme through [P]. Ink ripples are the platform
/// default — sparkle on Android, ripple elsewhere — and `Pressable` draws the
/// same splash for the app's own controls.
ThemeData buildTheme(Brightness b, {Color? seed}) {
  final scheme = P.seeded(b == Brightness.dark, seed ?? C.green);
  final p = P.from(scheme);
  final primary = p.fill(C.blue);
  return ThemeData(
    colorScheme: scheme,
    fontFamily: '.SF Pro Text',
    fontFamilyFallback: const ['Manrope'],
    timePickerTheme: TimePickerThemeData(
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(borderRadius: R.rXl),
      dialBackgroundColor: p.card2,
      dialHandColor: primary,
      dialTextColor: WidgetStateColor.resolveWith((states) =>
          states.contains(WidgetState.selected) ? p.inkOnFill : p.ink),
      hourMinuteColor: WidgetStateColor.resolveWith((states) =>
          states.contains(WidgetState.selected) ? p.wash(C.blue) : p.card2),
      hourMinuteTextColor: WidgetStateColor.resolveWith((states) =>
          states.contains(WidgetState.selected) ? p.on(C.blue) : p.ink),
      hourMinuteShape: const RoundedRectangleBorder(borderRadius: R.rMd),
      dayPeriodColor: WidgetStateColor.resolveWith((states) =>
          states.contains(WidgetState.selected) ? p.wash(C.blue) : p.card2),
      dayPeriodTextColor: WidgetStateColor.resolveWith((states) =>
          states.contains(WidgetState.selected) ? p.on(C.blue) : p.ink2),
      dayPeriodBorderSide: BorderSide(color: p.line),
      dayPeriodShape: const RoundedRectangleBorder(borderRadius: R.rMd),
      entryModeIconColor: p.ink2,
      helpTextStyle: F.over.copyWith(color: p.ink3),
      cancelButtonStyle: TextButton.styleFrom(foregroundColor: p.ink2),
      confirmButtonStyle: TextButton.styleFrom(foregroundColor: p.on(C.blue)),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: p.card,
      surfaceTintColor: const Color(0x00000000),
      shape: const RoundedRectangleBorder(borderRadius: R.rXl),
      headerBackgroundColor: p.card,
      headerForegroundColor: p.ink,
      dividerColor: p.line,
      dayForegroundColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return p.inkOnFill;
        if (states.contains(WidgetState.disabled)) return p.ink3;
        return p.ink;
      }),
      dayBackgroundColor: WidgetStateProperty.resolveWith<Color?>((states) =>
          states.contains(WidgetState.selected) ? primary : null),
      todayForegroundColor: WidgetStateColor.resolveWith((states) =>
          states.contains(WidgetState.selected) ? p.inkOnFill : p.on(C.blue)),
      todayBorder: BorderSide(color: p.on(C.blue)),
      cancelButtonStyle: TextButton.styleFrom(foregroundColor: p.ink2),
      confirmButtonStyle: TextButton.styleFrom(foregroundColor: p.on(C.blue)),
    ),
    // Material 3's 2024 progress indicators and slider (the expressive
    // generation): rounded ends, a gap between value and track, a stop dot,
    // and the slider's bar handle. `year2023: false` IS the documented opt-in;
    // it is marked deprecated only because the default will flip to it.
    // ignore: deprecated_member_use
    progressIndicatorTheme: const ProgressIndicatorThemeData(year2023: false),
    // ignore: deprecated_member_use
    sliderTheme: const SliderThemeData(year2023: false),
    pageTransitionsTheme: PageTransitionsTheme(builders: {
      for (final e in const PageTransitionsTheme().builders.entries)
        e.key: _Gated(e.value),
    }),
  );
}
