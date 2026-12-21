// The Material 3 Expressive layer's own logic: which corners a card in a
// connected group draws, and when the medium app bar folds its title.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openstrap_edge/ui2/ui2.dart';

BorderRadius _radiusOf(WidgetTester t, Key k) {
  final box = t.widget<Container>(
      find.descendant(of: find.byKey(k), matching: find.byType(Container)).first);
  return (box.decoration! as BoxDecoration).borderRadius! as BorderRadius;
}

void main() {
  testWidgets('a group rounds its outer corners and cuts the inner ones; a card '
      'nested in a grouped card is a plain card again', (t) async {
    const big = Radius.circular(R.card), small = Radius.circular(R.xs);
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      home: const Scaffold(
        body: SurfaceGroup([
          Surface(key: ValueKey('a'), child: Text('a')),
          Surface(
              key: ValueKey('b'),
              child: Surface(key: ValueKey('nested'), child: Text('n'))),
          Surface(key: ValueKey('c'), child: Text('c')),
        ]),
      ),
    ));
    expect(_radiusOf(t, const ValueKey('a')),
        const BorderRadius.vertical(top: big, bottom: small));
    expect(_radiusOf(t, const ValueKey('b')), const BorderRadius.all(small));
    expect(_radiusOf(t, const ValueKey('c')),
        const BorderRadius.vertical(top: small, bottom: big));
    expect(_radiusOf(t, const ValueKey('nested')), R.rCard);
  });

  Widget page({double? barHeight}) => MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: Column(children: [
            if (barHeight == null)
              const NavBar('Heart rate variability')
            else
              SizedBox(height: barHeight, child: const NavBar('Heart rate variability')),
            Expanded(
              child: ListView(children: [
                for (var i = 0; i < 40; i++) SizedBox(height: 60, child: Text('row $i')),
              ]),
            ),
          ]),
        ),
      );

  // The title is under the back button when it is large, beside it when folded.
  bool besideBack(WidgetTester t) =>
      (t.getCenter(find.text('Heart rate variability')).dy -
              t.getCenter(find.byType(Pressable).first).dy)
          .abs() <
      S.x2;

  testWidgets('the medium app bar folds its title into the bar once the page '
      'scrolls, and unfolds at the top', (t) async {
    await t.pumpWidget(page());
    final tall = t.getSize(find.byType(NavBar)).height;
    expect(besideBack(t), isFalse, reason: 'large title under the bar at rest');
    await t.drag(find.byType(ListView), const Offset(0, -200));
    await t.pumpAndSettle();
    expect(besideBack(t), isTrue, reason: 'folded beside the back button');
    expect(t.getSize(find.byType(NavBar)).height, lessThan(tall));
    await t.drag(find.byType(ListView), const Offset(0, 400));
    await t.pumpAndSettle();
    expect(besideBack(t), isFalse, reason: 'unfolded back at the top');
  });

  testWidgets('in a fixed-height slot the bar is folded from the start, and '
      'does not overflow', (t) async {
    await t.pumpWidget(page(barHeight: S.x16));
    expect(t.takeException(), isNull);
    expect(besideBack(t), isTrue);
  });
}
