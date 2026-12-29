part of 'answers_test.dart';

// Chapter ו: every machine, its equations and its code are run against what
// they should do, on every string of inputs up to a length.

/// Where [m] is after [ins].
int _after(Machine m, List<String> ins) => ins.fold(0, (s, i) => step(m, s, i));

/// Every string over [letters], up to [n] of them.
Iterable<List<String>> _strings(List<String> letters, int n) sync* {
  var last = [<String>[]];
  yield* last;
  for (var i = 0; i < n; i++) {
    last = [
      for (final s in last)
        for (final l in letters) [...s, l],
    ];
    yield* last;
  }
}

/// The machine gives [want] after every string of its inputs.
bool _does(Machine m, String Function(String bits) want, {int n = 8}) =>
    _strings(inputsOf(m), n).every((s) => m.states[_after(m, s)].$2 == want(s.join()));

int _base2(String bits) => bits.isEmpty ? 0 : int.parse(bits, radix: 2);
String _wide(int n, int width) => n.toRadixString(2).padLeft(width, '0');

/// The formulas on the cards of a lesson: D_2 -> Q_1Q_0. The last one wins.
Map<String, String> _equations(Iterable<Block> blocks) => {
  for (final m in blocks.whereType<M>())
    for (final part in m.tex.split(r',\ \ '))
      if (part.split('=') case [final left, final right]) left: right,
};

Map<String, bool> _on(int state, int n, [Map<String, bool> more = const {}]) => {
  for (var i = 0; i < n; i++) 'Q_$i': i == state,
  ...more,
};

/// The input called in, not the one inside \overline.
final _in = RegExp(r'(?<![a-z])in\b');

/// One-hot equations lead where the arrows of [m] do.
void _follows(Machine m, Map<String, String> eq, Map<String, bool> Function(String input) wires) {
  final n = m.states.length;
  for (var s = 0; s < n; s++) {
    for (final input in inputsOf(m)) {
      for (var to = 0; to < n; to++) {
        expect(
          boolTex(eq['D_$to']!.replaceAll(_in, 'x'), _on(s, n, wires(input))),
          step(m, s, input) == to,
          reason: 'D_$to from $s on $input',
        );
      }
    }
  }
}

/// The module [v] gives out what [m] does, on every string.
void _behaves(
  String source,
  Machine m,
  void Function(Verilog v, String input) put,
  List<String> out,
) {
  for (final s in _strings(inputsOf(m), 6).where((s) => s.length == 6)) {
    final v = Verilog(source)
      ..['init'] = 1
      ..['init'] = 0;
    for (var i = 0; i <= s.length; i++) {
      expect(_wide(v.number(out), out.length), m.states[_after(m, s.sublist(0, i))].$2);
      if (i == s.length) break;
      put(v, s[i]);
      v.clock();
    }
  }
}

/// The rows of a table under its heading.
List<List<String>> _rows(Grid g) => g.rows.skip(1).toList();

void chapterF() {
  for (final l in lessons.where((l) => l.n >= 30 && l.n <= 37)) {
    for (final m in [
      ?l.cover,
      ..._blocks(l.n),
      for (final q in l.questions) ...q.given,
    ].whereType<Machine>()) {
      final inputs = inputsOf(m);
      for (var s = 0; s < m.states.length; s++) {
        final on = [
          for (final a in m.moves)
            if (a.from == s) ...a.on.split(','),
        ]..sort();
        expect(on, inputs.isEmpty ? [''] : inputs, reason: '${l.n}: arrows out of $s');
      }
    }
  }

  // 30
  final ff = Verilog("dffi f(q,, d, 1'b0, 1'b0, clk);");
  final seen = [
    for (final m in RegExp(r'\d').allMatches(code('ff-wave')))
      () {
        ff['d'] = int.parse(m[0]!);
        ff.clock();
        return ff['q'];
      }(),
  ];
  _only('ff-wave', (o) => o == '`${seen.join(', ')}`');
  final chain = Verilog(code('ff-chain'))
    ..['q0'] = 1
    ..['x'] = 0
    ..clock();
  _only('ff-chain', (o) => _bare(o) == 'q_0=${chain['q0']},\\ q_1=${chain['q1']}');
  for (final (p, q) in [(0, 1), (1, 0), (1, 1), (0, 0)]) {
    final v = Verilog(code('ff-swap'))
      ..['p'] = p
      ..['q'] = q
      ..clock();
    expect((v['p'], v['q']), (q, p));
  }
  words('ff-swap', 'מחליף בין p ל-q');
  int nano(String o) => int.parse(o.split(' ').first);
  final enough = [
    for (final o in _all['ff-cycle']!.options)
      if (nano(o) > 45) nano(o),
  ];
  _only('ff-cycle', (o) => nano(o) == enough.reduce(min));
  final toggle = Verilog(code('ff-toggle'))
    ..['init'] = 1
    ..['init'] = 0;
  final turns = [
    for (var i = 0; i < 4; i++)
      () {
        final q = toggle['q'];
        toggle.clock();
        return q;
      }(),
  ];
  _only('ff-toggle', (o) => o == '`${turns.join(', ')}`');
  words('ff-latch', 'ה-latch עובר ל-1, וה-flip-flop לא זז');

  final waves = {for (final w in _blocks(30).whereType<Waves>().single.rows) w.name: w.bits};
  var q = '0';
  for (var i = 1; i < waves['clk']!.length; i++) {
    final rises = waves['clk']![i] == '1' && waves['clk']![i - 1] == '0';
    // D is steady around the edge, so there is one answer.
    if (rises) expect(waves['D']![i], waves['D']![i - 1]);
    q += rises ? waves['D']![i] : q[i - 1];
  }
  expect(waves['Q'], q);
  final [d0, q0] = [for (final w in (lessonAt(30).cover! as Waves).rows) w.bits];
  expect(q0.substring(1), d0.substring(0, d0.length - 1));
  final shift = _blocks(30).whereType<Circuit>().single;
  expect(tick(shift, {'x'}), {'x', 'q0'});
  expect(tick(shift, {'x', 'q0'}), {'x', 'q0', 'q1'});
  expect(tick(shift, {'q0'}), {'q1'});

  // 31
  _only('mo-arrows', (o) => int.parse(o) == 5 * 4);
  final walk = _all['mo-walk']!.given.whereType<Machine>().single;
  _only('mo-walk', (o) => o == walk.states[_after(walk, ['1', '1', '0', '1'])].$1);
  words('mo-output', 'לא משתנה עד עליית השעון');
  // Two places in the round can share a state only if the same follows both.
  const round = [3, 6, 9, 6];
  final after = {
    for (var i = 0; i < 4; i++) [for (var j = 0; j < 4; j++) round[(i + j) % 4]].join(','),
  };
  _only('mo-states', (o) => int.parse(o) == after.length);
  words('mo-memory', 'את הביט האחרון, ואם הוא היה שווה לקודם');
  _only(
    'mo-first',
    (o) =>
        o ==
        '`${[
          for (var i = 0; i < 4; i++) [2, 5, 7][i % 3],
        ].join(', ')}`',
  );
  final [five, flop, odd] = _blocks(31).whereType<Machine>().toList();
  expect(
    [for (var i = 0; i < 7; i++) _base2(five.states[_after(five, List.filled(i, ''))].$2)],
    [1, 2, 3, 4, 5, 1, 2],
  );
  for (final (i, [name, to, out]) in _rows(_blocks(31).whereType<Grid>().single).indexed) {
    expect((name, out), five.states[i]);
    expect(to, five.states[step(five, i, '')].$1);
  }
  expect(_does(flop, (s) => s.isEmpty ? '0' : s[s.length - 1]), isTrue);
  expect(_does(odd, (s) => '${'1'.allMatches(s).length % 2}'), isTrue);

  // 32
  _only('bc-count', (o) => 1 << int.parse(o) >= 9 && 1 << (int.parse(o) - 1) < 9);
  String two(String now) {
    final v = {'Q_1': now[0] == '1', 'Q_0': now[1] == '1'};
    return [boolTex('Q_0', v), boolTex(r'\overline{Q_1}', v)].map((b) => b ? 1 : 0).join();
  }

  for (final id in ['bc-next', 'bc-loop']) {
    expect(_all[id]!.text, allOf(contains(r'$D_1=Q_0$'), contains(r'$D_0=\overline{Q_1}$')));
  }
  _only('bc-next', (o) => o == two('01'));
  final loop = <String>{};
  for (var s = '00'; loop.add(s); s = two(s)) {}
  _only('bc-loop', (o) => int.parse(o) == loop.length);
  _only('bc-eq', (o) {
    final on = ones(_bare(o), ['Q_1', 'Q_0']);
    return [0, 1, 2].every((s) => on.contains(s) == ((s + 1) % 3).isOdd);
  });
  words('bc-free', 'המכונה אף פעם לא נמצאת שם');
  words('bc-init', 'ל-set של q2 ושל q0, ול-reset של q1');
  final odd2 = Verilog(code('bc-code'))
    ..['init'] = 1
    ..['init'] = 0;
  final out = [
    for (var i = 0; i < 4; i++)
      () {
        final x = odd2.number(['x1', 'x0']);
        odd2.clock();
        return x;
      }(),
  ];
  _only('bc-code', (o) => o == '`${out.join(', ')}`');

  final cards = lessonAt(32).cards;
  void counts(Map<String, String> eq, int first) {
    for (var s = first; s < first + 5; s++) {
      final v = {for (var i = 0; i < 3; i++) 'Q_$i': s >> i & 1 == 1};
      int read(String of) =>
          [for (var i = 0; i < 3; i++) boolTex(eq['${of}_$i']!, v) ? 1 << i : 0]
              .reduce((a, b) => a + b);
      expect(read('D'), first + (s - first + 1) % 5, reason: 'from $s');
      if (eq.containsKey('X_0')) expect(read('X'), s - first + 1);
    }
  }

  counts(_equations(cards[2].blocks), 0);
  counts(_equations(cards[4].blocks), 1);
  expect(Verilog(_printed(32)['counter']!).series(7), [1, 2, 3, 4, 5, 1, 2]);
  for (final (i, [_, now, to, x]) in _rows(_blocks(32).whereType<Grid>().single).indexed) {
    expect(
      [now, to, x],
      ['`${_wide(i, 3)}`', '`${_wide((i + 1) % 5, 3)}`', '`${_wide(i + 1, 3)}`'],
    );
  }

  // 33
  final into = _all['oh-into']!.given.whereType<Machine>().single;
  _only(
    'oh-into',
    (o) => [
      for (var s = 0; s < 3; s++)
        for (final x in ['0', '1'])
          boolTex(_bare(o), _on(s, 3, {'x': x == '1'})) == (step(into, s, x) == 1),
    ].every((x) => x),
  );
  final outs = RegExp(r'הן `([01, ]+)`').firstMatch(_all['oh-out']!.text)![1]!.split(', ');
  _only(
    'oh-out',
    (o) =>
        [for (var s = 0; s < 4; s++) boolTex(_bare(o), _on(s, 4)) == (outs[s][1] == '1')]
            .every((x) => x),
  );
  _only('oh-count', (o) => int.parse(o) == 9);
  _only('oh-valid', (o) => '1'.allMatches(o).length == 1);
  final mod4 = _printed(33)['counterMod4']!;
  final lost = Verilog(mod4.replaceAll("init, 1'b0", "1'b0, init"))
    ..['init'] = 1
    ..['init'] = 0
    ..['c'] = 1;
  for (var i = 0; i < 6; i++) {
    expect([for (var j = 0; j < 4; j++) lost['q$j']], [0, 0, 0, 0]);
    lost.clock();
  }
  words('oh-lost', 'כולם יישארו 0, והמונה יוציא תמיד 0');
  final read = Verilog(code('oh-read'))
    ..['init'] = 1
    ..['init'] = 0
    ..['x'] = 1
    ..clock()
    ..clock();
  _only('oh-read', (o) => o.startsWith('q') && read[o] == 1);
  final upTo3 = _blocks(33).whereType<Machine>().single;
  final c33 = lessonAt(33).cards;
  final eq = _equations([...c33[2].blocks, ...c33[3].blocks]);
  _follows(upTo3, eq, (c) => {'c': c == '1'});
  for (var s = 0; s < 4; s++) {
    final x = [boolTex(eq['X_1']!, _on(s, 4)), boolTex(eq['X_0']!, _on(s, 4))];
    expect(x.map((b) => b ? 1 : 0).join(), upTo3.states[s].$2);
  }
  _behaves(mod4, upTo3, (v, c) => v['c'] = int.parse(c), ['x1', 'x0']);
  final piece = _blocks(33).whereType<Circuit>().single;
  for (final v in assignments(['q2', 'q1', 'c'])) {
    final on = {
      for (final e in v.entries)
        if (e.value) e.key,
    };
    expect(settle(piece, on)['d2'], v['c']! ? v['q1'] : v['q2']);
  }
  _follows(
    Machine(five.states, [for (final a in five.moves) Move(a.from, a.to, '0')]),
    _equations(c33[5].blocks),
    (_) => {},
  );

  // 35
  _only('rm-next', (o) => int.parse(o) == (2 * 2 + 1) % 3);
  _only('rm-run', (o) => o == _wide(13 % 3, 2) && _base2('1101') == 13);
  _only('rm-five', (o) => int.parse(o.split(' ').last) == (2 * 3 + 1) % 5);
  _only('rm-states', (o) => int.parse(o) == {for (var i = 0; i < 60; i++) i % 6}.length);
  final by3 = _blocks(35).whereType<Machine>().single;
  String rem3(String s) => _wide(_base2(s) % 3, 2);
  expect(_does(by3, rem3), isTrue);
  final bug = _all['rm-bug']!.given.whereType<Machine>().single;
  expect(_does(bug, rem3), isFalse);
  _only('rm-bug', (o) {
    final from = 'ABC'.indexOf(o[2]), on = o[o.length - 1];
    return step(bug, from, on) != step(by3, from, on);
  });
  words('rm-divides', 'רק את היציאות: 1 במצב A, ו-0 בשני האחרים');
  for (final (g, by) in [
    (_blocks(35).whereType<Grid>().first, 3),
    (_blocks(35).whereType<Grid>().last, 5),
  ]) {
    expect(_rows(g), [
      for (var r = 0; r < by; r++) ['$r', '${2 * r % by}', '${(2 * r + 1) % by}'],
    ]);
  }
  // The four drawings of the exam, typed here from the scan: where 0 and 1
  // lead from A, B and C.
  const scan = {
    'a': ['AB', 'AC', 'BC'],
    'b': ['AB', 'CA', 'CB'],
    'c': ['AB', 'CA', 'BC'],
    'd': ['BA', 'CA', 'BC'],
  };
  Machine drawn(List<String> to) => Machine(by3.states, [
    for (final (s, two) in to.indexed)
      for (final x in [0, 1]) Move(s, 'ABC'.indexOf(two[x]), '$x'),
  ]);
  expect(
    [
      for (final e in scan.entries)
        if (_does(drawn(e.value), rem3)) e.key,
    ],
    ['c'],
  );
  // Each is ruled out by the number that the solution gives.
  for (final (name, n) in [('d', '0'), ('a', '10'), ('b', '100')]) {
    final m = drawn(scan[name]!);
    expect(m.states[_after(m, n.split(''))].$2, isNot(rem3(n)), reason: name);
  }

  // 36
  _only('tb-next', (o) => int.parse(o) == (4 * 2 + 2) % 3);
  _only('tb-run', (o) => int.parse(o) == _base2('011011') % 3);
  _only('tb-five', (o) => int.parse(o) == (4 * 2 + 3) % 5);
  _only('tb-three', (o) => int.parse(o) == (8 * 5 + 4) % 7);
  final pairs = _blocks(36).whereType<Machine>().single;
  expect(_does(pairs, rem3, n: 5), isTrue);
  expect(_base2('00101101'), 45);
  expect(_rows(_blocks(36).whereType<Grid>().single), [
    for (var r = 0; r < 3; r++) ['$r', for (var a = 0; a < 4; a++) '${(4 * r + a) % 3}'],
  ]);
  final eq36 = _equations(lessonAt(36).cards[3].blocks);
  Map<String, bool> ms(String a) {
    final v = {'a_1': a[0] == '1', 'a_0': a[1] == '1'};
    return {for (var i = 0; i < 3; i++) 'm_$i': boolTex(eq36['m_$i']!, v)};
  }

  _follows(pairs, eq36, ms);
  _only(
    'tb-into',
    (o) => [
      for (var s = 0; s < 3; s++)
        for (final a in inputsOf(pairs))
          boolTex(_bare(o), _on(s, 3, ms(a))) == (step(pairs, s, a) == 0),
    ].every((x) => x),
  );
  words('tb-same', 'יוצא בהן אותו דבר, ומשתיהן ממשיכים אותו דבר');
  // The four drawings of the recitation, from its page: outputs, then arrows.
  const page = {
    'A': (['1', '0'], ['AA:00,10', 'AB:01,11', 'BB:01,11', 'BA:00,10']),
    'B': (['1', '0'], ['AA:00,10', 'AB:00,10', 'BB:01,11', 'BA:01,11']),
    'C': (
      ['1', '1', '0'],
      ['AA:00', 'AB:10', 'AC:01,11', 'BB:10', 'BA:00', 'BC:01,11', 'CC:01,11', 'CA:00', 'CB:10'],
    ),
    'D': (
      ['1', '1', '0'],
      ['AA:00', 'AB:10', 'AC:01,11', 'BB:10', 'BA:00', 'BC:01,11', 'CC:01,10', 'CA:00', 'CB:11'],
    ),
  };
  final right = [
    for (final MapEntry(key: name, value: (outs, arrows)) in page.entries)
      if (() {
        final m = Machine(
          [for (final (i, o) in outs.indexed) ('ABC'[i], o)],
          [for (final a in arrows) Move('ABC'.indexOf(a[0]), 'ABC'.indexOf(a[1]), a.substring(3))],
        );
        final whole = [
          for (var s = 0; s < outs.length; s++)
            {
                  for (final a in m.moves)
                    if (a.from == s) ...a.on.split(','),
                }.length ==
                4,
        ].every((x) => x);
        return whole && _does(m, (s) => _base2(s) % 4 % 2 == 0 ? '1' : '0', n: 5);
      }())
        name,
  ];
  expect(right, ['A', 'C']);

  // 37
  final [seen001, seen101] = _blocks(37).whereType<Machine>().toList();
  expect(_does(seen001, (s) => s.endsWith('001') ? '1' : '0'), isTrue);
  expect(_does(seen101, (s) => s.endsWith('101') ? '1' : '0'), isTrue);
  // The state is the longest end that starts the sequence.
  int longest(String seq, String got) => [
    for (var n = 0; n <= seq.length; n++)
      if (got.endsWith(seq.substring(0, n))) n,
  ].last;
  for (final s in _strings(['0', '1'], 7)) {
    expect(_after(seen001, s), longest('001', s.join()));
    expect(_after(seen101, s), longest('101', s.join()));
  }
  for (final [from, bit, now, to] in _rows(_blocks(37).whereType<Grid>().last)) {
    final had = ['', '0', '00', '001']['ABCD'.indexOf(from)];
    expect(now, '`$had$bit`');
    expect(to, 'ABCD'[longest('001', '$had$bit')]);
  }
  final eq37 = _equations(_blocks(37));
  _follows(seen001, eq37, (x) => {'x': x == '1'});
  _behaves(_printed(37)['sequence001']!, seen001, (v, x) => v['in'] = int.parse(x), ['x']);
  final [win, wx] = [for (final w in _blocks(37).whereType<Waves>().single.rows) w.bits];
  expect(
    wx,
    [for (var i = 0; i < win.length; i++) win.substring(0, i).endsWith('001') ? '1' : '0'].join(),
  );
  _only('sq-states', (o) => int.parse(o) == '0110'.length + 1);
  words('sq-back', {2: 'נשארים במצב של 00'}[longest('001', '000')]!);
  words('sq-over', {2: 'נשארים במצב של 11'}[longest('110', '111')]!);
  final bits = code('sq-count').replaceAll(' ', '');
  _only('sq-count', (o) {
    return int.parse(o) ==
        [
          for (var i = 0; i <= bits.length; i++)
            if (bits.substring(0, i).endsWith('101')) i,
        ].length;
  });
  words('sq-when', 'במחזור 8');
  _only(
    'sq-eq',
    (o) => [
      for (var s = 0; s < 3; s++)
        for (final x in [false, true])
          boolTex(_bare(o).replaceAll(_in, 'x'), _on(s, 3, {'x': x})) == (x && s >= 1),
    ].every((x) => x),
  );
}
