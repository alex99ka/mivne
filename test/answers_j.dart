part of 'answers_test.dart';

// Chapter י: every function is really called, and has to keep the convention.

const _saved = ['s0', 's1', 's2', 's3', 's4', 's5', 's6', 's7', 's8', 's9', 's10', 's11'];
const _lost = [
  ...['t0', 't1', 't2', 't3', 't4', 't5', 't6'],
  ...['a1', 'a2', 'a3', 'a4', 'a5', 'a6', 'a7'],
];

typedef _Called = ({Cpu cpu, int deep, Map<String, int> entries});

/// Calls the function the text begins with. With [strict] every return, also
/// of an inner call, leaves junk in all that a call may destroy; the saved
/// registers and sp have to come back as they were.
_Called _call(
  String text, {
  Map<String, int> args = const {},
  Map<int, (int, int)> mem = const {},
  bool strict = true,
}) {
  final random = Random(5);
  final before = {for (final s in _saved) s: random.nextInt(1 << 30)};
  final c = Cpu(text, regs: {...before, ...args}, mem: mem);
  final top = c['sp'];
  var low = top;
  final entries = {for (final l in c.labels.keys) l: 0};
  for (var i = 0; !c.done; i++) {
    if (i == 20000) throw StateError('never returns');
    c.labels.forEach((l, at) => at == c.pc ? entries[l] = entries[l]! + 1 : null);
    final returns = c.next.op == 'jalr' && c.next.rd == 0;
    c.step();
    if (returns && strict) {
      for (final r in _lost) {
        c[r] = random.nextInt(1 << 30);
      }
    }
    low = min(low, c['sp']);
  }
  if (c.pc != c.end || c['sp'] != top || before.entries.any((s) => c[s.key] != s.value)) {
    throw StateError('breaks the convention');
  }
  return (cpu: c, deep: top - low, entries: entries);
}

int _ask(String text, Map<String, int> args, [Map<int, (int, int)> mem = const {}]) =>
    _call(text, args: args, mem: mem).cpu['a0'];

Map<int, (int, int)> _array(int at, int size, List<int> items) => {
  for (final (i, n) in items.indexed) at + size * i: (size, n),
};

Map<int, (int, int)> _string(int at, String s) => _array(at, 1, [...s.codeUnits, 0]);

/// Offset and size of every field of the struct printed in C.
Map<String, (int, int)> _fields(String c) {
  const sizes = {'long long': 8, 'int': 4, 'short': 2, 'char': 1};
  var at = 0;
  return {
    for (final m in RegExp(r'^  (.+?) (\*?)(\w+);$', multiLine: true).allMatches(c))
      m[3]!: () {
        final size = m[2]! == '*' ? 8 : sizes[m[1]!]!;
        at += size;
        return (at - size, size);
      }(),
  };
}

/// A tree in memory: left, right, value. An empty one is null.
typedef _Tree = ({Object? left, Object? right, int value});

_Tree? _grow(Random r, int depth) => depth == 0 || r.nextInt(4) == 0
    ? null
    : (left: _grow(r, depth - 1), right: _grow(r, depth - 1), value: r.nextInt(99) - 40);

(int, Map<int, (int, int)>) _plant(_Tree? t) {
  final mem = <int, (int, int)>{};
  var free = 4096;
  int put(_Tree? t) {
    if (t == null) return 0;
    final at = free;
    free += 24;
    mem[at] = (8, put(t.left as _Tree?));
    mem[at + 8] = (8, put(t.right as _Tree?));
    mem[at + 16] = (8, t.value);
    return at;
  }

  final root = put(t);
  return (root, mem);
}

T _fold<T>(_Tree? t, T empty, T Function(T left, T right, int value) join) => t == null
    ? empty
    : join(_fold(t.left as _Tree?, empty, join), _fold(t.right as _Tree?, empty, join), t.value);

/// A function on a card with one line of it changed.
String _with(String text, String line, String other) {
  final found = text.split('\n').where((l) => l.replaceAll(RegExp(' +'), ' ').contains(line));
  expect(found, hasLength(1), reason: line);
  final label = RegExp(r'^\w+:').firstMatch(found.single)?[0] ?? '';
  return text.replaceFirst(found.single, '$label $other');
}

void chapterJ() {
  // 58
  final far = Cpu('${'addi x0, x0, 0\n' * 100}jal ra, f\naddi x0, x0, 0\nf: addi x0, x0, 0');
  while (far.pc <= 400) {
    far.step();
  }
  _only('fn-ra', (o) => (int.tryParse(o) ?? far.labels['f']) == far['ra']);
  _only(
    'fn-ret',
    (o) => _works(
      () => _run('li a0, 1\njal ra, f\naddi a0, a0, 5\nj end\nf: ${_one(o)}\nend:')['a0'] == 6,
    ),
  );
  _only('fn-trace', (o) => _run(code('fn-trace'))['a0'] == _int(o));
  words('fn-args', '`a1`');
  expect(_run('jal x0, L\nL: addi t0, x0, 1', regs: {'ra': 70})['ra'], 70);
  words('fn-x0', 'הראשונה לא שומרת לאן לחזור');
  for (final op in ['jal ra, 5000000', 'beq x0, x0, 5000000']) {
    expect(() => Ins.parse(op).word, throwsFormatException);
  }
  words('fn-far', 'שמים את הכתובת באוגר וקוראים עם `jalr`');
  words('fn-false', '`jal` יכולה לקפוץ לכל כתובת בזיכרון');

  // 59
  _only('st-size', (o) => _run(_one(o), regs: {'sp': 1000})['sp'] == 1000 - 3 * 8);
  words('st-who', '`s3`');
  const forgot = 'f: addi a0, a0, 1\njal ra, g\njalr x0, 0(ra)\ng: jalr x0, 0(ra)';
  expect(() => _call(forgot), throwsStateError);
  words('st-ra', 'חוזרים לשורה שאחרי הקריאה ל-g, שוב ושוב');
  final leaf = _call(
    'add t0, a0, a1\nadd t0, t0, a2\nsub a0, t0, a3\njalr x0, 0(ra)',
    args: {'a0': 9, 'a1': 5, 'a2': 4, 'a3': 3},
  );
  expect(leaf.cpu['a0'], 15);
  expect(leaf.cpu.memory, isEmpty);
  _only('st-zero', (o) => _int(o) == leaf.deep);
  _only(
    'st-miss',
    (o) => _works(
      () =>
          _ask('${code('st-miss').replaceFirst('?', _one(o))}\ng: slli a0, a0, 1\njalr x0, 0(ra)', {
            'a0': 7,
          }) ==
          21,
    ),
  );
  _only('st-dir', (o) => _run('addi sp, sp, -32', regs: {'sp': 1000})['sp'] == _int(o));
  words('st-false', 'כל פונקציה חייבת לשמור את `ra` במחסנית');

  // 60
  _only('pt-len', (o) => _string(0, 'abc').length == _int(o));
  for (final s in ['', 'a', 'hello']) {
    expect(_ask(code('pt-strlen'), {'a0': 1000}, _string(1000, s)), s.length);
  }
  words('pt-strlen', 'את אורך המחרוזת, בלי ה-0 שבסוף');
  expect(
    _ask(code('pt-even'), {'a0': 1000, 'a1': 5}, _array(1000, 8, [3, 4, 5, 6, 10])),
    3 + 5 + 10,
  );
  words('pt-even', 'את סכום האיברים במקומות 0, 2, 4…');
  _only('pt-next', (o) => _run(_one(o), regs: {'t0': 1000})['t0'] == 1004);
  expect('5'.codeUnitAt(0), 53);
  value('pt-digit', C(125));
  words('pt-why', 'לא מחשבים בכל סיבוב את הכתובת מחדש');

  // 61
  _only('mx-addr', (o) => _int(o) == 1000 + 8 * (2 * 5 + 3));
  Map<int, (int, int)> matrix(int size, int rows, int cols) => _array(1000, size, [
    for (var r = 0; r < rows; r++)
      for (var c = 0; c < cols; c++) 10 * r + c + 1,
  ]);
  const at = {'a0': 1000, 'a1': 4, 't0': 1, 't1': 2};
  final loaded = _run(code('mx-code'), regs: at, mem: matrix(8, 4, 4))['t2'];
  _only('mx-code', (o) {
    final [r, c] = [for (final m in RegExp(r'\[(.)\]').allMatches(o)) m[1] == 'i' ? 1 : 2];
    return loaded == 10 * r + c + 1;
  });
  final five = _asm(61, 'mul  t2, t0, a1');
  _only('mx-int', (o) {
    final [_, load] = _codes(o);
    final text = five
        .replaceFirst('slli t2, t2, 3', 'slli t2, t2, ${RegExp(r'\d').firstMatch(o)![0]}')
        .replaceFirst('ld ', '$load ');
    return _run(text, regs: at, mem: matrix(4, 4, 4))['t2'] == 13;
  });
  // By the rules of C: i is an index here, not the imaginary unit.
  int index(String o, Map<String, int> vars) {
    final v = {...vars};
    _c('at = ${_bare(o).replaceAll(r'\cdot', '*')}', v, {});
    return v['at']!;
  }

  _only('mx-rect', (o) => index(o, {'i': 3, 'j': 4, 'm': 7, 'n': 11}) == 3 * 11 + 4);
  _only('mx-diag', (o) => _int(o) == 8 * (6 + 1));
  _only('mx-sym', (o) {
    const n = 6;
    final pairs = [
      for (var i = 0; i < n; i++)
        for (var j = index(o, {'i': i, 'n': n}); j < n; j++) {i, j},
    ];
    final all = {for (final p in pairs.where((p) => p.length == 2)) (p.reduce(min), p.reduce(max))};
    return all.length == n * (n - 1) ~/ 2 && pairs.length == all.length;
  });

  // 62
  _only('sm-off', (o) => _fields(code('sm-off'))['d']!.$1 == _int(o));
  _only(
    'sm-load',
    (o) =>
        _run(
          _one(o),
          regs: {'a0': 1000},
          mem: {1004: (8, 0x1111111111111111), 1012: (2, -7), 1014: (8, 0x2222222222222222)},
        )['t0'] ==
        -7,
  );
  _only('sm-shift', (o) => _run(_one(o), regs: {'t0': 3})['t0'] == 96);
  _only('sm-addr', (o) => _int(o) == 2000 + 16 * (1 * 4 + 1) + 12);
  final nodes = _array(1000, 8, [for (var i = 0; i < 60; i++) i]);
  final got = _run(code('sm-arr'), regs: {'a0': 1000, 't0': 3}, mem: nodes)['t1'];
  _only('sm-arr', (o) {
    final m = RegExp(r'arr\[(i?)\+?(\d*)\]\.(\w+)').firstMatch(o)!;
    final i = (m[1] == 'i' ? 3 : 0) + (int.tryParse(m[2]!) ?? 0);
    return got == 3 * i + ['left', 'right', 'value'].indexOf(m[3]!);
  });
  const tree = {
    ...{1000: (8, 2000), 1008: (8, 3000), 2000: (8, 4000), 2008: (8, 5000)},
    ...{3000: (8, 6000), 3008: (8, 7000)},
  };
  _only('sm-chain', (o) => _run(_codes(o).join('\n'), regs: {'a0': 1000}, mem: tree)['t0'] == 5000);

  // 63
  final fact = _asm(63, 'fact:'), digits = _asm(63, 'digits:');
  _only('re-depth', (o) => _call(fact, args: {'a0': 4}).deep == _int(o));
  _only('re-trace', (o) => _ask(code('re-trace'), {'a0': 5}) == _int(o));
  int sumOf(int n) => '$n'.split('').map(int.parse).reduce((a, b) => a + b);
  _only(
    're-miss',
    (o) => _works(
      () => [
        7,
        12,
        985,
      ].every((n) => _ask(_with(digits, 'ld t1, 8(sp)', _one(o)), {'a0': n}) == sumOf(n)),
    ),
  );
  words('re-why', 'כי הקריאה הפנימית משתמשת בעצמה ב-`t1`');
  final noBase = digits.replaceFirst(RegExp(r'bne +a0, x0, else\n +jalr x0, 0\(ra\)\n'), '');
  expect(noBase, isNot(digits));
  expect(() => _call(noBase, args: {'a0': 3}), throwsStateError);
  words('re-base', 'הקריאות לא נגמרות, והמחסנית גדלה בלי סוף');
  _only('re-tail', (o) => RegExp(r'^`return f\([^()]*\);`$').hasMatch(o));

  // 64
  final sum = _asm(64, 'sum:');
  const items = [7, -3, 12, 40, 5, 6, -90, 1, 2, 3];
  int total(int n) => items.take(n).fold(0, (a, b) => a + b);
  Map<String, int> of(int n) => {'a0': 2000, 'a1': n};
  final ints = _array(2000, 4, items);
  final c = Cpu(sum, regs: of(6), mem: ints);
  final back = 4 + 4 * c.program.indexWhere((i) => i.op == 'jal' && i.rd == 1);
  int? last;
  while (!c.done) {
    if (c.pc == back) last = c['a0'];
    c.step();
  }
  expect(last, total(5));
  words('rr-after', r'הסכום של $n-1$ האיברים הראשונים');
  bool adds(String text) =>
      _works(() => [0, 1, 4, 10].every((n) => _ask(text, of(n), ints) == total(n)));
  _only('rr-shift', (o) => adds(_with(sum, 'slli t1, t1, 2', _one(o))));
  _only('rr-add', (o) => adds(_with(sum, 'add a0, a0, t0', _one(o))));
  _only('rr-bytes', (o) => _call(sum, args: of(10), mem: ints).deep == _int(o));
  _only('rr-m', (o) => _ask(_asm(64, 'M: '), {'a0': 5, 'a1': -2}) == _int(o.replaceAll(r'$', '')));
  _only('rr-odd', (o) {
    final text =
        'even: bne a0, x0, go\njalr x0, 0(ra)\ngo: andi t0, a0, 1\nbeq t0, x0, work\n'
        '${_codes(o).join('\n')}\n'
        'work: addi sp, sp, -16\nsd ra, 0(sp)\nsd a0, 8(sp)\naddi a0, a0, -2\njal ra, even\n'
        'ld t0, 8(sp)\nadd a0, a0, t0\nld ra, 0(sp)\naddi sp, sp, 16\njalr x0, 0(ra)';
    return _works(() => _ask(text, {'a0': 5}) == 6 && _ask(text, {'a0': 8}) == 20);
  });

  // 65
  final fibo = _asm(65, 'fibo:');
  const fib = [0, 1, 1, 2, 3, 5, 8, 13, 21];
  bool right(String text) =>
      _works(() => [0, 1, 2, 5, 8].every((n) => _ask(text, {'a0': n}) == fib[n]));
  expect(right(_with(fibo, 'addi a0, s0, -2', 'addi a0, a0, -2')), isFalse);
  words('fb-third', 'כי אחרי הקריאה הראשונה `a0` הוא התשובה שלה, ולא n');
  words('fb-why-s', 'כי הקריאה השנייה רשאית להרוס את `t1`');
  // Without line 5 it still returns, but the sums are wrong.
  final five5 = _run(_with(fibo, 'ld s1, 16(sp)', ''), regs: {'a0': 5});
  expect(five5['sp'], 0x10000);
  expect(five5['a0'], isNot(5));
  words('fb-five', 'למי שקרא יתחלף הערך של `s1`, והסכום שלו יצא שגוי');
  _only('fb-calls', (o) => _call(fibo, args: {'a0': 4}).entries['fibo'] == _int(o));
  _only('fb-stack', (o) => _call(fibo, args: {'a0': 5}).deep == _int(o));
  _only('fb-value', (o) => _ask(fibo, {'a0': 6}) == _int(o));

  // 66
  expect(_run('ld a0, 8(a0)', regs: {'a0': 1000}, mem: tree)['a0'], 3000);
  words('tr-right', 'עוברת לבן הימני');
  final treeSum = _asm(66, 'sum:');
  final forest = [for (var i = 0; i < 200; i++) _grow(Random(i), 5)];
  _only(
    'tr-miss',
    (o) => _works(
      () => forest.every((t) {
        final (root, mem) = _plant(t);
        return _ask(_with(treeSum, 'sd t1, 16(sp)', _one(o)), {'a0': root}, mem) ==
            _fold(t, 0, (l, r, v) => l + r + v);
      }),
    ),
  );
  final fiveNodes = forest.firstWhere((t) => _fold(t, 0, (l, r, _) => l + r + 1) == 5);
  final (root, mem) = _plant(fiveNodes);
  _only('tr-calls', (o) => _call(treeSum, args: {'a0': root}, mem: mem).entries['sum'] == _int(o));
  const _Tree one = (left: null, right: null, value: 0);
  const _Tree three = (left: one, right: one, value: 0);
  _only('tr-height', (o) => _fold(three, -1, (l, r, _) => max(l, r) + 1) == _int(o));
  words('tr-save', 'כי צריך לזכור תוצאה אחת בזמן שמחשבים את השנייה');
}

void programsJ() {
  final random = Random(3);
  List<int> some(int n) => [for (var i = 0; i < n; i++) random.nextInt(99) - 50];

  // 58, 59
  expect(_run(_asm(58, 'jal  ra, twice\n       jal'), regs: {'a0': 3})['a0'], 12);
  for (var n = 0; n < 20; n++) {
    expect(_ask(_asm(58, 'addi t0, t0, 3'), {'a0': n}), (n + 2) ~/ 3);
  }
  final leaf = _call(_asm(59, 'sub  s4'), args: {'a0': 9, 'a1': 5, 'a2': 4, 'a3': 3});
  expect((leaf.cpu['a0'], leaf.deep), (7, 8));
  expect(_ask(_asm(59, 'jal  ra, g'), {'a0': 5}), 15);

  // 60
  for (var n = 0; n < 8; n++) {
    final a = some(n);
    expect(
      _ask(_asm(60, 'ble  t2'), {'a0': 1000, 'a1': n}, _array(1000, 4, a)),
      a.where((v) => v > 0).fold(0, (a, b) => a + b),
    );
    for (final b in [
      a,
      [...a, ...a.reversed],
      [...a, 5, ...a.reversed],
    ]) {
      expect(
        _ask(_asm(60, 'bne  t3, t4, no'), {'a0': 1000, 'a1': b.length}, _array(1000, 4, b)),
        '$b' == '${b.reversed.toList()}' ? 1 : 0,
      );
    }
  }
  final copied = _call(
    _asm(60, 'sb   t0, 0(a0)\n      addi a0'),
    args: {'a0': 1000, 'a1': 2000},
    mem: {..._array(1000, 1, List.filled(9, 88)), ..._string(2000, 'hello')},
  ).cpu;
  expect([for (var i = 0; i < 7; i++) copied.load(1000 + i, 1)], [...'hello'.codeUnits, 0, 88]);
  const numbers = {
    ...{'0': 0, '125': 125, '+7': 7, '-42': -42, '-0': 0, '90210': 90210},
    ...{'12a': 0, '1 2': 0, '1/2': 0, '--3': 0, '3-': 0, ':': 0},
  };
  numbers.forEach(
    (s, n) => expect(_ask(_asm(60, 'bgeu t2, t4'), {'a0': 1000}, _string(1000, s)), n, reason: s),
  );
  final swapped = _call(
    _asm(60, 'sd   t2, 0(t1)'),
    args: {'a0': 1000, 'a1': 2},
    mem: _array(1000, 8, [1, 2, 3, 4, 5]),
  ).cpu;
  expect([for (var i = 0; i < 5; i++) swapped.load(1000 + 8 * i, 8)], [1, 2, 4, 3, 5]);

  // 61: the four pieces of the exam question, by the element each one reaches.
  const ij = {'a0': 1000, 'a1': 5, 't0': 1, 't1': 3};
  final cells = _array(1000, 8, [for (var i = 0; i < 25; i++) 100 + i]);
  const sums = [
    'mul t2, t0, a1\nslli t2, t2, 3\nadd t2, t2, t1',
    'mul t2, t1, a1\nadd t2, t2, t0\nslli t2, t2, 3',
    'mul t2, t0, a1\nadd t2, t2, t1\nslli t2, t2, 3',
    'mul t2, t1, a1\nslli t2, t2, 3\nadd t2, t2, t0',
  ];
  expect(
    [for (final s in sums) _run(s, regs: ij)['t2']],
    [8 * 5 * 1 + 3, 8 * (3 * 5 + 1), 8 * (5 + 3), 8 * 3 * 5 + 1],
  );
  expect(_run(_asm(61, 'mul  t2, t0, a1'), regs: ij, mem: cells)['t2'], 100 + 8);
  expect(
    _ask(_asm(61, 'slli t1, a2, 3'), {
      'a0': 1000,
      'a1': 4,
      'a2': 6,
    }, _array(1000, 8, [for (var i = 0; i < 24; i++) i * i])),
    [0, 6, 12, 18].fold(0, (a, i) => a + i * i),
  );
  const n = 4;
  final zeroed = _call(
    _asm(61, 'sd   x0, 0(a0)'),
    args: {'a0': 1000, 'a1': n},
    mem: _array(1000, 8, List.filled(n * n * n, 1)),
  ).cpu;
  for (var i = 0; i < n * n * n; i++) {
    final (x, y, z) = (i ~/ (n * n), i ~/ n % n, i % n);
    expect(zeroed.load(1000 + 8 * i, 8), x == y && y == z ? 0 : 1);
  }

  // 62: offsets and sizes from the C itself.
  final [item, node] = [for (final b in _blocks(62).whereType<Code>()) _fields(b.text)];
  expect(node, {'left': (0, 8), 'right': (8, 8), 'value': (16, 8)});
  final table = _blocks(62).whereType<Grid>().first.rows.skip(1);
  expect(
    [
      for (final [name, size, at] in table)
        (name.replaceAll('`', ''), int.parse(at), int.parse(size)),
    ],
    [for (final MapEntry(:key, :value) in item.entries) (key, value.$1, value.$2)],
  );
  const loads = {8: 'ld', 4: 'lw', 2: 'lh', 1: 'lb'};
  for (final m in RegExp(
    r'(l\w) +t\d, (\d+)\(a0\) +// p->(\w+)',
  ).allMatches(_asm(62, 'p->price'))) {
    final (at, size) = item[m[3]!]!;
    expect((m[1], int.parse(m[2]!)), (loads[size], at));
  }
  final (last, size) = item['size']!;
  expect(last + size, 16);
  final field = _run(
    _asm(62, 'slli t6, t6, 4'),
    regs: ij,
    mem: {1000 + 16 * (1 * 5 + 3) + last: (size, 6)},
  );
  expect(field['s0'], 6);

  // 63
  final fact = _asm(63, 'fact:'), digits = _asm(63, 'digits:'), gcd = _asm(63, 'gcd:');
  for (var (n, f) = (0, 1); n < 12; f *= ++n) {
    expect(_ask(fact, {'a0': n}), f);
  }
  expect(_call(fact, args: {'a0': 0}).deep, 0);
  for (final n in [0, 5, 10, 99, 12345, 700]) {
    expect(_ask(digits, {'a0': n}), '$n'.split('').map(int.parse).reduce((a, b) => a + b));
  }
  // As the recitation solves it: fine alone, wrong if a call may destroy t0.
  final loose = digits.replaceFirst(RegExp(r'\n +li +t0, 10(?=\n +rem)'), '');
  expect(loose, isNot(digits));
  expect(_call(loose, args: {'a0': 985}, strict: false).cpu['a0'], 22);
  expect(_ask(loose, {'a0': 985}), isNot(22));
  // From a = 0 the C of the homework never ends, and the card says so.
  expect(() => _ask(gcd, {'a0': 0, 'a1': 5}), throwsStateError);
  for (var a = 1; a < 14; a++) {
    for (var b = 0; b < 14; b++) {
      final r = _call(gcd, args: {'a0': a, 'a1': b});
      expect((r.cpu['a0'], r.deep), (a.gcd(b), 0));
    }
  }

  // 64
  for (var n = 0; n < 9; n++) {
    final a = some(n);
    final args = {'a0': 2000, 'a1': n};
    final mem = _array(2000, 4, a);
    expect(_ask(_asm(64, 'sum:'), args, mem), a.fold(0, (a, b) => a + b));
    if (n > 0) expect(_ask(_asm(64, 'max:'), args, mem), a.reduce(max));
  }
  for (var a = -4; a < 5; a++) {
    for (var b = -4; b < 5; b++) {
      expect(_ask(_asm(64, 'M: '), {'a0': a, 'a1': b}), a * b);
    }
  }

  // 65: the whole code, and what the two exam questions offer for its lines.
  final fibo = _asm(65, 'fibo:');
  bool right(String text) => _works(
    () => [0, 1, 2, 7].every((n) => _ask(text, {'a0': n}) == const [0, 1, 1, 0, 0, 0, 0, 13][n]),
  );
  expect(right(fibo), isTrue);
  final first = fibo.split('\n').firstWhere((l) => l.contains('// 1'));
  String filled(String one, String two) =>
      _with(fibo.replaceFirst(first, one), 'addi sp, sp, -24', two);
  expect(
    [
      right(filled('jalr x0, 0(ra)', 'addi sp, sp, -24')),
      right(filled('jalr x0, 0(ra)', 'addi sp, sp, 24')),
      right(filled('jal x0, 0(ra)', 'addi sp, sp, -24')),
      right(filled('jal ra, work', 'addi sp, sp, -16')),
    ],
    [true, false, false, false],
  );
  expect(Ins.parse('add a0, a0, s1').hex, '0x00950533');
  expect(Ins.parse('ld s1, 16(sp)').hex, '0x01013483');
  expect(Ins.parse('jal ra, -56').hex, '0xFC9FF0EF');

  // 66
  for (var i = 0; i < 40; i++) {
    final t = _grow(Random(i), 5);
    final (root, mem) = _plant(t);
    expect(_ask(_asm(66, 'sum:'), {'a0': root}, mem), _fold(t, 0, (l, r, v) => l + r + v));
    expect(
      _ask(_asm(66, 'leaf:'), {'a0': root}, mem),
      _fold(t, 0, (l, r, _) => l + r == 0 ? 1 : l + r),
    );
  }
}
