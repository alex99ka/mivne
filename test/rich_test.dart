import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mivne/study/content/course.dart';
import 'package:mivne/study/content/papers.dart';
import 'package:mivne/study/model.dart';
import 'package:mivne/ui/study/blocks.dart';
import 'package:mivne/ui/study/rich.dart';
import 'package:mivne/ui/theme.dart';

void main() {
  Future<void> pump(WidgetTester t, String text, double width, {double scale = 1}) => t.pumpWidget(
    MaterialApp(
      theme: appTheme(Brightness.light),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(width: width, child: Rich(text, links: false)),
            ),
          ),
        ),
      ),
    ),
  );

  // Flutter hands inline widgets their places left to right even in a Hebrew
  // line, which swaps the formulas of a sentence. By geometry, not by property.
  void inOrder(WidgetTester t, String text, double width) {
    final maths = find.byType(SentenceMath);
    final box = t.getRect(find.byType(Rich));
    final at = [for (var i = 0; i < maths.evaluate().length; i++) t.getRect(maths.at(i))];
    for (var i = 0; i < at.length; i++) {
      final why = 'width $width, formula $i of "$text": $at in $box';
      expect(at[i].left, greaterThan(box.left - 1), reason: why);
      expect(at[i].right, lessThan(box.right + 1), reason: why);
      if (i == 0) continue;
      final sameLine = (at[i].center.dy - at[i - 1].center.dy).abs() < 12;
      expect(
        sameLine ? at[i - 1].left > at[i].right - 1 : at[i - 1].center.dy < at[i].center.dy,
        isTrue,
        reason: why,
      );
    }
  }

  testWidgets('formulas in a Hebrew line keep their reading order, at every width', (t) async {
    for (final text in [
      r'אם $a$ אז $bbbb$ או $c$ וגם $dddddd$ או $e$ וגם $ff$.',
      r'הערך ב-$n$ הוא $x[n-k]$, ולכן ל-$k$ יש $aaaaaa$ ו-$b$.',
    ]) {
      for (var width = 190.0; width < 800; width += 11) {
        await pump(t, text, width);
        inOrder(t, text, width);
      }
    }
  });

  testWidgets('a dollar sign in code is a letter, not the start of a formula', (t) async {
    await pump(t, r'השורות `$display(x);` ו-`$finish();` הן קוד, ו-$x$ היא נוסחה.', 300);
    expect(find.byType(SentenceMath), findsOneWidget);
    expect(find.textContaining(r'$display(x);', findRichText: true), findsOneWidget);
  });

  testWidgets('a formula grows with the font once, not twice', (t) async {
    await pump(t, r'אם $aaaa$ אז', 700);
    final one = t.getSize(find.byType(Math)).width;
    await pump(t, r'אם $aaaa$ אז', 700, scale: 1.5);
    expect(t.getRect(find.byType(Math)).width, closeTo(one * 1.5, 2));
  });

  testWidgets('every sentence of every lesson, on narrow and wide phones', (t) async {
    final texts = [
      for (final l in lessons) ...[
        l.goal,
        l.summary,
        for (final c in l.cards)
          for (final b in c.blocks) ...[
            if (b is P) b.text,
            if (b is Steps) ...b.steps.map((s) => s.text),
          ],
        for (final q in l.questions) ...[q.text, q.why, ...q.traps.values],
      ],
      for (final p in papers)
        for (final q in p.problems) ...[
          for (final a in q.parts) ...[a.ask, ...a.options],
          for (final b in [...q.given, ...q.parts.expand((a) => a.solution)]) ...[
            if (b is P) b.text,
            if (b is Steps) ...b.steps.map((s) => s.text),
          ],
        ],
    ].where((s) => s.contains(r'$'));
    expect(texts, isNotEmpty);
    for (final s in texts) {
      for (final width in [500.0, 620.0]) {
        await pump(t, s, width);
        inOrder(t, s, width);
      }
    }
  });

  testWidgets('a table keeps its lines on black paper', (t) async {
    final key = GlobalKey();
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.dark),
        home: Center(
          child: RepaintBoundary(
            key: key,
            child: const MathLine(r'\begin{array}{r}1\\ \hline 2\end{array}'),
          ),
        ),
      ),
    );
    final box = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await t.runAsync(
      () async => (await (await box.toImage(pixelRatio: 4)).toByteData())!,
    );
    final painted = [
      for (var i = 0; i < bytes!.lengthInBytes; i += 4)
        if (bytes.getUint8(i + 3) > 200) bytes.getUint8(i),
    ];
    expect(painted, isNotEmpty);
    expect(painted.where((red) => red < 128), isEmpty);
  });
}
