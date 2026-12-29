part of 'answers_test.dart';

// Chapter ט: every option is run, or worked out from what the words claim.

/// The code between backticks.
List<String> _codes(String o) => [for (final m in RegExp('`([^`]+)`').allMatches(o)) m[1]!];
String _one(String o) => _codes(o).single;
int _int(String o) => int.parse(_bare(o).replaceAll('`', ''));

Cpu _run(String text, {Map<String, int> regs = const {}, Map<int, (int, int)> mem = const {}}) =>
    Cpu(text, regs: regs, mem: mem)..run(2000);

/// An option that isn't an instruction at all is a wrong one.
bool _works(bool Function() check) {
  try {
    return check();
  } on FormatException {
    return false;
  } on StateError {
    return false;
  }
}

/// "`x5` = 3, `x6` = 4" said of the end of a program.
bool _claims(String o, Cpu c) {
  final all = RegExp(r'(x\d+)(?: הוא| =) \$?(-?\d+)').allMatches(o.replaceAll('`', ''));
  expect(all, isNotEmpty, reason: o);
  return all.every((m) => c[m[1]!] == int.parse(m[2]!));
}

/// A little C: one assignment over longs and arrays of longs, with the
/// precedence of C.
void _c(String line, Map<String, int> vars, Map<String, List<int>> arrays) {
  final tokens = [
    for (final m in RegExp(r'\w+|[-+*&^()\[\]=]').allMatches(line.replaceAll(';', ''))) m[0]!,
  ];
  var at = 0;
  String? peek() => at < tokens.length ? tokens[at] : null;
  bool take(String t) => peek() == t && ++at > 0;
  late int Function(int level) binary;
  int atom() {
    final t = tokens[at++];
    if (t == '(') {
      final v = binary(0);
      expect(take(')'), isTrue, reason: line);
      return v;
    }
    if (arrays[t] case final a?) {
      expect(take('['), isTrue, reason: line);
      final i = binary(0);
      expect(take(']'), isTrue, reason: line);
      return a[i];
    }
    return int.tryParse(t) ?? vars[t]!;
  }

  const levels = [
    ['^'],
    ['&'],
    ['+', '-'],
    ['*'],
  ];
  binary = (level) {
    if (level == levels.length) return atom();
    var v = binary(level + 1);
    while (levels[level].contains(peek())) {
      final op = tokens[at++];
      final w = binary(level + 1);
      v = switch (op) {
        '^' => v ^ w,
        '&' => v & w,
        '+' => v + w,
        '-' => v - w,
        _ => v * w,
      };
    }
    return v;
  };

  final name = tokens[at++];
  int? index;
  if (take('[')) {
    index = binary(0);
    at++;
  }
  expect(take('='), isTrue, reason: line);
  final value = binary(0);
  expect(at, tokens.length, reason: line);
  index == null ? vars[name] = value : arrays[name]![index] = value;
}

/// Whether the program ends like the line of C, from many beginnings. [vars]
/// and [arrays] say which register holds which; a variable that is only read
/// may be lost.
bool _same(
  String line,
  String asm, {
  Map<String, String> vars = const {},
  Map<String, String> arrays = const {},
  int size = 40,
}) => _works(() {
  final random = Random(7);
  for (var round = 0; round < 12; round++) {
    final values = {for (final v in vars.keys) v: random.nextInt(9) + 9};
    if (values.containsKey('j')) values['j'] = random.nextInt(9);
    final lists = {
      for (final a in arrays.keys) a: List.generate(size, (_) => random.nextInt(9999) - 5000),
    };
    final bases = {for (final (i, a) in arrays.keys.indexed) a: 100000 * (i + 1)};
    final c = _run(
      asm,
      regs: {
        for (final v in vars.keys) vars[v]!: values[v]!,
        for (final a in arrays.keys) arrays[a]!: bases[a]!,
      },
      mem: {
        for (final a in arrays.keys)
          for (final (i, n) in lists[a]!.indexed) bases[a]! + 8 * i: (8, n),
      },
    );
    _c(line, values, lists);
    final written = RegExp(r'^\w+').firstMatch(line)![0]!;
    if (vars.containsKey(written) && c[vars[written]!] != values[written]) return false;
    for (final a in arrays.keys) {
      for (var i = 0; i < size; i++) {
        if (c.load(bases[a]! + 8 * i, 8) != lists[a]![i]) return false;
      }
    }
  }
  return true;
});

const _some = [-9, -2, -1, 0, 1, 2, 3, 7, 8, 14, 15, 16, 200, 0x12345678];
Iterable<(int, int)> get _pairs sync* {
  for (final a in _some) {
    for (final b in _some) {
      yield (a, b);
    }
  }
}

void chapterI() {
  // 50
  _only('as-dest', (o) => _claims(o, _run('sub x9, x5, x6', regs: {'x5': 3, 'x6': 10})));
  final six = {for (final (i, v) in 'fghijk'.split('').indexed) v: 'x${19 + i}'};
  _only('as-trans', (o) => _same(_one(o), code('as-trans'), vars: six));
  _only(
    'as-line',
    (o) => _same(
      'f = (g + 10) + (h - 5)',
      code('as-line').replaceFirst('?', _one(o)),
      vars: {'f': 'x19', 'g': 'x20', 'h': 'x21'},
    ),
  );
  final copied = _run('add x7, x0, x6', regs: {'x6': 5, 'x7': 9});
  expect((copied['x6'], copied['x7']), (5, 5));
  words('as-zero', 'מעתיקה את `x6` ל-`x7`');
  _only(
    'as-pseudo',
    (o) => _pairs.every((p) {
      final c = _run(_one(o), regs: {'x6': p.$1, 'x7': p.$2});
      return c['x5'] == (p.$1 > p.$2 ? 1 : 0) && c['x6'] == p.$1;
    }),
  );
  _only('as-swap', (o) => _claims(o, _run(code('as-swap'), regs: {'x5': 4, 'x6': 3})));
  expect(_run('addi x0, x0, 5')['x0'], 0);
  words('as-false', 'אחרי `addi x0, x0, 5` יש ב-`x0` 5');

  // 51
  bool fits(int n) => _works(() => _run('addi x5, x0, $n')['x5'] == n);
  _only('im-range', (o) => fits(_int(o)) && !fits(_int(o) + 1));
  _only('im-lui', (o) => _run('lui x5, 0x3')['x5'] == _int(o));
  _only('im-fix', (o) => fits(0x12345ABC - _int(o) * 4096));
  _only(
    'im-low',
    (o) => _works(() => _run('lui x5, 0x12346\naddi x5, x5, ${_int(o)}')['x5'] == 0x12345ABC),
  );
  _only(
    'im-sub',
    (o) => _works(() => _some.every((v) => _run(_one(o), regs: {'x7': v})['x7'] == v - 1)),
  );
  _only('im-trace', (o) => _run(code('im-trace'))['x5'] == _int(o));
  _only('im-one', (o) => !fits(_int(o)));

  // 52
  _only('lo-mask', (o) => _some.every((v) => _run(_one(o), regs: {'x5': v})['x5'] == v % 16));
  _only('lo-not', (o) => _some.every((v) => _run(_one(o), regs: {'x5': v})['x6'] == ~v));
  _only('lo-shift', (o) => _claims(o, _run('slli x11, x19, 4', regs: {'x19': 916})));
  _only('lo-mul', (o) {
    final by = int.parse(_bare(o).replaceFirst('x', ''));
    return _some.every((v) => _run(code('lo-mul'), regs: {'x5': v})['x6'] == by * v);
  });
  _only('lo-field', (o) {
    final [high, low] = _ints(o);
    return _some.every(
      (v) =>
          _run(code('lo-field'), regs: {'x5': v * 77777})['x6'] ==
          (v * 77777 >> low) % (1 << high - low + 1),
    );
  });
  _only('lo-sra', (o) => _run('srai x6, x5, 2', regs: {'x5': -20})['x6'] == _int(o));
  for (final v in _some) {
    expect(_run('andi x6, x5, 1', regs: {'x5': v})['x6'], v.isOdd ? 1 : 0);
  }
  words('lo-odd', '1 אם `x5` אי-זוגי, ואחרת 0');

  // 53
  final longs = {for (var i = 0; i < 40; i++) 1000 + 8 * i: (8, 100 + i * i)};
  _only('me-off', (o) => _run(_one(o), regs: {'x20': 1000}, mem: longs)['x5'] == 149);
  _only('me-code', (o) => _same(_one(o), code('me-code'), arrays: {'arr': 'x20'}));
  final stored = _run('sd x5, 16(x10)', regs: {'x5': 77, 'x10': 1000});
  expect((stored.load(1016, 8), stored['x5'], stored['x10']), (77, 77, 1000));
  words('me-dir', 'כותבת את `x5` לזיכרון, בכתובת `x10 + 16`');
  _only(
    'me-trace',
    (o) =>
        _run(
          code('me-trace'),
          regs: {'x10': 2000},
          mem: {2000: (8, 5), 2008: (8, 7), 2016: (8, 11)},
        )['x5'] ==
        _int(o),
  );
  _only('me-range', (o) => fits(8 * _int(o)) && !fits(8 * (_int(o) + 1)));
  expect(() => Cpu('add x5, x5, 0(x6)'), throwsFormatException);
  expect(_run('ld x5, -8(x6)', regs: {'x6': 1016}, mem: longs)['x5'], 101);
  words('me-false', '`add` יכולה לקבל כתובת בזיכרון במקום אוגר');

  // 54
  final word = _run('sw x5, 100(x0)', regs: {'x5': 0x12345678});
  _only('by-order', (o) => word.load(101, 1, signed: false) == _int(o));
  _only(
    'by-lb',
    (o) => _run('lb x5, 0(x10)', regs: {'x10': 1000}, mem: {1000: (1, 0x80)})['x5'] == _int(o),
  );
  final ints = {for (var i = 0; i < 20; i++) 1000 + 4 * i: (4, 100 + i * i)};
  _only('by-int', (o) => _run(_one(o), regs: {'x10': 1000}, mem: ints)['x5'] == 136);
  _only(
    'by-read',
    (o) => _run(code('by-read'), regs: {'x5': 0x0A0B0C0D, 'x10': 1000})['x6'] == _int(_one(o)),
  );
  final ones = {for (var i = 0; i < 8; i++) 1000 + i: (1, 255)};
  final byte = _run('sb x5, 0(x10)', regs: {'x5': 0x1234, 'x10': 1000}, mem: ones);
  final changed = [
    for (var i = 0; i < 8; i++)
      if (byte.memory[1000 + i] != 255) byte.memory[1000 + i],
  ];
  _only(
    'by-sb',
    (o) => changed.length == (o.contains('שני') ? 2 : 1) && changed.first == _int(_one(o)),
  );
  expect(() => Cpu('sbu x5, 0(x10)'), throwsFormatException);
  words('by-u', 'כי בשמירה לא ממלאים ביטים נוספים');

  // 55
  _only('ar-c', (o) => _same(_one(o), code('ar-c'), vars: {'i': 'x5'}, arrays: {'A': 'x10'}));
  const both = {'i': 'x5', 'j': 'x6'};
  const two = {'a': 'x10', 'b': 'x11'};
  _only('ar-sum', (o) => _same(_one(o), code('ar-sum'), vars: both, arrays: two));
  _only(
    'ar-miss',
    (o) => _same(
      'A[i] = 0',
      code('ar-miss').replaceFirst('?', _one(o)),
      vars: {'i': 'x6'},
      arrays: {'A': 'x10'},
    ),
  );
  _only(
    'ar-int',
    (o) => [
      0,
      1,
      5,
      9,
    ].every((i) => _run(_codes(o).join('\n'), regs: {'x6': i, 'x10': 1000})['x7'] == 1000 + 4 * i),
  );
  _only('ar-bug', (o) {
    final at = int.parse(RegExp(r'\d{4}').firstMatch(o)![0]!);
    return at == 1000 + 2 && _one(o) == 'A[${(at - 1000) ~/ 8}]';
  });
  final minus = _asm(55, 'sub  x30, x30, x31');
  expect('ld '.allMatches(minus).length, 2);
  expect('sd '.allMatches(minus).length, 1);
  words('ar-count', 'שתי טעינות ושמירה אחת');

  // 56
  bool jumps(String branch, int a, int b) =>
      _run('$branch\nli x7, 1\n${branch.split(' ').last}:', regs: {'x5': a, 'x6': b})['x7'] == 0;
  _only('if-inv', (o) => _pairs.every((p) => jumps(_one(o), p.$1, p.$2) == !(p.$1 < p.$2)));
  for (final (a, b) in _pairs) {
    expect(_run(code('if-c'), regs: {'x5': a, 'x6': b})['x5'], max(a, b));
    expect(_run(code('if-forgot'), regs: {'x18': a, 'x19': b, 'x20': 9})['x20'], 0);
  }
  words('if-c', 'את הגדול מבין `x5` ו-`x6`');
  words('if-forgot', 'תמיד 0');
  _only('if-off', (o) {
    final c = _run(
      code('if-off').replaceFirst('x6, else', 'x6, $o'),
      regs: {'x5': 1, 'x6': 2, 'x8': 50, 'x9': 20},
    );
    return c['x7'] == 30;
  });
  _only('if-pseudo', (o) => _pairs.every((p) => jumps(_one(o), p.$1, p.$2) == (p.$1 > p.$2)));
  _only('if-unsigned', (o) => jumps(_one(o), -1, 1));
  _only('if-trace', (o) => _run(code('if-trace'), regs: {'x5': 3, 'x6': 8})['x7'] == _int(o));

  // 57
  _only('lp-exit', (o) {
    int rounds(int n) => _run(
      '''
      li x5, 0
loop: ${_one(o)}
      addi x7, x7, 1
      addi x5, x5, 1
      j loop
done:''',
      regs: {'x18': n},
    )['x7'];
    return _works(() => [0, 1, 3, 6].every((n) => rounds(n) == n));
  });
  _only('lp-trace', (o) => _run(code('lp-trace'), regs: {'x18': 5})['x6'] == _int(o));
  expect(() => _run(code('lp-label'), regs: {'x18': 5}), throwsStateError);
  words('lp-label', 'הלולאה לא נגמרת');
  final counting = Cpu(code('lp-count'), regs: {'x5': 3});
  var ran = 0;
  for (; !counting.done; ran++) {
    counting.step();
  }
  _only('lp-count', (o) => ran == _int(o));
  _only('lp-ptr', (o) => _run(_one(o), regs: {'x30': 1000}, mem: longs)['x30'] == 1008);
  _only(
    'lp-sum',
    (o) =>
        _run(
          code('lp-sum'),
          regs: {'x10': 1000, 'x11': 3},
          mem: {1000: (8, 4), 1008: (8, 6), 1016: (8, 1), 1024: (8, 5)},
        )['x6'] ==
        _int(o),
  );
}

/// The program of a lesson with this line in it.
String _asm(int lesson, String line) => [
  for (final b in _blocks(lesson))
    if (b case Asm(:final text) || Code(lang: Lang.asm, :final text) when text.contains(line)) text,
].first;

void programsI() {
  void same(
    String c,
    String asm, {
    Map<String, String> vars = const {},
    Map<String, String> arrays = const {},
    int size = 40,
  }) => expect(
    _same(c, asm, vars: vars, arrays: arrays, size: size),
    isTrue,
    reason: c,
  );

  /// The names a card gives its registers.
  Map<String, String> held(int lesson, String line) => {
    for (final b in _blocks(lesson))
      if (b case Asm(:final text, :final regs) when text.contains(line))
        for (final (r, holds, _) in regs)
          if (RegExp(r'^[a-z]$').hasMatch(holds)) holds: r,
  };

  same('f = (g + h) - (i + j)', _asm(50, 'sub x20'), vars: held(50, 'sub x20'));
  same('f = g + (h - 5)', _asm(50, 'addi x30'), vars: {'f': 'x5', 'g': 'x6', 'h': 'x7'});
  same('f = ((g ^ h) & i) + j', _asm(52, 'xor x5'), vars: held(52, 'xor x5'));

  const h = {'h': 'x21'};
  same('A[12] = h + A[8]', _asm(53, '96(x20)'), vars: h, arrays: {'A': 'x20'});
  same('A[1200] = h + A[800]', _asm(53, 'li  x31'), vars: h, arrays: {'A': 'x20'}, size: 1300);
  same('arr[5] = ((arr[3] & arr[2]) + 12) + arr[1]', _asm(53, '40(x20)'), arrays: {'arr': 'x20'});

  same(
    'A[j] = h + A[i]',
    _asm(55, 'slli x31, x23, 3'),
    vars: {'h': 'x21', 'i': 'x22', 'j': 'x23'},
    arrays: {'A': 'x20'},
  );
  const both = {'i': 'x5', 'j': 'x6'};
  const two = {'a': 'x10', 'b': 'x11'};
  same('b[8] = a[i-j]', _asm(55, 'sub  x30, x5, x6'), vars: both, arrays: two);
  same('b[8] = a[i] - a[j]', _asm(55, 'sub  x30, x30, x31'), vars: both, arrays: two);
  same('b[g] = a[f] + a[f+1]', _asm(55, 'addi x12'), vars: {'f': 'x5', 'g': 'x6'}, arrays: two);

  // Constants: the pieces add up to the number the card names.
  expect(_run(_asm(51, '0x0FFFF\n'))['x5'], 0x0FFFF0FF);
  expect(_run(_asm(51, '-1793'))['x5'], 0x0FFFF8FF);
  expect(_run('lui x5, 0x90000')['x5'], isNegative);

  // A field by a mask and by two shifts.
  for (final v in [2739, -1, 0x123456789]) {
    final want = v >> 4 & 15;
    expect(_run(_asm(52, 'andi x6, x6, 15'), regs: {'x5': v})['x6'], want);
    expect(_run(_asm(52, 'slli x6, x5, 56'), regs: {'x5': v})['x6'], want);
  }

  // Conditions, for every pair.
  final versions = [_asm(56, 'same: add'), _asm(56, 'diff: sub')];
  for (final (a, b) in _pairs) {
    expect(_run(_asm(56, 'j   done\nelse'), regs: {'x18': a, 'x19': b})['x20'], a == b ? 1 : 0);
    expect(_run(_asm(56, 'sub x18, x0, x18'), regs: {'x18': a})['x18'], a.abs());
    final regs = {'x21': 50, 'x22': 8, 'x23': a, 'x24': b};
    for (final v in versions) {
      expect(_run(v, regs: regs)['x20'], a == b ? 58 : 42);
    }
    expect(_run(_asm(56, 'beq  x0, x0, 8'), regs: regs)['x20'], a == b ? 60 : 42);
    expect(_run(_asm(56, 'bgeu'), regs: {'x20': a, 'x11': 10})['x5'], 0 <= a && a < 10 ? 1 : 0);
  }

  // Loops.
  for (var n = -1; n < 12; n++) {
    expect(_run(_asm(57, 'ble  x18'), regs: {'x18': n})['x18'], min(n, 0));
    expect(
      _run(_asm(57, 'addi x5, x5, 2'), regs: {'x18': n})['x6'],
      [for (var i = 0; i < n; i += 2) i].fold(0, (a, b) => a + b),
    );
    if (n < 0) continue;
    var (a, b) = (0, 1);
    for (var i = 0; i < n; i++) {
      (a, b) = (b, a + b);
    }
    expect(_run(_asm(57, 'mv   x10, x5'), regs: {'x10': n})['x10'], a);
    // save[i] == k for the first n, and the two loops stop at the same place.
    final save = {for (var i = 0; i < 12; i++) 1000 + 8 * i: (8, i < n ? 7 : 3)};
    final rounds = <int>[];
    for (final line in ['bne  x30, x22', 'bne  x31, x22']) {
      final c = Cpu(_asm(57, line), regs: {'x22': 7, 'x25': 1000}, mem: save);
      var steps = 0;
      for (; !c.done; steps++) {
        c.step();
      }
      expect(c['x20'], n);
      rounds.add(steps);
    }
    // 6 and 5 instructions a round, as the table says.
    expect(rounds, [6 * n + 4, 2 + 5 * n + 2]);
  }
}
