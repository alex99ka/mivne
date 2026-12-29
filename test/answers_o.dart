part of 'answers_test.dart';

// The past papers. Every implementation printed in a question is run, and the
// claim of every option is decided from that, never from the solution.

Problem _asked(Paper p, int n) => p.problems.singleWhere((q) => q.n == n);

/// The implementations of a question by the letter over them.
Map<String, T> _byLetter<T extends Block>(Problem q) => {
  for (final (i, b) in q.given.indexed)
    if (b case P(:final text))
      if (RegExp(r'^\*\*\((\w)\)\*\*$').firstMatch(text) case final m?) m[1]!: q.given[i + 1] as T,
};

final _none = RegExp(r'^(כל )?התשובות (האחרות )?שגויות\.$');
final _two = RegExp('שתי תשובות נכונות|שני קטעי קוד בדיוק');

/// Marks the paper by what is [true_] of each option that claims something:
/// "two are right" when two are, "the others are wrong" when none is.
void _choose(Paper paper, int n, bool Function(String option) true_) {
  final part = _asked(paper, n).parts.single;
  final claims = part.options.where((o) => !_none.hasMatch(o) && !_two.hasMatch(o));
  final right = claims.where(true_).length;
  for (final (i, o) in part.options.indexed) {
    final best = _none.hasMatch(o)
        ? right == 0
        : _two.hasMatch(o)
        ? right == 2
        : right == 1 && true_(o);
    expect(best, i == part.answer, reason: '${paper.id}.$n: $o');
  }
}

Set<String> _lettersIn(String o) => {for (final m in RegExp(r'\((\w)\)').allMatches(o)) m[1]!};

/// The letters whose implementation passes.
Set<String> _pass<T extends Block>(Problem q, bool Function(T b) ok) => {
  for (final MapEntry(:key, :value) in _byLetter<T>(q).entries)
    if (ok(value)) key,
};

bool _tries(bool Function() f) {
  try {
    return f();
  } catch (_) {
    return false;
  }
}

String _verilogOf(Problem q) => q.given.whereType<Code>().first.text;
String _codeOf(String option) => option.split('\n').skip(1).join('\n');

/// The number a machine puts out after reading [n] from its highest bit.
int _reads(Machine m, int n) {
  var s = 0;
  for (final bit in n.toRadixString(2).split('')) {
    s = step(m, s, bit);
  }
  return int.parse(m.states[s].$2, radix: 2);
}

/// How many bits a direct mapped cache takes, field by field.
int _cacheBits({required int address, required int word, required int words, required int bus}) {
  final blocks = words * word ~/ bus;
  final tag = address - (log(blocks) / ln2).round() - (log(bus ~/ 8) / ln2).round();
  return blocks * (bus + tag + 1);
}

/// The lines (1), (2)… of a program put in their places.
String _fill(String program, Map<int, String> lines) => program.replaceAllMapped(
  RegExp(r'^\((\d)\) +\?+$', multiLine: true),
  (m) => lines[int.parse(m[1]!)]!,
);

/// The two lines an option gives, `(1) …` and `(2) …`.
Map<int, String> _given(String option) => {
  for (final m in RegExp(r'\((\d)\):? (.+)').allMatches(_codeOf(option))) int.parse(m[1]!): m[2]!,
};

void paperA() {
  // 1. The circuit with the control the question describes, for every N.
  final log2 = _verilogOf(_asked(paper26a, 1));
  int? runs(String code, int n) {
    final v = Verilog(code, top: 'log2DP', params: {'W': 8})..['N'] = n;
    v['iClear'] = v['sumStart'] = 1;
    v.clock();
    v['iClear'] = v['sumStart'] = 0;
    for (var turn = 0; v['gtz'] == 1; turn++) {
      if (turn == 20) return null;
      v['iInc'] = v['sumShift'] = 1;
      v.clock();
    }
    return v['out'];
  }

  int floor(int n) => n.bitLength - 1;
  bool counts(String code) =>
      _tries(() => [for (var n = 1; n < 256; n++) n].every((n) => runs(code, n) == floor(n)));
  String changed(String option) {
    final line = _codeOf(option);
    if (option.contains('את שורה 6')) {
      return log2.replaceFirst(RegExp(r'comparator[^;]+;'), line);
    }
    final drop = log2.replaceFirst('assign out = iOut;', option.contains('מוחקים') ? '' : line);
    return option.contains('מוחקים')
        ? drop.replaceFirst(RegExp(r'register #\(W\) sum[^;]+;'), line)
        : drop;
  }

  expect(counts(log2), isTrue);
  for (final o in _asked(paper26a, 1).parts.single.options.where((o) => o.contains('\n'))) {
    expect(changed(o), isNot(log2));
    expect(counts(changed(o)), isFalse, reason: o);
  }
  _choose(
    paper26a,
    1,
    (o) => o.contains('\n') ? !counts(log2) && counts(changed(o)) : counts(log2),
  );
  final zero = changed(
    _asked(paper26a, 1).parts.single.options.singleWhere((o) => o.contains('6')),
  );
  expect(runs(zero, 60), 6);
  // The table of the solution.
  var (sum, i) = (60, 0);
  for (final row in _solution(paper26a, 1).whereType<Grid>().single.rows.skip(1)) {
    expect(row, ['$sum', '$i', sum > 1 ? '1' : '0']);
    (sum, i) = (sum ~/ 2, i + 1);
  }

  // 2.
  bool mod(Machine m, int d) =>
      [for (var n = 0; n < 300; n++) n].every((n) => _reads(m, n) == n % d);
  final thirds = _pass<Machine>(_asked(paper26a, 2), (m) => mod(m, 3));
  _choose(paper26a, 2, (o) => thirds.containsAll(_lettersIn(o)));
  expect(mod(_solution(paper26a, 2).whereType<Machine>().single, 3), isTrue);
  final threes = _byLetter<Machine>(_asked(paper26a, 2));
  expect([_reads(threes['d']!, 0), _reads(threes['a']!, 2), _reads(threes['b']!, 4)], [1, 0, 2]);

  // 3.
  final ring = _verilogOf(_asked(paper26a, 3));
  _choose(paper26a, 3, (o) {
    final cnt = int.parse(RegExp(r'cnt = (\d)').firstMatch(o)![1]!);
    return _equal(Verilog(ring).series(5, inputs: {'cnt': cnt}), _tuple(o));
  });

  // 4. The wire that is not driven is 0 here, as the note over the question says.
  final ones = _asked(paper26a, 4);
  int many(Code b, int x, int n) =>
      (Verilog('${_verilogOf(ones)}\n${b.text}', params: {'N': n})..['X'] = x)['out'];
  final checks = _pass<Code>(ones, (b) {
    for (final n in [4, 5, 8]) {
      for (var x = 1; x < 1 << n; x++) {
        final single = [for (var i = 0; i < n; i++) x >> i & 1].where((b) => b == 1).length == 1;
        if (many(b, x, n) != (single ? 0 : 1)) return false;
      }
    }
    return true;
  });
  expect(checks, {'d'});
  _choose(paper26a, 4, (o) => _equal(_lettersIn(o), checks));
  final four = _byLetter<Code>(ones);
  expect([many(four['a']!, 2, 4), many(four['b']!, 10, 5), many(four['c']!, 2, 4)], [1, 0, 1]);

  // 5. x has no fourth bit.
  final facts = _asked(paper26a, 5);
  int fact(Code b, int x) =>
      (Verilog('${_verilogOf(facts)}\n${b.text.replaceFirst('i < 4', 'i < 3')}\nendmodule')
        ..['x'] = x)['y'];
  int value(int x) => x < 4 ? x : x - 8;
  int factorial(int n) => n < 2 ? 1 : n * factorial(n - 1);
  final whole = _pass<Code>(
    facts,
    (b) => [for (var x = 0; x < 8; x++) x].every((x) => fact(b, x) == factorial(value(x).abs())),
  );
  _choose(
    paper26a,
    5,
    (o) => _equal(o.startsWith('כל') ? _byLetter<Code>(facts).keys.toSet() : _lettersIn(o), whole),
  );
  final impl = _byLetter<Code>(facts);
  expect([fact(impl['a']!, 4), fact(impl['c']!, 3), fact(impl['d']!, 5)], [8, 2, 4]);
  final rows = _solution(paper26a, 5).whereType<Grid>().first.rows.skip(1).toList();
  for (final (x, row) in rows.indexed) {
    final y = factorial(value(x).abs());
    expect(row.map((s) => s.replaceAll(RegExp(r'[\$\\ ]'), '')), [
      x.toRadixString(2).padLeft(3, '0'),
      '${value(x)}',
      '$y',
      y.toRadixString(2).padLeft(5, '0'),
    ]);
  }

  // 6.
  _choose(paper26a, 6, (o) => _first(o) == _cacheBits(address: 32, word: 32, words: 16, bus: 128));

  // 7.
  _hitsAndMisses(paper26a, 7, blocks: 32, bytes: 8, ways: 1);

  // 8. The address each piece loads from.
  final mats = _pass<Code>(_asked(paper26a, 8), (b) {
    final [...first, load] = b.text.split('\n');
    expect(load.replaceAll(RegExp(' +'), ' '), 'ld t2, 0(t2)');
    return _everyCell((n, i, j) {
      final c = _run(first.join('\n'), regs: {'a0': 5000, 'a1': n, 't0': i, 't1': j});
      return c['t2'] == 5000 + 8 * (i * n + j);
    });
  });
  _choose(paper26a, 8, (o) => _equal(_lettersIn(o), mats));

  // 9 and 10. The whole function is run, with the lines that are missing.
  const lines = {
    1: 'jalr x0, 0(ra)',
    3: 'addi a0, s0, -2',
    4: 'add a0, a0, s1',
    5: 'ld s1, 16(sp)',
  };
  final fibs = [0, 1, 1, 2, 3, 5, 8, 13, 21];
  bool fib(String code) =>
      _tries(() => [for (var n = 0; n < 9; n++) n].every((n) => _ask(code, {'a0': n}) == fibs[n]));
  final nine = _asked(paper26a, 9).given.whereType<Code>().last.text;
  expect(fib(_fill(nine, {...lines, 2: 'sd ra, 0(sp)'})), isTrue);
  _choose(paper26a, 9, (o) {
    final word = int.parse(RegExp('0x[0-9A-F]+').firstMatch(o)![0]!);
    return Ins.parse(lines[int.parse(RegExp(r'\((\d)\)').firstMatch(o)![1]!)]!).word == word;
  });
  expect(Ins.parse('jal ra, -56').word, 0xFC9FF0EF);
  expect(_solution(paper26a, 9).whereType<Word>().map((w) => w.text), [lines[4], lines[5]]);
  final ten = _asked(paper26a, 10).given.whereType<Code>().last.text;
  _choose(paper26a, 10, (o) => fib(_fill(ten, {...lines, ..._given(o)})));
}

void paperB() {
  expect((_bitSums(paper26a), _bitSums(paper26b)), (2, 2));

  // 1.
  final ring = _verilogOf(_asked(paper26b, 1));
  _choose(paper26b, 1, (o) {
    final [on, off] = [for (final m in RegExp(r'\(([\d,]+)\)').allMatches(o)) _tuple(m[0]!)];
    return [(0, 1), (1, 0), (0, 0), (1, 1)].every((ins) {
      final out = Verilog(ring).series(4, inputs: {'in1': ins.$1, 'in2': ins.$2});
      return _equal(out, ins.$1 == ins.$2 ? off : on);
    });
  });

  // 2.
  final squares = _asked(paper26b, 2);
  int square(Code b, int x) =>
      (Verilog('${_verilogOf(squares)}\n${b.text}\nendmodule')..['in'] = x)['out'];
  final squared = _pass<Code>(
    squares,
    (b) => [for (var x = 0; x < 8; x++) x].every((x) => square(b, x) == x * x),
  );
  expect(squared, {'b'});
  _choose(paper26b, 2, (o) => _equal(_lettersIn(o), squared));
  final by = _byLetter<Code>(squares);
  expect([square(by['a']!, 1), square(by['c']!, 4), square(by['d']!, 2)], [4, 8, 0]);

  // 3.
  final quarters = _pass<Machine>(
    _asked(paper26b, 3),
    (m) => [for (var n = 0; n < 300; n++) n].every((n) => _reads(m, n) == n % 4),
  );
  _choose(paper26b, 3, (o) => _equal(_lettersIn(o), quarters));
  final solved = _solution(paper26b, 3).whereType<Machine>().single;
  expect([for (var n = 0; n < 64; n++) _reads(solved, n)], [for (var n = 0; n < 64; n++) n % 4]);

  // 4. With one line on, its number comes out.
  final encoder = Verilog(_verilogOf(_asked(paper26b, 4)));
  final encodes = [for (var i = 0; i < 8; i++) i]
      .every((i) => (encoder..['d'] = 1 << i)['sel'] == i);
  expect(encodes, isTrue);
  _choose(paper26b, 4, (o) => o.contains('מלבד') ? !encodes : encodes);
  for (final (b, [_, wires]) in _solution(
    paper26b,
    4,
  ).whereType<Grid>().single.rows.skip(1).indexed) {
    expect(
      [for (final m in RegExp(r'\d').allMatches(wires)) int.parse(m[0]!)],
      [
        for (var i = 0; i < 8; i++)
          if ((encoder..['d'] = 1 << i)['sel[$b]'] == 1) i,
      ],
    );
  }

  // 5. Both lines in, the counter counts, and the constants are as wide as the
  // adder. A tool cuts what is over, so counting alone would not tell.
  final printed = _asked(paper26b, 5).given.whereType<Code>().first;
  final register = printed.text;
  final lines = register.split('\n');
  expect(
    [for (final n in printed.marked) lines[n - 1]],
    ['// (A) update oneMore', '// (B) update sixLess'],
  );
  const library = '''
module regNbit #(parameter WIDTH=1)(output [WIDTH-1:0] out,
  input [WIDTH-1:0] in, input load, input reset, input clk);
  register #(WIDTH) r(out, in, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, load, reset, clk);
endmodule
''';
  bool counts(String option) {
    final [one, six] = [
      for (final m in RegExp(r'binaryAdder[^;]+;').allMatches(_codeOf(option))) m[0]!,
    ];
    final code =
        library +
        register
            .replaceFirst('// (A) update oneMore', one)
            .replaceFirst('// (B) update sixLess', six);
    final v = Verilog(code, top: 'registerStep6', params: {'WIDTH': 5});
    for (var d = 0; d < 32; d++) {
      for (var c = 0; c < 8; c++) {
        v['in'] = d;
        v['load'] = 1;
        v.clock();
        v['load'] = 0;
        v['Count'] = c >> 2;
        v['UD'] = c >> 1 & 1;
        v['Step'] = c & 1;
        v.clock();
        final by = c & 1 == 1 ? 6 : 1;
        final want = c >> 2 == 0
            ? d
            : c >> 1 & 1 == 1
            ? d + by
            : d - by;
        if (v['out'] != want % 32) return false;
      }
    }
    return true;
  }

  /// `{{WIDTH-1{1'b0}},1'b1}`: how many bits.
  int width(String constant, int n) {
    final m = RegExp(r"\{\{WIDTH(?:-(\d))?\{1'b[01]\}\},(\d)'b").firstMatch(constant)!;
    return n - int.parse(m[1] ?? '0') + int.parse(m[2]!);
  }

  final five = _asked(paper26b, 5).parts.single;
  bool wide(String o) =>
      RegExp(r"\{\{WIDTH[^,]+,\d'b\d+\}").allMatches(_codeOf(o)).every((m) => width(m[0]!, 5) == 5);
  expect(
    [for (final o in five.options.take(4)) (counts(o), wide(o))],
    [(false, true), (false, false), (true, false), (true, true)],
  );
  _choose(paper26b, 5, (o) => counts(o) && wide(o));

  // 6.
  _choose(paper26b, 6, (o) => _first(o) == _cacheBits(address: 32, word: 32, words: 16, bus: 32));

  // 7.
  _hitsAndMisses(paper26b, 7, blocks: 4, bytes: 8, ways: 4);

  // 8. Offsets from the struct as it is printed.
  final structs = _asked(paper26b, 8);
  final fields = _fields(structs.given.whereType<Code>().first.text);
  final size = fields.values.fold(0, (s, f) => s + f.$2);
  expect((size, fields['c2']), (8, (7, 1)));
  for (final [name, bytes, at] in _solution(paper26b, 8).whereType<Grid>().single.rows.skip(1)) {
    expect((int.parse(at), int.parse(bytes)), fields[name]);
  }
  final loads = _pass<Code>(structs, (b) {
    final [...first, load] = b.text.split('\n');
    final at = int.parse(RegExp(r'^lb +s0, (\d)\(t6\)$').firstMatch(load)![1]!);
    return _everyCell((n, i, j) {
      final c = _run(first.join('\n'), regs: {'a0': 5000, 'a1': n, 't0': i, 't1': j});
      return c['t6'] + at == 5000 + size * (i * n + j) + fields['c2']!.$1;
    });
  });
  _choose(paper26b, 8, (o) => _equal(_lettersIn(o), loads));

  // 9.
  final sums = _asked(paper26b, 9).given.whereType<Code>().last.text;
  _choose(
    paper26b,
    9,
    (o) => _tries(
      () =>
          [
            for (var n = 0; n < 7; n++) [for (var i = 0; i < n; i++) 7 * i * i - 20 * i + 3],
          ].every(
            (a) =>
                _ask(_fill(sums, _given(o)), {'a0': 5000, 'a1': a.length}, _array(5000, 8, a)) ==
                a.fold(0, (s, x) => s + x),
          ),
    ),
  );

  // 10.
  final word = int.parse(_asked(paper26b, 10).given.whereType<Code>().single.text);
  _choose(paper26b, 10, (o) => Ins.parse(o.replaceAll('`', '')).word == word);
  final shown = Ins.parse(_solution(paper26b, 10).whereType<Word>().single.text);
  expect(shown.word, word);
  final steps = _solution(paper26b, 10).whereType<Steps>().single.steps;
  final bits = word.toRadixString(2).padLeft(32, '0');
  expect(steps[0].tex!.replaceAll(RegExp(r'\\\w+\{\w+\}(\{l\})?|[^01]'), ''), bits);
  expect(steps[2].tex!.replaceAll(RegExp('[^01]'), ''), bits);
}

int _first(String o) => int.parse(RegExp(r'\d+').firstMatch(o)![0]!);

/// Sums and ands of bits in the solutions, which the test of decimal
/// equations can't read.
int _bitSums(Paper p) {
  var n = 0;
  for (final q in p.problems) {
    for (final s in _solution(p, q.n).whereType<Steps>().expand((s) => s.steps)) {
      final m = RegExp(r'^([01]+)(\+|\\ \\&\\ )([01]+)\\to ([01]+)$')
          .firstMatch((s.tex ?? '').replaceAll(r'\,', ''));
      if (m == null) continue;
      final [a, b, c] = [
        for (final k in [1, 3, 4]) int.parse(m[k]!, radix: 2),
      ];
      expect(m[2] == '+' ? a + b : a & b, c, reason: s.tex);
      n++;
    }
  }
  return n;
}

List<Block> _solution(Paper p, int n) => _asked(p, n).parts.single.solution;

bool _equal(Iterable<Object> a, Iterable<Object> b) =>
    a is Set ? a.length == b.length && a.toSet().containsAll(b) : a.join(',') == b.join(',');

List<int> _tuple(String s) => [
  for (final m in RegExp(r'\d+').allMatches(RegExp(r'\(([\d,]+)\)').firstMatch(s)![1]!))
    int.parse(m[0]!),
];

bool _everyCell(bool Function(int n, int i, int j) ok) => [
  for (var n = 1; n < 6; n++)
    for (var i = 0; i < n; i++)
      for (var j = 0; j < n; j++) (n, i, j),
].every((t) => ok(t.$1, t.$2, t.$3));

/// Reads the list in the question, and runs the drawing in the solution on it.
void _hitsAndMisses(Paper p, int n, {required int blocks, required int bytes, required int ways}) {
  final list = _hexes(_asked(p, n).given.whereType<Code>().single.text);
  expect(list, hasLength(8));
  final hits = _hits(_runs(list, blocks: blocks, bytes: bytes, ways: ways));
  _choose(p, n, (o) {
    final [h, m] = [for (final m in RegExp(r'\d').allMatches(o)) int.parse(m[0]!)];
    return h == hits && m == 8 - hits;
  });
  final shown = _solution(p, n).whereType<CacheRun>().single;
  expect((shown.blocks, shown.bytes, shown.ways), (blocks, bytes, ways));
  expect(shown.reads, list);
}
