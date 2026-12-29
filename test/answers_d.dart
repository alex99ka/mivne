part of 'answers_test.dart';

// Chapters ד and ה: the code on the cards and in the questions runs, and what
// it gives is compared with plain arithmetic.

/// The modules printed on the cards of a lesson.
Map<String, String> _printed(int lesson) => {
  for (final c in _blocks(lesson).whereType<Code>())
    for (final m in RegExp(r'module (\w+)[\s\S]*?endmodule').allMatches(c.text)) m[1]!: m[0]!,
};

/// What the expression [e] is, in bits as wide as [width], when [wires] are so.
String _expression(String e, int width, [Map<String, (int, int)> wires = const {}]) {
  final v = Verilog(
    '${[for (final w in wires.entries) 'wire [${w.value.$1 - 1}:0] ${w.key};'].join()}'
    'wire [${width - 1}:0] y; assign y = $e;',
  );
  wires.forEach((name, w) => v[name] = w.$2);
  return _bits(v['y'], width);
}

/// The truth of one output of [v] over every value of [names], as a number
/// whose bit i is row i, the first name the highest.
int _table(Verilog v, String out, List<String> names) {
  var t = 0;
  for (var i = 0; i < 1 << names.length; i++) {
    for (final (k, n) in names.reversed.indexed) {
      v[n] = i >> k & 1;
    }
    t |= (v[out] & 1) << i;
  }
  return t;
}

int _formula(String tex, List<String> names) => ones(tex, names).fold(0, (t, i) => t | 1 << i);

void chapterD() {
  // 17
  final f = _printed(17);
  final frame = f['F']!;
  int gate(String line) => _table(Verilog('wire a, b, f; $line'), 'f', ['a', 'b']);
  _only('md-order', (o) {
    final line = _codes(o).single;
    return line.startsWith('orGate g(') && gate(line) == 14;
  });
  final lines = frame.split('\n');
  final turned = [...lines.take(3), lines[4], lines[3], ...lines.skip(5)].join('\n');
  expect(turned, isNot(frame));
  expect(
    _table(Verilog(turned), 'f', ['x', 'y', 'z']),
    _table(Verilog(frame), 'f', ['x', 'y', 'z']),
  );
  words('md-swap', 'כלום, זה אותו מעגל');
  final h = _table(Verilog(code('md-read')), 'f', ['x', 'y', 'z']);
  _only('md-read', (o) => _formula(_bare(o), ['x', 'y', 'z']) == h);
  final nand = _table(Verilog('wire a, f; nandGate g(f, a, a);'), 'f', ['a']);
  _only('md-nand', (o) => _formula(_bare(o), ['a']) == nand);
  final inside = Verilog(
    "$frame\nmodule Top(output p, input a, input b); F f(p, 1'b1, a, b); endmodule",
    top: 'Top',
  );
  final got = _table(inside, 'p', ['a', 'b']);
  _only('md-inside', (o) => _formula(_bare(o), ['a', 'b']) == got);
  final two = Verilog('$frame\n${f['Two']}', top: 'Two');
  expect(_table(two, 'p', ['a', 'b', 'c']), _formula('ab+c', ['a', 'b', 'c']));
  expect(_table(two, 'q', ['a', 'b', 'c']), _formula('bc+a', ['a', 'b', 'c']));
  words('md-z', 'Z, אף אחד לא קובע אותו');
  _only('md-copies', (o) => int.parse(o) == 4 * 5 + 1);

  // 18: what the loops of the lesson print, line by line.
  final out = <String>[];
  var x = 0, y = 0, z = 0;
  for (var i = 0; i < 2; i++) {
    for (var j = 0; j < 2; j++) {
      for (var k = 0; k < 2; k++) {
        out.add('$x$y$z${x & y & z}');
        z ^= 1;
      }
      y ^= 1;
    }
    x ^= 1;
  }
  for (final (i, w) in _blocks(18).whereType<Waves>().single.rows.indexed) {
    expect(w.bits, [for (final line in out) line[i]].join(), reason: w.name);
  }
  words('tb-logic', '`logic x;`');
  _only('tb-count', (o) => int.parse(o) == 2 * 2 * 2 * 2);
  _only('tb-sixth', (o) => o == out[5]);
  _only('tb-time', (o) => int.parse(o.split(' ').first) == out.length * 20);
  words('tb-lib', 'lib/decoder.v');
  words('tb-vcd', 'כשמריצים `vvp`');
  words('tb-wait', 'מדפיסים לפני שהמעגל הספיק להגיב');

  // 19
  final mod3 = Verilog(_printed(19)['mod3']!);
  final rows3 = _blocks(19).whereType<Grid>().single.rows.skip(1).toList();
  for (var n = 0; n < 16; n++) {
    for (var b = 0; b < 4; b++) {
      mod3['n$b'] = n >> b & 1;
    }
    expect(mod3.number(['f1', 'f0']), n % 3);
    expect(_ints(rows3[n % 3][2]), contains(n));
    expect(rows3[n % 3][1], _bits(n % 3, 2));
  }
  for (final m in _blocks(19).whereType<M>().take(2)) {
    final [bit, ...list] = _ints(m.tex.replaceAll('f_', ''));
    expect(list, [
      for (var n = 0; n < 16; n++)
        if (n % 3 >> bit & 1 == 1) n,
    ]);
  }
  int minterms(String of) {
    final v = Verilog(of);
    var t = 0;
    for (var n = 0; n < 16; n++) {
      for (var m = 0; m < 21; m++) {
        v['m$m'] = m == n ? 1 : 0;
      }
      t |= (v['f'] & 1) << n;
    }
    return t;
  }

  final split = _blocks(19).whereType<Code>().elementAt(1).text.replaceAll('f2', 'f');
  var carries = 0;
  for (var i = 0; i < 16; i++) {
    if ((i >> 2) + (i & 3) >= 4) carries |= 1 << i;
  }
  expect(minterms('wire f; $split'), carries);
  // The slide's first minterm of f0 has an even sum, the right one an odd one.
  final slide = _blocks(19)
      .whereType<P>()
      .firstWhere((p) => p.text.contains('המינטרם הראשון'))
      .text;
  const four = ['x_1', 'x_0', 'y_1', 'y_0'];
  int sum(String tex) => switch (ones(tex, four).single) {
    final row => (row >> 2) + (row & 3),
  };
  expect(sum(RegExp(r'\$([^$]+)\$').firstMatch(slide)![1]!).isEven, isTrue);
  expect(sum(_blocks(19).whereType<M>().last.tex).isOdd, isTrue);
  final row = Verilog('''
notGate a(n3n, n3); notGate b(n2n, n2); notGate c(n1n, n1); notGate d(n0n, n0);
${code('tc-row')}''');
  final on = _table(row, 'm', ['n3', 'n2', 'n1', 'n0']);
  _only('tc-row', (o) => on == 1 << _bin(o));
  final fives = [for (var n = 0; n < 16; n += 5) 1 << n].reduce((a, b) => a | b);
  _only('tc-five', (o) => minterms('wire f; ${_codes(o).single}') == fives);
  _only('tc-eleven', (o) => _bin(o) == 11 % 3);
  _only('tc-seven', (o) {
    // Gates of up to five inputs: each one takes that many off, and adds one.
    var left = 7, gates = 0;
    while (left > 1) {
      left -= min(5, left) - 1;
      gates++;
    }
    return int.parse(o) == gates;
  });
  final t = _table(Verilog(code('tc-what')), 'f', ['a', 'b', 'c']);
  _only('tc-what', (o) => _ints(o).map((n) => 1 << n).reduce((a, b) => a | b) == t);
  _only('tc-nand', (o) {
    final names = {'xor', 'nand', 'nor'}.where((g) => o == g).toList();
    if (names.isEmpty) return false;
    final g = names.single;
    final v = Verilog(
      '${g}Gate p(s, a, b); ${g}Gate q(t, c, d); ${g}Gate r(f, s, t); ${g}4Gate w(h, a, b, c, d);',
    );
    const abcd = ['a', 'b', 'c', 'd'];
    return _table(v, 'f', abcd) == _table(v, 'h', abcd);
  });
  _only('tc-size', (o) => int.parse(o) == 6);
  final half = Verilog(_printed(19)['halfAdder']!);
  expect(
    [
      _table(half, 'f1', ['x', 'y']),
      _table(half, 'f0', ['x', 'y']),
    ],
    [8, 6],
  );

  // 20
  final adder = _printed(20)['binaryAdder']!;
  for (final w in [1, 2, 4]) {
    final v = Verilog(adder, params: {'WIDTH': w});
    int val(int n) => n >> w - 1 & 1 == 1 ? n - (1 << w) : n;
    for (var i = 0; i < 1 << 2 * w + 1; i++) {
      final (a, b, c) = (i & (1 << w) - 1, i >> w & (1 << w) - 1, i >> 2 * w);
      v
        ..['x'] = a
        ..['y'] = b
        ..['cIn'] = c;
      expect(v.number(['cOut', 'sum']) - 2 * v['cOut'] + (v['cOut'] << w), a + b + c);
      final s = val(a) + val(b) + c;
      expect(v['v'], s < -(1 << w - 1) || s >= 1 << w - 1 ? 1 : 0, reason: '$w: $a+$b+$c');
    }
  }
  // Every full adder of 16 bits is there: none can be taken out unseen.
  _only('ge-copies', (o) => int.parse(o) == 1 + [for (var i = 1; i < 16; i++) i].length);
  _only('ge-line', (o) {
    final loop = RegExp(r'fullAdder f\(([\s\S]*?)\);').firstMatch(adder)![1]!;
    final at = [
      for (final m in RegExp(r'c\[(.*?)\]').allMatches(loop)) 'c[${m[1] == 'i' ? 5 : 5 - 1}]',
    ];
    return '${_codes(o)}' == '${at.reversed.toList()}';
  });
  _only('ge-inst', (o) {
    final v = Verilog(
      'wire [31:0] a, b, s; ${_codes(o).single.replaceAll(RegExp(r'^binaryAdder p'), 'binaryAdder #(1) p')}',
    );
    if (!_works(() {
      for (final (a, b) in [(5, 9), (0x80000001, 0x7ffffff0), (0xfffffff0, 3)]) {
        v
          ..['a'] = a
          ..['b'] = b;
        if (v['s'] != a + b & 0xffffffff) return false;
      }
      return true;
    })) {
      return false;
    }
    return true;
  });
  words('ge-start', 'עבור i=0 נכנס `c[-1]`, חוט שלא קיים');
  final eight = Verilog(adder, params: {'WIDTH': 8});
  _only('ge-over', (o) {
    final [p, q] = _codes(o);
    if (p == 'c[8]') return false; // there is no such wire
    return _works(() {
      for (final (a, b) in [
        (100, 100),
        (200, 200),
        (5, 5),
        (255, 1),
        (127, 1),
        (128, 128),
        (192, 192),
      ]) {
        eight
          ..['x'] = a
          ..['y'] = b;
        if (eight['v'] != eight[p] ^ eight[q]) return false;
      }
      return true;
    });
  });
  final parity = Verilog(code('ge-parity'));
  _only('ge-parity', (o) {
    final claims = <String, bool Function(int)>{
      'מספר האחדות': (x) => _pop(x).isOdd,
      'לפחות אחד': (x) => x > 0,
      'מספר אי-זוגי': (x) => x.isOdd,
      'שווים': (x) => x == 0 || x == 15,
    };
    final claim = claims.entries.firstWhere((c) => o.contains(c.key)).value;
    return [for (var x = 0; x < 16; x++) (parity..['x'] = x)['f'] == (claim(x) ? 1 : 0)]
        .every((s) => s);
  });
  final sub = Verilog(_printed(20)['adderSubtractorN']!, params: {'N': 4});
  for (var i = 0; i < 512; i++) {
    final (a, b) = (i & 15, i >> 4 & 15);
    sub
      ..['a'] = a
      ..['b'] = b
      ..['sel'] = i >> 8;
    expect(sub['z'], (i >> 8 == 0 ? a + b : a - b) & 15);
  }
  _only('ge-neg', (o) {
    final want = <String, int Function(int)>{
      '-b': (b) => -b, 'b': (b) => b, r'\overline{b}': (b) => ~b, 'b-1': (b) => b - 1, //
    }[_bare(o)]!;
    return [
      for (var b = 0; b < 16; b++)
        (sub
              ..['a'] = 0
              ..['sel'] = 1
              ..['b'] = b)['z'] ==
            want(b) & 15,
    ].every((s) => s);
  });

  // 21
  for (final g in _blocks(21).whereType<Grid>()) {
    for (final r in g.rows.skip(1)) {
      final want = _codes(r.last).firstOrNull;
      if (want == null || !RegExp(r'^[01]+$').hasMatch(want)) continue;
      expect(
        _expression(_codes(r.first).single, want.length, {'x': (4, 6)}),
        want,
        reason: r.first,
      );
    }
  }
  for (var x = 0; x < 16; x++) {
    final said = _codes(_blocks(21).whereType<Bits>().single.say!(_bits(x, 4)));
    for (var i = 0; i < said.length; i += 2) {
      expect(_expression(said[i], said[i + 1].length, {'x': (4, x)}), said[i + 1]);
    }
    final [plus, minus] = [
      for (final m in RegExp(
        r"q,\s*(\{.*?\}), 1'b0\)",
      ).allMatches(_blocks(21).whereType<Code>().first.text))
        m[1]!.replaceAll('WIDTH', '4'),
    ];
    expect(x + int.parse(_expression(plus, 4), radix: 2) & 15, x + 1 & 15);
    expect(x + int.parse(_expression(minus, 4), radix: 2) & 15, x - 1 & 15);
    final shift = Verilog(
      'wire [3:0] d; wire shiftIn;'
      '${_blocks(21).whereType<Code>().elementAt(1).text.replaceAll('WIDTH', '4')}',
    )..['d'] = x;
    for (final s in [0, 1]) {
      shift['shiftIn'] = s;
      expect(shift['left'], 2 * x + s & 15);
      expect(shift['right'], x >> 1 | s << 3);
    }
  }
  void bits(String id, int width, Map<String, (int, int)> wires) {
    final e = RegExp(r'`(\{.*?\})`[?.]?').allMatches(_all[id]!.text).last[1]!;
    final want = _expression(e, width, wires);
    _only(id, (o) => o == want);
  }

  bits('ve-cat', 4, {'x': (4, 7)});
  bits('ve-ext', 8, {'x': (4, 10)});
  _only(
    've-minus',
    (o) => [
      for (final n in [2, 5, 8]) _expression(_one(o).replaceAll('N', '$n'), n) == _bits(-1, n),
    ].every((s) => s),
  );
  _only('ve-five', (o) => _expression(_one(o), 8) == _bits(-5, 8));
  for (final x in [3, 129, 255]) {
    expect(_expression("{x[6:0], 1'b0}", 8, {'x': (8, x)}), _bits(2 * x, 8));
  }
  words('ve-shift', 'x כפול 2, בלי הביט שנפל');
  words('ve-array', '8 חוטים ברוחב 16');
  _only(
    've-swap',
    (o) => _works(
      () => [
        for (var x = 0; x < 16; x++)
          _expression(_one(o), 4, {'x': (4, x)}) == _bits(x, 4).split('').reversed.join(),
      ].every((s) => s),
    ),
  );

  // 22: the four of the exam, with d2[N] at 0 as they meant.
  Verilog version(String add, String each, String all) => Verilog(
    'module C #(parameter N = 4)(output out, input [N-1:0] X);'
    'wire [N:0] d1, d2; binaryAdder #(N+1) p(,, d1, X, $add, 0);'
    'for (genvar i = 0; i < N; i++) $each a(d2[i], X[i], d1[i]); $all endmodule',
  );
  final versions = {
    'a': version('1', 'orGate', 'orMulti #(N+1) o(out, d2);'),
    'b': version('-1', 'andGate', 'andMulti #(N+1) o(out, d2);'),
    'c': version('-1', 'orGate', 'wire t; andMulti #(N+1) o(t, d2); notGate n(out, t);'),
    'd': version('-1', 'andGate', 'orMulti #(N+1) o(out, d2);'),
  };
  final right = {
    for (final MapEntry(key: name, value: v) in versions.entries)
      if ([for (var x = 1; x < 16; x++) (v..['X'] = x)['out'] == (_pop(x) > 1 ? 1 : 0)]
          .every((s) => s))
        name,
  };
  expect(right, {'d'});
  for (final r in _blocks(22).whereType<Grid>().first.rows.skip(1)) {
    final v = versions[r[0]]!;
    if (RegExp(r'^[01]+').firstMatch(r[2]) case final m?) {
      final x = int.parse(m[0]!, radix: 2);
      expect((v..['X'] = x)['out'], isNot(_pop(x) > 1 ? 1 : 0), reason: r[0]);
      expect(r[2], endsWith('${v['out']}'));
    }
    final always = RegExp(r'תמיד יוצא (\d)').firstMatch(r[2]);
    if (always != null) {
      for (var x = 0; x < 16; x++) {
        expect((v..['X'] = x)['out'], int.parse(always[1]!), reason: r[0]);
      }
    }
  }
  _only('fe-low', (o) => _bin(o) == 0x34 & 0x33);
  _only('fe-counter', (o) => ((_bin(o) | _bin(o) - 1) != 15) != (_pop(_bin(o)) > 1));
  _only('fe-plus', (o) => _bin(o) & _bin(o) + 1 == 0);
  final wrong = Verilog(code('fe-line'));
  final mended = Verilog(code('fe-line').replaceAll("1'b0", "1'b1"));
  for (var i = 0; i < 256; i++) {
    for (final v in [wrong, mended]) {
      v
        ..['a'] = i & 15
        ..['b'] = i >> 4;
    }
    expect(wrong['z'], (i & 15) - (i >> 4) - 1 & 15);
    expect(mended['z'], (i & 15) - (i >> 4) & 15);
  }
  expect(code('fe-line').split('\n').singleWhere((l) => l.contains("1'b0")), endsWith('// 2'));
  words('fe-line', '2');
  words('fe-wires', 'לחוט `t[N]` אין מקור');
  final order = Verilog(code('fe-order'))
    ..['x'] = 1
    ..['y'] = 1;
  expect([order['s'], order['c']], [1, 0]);
  words('fe-order', 'הנשא');
  final signatures = {
    for (final r in _blocks(22).whereType<Grid>().last.rows.skip(1)) _one(r[0]): r[1],
  };
  expect(
    signatures['binaryAdder'],
    RegExp(r'\w+(?=[,)]|\n)').allMatches('cOut, v, sum, x, y, cIn)').map((m) => m[0]).join(', '),
  );
  expect(signatures, hasLength(9));
}

void chapterE() {
  final d23 = _printed(23)['decoder']!, e24 = _printed(24)['encoder']!, m25 = _printed(25)['mux']!;
  final lib =
      '$d23\n$e24\n$m25\n${_printed(27).values.join('\n')}\n'
      '${_printed(28).values.join('\n').replaceAll('module comparator(', 'module comparator4(')}\n'
      '${_printed(29).values.join('\n')}';

  // The parts as they are printed.
  for (final n in [1, 2, 3]) {
    final v = Verilog(lib, top: 'decoder', params: {'SEL': n});
    final back = Verilog(lib, top: 'encoder', params: {'SEL': n});
    final pick = Verilog(lib, top: 'mux', params: {'SEL': n});
    final deal = Verilog(lib, top: 'demux', params: {'SEL': n});
    for (var s = 0; s < 1 << n; s++) {
      expect((v..['sel'] = s)['m'], 1 << s);
      expect((back..['m'] = 1 << s)['sel'], s);
      for (final x in [0, 0x5a & (1 << (1 << n)) - 1, (1 << (1 << n)) - 1]) {
        pick
          ..['in'] = x
          ..['s'] = s;
        expect(pick['out'], x >> s & 1);
      }
      for (final x in [0, 1]) {
        deal
          ..['in'] = x
          ..['sel'] = s;
        expect(deal['out'], x << s);
      }
    }
  }
  // And as they are drawn.
  Set<String> bits(String name, int v) => {
    for (var i = 0; i < 8; i++)
      if (v >> i & 1 == 1) '$name$i',
  };
  for (var i = 0; i < 256; i++) {
    final (x, s) = (bits('x', i & 31), bits('s', i >> 5));
    expect(decoded(s), {'m${i >> 5}'});
    expect(muxed({...x, ...s}), {if ((i & 31) >> (i >> 5) & 1 == 1) 'd'});
    var or = 0, top = 0;
    for (var k = 0; k < 8; k++) {
      if (i >> k & 1 == 1) (or, top) = (or | k, k);
    }
    expect(encoded(bits('m', i)), bits('s', or));
    expect(ranked(bits('d', i)), i == 0 ? <String>{} : {'v', ...bits('s', top)});
    final (p, q) = (i & 15, i >> 4);
    expect(compared({...bits('x', p), ...bits('y', q)}), {
      p < q
          ? 'lt'
          : p == q
          ? 'eq'
          : 'gt',
    });
  }
  expect(demuxed({'x', 's1'}), {'d2'});
  expect(demuxed({'s1'}), isEmpty);
  expect(decodedE({'s1'}), isEmpty);
  expect(decodedE({'s1', 'E'}), {'m2'});
  final drawn = _blocks(23).whereType<Circuit>().single;
  for (var s = 0; s < 4; s++) {
    final v = settle(drawn, bits('s', s));
    expect([for (var i = 0; i < 4; i++) v['m$i']], [for (var i = 0; i < 4; i++) i == s]);
  }

  // 23
  final dec = Verilog(lib, top: 'decoder', params: {'SEL': 3})..['sel'] = 5;
  _only('de-five', (o) => _bin(o) == dec['m']);
  _only('de-size', (o) => '${_ints(o)}' == '[${1 << 5}, 5]');
  _only('de-minterm', (o) => _sameSet(ones(_bare(o), ['s_3', 's_2', 's_1', 's_0']), {10}));
  _only('de-code', (o) => _one(o) == (5 & 2 != 0 ? 'sel[1]' : 'seln[1]'));
  _only('de-build', (o) => int.parse(o) == 16 ~/ 4 + 1);
  _only('de-or', (o) => _sameSet(ones(_bare(o), ['s_1', 's_0']), {1, 2}));
  final both = Verilog(
    'wire [2:0] s; wire [7:0] m; wire s2n; ${_blocks(23).whereType<Code>().last.text}',
  );
  for (var s = 0; s < 8; s++) {
    expect((both..['s'] = s)['m'], 1 << s);
  }

  // 24
  final enc = Verilog(lib, top: 'encoder', params: {'SEL': 3});
  final enc4 = Verilog(lib, top: 'encoder', params: {'SEL': 4})..['m'] = 1 << 11;
  _only('en-out', (o) => _bin(o) == enc4['sel']);
  Set<int> into(Verilog v, int n, int b) => {
    for (var i = 0; i < 1 << n; i++)
      if ((v..['m'] = 1 << i)['sel'] >> b & 1 == 1) i,
  };
  Set<int> digits(String o) => {for (final m in RegExp(r'\d+').allMatches(o)) int.parse(m[0]!)};
  _only('en-which', (o) => _sameSet(digits(o), into(enc, 3, 1)));
  for (final (b, m) in _blocks(24).whereType<M>().indexed) {
    expect(digits(m.tex.split('=').last), into(enc, 3, b));
  }
  _only('en-two', (o) => _bin(o) == (enc..['m'] = 0x12)['sel']);
  expect([(enc..['m'] = 0)['sel'], (enc..['m'] = 1)['sel']], [0, 0]);
  words('en-zero', 'או ש-m0 דולקת, או שאף אחת לא');
  _only('en-code', (o) => _sameSet(digits(o), into(enc, 3, 0)));
  _only('en-rank', (o) {
    final at = [
      for (var i = 0; i < 8; i++)
        if (0x2c >> i & 1 == 1) i,
    ].last;
    return o == 's=${_bits(at, 3)}, v=1';
  });
  _only('en-size', (o) => int.parse(o) == into(enc4, 4, 2).length);
  for (final r in _blocks(24).whereType<Grid>().single.rows.skip(1)) {
    final m = digits(r[0]).fold(0, (m, i) => m | 1 << i);
    expect(_bits((enc..['m'] = m)['sel'], 3), r[1]);
  }

  // 25
  final mux = Verilog(lib, top: 'mux', params: {'SEL': 3})..['in'] = 0xb2;
  _only(
    'mx-walk',
    (o) => _one(o) == [for (var s = 0; s < 4; s++) (mux..['s'] = s)['out']].join(', '),
  );
  int small(String line) =>
      _table(Verilog('wire x, y, ny, f; notGate n(ny, y); $line'), 'f', ['x', 'y']);
  final and = small(RegExp('`(.*)`').firstMatch(_all['mx-and']!.text)![1]!);
  _only('mx-and', (o) => _formula(_bare(o), ['x', 'y']) == and);
  _only('mx-xor', (o) => small(_one(o)) == 6);
  _only('mx-tree', (o) => int.parse(o) == 8 + 4 + 2 + 1);
  final pair = Verilog(
    '$lib\nmodule Top(output f, input a, input b, input s); ${code('mx-concat')} endmodule',
    top: 'Top',
  )..['b'] = 1;
  expect(pair['f'], 1);
  words('mx-concat', 'b');
  _only('mx-size', (o) => o == '${_log(32)} ו-32');
  words('mx-z', 'שתי כניסות שונות יקבעו את אותו חוט, וזה קצר');
  final tree = Verilog(
    'wire x0, x1, x2, x3, s1, s0, d, p, q; ${_blocks(25).whereType<Code>().last.text}',
  );
  final flat = _blocks(25).whereType<Circuit>().single;
  for (var i = 0; i < 64; i++) {
    for (final (k, n) in ['x0', 'x1', 'x2', 'x3', 's0', 's1'].indexed) {
      tree[n] = i >> k & 1;
    }
    expect(tree['d'], i >> (i >> 4) & 1);
    final on = {
      for (final (k, n) in ['x0', 'x1', 's'].indexed)
        if (i >> k & 1 == 1) n,
    };
    expect(settle(flat, on)['d'], on.contains(on.contains('s') ? 'x1' : 'x0'));
  }

  // 26
  const xyz = ['x', 'y', 'z'];
  int rowsOf(List<int> r) => r.fold(0, (t, i) => t | 1 << i);
  int made(String body) => _table(
    Verilog(
      '$lib\nmodule Top(output f, input x, input y, input z); wire zn; notGate n(zn, z); wire [7:0] m; $body endmodule',
      top: 'Top',
    ),
    'f',
    xyz,
  );
  final f = rowsOf([1, 2, 6, 7]);
  final printed = _blocks(26).whereType<Code>().toList();
  expect(made(printed[0].text), f);
  expect(made(printed[1].text), f);
  final column = _blocks(26).whereType<Grid>().first.rows[1].skip(1).toList();
  expect(
    rowsOf([
      for (var i = 0; i < 8; i++)
        if (column[i] == '1') i,
    ]),
    f,
  );
  expect(made("mux #(2) m(f, {1'b1, 1'b0, zn, z}, {x, y});"), f);
  for (final (i, r) in _blocks(26).whereType<Grid>().last.rows.skip(1).indexed) {
    expect(r.sublist(1, 3), ['${f >> 2 * i & 1}', '${f >> 2 * i + 1 & 1}']);
  }
  final halves = [
    for (final s in _blocks(26).whereType<Steps>().single.steps) s.tex!.split('=').last,
  ];
  expect(_formula(halves[2], xyz), f);
  expect(_formula(halves[0], ['y', 'z']) | _formula(halves[1], ['y', 'z']) << 4, f);
  final chip = _blocks(26).whereType<Chip>().single;
  for (var i = 0; i < 8; i++) {
    final on = {
      for (final (k, n) in ['z', 'y', 'x'].indexed)
        if (i >> k & 1 == 1) n,
    };
    expect(chip.run(on), {if (f >> i & 1 == 1) 'f'});
    expect(chip.say!(on), endsWith('f=${f >> i & 1}.'));
  }
  _only('fn-dec', (o) {
    final [gate, ...m] = [for (final w in RegExp(r'[a-z]+\d?').allMatches(o)) w[0]!];
    final wires = [for (final w in m) 'm[${w.substring(1)}]'].join(', ');
    return made('${code('fn-dec')} ${gate}3Gate o(f, $wires);') == rowsOf([0, 3, 5]);
  });
  final most = rowsOf([
    for (var i = 0; i < 8; i++)
      if (_pop(i) >= 2) i,
  ]);
  _only('fn-eight', (o) => made(code('fn-eight').replaceFirst('in', _one(o))) == most);
  int legs(String tex) {
    const wire = {'0': "1'b0", '1': "1'b1", 'z': 'z', r'\overline{z}': 'zn'};
    final l = [for (final s in tex.split(',')) wire[s.replaceAll(r'\ ', '').trim()]!];
    return made('mux #(2) m(f, {${l.reversed.join(', ')}}, {x, y});');
  }

  _only('fn-four', (o) => legs(_bare(o)) == most);
  final what = legs(RegExp(r'\$(\\over[^$]*)\$').firstMatch(_all['fn-what']!.text)![1]!);
  _only('fn-what', (o) {
    final claims = <String, bool Function(int)>{
      ' זוגי': (i) => _pop(i).isEven,
      'אי-זוגי': (i) => _pop(i).isOdd,
      'שווים': (i) => i == 0 || i == 7,
      'z=0': (i) => i.isEven,
    };
    final claim = claims.entries.firstWhere((c) => o.contains(c.key)).value;
    return what ==
        rowsOf([
          for (var i = 0; i < 8; i++)
            if (claim(i)) i,
        ]);
  });
  expect([f >> 1 & 1, f >> 4 & 1], [1, 0]);
  words('fn-order', '1, במקום 0');
  // The one from the review: or and and changed places.
  final good = Verilog(lib, top: 'mux', params: {'SEL': 3})..['s'] = 2;
  final bad = Verilog(
    '$d23\n${m25.replaceAll('andGate', 'xGate').replaceAll('orMulti', 'andMulti').replaceAll('xGate', 'orGate')}',
    top: 'mux',
    params: {'SEL': 3},
  )..['s'] = 2;
  _only('fn-expose', (o) => (good..['in'] = _bin(o))['out'] != (bad..['in'] = _bin(o))['out']);

  // 27
  _only('wm-count', (o) {
    final [many, wide, _] = [for (final m in RegExp(r'\d+').allMatches(o)) int.parse(m[0]!)];
    return many == 16 && wide == 1 << 3;
  });
  _only('wm-params', (o) => '${_ints(o)}' == '[${_log(32)}, 64]');
  final wide = Verilog(lib, top: 'muxMulti', params: {'SEL': 2, 'WIDTH': 8});
  _only('wm-bit', (o) {
    final [word, bit] = _ints(o);
    if (word > 3) return false;
    return (wide
          ..['sel'] = 1
          ..['in'] = 1 << 8 * word + bit)['out'] ==
        1 << 6;
  });
  final eight = Verilog(lib, top: 'demux', params: {'SEL': 3})
    ..['in'] = 1
    ..['sel'] = 3;
  _only('dm-out', (o) => _bin(o) == eight['out']);
  words('dm-dec', 'מפענח');
  words('dx-pair', 'על s הכניסה s, ועל האחרות 0');
  final use =
      Verilog(
          '$lib\nmodule Top(output [7:0] y, input [7:0] a, input [7:0] b, input [1:0] s);'
          '${_blocks(27).whereType<Code>().elementAt(1).text} endmodule',
          top: 'Top',
        )
        ..['a'] = 0x61
        ..['b'] = 0x9c;
  expect([for (var s = 0; s < 4; s++) (use..['s'] = s)['y']], [0x61, 0x9c, 0, 0xc2]);
  _only('wm-shift', (o) => _bin(o) == (use..['s'] = 3)['y']);

  // 28
  final cmp = Verilog(_printed(28)['comparator']!);
  final names4 = [
    for (final n in ['x', 'y'])
      for (var i = 3; i >= 0; i--) '${n}_$i',
  ];
  final tex = {
    for (final s in _blocks(28).whereType<Steps>().single.steps)
      s.tex!.split('=').first: s.tex!.split('=').last,
  };
  for (var i = 0; i < 256; i++) {
    final (x, y) = (i >> 4, i & 15);
    cmp
      ..['x'] = x
      ..['y'] = y;
    expect([cmp['lt'], cmp['eq'], cmp['gt']], [x < y ? 1 : 0, x == y ? 1 : 0, x > y ? 1 : 0]);
    final v = {for (final (k, n) in names4.indexed) n: i >> 7 - k & 1 == 1};
    for (var b = 0; b < 4; b++) {
      v['e_$b'] = v['x_$b'] == v['y_$b'];
    }
    v['g_3'] = boolTex(tex['g_3']!, v);
    v['g_2'] = boolTex(tex['g_2']!, v);
    v['g_1'] = v['e_3']! && v['e_2']! && v['x_1']! && !v['y_1']!;
    v['g_0'] = boolTex(tex['g_0']!, v);
    expect(boolTex(tex['eq']!, v), x == y);
    expect(boolTex(tex['gt']!, v), x > y);
  }
  _only('cm-decide', (o) {
    final (x, y) = (6, 5);
    return o == 'ביט ${(x ^ y).bitLength - 1}, ${x > y ? 'gt' : 'lt'}';
  });
  _only(
    'cm-two',
    (o) => _sameSet(ones(_bare(o), ['x_1', 'x_0', 'y_1', 'y_0']), {
      for (var i = 0; i < 16; i++)
        if (i >> 2 > (i & 3)) i,
    }),
  );
  final signedGt = _signed('1100') > _signed('0011');
  expect(signedGt, isFalse);
  _only('cm-signed', (o) => o == 'gt, והיה צריך lt');
  _only('cm-from', (o) {
    final v = Verilog('wire lt, eq, f; ${_one(o)}');
    return [
      for (final (l, e, want) in [(1, 0, 0), (0, 1, 1), (0, 0, 1)])
        (v
              ..['lt'] = l
              ..['eq'] = e)['f'] ==
            want,
    ].every((s) => s);
  });
  final bcd = Verilog(_printed(28)['bcdFullAdder']!);
  for (var i = 0; i < 200; i++) {
    final (x, y, c) = (i % 10, i ~/ 10 % 10, i ~/ 100);
    bcd
      ..['x'] = x
      ..['y'] = y
      ..['cIn'] = c;
    expect(10 * bcd['cOut'] + bcd['z'], x + y + c);
    expect(bcd['z'], x + y + c > 9 ? x + y + c + 6 & 15 : x + y + c);
  }
  bcd
    ..['x'] = 8
    ..['y'] = 9
    ..['cIn'] = 1;
  _only('cm-bcd', (o) => o == 'z=${_bits(bcd['z'], 4)}, cOut=${bcd['cOut']}');
  _only('cm-read', (o) => int.parse(o) == 4 * 10 + 9);
  words('cm-width', 'כי הוא יכול להגיע ל-19');
  expect(9 + 9 + 1, inInclusiveRange(16, 31));

  // 29
  final alu = Verilog(lib, top: 'alu', params: {'N': 4});
  int run(int a, int b, int op) => (alu
    ..['in0'] = a
    ..['in1'] = b
    ..['op'] = op)['out'];
  final box = _blocks(29).whereType<Chip>().single;
  for (var i = 0; i < 1024; i++) {
    final (a, b, op) = (i & 15, i >> 4 & 15, i >> 8);
    expect(run(a, b, op), [a + b & 15, a ^ b, a & b, a | b][op]);
    if (a > 7 || b > 7) continue;
    final on = {...bits('a', a), ...bits('b', b), ...bits('op', op)};
    expect(box.run(on), bits('f', run(a, b, op) & 7));
    expect(box.say!(on), endsWith('יוצא `${_bits(run(a, b, op) & 7, 3)}`.'));
  }
  for (final r in _blocks(29).whereType<Grid>().last.rows.skip(1)) {
    expect(_bits(run(12, 10, int.parse(r[0])), 4), r[1]);
  }
  _only('al-xor', (o) => _bin(o) == run(7, 5, 1));
  _only(
    'al-same',
    (o) => [for (var a = 0; a < 16; a++) run(a, a, int.parse(o)) == 0].every((s) => s),
  );
  _only(
    'al-zero',
    (o) => _sameSet(
      {..._ints(o)},
      {
        for (var op = 0; op < 4; op++)
          if ([for (var a = 0; a < 16; a++) run(a, 0, op) == a].every((s) => s)) op,
      },
    ),
  );
  _only('al-size', (o) => '${_ints(o)}' == '[${(10 - 1).bitLength}, 64]');
  words('al-always', 'מחבר כרגיל, והמרבב לא מעביר את התוצאה');
  _only('al-swap', (o) {
    final [a, b] = [for (final m in RegExp(r'[01]{4}').allMatches(o)) int.parse(m[0]!, radix: 2)];
    return run(a, b, 0) != run(a, b, 1);
  });
  _only('al-mask', (o) {
    final [mask, op] = o
        .split(', op=')
        .map((s) => int.parse(s, radix: s.length > 2 ? 2 : 10))
        .toList();
    final wide = Verilog(lib, top: 'alu', params: {'N': 8})
      ..['in1'] = mask
      ..['op'] = op;
    return [
      for (final a in [0xa7, 0x5c, 0xff, 0]) (wide..['in0'] = a)['out'] == a & 15,
    ].every((s) => s);
  });
}
