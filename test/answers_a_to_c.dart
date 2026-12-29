part of 'answers_test.dart';

// Chapters א to ג: plain arithmetic, truth tables, and the printed code run.

List<int> _ints(String s) => [
  for (final m in RegExp(r'-?\d+').allMatches(s)) int.parse(m[0]!), //
];
int _bin(String o) => int.parse(_bare(o), radix: 2);

/// Two's complement from its definition, not from the app's own function.
int _signed(String o) {
  final bits = _bare(o);
  return [
    for (final (i, b) in bits.split('').indexed)
      int.parse(b) * (1 << (bits.length - 1 - i)) * (i == 0 ? -1 : 1),
  ].reduce((a, b) => a + b);
}

String _bits(int v, int n) => [for (var i = n - 1; i >= 0; i--) v >> i & 1].join();
int _pop(int v) => [for (var i = 0; i < 40; i++) v >> i & 1].reduce((a, b) => a + b);

bool _sameSet(Set<int> a, Set<int> b) => a.length == b.length && a.containsAll(b);

/// The option that is 1 in exactly these rows.
void rows(String id, List<String> names, Iterable<int> want) => _only(id, (o) {
  try {
    return _sameSet(ones(_bare(o), names), want.toSet());
  } on NotMaths {
    return null;
  }
});

/// An identity: both sides have the same truth table.
bool holds(String tex) {
  final [a, b] = tex.split('=');
  return assignments([
    ...{...boolVars(a), ...boolVars(b)},
  ]).every((v) => boolTex(a, v) == boolTex(b, v));
}

const _gates = <String, bool Function(bool, bool)>{
  'and': _and, 'or': _or, 'xor': _xor, 'nand': _nand, 'nor': _nor, 'xnor': _xnor, //
};
bool _and(bool a, bool b) => a && b;
bool _or(bool a, bool b) => a || b;
bool _xor(bool a, bool b) => a != b;
bool _nand(bool a, bool b) => !(a && b);
bool _nor(bool a, bool b) => !(a || b);
bool _xnor(bool a, bool b) => a == b;

List<Block> _blocks(int lesson) => [for (final c in lessonAt(lesson).cards) ...c.blocks];

/// What the options say about [x] of 3 bits, as a signed number.
int _of3(int x) => x > 3 ? x - 8 : x;

void chapterA() {
  _only('bf-order', (o) => boolTex(_bare(o), {'x': false, 'y': true, 'z': true}));
  _only('bf-rows', (o) => int.parse(o) == assignments(['a', 'b', 'c', 'd', 'e']).length);
  _only('bf-shape', (o) => '${_ints(o)}' == '[16, 2]');
  _only('bf-ones', (o) => int.parse(o) == ones('x+yz', ['x', 'y', 'z']).length);
  rows('bf-xor', ['x', 'y'], [1, 2]);
  _only('bf-distribute', (o) => holds(_bare(o)));

  expect(holds(r'x+x\overline{x}=(x+x)(x+\overline{x})'), isTrue);
  words('ba-axiom', 'פילוג של + מעל הכפל');
  // Swapped by hand: + for a product, 0 for 1.
  _only('ba-dual', (o) => _bare(o) == r'x\cdot0=0'.replaceAll('0', '1').replaceAll(r'\cdot', '+'));
  rows(
    'ba-morgan',
    ['x', 'y'],
    [
      for (var i = 0; i < 4; i++)
        if (!(i >> 1 == 1 || i & 1 == 0)) i,
    ],
  );
  rows('ba-absorb', ['x', 'y'], [1, 2, 3]);
  const parts = ['ab', r'\overline{a}c', 'bc'];
  _only('ba-consensus', (o) {
    if (!parts.contains(_bare(o))) return null;
    final rest = parts.where((p) => p != _bare(o)).join('+');
    return holds('${parts.join('+')}=$rest');
  });
  // Only one complement: what the card is given, and what follows.
  for (final v in assignments(['x', 'y', 'z'])) {
    final zero = !boolTex('xy', v) && !boolTex('xz', v);
    if (zero && boolTex('x+y', v) && boolTex('x+z', v)) expect(v['y'], v['z']);
  }
  words('ba-allowed', 'בדקתי את כל השורות בטבלת האמת');

  final table = _all['gt-table']!.given.whereType<Grid>().single.rows.skip(1);
  _only(
    'gt-table',
    (o) => table.every((r) => _gates[o]!(r[0] == '1', r[1] == '1') == (r[2] == '1')),
  );
  final circuit = _all['gt-formula']!.given.whereType<Circuit>().single;
  _only(
    'gt-formula',
    (o) => assignments(['x', 'y', 'w']).every((v) {
      final on = {
        for (final e in v.entries)
          if (e.value) e.key,
      };
      return settle(circuit, on)['z'] == boolTex(_bare(o), v);
    }),
  );
  final waves = _all['gt-wave']!.given.whereType<Waves>().single.rows;
  _only(
    'gt-wave',
    (o) => [
      for (var i = 0; i < waves.first.bits.length; i++)
        _gates[o]!(waves[0].bits[i] == '1', waves[1].bits[i] == '1') == (waves[2].bits[i] == '1'),
    ].every((x) => x),
  );
  _only('gt-xor3', (o) => int.parse(o) == [for (var i = 0; i < 8; i++) _pop(i) % 2].fold(0, _add));
  _only('gt-delay', (o) => o == 'אחרי ${5 + 5}ns');
  final built = <String, bool Function(bool, bool)>{
    'nand, שכל כניסה שלו עוברת קודם not': (a, b) => !(!a && !b),
    'nor, שכל כניסה שלו עוברת קודם not': (a, b) => !(!a || !b),
    'nand, ואחריו not': (a, b) => !!(a && b),
    'and, שכל כניסה שלו עוברת קודם not': (a, b) => !a && !b,
  };
  _only(
    'gt-morgan',
    (o) => [
      for (final a in [true, false])
        for (final b in [true, false]) built[o]!(a, b) == (a || b),
    ].every((x) => x),
  );

  // Switches: P joins its sides when the control is 0, N when it is 1.
  bool p(int c) => c == 0;
  bool n(int c) => c == 1;
  for (final (x, y) in [(0, 0), (0, 1), (1, 0), (1, 1)]) {
    final up = p(x) || p(y), down = n(x) && n(y);
    expect((up, down), x + y == 2 ? (false, true) : (true, false), reason: 'nand');
    final norUp = p(x) && p(y), norDown = n(x) || n(y);
    expect((norUp, norDown), x + y == 0 ? (true, false) : (false, true), reason: 'nor');
  }
  expect((p(1), p(0), n(0)), (false, true, false), reason: 'cm-nand');
  words('cm-p', 'כשהבקרה 0');
  words('cm-nand', 'מתג ה-P של y מחובר, ומתג ה-N שלו מנתק את הדרך ל-0');
  _only('cm-count', (o) => int.parse(o) == 2 * 2 + 2);
  words('cm-nor', 'nor');
  words('cm-complement', 'שהיציאה מחוברת בכל רגע בדיוק לאחד: 1 או 0');
  words('cm-three', 'שלושה בטור');

  rows('sp-minterm', ['x', 'y', 'z'], [5]);
  _only(
    'sp-number',
    (o) => int.parse(o) == ones(r'\overline{x}\cdot y\cdot\overline{z}', ['x', 'y', 'z']).single,
  );
  final f = _all['sp-table']!.given.whereType<Grid>().single.rows.skip(1).toList();
  rows(
    'sp-table',
    ['x', 'y', 'z'],
    [
      for (final (i, r) in f.indexed)
        if (r.last == '1') i,
    ],
  );
  _only('sp-count', (o) => int.parse(o) == [for (var i = 0; i < 16; i += 5) i].length);
  final does = <String, bool Function(int)>{
    'שווה 1 כשלפחות שתי כניסות הן 1': (i) => _pop(i) >= 2,
    'שווה 1 כשבדיוק שתי כניסות הן 1': (i) => _pop(i) == 2,
    'שווה 1 כשמספר האחדות אי-זוגי': (i) => _pop(i).isOdd,
    'שווה 1 כשהמספר גדול מ-2': (i) => i > 2,
  };
  _only(
    'sp-majority',
    (o) => _sameSet(
      {
        for (var i = 0; i < 8; i++)
          if (does[o]!(i)) i,
      },
      {3, 5, 6, 7},
    ),
  );
  const all = r'\overline{x}\cdot\overline{y}+\overline{x}y+x\overline{y}+xy';
  expect(ones(all, ['x', 'y']), hasLength(4));
  words('sp-false', 'or של כל המינטרמים שווה 0');

  rows('ps-maxterm', ['x', 'y', 'z'], [0, 1, 2, 3, 4, 6, 7]);
  _only('ps-choose', (o) => '${_ints(o.replaceAll('ו-', ''))}' == '[2, ${16 - 2}]');
  rows('ps-or', ['x', 'y'], [1, 2, 3]);
  expect(
    ones(r'\overline{x}+y+\overline{z}', [
      'x',
      'y',
      'z',
    ]).intersection(ones(r'x\overline{y}z', ['x', 'y', 'z'])),
    isEmpty,
  );
  words('ps-link', 'אחד הוא ה-not של השני');
  final zeros = {
    0,
    1,
    2,
    3,
    4,
    5,
    6,
    7,
  }.difference(ones(r'(x+y+z)(\overline{x}+y+z)', ['x', 'y', 'z']));
  _only(
    'ps-read',
    (o) => _sameSet({
      for (final m in RegExp('[01]{3}').allMatches(o)) int.parse(m[0]!, radix: 2),
    }, zeros),
  );
  rows('ps-simplify', ['x', 'y'], [2, 3]);

  // Recitation 1: the remainder by 3, every product the row it says.
  final steps = _blocks(5).whereType<Steps>().last.steps;
  for (final s in steps.where((s) => s.tex != null)) {
    final row = int.parse(RegExp(r'\d+').firstMatch(s.text)![0]!);
    expect(ones(s.tex!, ['n_3', 'n_2', 'n_1', 'n_0']), {row});
    expect(row % 3, 2);
  }
  // The circuits of the chapter against what is written next to them.
  for (final (lesson, out, tex) in [
    (1, 'f', 'x+yz'),
    (3, 'z', r'x\oplus y'),
    (5, 'f', r'x\oplus y'),
  ]) {
    final c = _blocks(lesson).whereType<Circuit>().firstWhere((c) => c.outputs.contains(out));
    for (final v in assignments([for (final i in c.inputs) i.$1])) {
      final on = {
        for (final e in v.entries)
          if (e.value) e.key,
      };
      expect(settle(c, on)[out], boolTex(tex, v), reason: '$lesson $out');
    }
  }
}

int _add(int a, int b) => a + b;

void chapterB() {
  _only('bn-dec', (o) => int.parse(o) == _bin('101101'));
  _only('bn-bin', (o) => _bin(o) == 100);
  _only('bn-hex', (o) => _bin(o) == 0xB7);
  _only('bn-group', (o) => int.parse(o) == _bin('1101011110'));
  _only('bn-range', (o) => (1 << int.parse(o)) > 200 && (1 << (int.parse(o) - 1)) <= 200);
  expect([(1 << 7) - 1 < 128, 32 ~/ 4, _bin('1000')], [true, 8, 8]);
  words('bn-false', 'בשבעה ביטים אפשר לכתוב את 128');

  _only('ad-sum', (o) => _bin(o) == 11 + 6);
  final carries = [for (var i = 1; i <= 4; i++) (7 & (1 << i) - 1) + (1 & (1 << i) - 1) >> i];
  _only('ad-carries', (o) => int.parse(o) == carries.fold(0, _add));
  _only('ad-sub', (o) => _bin(o) == 12 - 5);
  _only('ad-bits', (o) => int.parse(o) == (255 + 255).bitLength);
  expect([for (var x = 0; x < 50; x++) x + x == x << 1], everyElement(isTrue));
  words('ad-double', 'כולם זזים מקום אחד שמאלה, ומימין נכנס 0');
  _only('ad-hex', (o) => int.tryParse(o) == 0x2F + 1);
  _only('ad-mystery', (o) => _bin(o) + 3 == 10);

  _only('tc-read', (o) => int.parse(_bare(o)) == _signed('11010'));
  _only('tc-write', (o) => _signed(o) == -20);
  _only('tc-ones', (o) => int.parse(_bare(o)) == _signed('11111111'));
  final seven = [for (var i = 0; i < 128; i++) _signed(_bits(i, 7))]..sort();
  _only('tc-range', (o) => '${_ints(o)}' == '[${seven.first}, ${seven.last}]');
  _only('tc-min', (o) => _bin(o) == (~8 + 1 & 15));
  final four = {for (var i = 0; i < 16; i++) _signed(_bits(i, 4))};
  expect(four.where((v) => !four.contains(-v)), [-8]);
  expect(four, hasLength(16));
  words('tc-false', 'לכל מספר יש מספר נגדי באותו מספר ביטים');

  (int, int) sum(String o) {
    final [a, b] = _bare(o).split('+');
    return (_bin(a) + _bin(b), _signed(a) + _signed(b));
  }

  bool over(String o) => sum(o).$1 > 15;
  bool overSigned(String o) => sum(o).$2 > 7 || sum(o).$2 < -8;
  _only('ov-signed', overSigned);
  _only('ov-unsigned', over);
  for (var x = 0; x < 8; x++) {
    for (var y = -8; y < 0; y++) {
      expect(four, contains(x + y));
    }
  }
  words('ov-never', 'אין גלישה עם סימן');
  // Into the last column 1, out of it 0: only 0 and 0 there, and the sum has 1.
  for (var x = 0; x < 16; x++) {
    for (var y = 0; y < 16; y++) {
      final into = (x & 7) + (y & 7) >> 3, out = x + y >> 4;
      final (a, b) = (_signed(_bits(x, 4)), _signed(_bits(y, 4)));
      expect(into != out, a + b > 7 || a + b < -8);
      if (into == 1 && out == 0) expect((a >= 0, b >= 0, x + y & 8), (true, true, 8));
      // What the drawings of the chapter compute with.
      final s = add(_bits(x, 4), _bits(y, 4));
      expect(int.parse(s.carry[0] + s.sum, radix: 2), x + y);
      expect((s.carry[0], s.carry[1]), ('$out', '$into'));
      final m = add(_bits(x, 4), _bits(y, 4), minus: true);
      expect((_bin(m.sum), m.carry[0]), (x - y & 15, x < y ? '1' : '0'));
      expect(_bin(add(_bits(x, 4), _bits(y, 4), invert: true).sum), x - y & 15);
      expect((signed(_bits(x, 4)), unsigned(_bits(x, 4))), (a, x));
    }
  }
  words('ov-carries', 'שני חיוביים נתנו תוצאה שלילית');
  _only('ov-extend', (o) => _signed(o) == _signed('1010'));
  final both = (over('1100+1011'), overSigned('1100+1011'));
  _only(
    'ov-false',
    (o) =>
        both ==
        const {
          'יש גלישה גם בלי סימן וגם עם סימן': (true, true),
          'יש גלישה רק בלי סימן': (true, false),
          'יש גלישה רק עם סימן': (false, true),
          'אין גלישה': (false, false),
        }[o],
  );

  // The tables: bits next to their value, and the two carries.
  for (final g in _blocks(9).whereType<Grid>().skip(1).take(1)) {
    for (final r in g.rows.skip(1)) {
      for (var i = 0; i < r.length; i += 2) {
        expect(_signed(r[i]), int.parse(_bare(r[i + 1])));
      }
    }
  }
  for (final r in _blocks(10).whereType<Grid>().last.rows.skip(1)) {
    final [a, b] = _bare(r[0]).split('+');
    final out = _bin(a) + _bin(b) >> 4, into = (_bin(a) & 7) + (_bin(b) & 7) >> 3;
    expect(r.skip(1), ['$out', '$into', '${out ^ into}']);
  }
  for (final r in _blocks(10).whereType<Grid>().first.rows.skip(1)) {
    final o = '\$${_bare(r[0]).split('=').first}\$';
    expect((r[1].contains('גלישה'), r[2].contains('גלישה')), (over(o), overSigned(o)));
  }
}

void chapterC() {
  final fa = Verilog('fullAdder fa(p, q, x, y, z);\nhalfAdder ha(h1, h0, x, y);');
  (int, int) full(int x, int y, int z) {
    fa
      ..['x'] = x
      ..['y'] = y
      ..['z'] = z;
    return (fa['p'], fa['q']);
  }

  for (var i = 0; i < 8; i++) {
    final (p, q) = full(i >> 2, i >> 1 & 1, i & 1);
    expect(2 * p + q, _pop(i));
    expect(2 * fa['h1'] + fa['h0'], _pop(i >> 1));
    // Two half adders and an or.
    final x = i >> 2, y = i >> 1 & 1, z = i & 1;
    expect(((x & y) | ((x ^ y) & z), x ^ y ^ z), (p, q));
    expect((x & y) & ((x ^ y) & z), 0);
  }
  final out = full(1, 0, 1);
  _only(
    'fa-row',
    (o) => '${_ints(o.replaceAll(RegExp('f_[01]'), ''))}' == '[${out.$1}, ${out.$2}]',
  );
  rows(
    'fa-carry',
    ['x', 'y', 'z'],
    [
      for (var i = 0; i < 8; i++)
        if (_pop(i) >= 2) i,
    ],
  );
  words('fa-two', 'or');
  final one = Verilog(code('fa-one'));
  _only(
    'fa-one',
    (o) => [
      for (final (a, b) in [(0, 0), (0, 1), (1, 0), (1, 1)])
        () {
          one
            ..['a'] = a
            ..['b'] = b;
          return one['p'] == (_gates[o.split(' ')[1]]!(a == 1, b == 1) ? 1 : 0);
        }(),
    ].every((x) => x),
  );
  for (final (x, y) in [(0, 0), (0, 1), (1, 0), (1, 1)]) {
    expect(full(x, y, 0), (fa['h1'], fa['h0']));
  }
  words('fa-half', 'חצי מחבר');
  expect(full(1, 1, 1), (1, 1));
  words('fa-false', 'f1 ו-f0 אף פעם לא שווים 1 יחד');
  final drawn = _blocks(11).whereType<Circuit>().last;
  for (var i = 0; i < 8; i++) {
    final v = settle(drawn, {
      for (final (k, n) in ['z', 'y', 'x'].indexed)
        if (i >> k & 1 == 1) n,
    });
    expect((v['f1']! ? 2 : 0) + (v['f0']! ? 1 : 0), _pop(i));
  }

  // 2 bits and 2 bits, x1 x0 y1 y0.
  int two(int row) => (row >> 2) + (row & 3);
  Set<int> on(int bit) => {
    for (var i = 0; i < 16; i++)
      if (two(i) >> bit & 1 == 1) i,
  };
  for (final m in _blocks(12).whereType<M>()) {
    final [bit, ...list] = _ints(m.tex.replaceAll('f_', ''));
    expect(list.toSet(), on(bit));
  }
  for (final (x, r) in _blocks(12).whereType<Grid>().first.rows.skip(1).indexed) {
    expect(r.skip(1), [for (var y = 0; y < 4; y++) _bits(x + y, 3)]);
  }
  _only('ab2-row', (o) => _bin(o) == two(14));
  rows('ab2-f0', ['x_1', 'x_0', 'y_1', 'y_0'], on(0));
  _only('ab2-count', (o) => int.parse(o) == on(2).length);
  _only('ab2-rows', (o) => int.parse(o) == 1 << 4 + 4);
  _only('ab2-out', (o) => int.parse(o) == (7 + 7).bitLength);
  _only('ab2-f1', (o) => on(1).contains(_bin(o)));

  // Into column 2 of 0110 and 0011.
  final into = (6 & 3) + (3 & 3) >> 2;
  _only('rc-chain', (o) => '${_ints(o)}' == '[${6 >> 2 & 1}, ${3 >> 2 & 1}, $into]');
  final forms = <String, int Function(int, int)>{
    'a-b-1': (a, b) => a - b - 1, 'a-b': (a, b) => a - b, 'a-b+1': (a, b) => a - b + 1, //
    'a+b': (a, b) => a + b, 'b-a': (a, b) => b - a, '-a-b': (a, b) => -a - b, //
    'a+b+1': (a, b) => a + b + 1,
  };
  void computes(String id, int Function(int a, int b) got) => _only(
    id,
    (o) => [
      for (var a = 0; a < 16; a++)
        for (var b = 0; b < 16; b++) forms[_bare(o)]!(a, b) & 15 == got(a, b) & 15,
    ].every((x) => x),
  );
  computes('rc-forgot', (a, b) => a + (~b & 15));
  final m = Verilog(code('rc-module'));
  computes('rc-module', (a, b) {
    m
      ..['a'] = a
      ..['b'] = b;
    return m['z'];
  });
  final codes = {
    for (final n in [11, 13, 14, 16])
      for (final c in _blocks(n).whereType<Code>())
        if (RegExp(r'module (\w+)').firstMatch(c.text) case final m?) m[1]!: c.text,
  };
  final add4 = Verilog(codes['add4']!);
  for (var i = 0; i < 256; i++) {
    add4
      ..['x'] = i & 15
      ..['y'] = i >> 4;
    expect(add4['cOut'] * 16 + add4['s'], (i & 15) + (i >> 4));
  }
  expect('${codes['add4']}'.contains('fullAdder f0') && codes['add4']!.contains('i < 4'), isTrue);
  words('rc-size', '32 מחברים ו-33 ביטים');
  final negate = Verilog(codes['Negate']!);
  for (var s = 0; s < 256; s++) {
    negate['s'] = s;
    expect(negate['b'], -s & 255);
  }
  words('rc-half', 'כי בכל עמודה מחברים רק את הביט ההפוך ואת הנשא');
  _only('rc-sel', (o) => _bin(o) == (5 - 7 & 15) && _signed(o) == 5 - 7);

  final sqr = Verilog(codes['SqrN']!);
  final table = _blocks(14).whereType<Grid>().first.rows.skip(1).toList();
  final printed = {
    for (final s in _blocks(14).whereType<Steps>().single.steps)
      if (s.tex case final t?) t.split('=').first: t.split('=').last,
  };
  for (var x = 0; x < 8; x++) {
    sqr['x'] = x;
    expect(sqr['y'], x * x);
    expect(table[x], [_bits(x, 3), '${x * x}', '\$${_bits(x * x, 6).split('').join(r'\ ')}\$']);
    final v = {
      for (final (k, n) in ['x_0', 'x_1', 'x_2'].indexed) n: x >> k & 1 == 1,
    };
    printed.forEach((y, tex) {
      expect(boolTex(tex, v), x * x >> int.parse(y.substring(2)) & 1 == 1, reason: '$y $x');
    });
  }
  final mul = Verilog(codes['Mul']!);
  final swapped = Verilog(
    codes['Mul']!.replaceAll('y[0]', 'y[2]').replaceAll('y[1]', 'y[0]').replaceAll('y[2]', 'y[1]'),
  );
  for (var x = 0; x < 8; x++) {
    for (var y = 0; y < 4; y++) {
      mul
        ..['x'] = x
        ..['y'] = y;
      expect(mul['p'], x * y);
    }
  }
  swapped
    ..['x'] = 5
    ..['y'] = 1;
  _only('sq-swap', (o) => int.parse(o) == swapped['p']);
  _only('sq-bits', (o) => int.parse(o) == (15 * 15).bitLength);
  expect(
    [
      for (var i = 0; i < 3; i++) [for (var x = 0; x < 99; x++) x * x >> i & 1].contains(1),
    ],
    [true, false, true],
  );
  _only('sq-zero', (o) => _bare(o) == 'y_1');
  rows(
    'sq-y4',
    ['x_2', 'x_1', 'x_0'],
    [
      for (var x = 0; x < 8; x++)
        if (x * x & 16 != 0) x,
    ],
  );
  _only('sq-shift', (o) {
    int part(String s) => s.contains('שלושה')
        ? 8
        : s.contains('שני')
        ? 4
        : s.contains('אחד')
        ? 2
        : 1;
    return o.split(', ועוד').map(part).fold(0, _add) == 6;
  });
  _only('sq-signed', (o) => _bin(o) == _of3(5) * _of3(5));
  for (final r in _blocks(14).whereType<Grid>().last.rows.skip(1)) {
    final x = _of3(_bin(r[0]));
    expect([int.parse(_bare(r[1])), int.parse(r[2]), _signed(r[3])], [x, x * x, x * x]);
  }

  // Exam 2026 א, question 5: the four modules, typed again from the scan.
  int fact(int n) => n < 2 ? 1 : n * fact(n - 1);
  const head = '''
module Fact(output [4:0] y, input [2:0] x);
  wire [2:0] nx;
  for (genvar i = 0; i < 3; i++)
    notGate n(nx[i], x[i]);
  xorGate xr1(t1, x[1], x[2]);
  xorGate xr2(t2, x[1], x[0]);
  andGate a2(t3, x[1], nx[2]);
  orGate o1(y[1], t3, t4);
  andGate a5(t5, nx[2], nx[1]);
  and3Gate a6(t6, x[2], x[1], x[0]);
  orGate o2(y[0], t5, t6);
''';
  const y2 = 'andGate a1(y[2], x[0], t1);', t4 = 'andGate a3(t4, x[2], t2);';
  const y4 = 'and3Gate a0(y[4], nx[0], nx[1], x[2]);\nassign y[3] = y[4];';
  final four = {
    'a': '$y2 $t4 and3Gate a0(y[3], nx[0], nx[1], x[2]);\nand3Gate a7(y[4], nx[0], x[1], x[2]);',
    'b': '$y2 $t4 $y4',
    'c': 'andGate a1(y[2], x[0], t2); $t4 $y4',
    'd':
        '$y2 andGate a3(t4, nx[2], t2); and3Gate a0(y[3], nx[0], nx[1], x[2]);\nand3Gate a7(y[4], nx[0], nx[1], x[2]);',
  };
  final right = <String>[];
  final shows = {
    for (final r in _blocks(15).whereType<Grid>().last.rows.skip(1)) r[0]: _ints(r[2]),
  };
  for (final MapEntry(key: name, value: body) in four.entries) {
    final v = Verilog('$head$body\nendmodule');
    final bad = [
      for (var x = 0; x < 8; x++)
        if ((v..['x'] = x)['y'] != fact(_of3(x).abs())) x,
    ];
    if (bad.isEmpty) {
      right.add(name);
      continue;
    }
    // The input on the card shows it, with the wrong and the right value.
    final [input, wrong, want] = shows[name]!;
    final x = int.parse('$input'.padLeft(3, '0'), radix: 2);
    expect(bad, contains(x));
    expect([(v..['x'] = x)['y'], fact(_of3(x).abs())], [wrong, want], reason: name);
  }
  expect(right, ['b']);
  final facts = _blocks(15).whereType<Grid>().first.rows.skip(1).toList();
  final formulas = _blocks(15).whereType<Steps>().first.steps.map((s) => s.tex!);
  for (var x = 0; x < 8; x++) {
    final want = fact(_of3(x).abs());
    expect(
      [_bin(facts[x][0]), int.parse(_bare(facts[x][1])), int.parse(facts[x][2])],
      [x, _of3(x), want],
    );
    expect(facts[x][3].replaceAll(RegExp(r'[^01]'), ''), _bits(want, 5));
    final v = {
      for (final (k, n) in ['x_0', 'x_1', 'x_2'].indexed) n: x >> k & 1 == 1,
    };
    for (final f in formulas) {
      final sides = f.split('=');
      for (final y in sides.where((s) => s.startsWith('y_'))) {
        expect(boolTex(sides.last, v), want >> int.parse(y.substring(2)) & 1 == 1, reason: '$y $x');
      }
    }
  }
  _only('ab-min', (o) => _bin(o) == fact(4));
  _only('ab-pair', (o) => fact(_of3(_bin(o)).abs()) == fact(3));
  rows(
    'ab-abs',
    ['x_2', 'x_1', 'x_0'],
    [
      for (var x = 0; x < 8; x++)
        if (_of3(x).abs() & 2 != 0) x,
    ],
  );
  final first = ones(r'x_0(x_2\oplus x_1)', ['x_2', 'x_1', 'x_0']);
  final second = ones(r'x_0(x_1\oplus x_0)', ['x_2', 'x_1', 'x_0']);
  _only('ab-split', (o) => first.contains(_bin(o)) != second.contains(_bin(o)));
  final tri = code('ab-tri').split(RegExp(r'// [ABC]\n')).skip(1).toList();
  final good = [
    for (final (i, body) in tri.indexed)
      if ([
        for (var x = 0; x < 8; x++)
          () {
            final v = Verilog(
              'module Tri(output y1, input [2:0] x);\nnotGate n0(nx0, x[0]);\n$body\nendmodule',
            )..['x'] = x;
            final n = _of3(x).abs();
            return v['y1'] == (n * (n + 1) ~/ 2 >> 1 & 1);
          }(),
      ].every((x) => x))
        'ABC'[i],
  ];
  _only(
    'ab-tri',
    (o) => {for (final m in RegExp('[ABC]').allMatches(o)) m[0]!}.join() == good.join(),
  );
  expect([
    for (var x = 0; x < 8; x++) (fact(_of3(x).abs()) >> 3 & 1, fact(_of3(x).abs()) >> 4 & 1),
  ], everyElement(anyOf((0, 0), (1, 1))));
  words('ab-equal', 'כי שניהם 1 רק עבור הקלט 100');

  final count = _blocks(16).whereType<Code>().first.text;
  int counted(int x) {
    final v = Verilog(
      'module T(output R2, output R1, output R0, input [6:0] x);\n$count\nendmodule',
    )..['x'] = x;
    return v.number(['R2', 'R1', 'R0']);
  }

  for (var x = 0; x < 128; x++) {
    expect(counted(x), _pop(x));
    final zeros = counted(~x & 127);
    expect((zeros >> 2 == 1, counted(x) >> 2 == 0), (zeros > _pop(x), zeros > _pop(x)));
  }
  _only('cn-run', (o) => _bin(o) == counted(_bin('1110110')));
  words('cn-weight', 'כי לשלושתם אותו משקל, 2');
  _only(
    'cn-majority',
    (o) => [
      for (var x = 0; x < 128; x++)
        () {
          final r = counted(x);
          final got = switch (o) {
            'R2' => r >> 2 == 1,
            'not R2' => r >> 2 == 0,
            'R0' => r.isOdd,
            _ => r >> 1 == 3,
          };
          return got == (_pop(x) > 7 - _pop(x));
        }(),
    ].every((x) => x),
  );
  _only('cn-inc', (o) => _bin(o) == _signed('1101') + 8);
  for (var x = 0; x < 16; x++) {
    expect(_signed(_bits(x, 4)) + 8, x ^ 8);
    expect(_signed(_bits(x ^ 8, 4)), x - 8);
  }
  for (final (i, mask) in [8, 15, 12, 2].indexed) {
    final r = _blocks(16).whereType<Grid>().last.rows[i + 1];
    final got = _bits(11 ^ mask, 4);
    expect(r[1], '\$$got\$, כלומר ${_bin(got)}');
    expect(r[2], mask == 8 ? 'כן' : 'לא');
  }
  words('cn-back', 'אותו מעגל: הופכים רק את הביט השמאלי');
  words('cn-false', 'כדי לספור אחדות ב-7 ביטים צריך לפחות 7 מחברים מלאים');
}

/// Every truth table in the lessons: each column with a formula over it, row
/// by row, and every product or sum named m or M in the row it belongs to.
void truthTables() {
  var seen = 0;
  final grids = [
    for (final l in lessons)
      for (final c in l.cards)
        for (final g in c.blocks.whereType<Grid>()) (l.n, g),
    for (final t in terms)
      for (final g in [t.example, ...t.full].whereType<Grid>()) (t.lesson, g),
  ];
  for (final (n, g) in grids) {
    final heads = g.rows.first;
    final inputs = [
      for (final h in heads)
        if (const {'x', 'y', 'z', 'a', 'b'}.contains(h)) h,
    ];
    if (inputs.length < 2 || heads[0] != inputs[0]) continue;
    expect(g.rows, hasLength(1 + (1 << inputs.length)), reason: '$n: $heads');
    for (final (i, v) in assignments(inputs).indexed) {
      final row = g.rows[i + 1];
      for (final (j, h) in heads.indexed) {
        final cell = row[j];
        if (inputs.contains(h)) {
          expect(cell, v[h]! ? '1' : '0', reason: '$n: $heads row $i');
        } else if (cell.contains(RegExp(r'[mM]_\d='))) {
          final [name, tex] = _bare(cell).split('=');
          expect(name.substring(2), '$i');
          final on = ones(tex, inputs);
          expect(on, name[0] == 'm' ? {i} : ({0, 1, 2, 3}..remove(i)), reason: cell);
        } else if (h.startsWith(r'$') && !h.contains('M_')) {
          expect(cell, boolTex(_bare(h), v) ? '1' : '0', reason: '$n: $h row $i');
          seen++;
        }
      }
    }
  }
  expect(seen, greaterThan(40));
}
