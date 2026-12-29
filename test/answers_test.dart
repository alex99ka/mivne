import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mivne/study/cache.dart';
import 'package:mivne/study/content/ch07_registers.dart' show register4;
import 'package:mivne/study/content/course.dart';
import 'package:mivne/study/content/paper_26a.dart';
import 'package:mivne/study/content/paper_26b.dart';
import 'package:mivne/study/content/papers.dart';
import 'package:mivne/study/content/terms.dart';
import 'package:mivne/study/dsp.dart';
import 'package:mivne/study/logic.dart';
import 'package:mivne/study/model.dart';
import 'package:mivne/study/riscv.dart' hide start;

import 'bool_tex.dart';
import 'tex_value.dart';
import 'verilog.dart';

part 'answers_a_to_c.dart';
part 'answers_d.dart';
part 'answers_f.dart';
part 'answers_g.dart';
part 'answers_h.dart';
part 'answers_i.dart';
part 'answers_j.dart';
part 'answers_k.dart';
part 'answers_l.dart';
part 'answers_m.dart';
part 'answers_n.dart';
part 'answers_o.dart';

final _all = {
  for (final l in lessons)
    for (final q in l.questions) q.id: q,
};
final _checked = <String>{};

C c(num re, [num im = 0]) => C(re.toDouble(), im.toDouble());
C e(num angle) => C.polar(1, angle.toDouble());
C u(double n) => C(n >= 0 ? 1 : 0);
C d(double n) => C(n == 0 ? 1 : 0);

/// The right option is what [check] accepts, and no other option is.
void _only(String id, bool? Function(String option) check) {
  final q = _all[id]!;
  _checked.add(id);
  for (final (i, o) in q.options.indexed) {
    expect(check(o) ?? false, i == q.answer, reason: '$id: $o');
  }
}

String _bare(String o) => o.startsWith(r'$') && o.endsWith(r'$') ? o.substring(1, o.length - 1) : o;

/// A number, computed here from scratch.
void value(String id, C want, {String unit = ''}) => _only(id, (o) {
  final s = _bare(o.replaceFirst(unit, '').trim());
  try {
    return texValue(s).near(want);
  } on NotMaths {
    return null;
  }
});

/// A signal written as a sequence.
void seq(String id, Sig want) => _only(id, (o) {
  final s = texSeq(_bare(o));
  if (s == null) return null;
  return [for (var n = -20; n <= 20; n++) s[n] == want[n]].every((same) => same);
});

/// A formula in n (or t): equal everywhere, not at one lucky point.
void formula(
  String id,
  C Function(double n) want, {
  String of = 'n',
  Map<String, Fn> fns = const {},
}) => _only(id, (o) {
  final points = of == 'n' ? [for (var n = -8; n <= 12; n++) n * 1.0] : [0.13, 0.5, 1.7, -2.2];
  try {
    return points.every(
      (p) =>
          texValue(_bare(o), vars: {of: C(p)}, fns: {'u': u, r'\delta': d, ...fns}).near(want(p)),
    );
  } on NotMaths {
    return null;
  }
});

/// Words rather than maths: the option that must be the marked one.
void words(String id, String want) => _only(id, (o) => o == want);

/// The code printed in a question.
String code(String id) => _all[id]!.given.whereType<Code>().single.text;

void main() {
  // One test per chapter. Every value is computed here from the code in the
  // question itself, and every wrong option must be wrong.
  List<int> numbers(String s) => [
    for (final m in RegExp(r'\d+').allMatches(RegExp(r'\(([\d,]+)\)').firstMatch(s)![1]!))
      int.parse(m[0]!),
  ];

  test('chapter ד', chapterD);
  test('chapter ה', chapterE);

  test('chapter ו', chapterF);
  test('chapter ז', chapterG);
  test('chapter ח', chapterH);

  test('chapter ו, lesson 34', () {
    final start = Verilog(code('ohc-start'))
      ..['init'] = 1
      ..['init'] = 0;
    _only(
      'ohc-start',
      (o) => o.startsWith('q') && start[o] == 1 && start['q0'] + start['q1'] + start['q2'] == 1,
    );

    // One wire on at a time: the arrow starts at the one that reaches d2.
    _only('ohc-arrow', (o) {
      final [from, to] = [for (final m in RegExp(r'q_(\d)').allMatches(o)) m[1]!];
      final v = Verilog(code('ohc-arrow'))
        ..['s'] = 1
        ..['q$from'] = 1;
      return v['d$to'] == 1;
    });

    final review = Verilog(code('ohc-review')).series(5);
    _only('ohc-review', (o) => '${numbers(o)}' == '$review');

    _only('ohc-xor', (o) {
      final want = numbers(o);
      return [
        for (final (a, b) in o.contains('שווים') ? [(0, 0), (1, 1)] : [(0, 1), (1, 0)])
          '${Verilog(code('ohc-xor')).series(4, inputs: {'in1': a, 'in2': b})}' == '$want',
      ].every((same) => same);
    });

    final rows = {
      for (final w in _all['ohc-wave']!.given.whereType<Waves>().single.rows) w.name: w.bits,
    };
    final seen = [
      for (var i = 0; i < 4; i++)
        int.parse('${rows['x2']![i]}${rows['x1']![i]}${rows['x0']![i]}', radix: 2),
    ];
    _only('ohc-wave', (o) => '${numbers(o)}' == '$seen');

    // The three that are true, on the counter of the exam.
    final after = Verilog(code('ohc-review'));
    after.series(1);
    expect([for (var i = 0; i < 5; i++) after['q$i']].reduce((a, b) => a + b), 1);
    final swapped = Verilog(
      code('ohc-review').replaceAll('orGate ', 'xorGate ').replaceAll('xxor', 'xor'),
    );
    expect(swapped.series(10), Verilog(code('ohc-review')).series(10));
    words('ohc-false', 'אחרי init כל ה-flip-flops מחזיקים 1');
  });

  // The drawings of lesson 34 against the code on the exam page, typed here
  // again from the scan.
  test('the machine of lesson 34 is the one in the exam', () {
    const exam = '''
dffi dff4(q4, q4n, d4, 1'b0, init, clk);
dffi dff3(q3, q3n, d3, 1'b0, init, clk);
dffi dff2(q2, q2n, d2, 1'b0, init, clk);
dffi dff1(q1, q1n, d1, 1'b0, init, clk);
dffi dff0(q0, q0n, d0, init, 1'b0, clk);
mux21 m1(d4, cnt, q3, q2);
mux21 m2(d3, cnt, q2, q1);
mux21 m3(d2, cnt, q1, q0);
mux21 m4(d1, cnt, q0, q4);
mux21 m5(d0, cnt, q4, q3);
orGate cx2(x2, q3, q4);
orGate cx1(x1, q1, q2);
or3Gate cx0(x0, q0, q2, q4);''';
    final blocks = [for (final card in lessonAt(34).cards) ...card.blocks];
    final machine = blocks.whereType<Machine>().single;
    for (final (cnt, want) in [
      (0, [1, 2, 3, 4, 5, 1]),
      (1, [1, 3, 5, 2, 4, 1]),
    ]) {
      expect(Verilog(exam).series(6, inputs: {'cnt': cnt}), want);
      var s = 0;
      expect([
        for (var i = 0; i < 6; i++)
          () {
            final x = int.parse(machine.states[s].$2, radix: 2);
            s = step(machine, s, '$cnt');
            return x;
          }(),
      ], want);
    }
    // The muxes printed on the card, line by line.
    final muxes = blocks
        .whereType<Code>()
        .map((b) => b.text)
        .firstWhere((t) => t.contains('mux21'));
    expect(muxes.split('\n').skip(1).every(exam.contains), isTrue);
    // The output gates that can be touched, against the same page.
    final gates = blocks.whereType<Circuit>().firstWhere((c) => c.oneHot);
    for (var q = 0; q < 5; q++) {
      final v = Verilog(exam)..['q$q'] = 1;
      final drawn = settle(gates, {'q$q'});
      for (final x in ['x2', 'x1', 'x0']) {
        expect(drawn[x], v[x] == 1, reason: 'q$q, $x');
      }
    }
    // The ring goes round in four.
    final ring = blocks.whereType<Circuit>().firstWhere((c) => !c.oneHot);
    var on = ring.on;
    expect(
      [for (var i = 0; i < 5; i++) (on = tick(ring, on)).single],
      ['q1', 'q2', 'q3', 'q0', 'q1'],
    );
  });

  test('chapter א', chapterA);
  test('chapter ב', chapterB);
  test('chapter ג', chapterC);
  test('truth tables', truthTables);
  test('chapter ט', chapterI);
  test('the programs on the cards of chapter ט do what their C says', programsI);
  test('chapter י', chapterJ);
  test('the functions on the cards of chapter י, called many ways', programsJ);
  test('chapter יא', chapterK);
  test('the tables and the bits on the cards of chapter יא', cardsK);
  test('chapter יב', chapterL);
  test('the caches and the sums on the cards of chapter יב', cardsL);
  test('chapter יג', chapterM);
  test('the circuits on the cards of chapter יג', cardsM);
  test('chapter יד', chapterN);
  test('the tables and the drawings of chapter יד', cardsN);
  test('the lock of lesson 90, in every order two cores can run it', lock);

  test('2026, first sitting', paperA);
  test('2026, second sitting', paperB);

  test('no question was left out', () {
    expect(_all.keys.toSet().difference(_checked), isEmpty);
  });

  test('every printed equation holds, unless it sets a value or a condition', () {
    // Pseudo-random signals and arbitrary numbers: an identity can't pass by luck.
    double noise(double n, int s) => sin(n * 12.9898 + s * 7.3) * 2;
    final vars = {
      'x': c(0.7), 'y': c(-1.3), 'z': c(0.7, -1.3), 'w': c(1.1, 0.4), 'r': c(1.7), 'q': c(0.6), //
      'a': c(3), 'b': c(5), 'n': c(4), 'k': c(2), 'm': c(3), 'N': c(6), 'f': c(0.3), 't': c(0.37),
      'T': c(1.25), 'T_s': c(0.4), 'f_s': c(2.5), r'\theta': c(0.9), r'\varphi': c(-0.7),
    };
    final signals = <String, Fn>{
      'u': u, r'\delta': d, //
      for (final (i, name) in ['x', 'x_1', 'x_2'].indexed) name: (n) => c(noise(n, i)),
    };
    // What a left side looks like when the line gives it a value, and lines
    // that are true only under a condition of the exercise.
    final given = RegExp(r'^(\\theta|\\varphi|[a-zA-Z](_\w)?|lt|eq|gt)$');
    const conditions = {'xy+z=0+1=1', 'xy=xz=0', 'x+y=x+z=1', 'xy=0'};
    // Said of or, in the middle of a lesson about numbers.
    const boolean = {'x+x=x', 'a+a=a', r'a\cdot a=a'};
    final wrong = <String>[];
    void check(String where, String tex) {
      for (final part in tex.split(RegExp(r'\\qquad|\\quad|\\Rightarrow|\\ '))) {
        if (conditions.contains(part.trim())) continue;
        // In the chapter on Boolean algebra 1+1=1, and so in any line with a not
        // or a xor in it: equal in every row of the table, or wrong.
        final n = int.tryParse(where.split(',').first);
        if (part.contains(r'\overline') ||
            part.contains(r'\oplus') ||
            boolean.contains(part) ||
            (n != null && n <= 6 && !part.contains(RegExp('[2-9]')))) {
          String? was;
          for (final side in _sides(part)) {
            final names = {...boolVars(side), if (was != null) ...boolVars(was)};
            if (names.any((v) => v.startsWith(RegExp('[mM]_'))) || side.contains('B')) {
              was = null;
              continue;
            }
            try {
              final same = [
                for (final v in assignments([...names]))
                  boolTex(was ?? side, v) == boolTex(side, v),
              ].every((x) => x);
              if (!same && !given.hasMatch(was!)) wrong.add('$where: $was = $side');
              was = side;
            } on NotMaths {
              was = null;
            }
          }
          continue;
        }
        // 0011+1111=0010: bits, and as many as the answer has.
        if (RegExp(r'^[01]{4,}[+-][01]+=[01]{4,}$').hasMatch(part)) {
          final [a, b, sum] = [
            for (final m in RegExp('[01]+').allMatches(part)) int.parse(m[0]!, radix: 2),
          ];
          final width = 1 << part.split('=').last.length;
          if (((part.contains('-') ? a - b : a + b) - sum) % width != 0) wrong.add('$where: $part');
          continue;
        }
        (String, C)? left;
        for (final side in _sides(part)) {
          C v;
          try {
            v = texValue(
              side,
              vars: vars,
              fns: {
                for (final f in signals.entries)
                  if (f.key != 'x' || side.contains('x[') || side.contains(r'\hat x'))
                    f.key: f.value,
              },
            );
          } on NotMaths {
            left = null;
            continue;
          }
          if (left case (final was, final value) when !given.hasMatch(was)) {
            // 200 terms of a slowly converging series are only close.
            final loose = part.contains(r'\approx') || part.contains(r'\infty');
            if (!value.near(v, loose ? 0.02 : 1e-9)) {
              wrong.add('$where: $was = $side   ($value, $v)');
            }
          }
          left = (side, v);
        }
      }
    }

    void text(String where, String s) {
      for (final m in RegExp(r'\$([^$]+)\$').allMatches(s)) {
        check(where, m[1]!);
      }
    }

    void block(String where, Block b) {
      switch (b) {
        case P(text: final s):
          text(where, s);
        case M(:final tex):
          check(where, tex);
        case Steps(:final steps):
          for (final s in steps) {
            text(where, s.text);
            check(where, s.tex ?? '');
          }
        case Grid(:final rows):
          for (final cell in rows.expand((r) => r)) {
            text(where, cell);
          }
        default:
      }
    }

    for (final p in papers) {
      for (final q in p.problems) {
        for (final a in q.parts) {
          for (final b in a.solution) {
            block(p.key(q, a), b);
          }
        }
      }
    }
    for (final l in lessons) {
      for (final card in l.cards) {
        for (final b in card.blocks) {
          block('${l.n}, ${card.title}', b);
        }
      }
      for (final q in l.questions) {
        for (final s in [q.why, ...q.traps.values]) {
          text('${l.n}, ${q.id}', s);
        }
      }
      for (final f in l.formulas) {
        check('${l.n}, formulas', f);
      }
    }
    for (final t in terms) {
      check(t.id, t.tex ?? '');
      text(t.id, t.short);
      for (final b in t.full) {
        block(t.id, b);
      }
    }
    expect(wrong, isEmpty);
    // And a wrong one would have been caught.
    check('here', '2+3=6');
    check('here', r'\overline{x+y}=\overline{x}+\overline{y}');
    check('here', '(111001)_2=58');
    expect(wrong, hasLength(3));
  });
}

/// Splits at = and ≈, but not inside braces: \sum_{k=0} is one side.
List<String> _sides(String tex) {
  final out = [''];
  var depth = 0;
  for (final m in RegExp(r'\\[a-zA-Z]+|\\.|.').allMatches(tex)) {
    final s = m[0]!;
    if (s == '{') depth++;
    if (s == '}') depth--;
    if (depth == 0 && (s == '=' || s == r'\approx')) {
      out.add('');
    } else {
      out.last += s;
    }
  }
  return [for (final s in out) s.trim()];
}
