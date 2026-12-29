part of 'answers_test.dart';

// Chapter ח: the lecture's own code, typed from the slides and the demos, and
// the code on the cards, run against the drawings and the options.

/// The rest of the control of version 4, after its header.
const _goControl = '''
  wire [1:0] seqReg; wire seqUp, seqReset; wire [3:0] t;
  register #(2) seq(seqReg,2'd0,1'b0,1'b0,1'b0,1'b0,seqUp,1'b0,seqReset,clk);
  or3Gate cseqReset(seqReset,reset,t0gon,t2gon);
  orGate cseqUp(seqUp,t0go,t1GT);
  decoder #(2) timing(t,seqReg);
  notGate cgon(gon,go);
  andGate ct0go(t0go,t[0],go);
  andGate ct0gon(t0gon,t[0],gon);
  andGate ct2go(t2go,t[2],go);
  andGate ct2gon(t2gon,t[2],gon);
  notGate ciLEnn(iGTn,iLEn);
  andGate ct1LE(t1LE,t[1],iLEn);
  andGate ct1LEn(t1GT,t[1],iGTn);
  assign iClear = t[0];
  assign sumClear = t[0];
  orGate cdone(done,t1GT,t2go);
  assign iInc = t1LE;
  assign sumAdd = t1LE;
''';
const _wires = 'wire t0go, t0gon, t2go, t2gon, t1LE, t1GT, gon, iGTn;';

/// Slides 91–94 and 95–99: Fibonacci with its control.
const _fibo = '''
module fibo #(parameter W=8)(output [W-1:0] out, output done, output [W-1:0] regC,
    output [W-1:0] iReg, input [W-1:0] n, input go, input reset, input clk);
  wire iLTn, iUp, iReset, cMux, cLoad, bLoad, bReset;
  wire [W-1:0] bReg, optC[2], inC, sumBC;
  register #(W) b(bReg,regC,1'b0,1'b0,1'b0,1'b0,1'b0,bLoad,bReset,clk);
  assign optC[0] = W'(1);
  assign optC[1] = sumBC;
  muxMulti #(1,W) muxC(inC,optC,cMux);
  register #(W) c(regC,inC,1'b0,1'b0,1'b0,1'b0,1'b0,cLoad,1'b0,clk);
  register #(W) i(iReg,W'(0),1'b0,1'b0,1'b0,1'b0,iUp,1'b0,iReset,clk);
  binaryAdder #(W) ba(,,sumBC,bReg,regC,1'b0);
  comparator #(W) com(iLTn,,,iReg,n);
  assign out = bReg;
  wire [1:0] seqReg; wire seqUp, seqLoad, eq; wire [3:0] t;
  wire gon, t1go, t3gon, iLTnn, t2LT, t2LTn;
  register #(2) seq(seqReg,2'(1),1'b0,1'b0,1'b0,1'b0,seqUp,seqLoad,reset,clk);
  comparator #(2) cmp(,eq,,seqReg,2'(3));
  andGate cseqLoad(seqLoad,eq,t3gon);
  or3Gate cseqUp(seqUp,t[0],t1go,t2LTn);
  decoder #(2) timing(t,seqReg);
  andGate cdone(done,t[2],iLTnn);
  orGate cbRreset(bReset,t[0],t3gon);
  andGate cbLoad(bLoad,t[2],iLTn);
  or3Gate ccLoad(cLoad,t[0],t2LT,t3gon);
  assign cMux = t2LT;
  orGate ciReset(iReset,t[0],t3gon);
  andGate ciUp(iUp,t[2],iLTn);
  notGate cgon(gon,go);
  andGate c1go(t1go,t[1],go);
  notGate ciLTnn(iLTnn,iLTn);
  andGate ct1LT(t2LT,t[2],iLTn);
  andGate ct1LTn(t2LTn,t[2],iLTnn);
  andGate ct3gon(t3gon,t[3],gon);
endmodule''';

/// Slides 76–83: the circuit that asks for three sums.
const _asks = '''
module asks(output [3:0] seqReg, output [1:0] sumMux, output sumGo, input sumDone,
    input reset, input clk);
  wire seqUp, sumNDone, a, b, c, sumMuxUp; wire [15:0] t;
  register #(4) seq(seqReg,4'd0,1'b0,1'b0,1'b0,1'b0,seqUp,1'b0,reset,clk);
  notGate g0(sumNDone,sumDone);
  andGate g1(a,t[2],sumNDone);
  andGate g2(b,t[5],sumNDone);
  andGate g3(c,t[8],sumNDone);
  nor4Gate g4(seqUp,a,b,c,t[9]);
  decoder #(4) timing(t,seqReg);
  nor4Gate g5(sumGo,t[0],t[3],t[6],t[9]);
  register #(2) m(sumMux,2'd0,1'b0,1'b0,1'b0,1'b0,sumMuxUp,1'b0,t[0],clk);
  orGate g6(sumMuxUp,t[3],t[6]);
endmodule''';

/// The registers on a card of [lesson]; the one on the cover is left out.
Regs _regs(int lesson, [int i = 0]) => _blocks(lesson).whereType<Regs>().elementAt(i);

/// Every row of [r] in [n] cycles, with [on] lit all along.
List<List<int>> _trace(Regs r, int n, [Set<String> on = const {}]) {
  final rows = [r.start];
  for (var i = 0; i < n; i++) {
    rows.add(r.next(rows.last, on));
  }
  return rows;
}

/// [v] once a cycle, [n] times: the wires [out].
List<List<int>> _watch(Verilog v, List<String> out, int n) => [
  for (var i = 0; i < n; i++)
    () {
      final row = [for (final w in out) v[w]];
      v.clock();
      return row;
    }(),
];

/// The options as their values: i=4, sum=6.
Map<String, int> _values(String o) => {
  for (final m in RegExp(r'(\w+)=(\d+)').allMatches(o)) m[1]!: int.parse(m[2]!),
};

void chapterH() {
  // 42
  for (final n in [5, 9]) {
    final chain = Verilog(_printed(42)['sum']!, params: {'W': 8, 'N': n});
    expect(chain['out'], n * (n + 1) ~/ 2);
  }
  _only('pr-adders', (o) => int.parse(o) == [for (var i = 1; i <= 100; i++) i].length);
  final add4 = _regs(42);
  expect(_trace(add4, 8).last, [5, 10]);
  _only('pr-old', (o) => '${_values(o).values.toList()}' == '${add4.next([3, 3], {})}');
  _only('pr-cycles', (o) => int.parse(o) == [for (var i = 0; i <= 1000; i++) i].length);
  words('pr-when', 'להחליט אם לחזור על הלולאה או לעצור');
  final whole = [for (var i = 0; i <= 1000; i++) i].reduce((a, b) => a + b);
  _only('pr-bits', (o) => int.parse(o) == whole.bitLength);
  words('pr-flex', 'מספר המחברים נקבע כשבונים את המעגל');

  // 43: the data path of the card, by hand.
  final dp = _printed(43)['sumDP']!;
  const lines = ['iClear', 'iInc', 'sumClear', 'sumAdd'];
  final hand = _regs(43);
  expect(hand.lines, lines);
  final path = Verilog(dp, params: {'W': 8})..['n'] = 4;
  for (final on in _choices(lines)) {
    if (on.containsAll({'iClear', 'iInc'}) || on.containsAll({'sumClear', 'sumAdd'})) continue;
    var r = [0, 0];
    _edge(path, lines, {'iClear', 'sumClear'});
    for (final now in [
      for (var k = 0; k < 6; k++) {'iInc', 'sumAdd'},
      on,
      on,
    ]) {
      expect(path['iLEn'], r[0] <= 4 ? 1 : 0);
      _edge(path, lines, now);
      r = hand.next(r, now);
      expect((path['iOut'], path['out']), (r[0], r[1]), reason: '$now');
    }
  }
  final rowsDp = _rows(_blocks(43).whereType<Grid>().single);
  expect({for (final r in rowsDp) r[1]}, lines.toSet());
  _only('dp-lines', (o) {
    final on = o == 'כל הארבעה'
        ? lines.toSet()
        : {
            for (final l in lines)
              if (o.contains(l)) l,
          };
    return '${hand.next([2, 1], on)}' == '[3, 3]';
  });
  var sum = 1;
  for (var k = 0; k < 3; k++) {
    sum = hand.next([2, sum], {'sumAdd'})[1];
  }
  _only('dp-hold', (o) => int.parse(o) == sum);
  final cmp = Verilog(
    'module t #(parameter W=4)(output iLEn, input [3:0] n, input [3:0] iOut);'
    'wire lt, eq; ${code('dp-cmp')} endmodule',
  );
  _only('dp-cmp', (o) {
    final [a, op, b] = RegExp(r'^(n|i)(\\le |<)(n|i)$').firstMatch(_bare(o))!.groups([1, 2, 3]);
    return [
      for (final (n, i) in [(3, 4), (4, 4), (5, 4)])
        () {
          cmp
            ..['n'] = n
            ..['iOut'] = i;
          final x = a == 'n' ? n : i, y = b == 'n' ? n : i;
          return (op == '<' ? x < y : x <= y) == (cmp['iLEn'] == 1);
        }(),
    ].every((x) => x);
  });

  // 44: control and data path together, as on the last card.
  final ctl = _printed(44)['sumCTL']!;
  String joined(String control, String data, {String k = ''}) =>
      '''
$control $data
module sum #(parameter W=8)(output [W-1:0] out, input [W-1:0] n, ${k.isEmpty ? '' : 'input [W-1:0] k, '}
    input reset, input clk);
  wire iClear, iInc, sumClear, sumAdd, iLEn;
  ${k.isEmpty ? _on_(44, 5) : _on_(44, 5).replaceFirst('sumAdd,n,clk', 'sumAdd,n,k,clk')}
endmodule''';
  int result(String source, int n, {int? k, int cycles = 40}) {
    final v = Verilog(source, top: 'sum')..['n'] = n;
    if (k != null) v['k'] = k;
    v
      ..['reset'] = 1
      ..clock()
      ..['reset'] = 0;
    _watch(v, ['out'], cycles);
    return v['out'];
  }

  for (final n in [0, 1, 4, 10]) {
    expect(result(joined(ctl, dp), n), n * (n + 1) ~/ 2);
  }
  // The recitation: two parts of the data path change.
  final [start, adder, ...] = RegExp(r'(register|binaryAdder)[\s\S]*?;')
      .allMatches(_on_(43, 4))
      .map((m) => m[0]!)
      .toList();
  final times = dp
      .replaceFirst(RegExp(r'register #\(W\) i[\s\S]*?;'), start)
      .replaceFirst(RegExp(r'binaryAdder[\s\S]*?;'), adder)
      .replaceFirst('input [W-1:0] n,', 'input [W-1:0] n, input [W-1:0] k,');
  expect(result(joined(ctl, times, k: 'k'), 4, k: 5), 20);
  expect(result(joined(ctl, times, k: 'k'), 7, k: 9), 63);
  final fromZero = result(joined(ctl, times.replaceFirst("W'(1)", "W'(0)"), k: 'k'), 4, k: 5);
  _only('dp-start', (o) => int.parse(o) == fromZero);
  int product(int n, {required bool times, required int i, required int from}) {
    var r = from;
    for (var k = i; k <= n; k++) {
      r = times ? r * k : r + k;
    }
    return r;
  }

  _only('dp-fact', (o) {
    final mul = o.contains('כופל');
    final both = o.contains('i ו-sum'), onlyI = o.contains('ורק i');
    return [3, 5].every(
      (n) =>
          product(n, times: mul, i: both || onlyI ? 1 : 0, from: both ? 1 : 0) ==
          [for (var k = 1; k <= n; k++) k].reduce((a, b) => a * b),
    );
  });
  expect(_on_(43, 3), contains("register #(W) i(iOut,W'(0),"));
  words('dp-clear', 'כי הכניסה in של i היא 0');

  final all = Verilog(joined(ctl, dp), top: 'sum')
    ..['n'] = 4
    ..['reset'] = 1
    ..['reset'] = 0;
  final run = _trace(_regs(44), 12);
  expect(run.last, [2, 5, 10]);
  for (final [_, _, sum] in run.skip(1)) {
    all.clock();
    expect(all['out'], sum);
  }
  final done = run.indexWhere((r) => r[0] == 2);
  _only('ct-edges', (o) => int.parse(o) == done);
  final brain = Verilog(ctl);
  final eq = _equations(_blocks(44));
  for (final [now, x, next, out] in _rows(_blocks(44).whereType<Grid>().single)) {
    final [s] = [
      for (final (i, c) in _codes(now).single.split('').reversed.indexed)
        if (c == '1') i,
    ];
    for (final bit in x == '-' ? [0, 1] : [int.parse(x)]) {
      final wires = {for (var i = 0; i < 3; i++) 'T_$i': i == s, 'x': bit == 1};
      for (var d = 0; d < 3; d++) {
        final want = _codes(next).single[2 - d] == '1';
        expect(eq['D_$d'] == '0' ? false : boolTex(eq['D_$d']!, wires), want, reason: 'D_$d');
      }
      brain
        ..['iLEn'] = 0
        ..['reset'] = 1
        ..['reset'] = 0;
      // To the state of the row.
      if (s > 0) brain.clock();
      if (s > 1) brain.clock();
      brain['iLEn'] = bit;
      expect([for (final l in lines) brain[l]].join(), _codes(out).single);
      brain.clock();
      expect(brain.number(['t2', 't1', 't0']), _base2(_codes(next).single));
    }
  }
  brain
    ..['iLEn'] = 1
    ..['reset'] = 1
    ..['reset'] = 0;
  expect(brain.number(['t2', 't1', 't0']), 1);
  words('ct-set', 'T0');
  brain
    ..clock()
    ..['iLEn'] = 0;
  _only('ct-lines', (o) => lines.every((l) => (brain[l] == 1) == o.contains(l)));
  _only('ct-d1', (o) {
    for (var s = 0; s < 3; s++) {
      for (final x in [false, true]) {
        final wires = {for (var i = 0; i < 3; i++) 'T_$i': i == s, 'x': x};
        if (boolTex(_bare(o), wires) != boolTex(eq['D_1']!, wires)) return false;
      }
    }
    return true;
  });
  final always = ctl.replaceAll(RegExp(r'= t1LE;'), '= t1;');
  // Without the condition i goes on, but one more turn is all there is.
  final late = result(joined(always, dp), 4);
  _only('ct-always', (o) => int.parse(o) == late);
  words('ct-mealy', 'כי sumAdd תלוי גם ב-iLEn, לא רק במצב');

  // 45
  String method2(String and) =>
      '''
module sum #(parameter W=8)(output [W-1:0] out, output t2, output t1, output t0,
    output [W-1:0] iOut, input [W-1:0] n, input reset, input clk);
  wire d0, d1, d2, iLEn, iLEnn, t1LE, t1LEn, lt, eq; wire [W-1:0] sumOut, sumPi;
  dffi f0(t0,,d0,reset,1'b0,clk);
  dffi f1(t1,,d1,1'b0,reset,clk);
  dffi f2(t2,,d2,1'b0,reset,clk);
  assign d0 = 0;
  notGate c1(iLEnn,iLEn); andGate c2(t1LE,t1,iLEn); andGate c3(t1LEn,t1,iLEnn);
  orGate c4(d1,t0,t1LE); orGate c5(d2,t2,t1LEn);
  assign out = sumOut;
  binaryAdder #(W) ba(,,sumPi,sumOut,iOut,1'b0);
  comparator #(W) com(lt,eq,,iOut,n);
  orGate o(iLEn,eq,lt);
  ${_on_(45, 1).replaceFirst('andGate incAdd(tmp,t1,iLEn);', and)}
endmodule''';
  const good = 'andGate incAdd(tmp,t1,iLEn);';
  for (final n in [2, 3, 6]) {
    expect(result(method2(good), n), n * (n + 1) ~/ 2);
  }
  List<List<int>> times2(int n, List<String> out, int cycles) {
    final v = Verilog(method2(good), top: 'sum')
      ..['n'] = n
      ..['reset'] = 1
      ..['reset'] = 0;
    return _watch(v, out, cycles);
  }

  final waves = _blocks(45).whereType<Waves>().single.rows;
  final seen = times2(2, ['t0', 't1', 't2', 'iOut', 'out'], 7);
  for (final (k, w) in waves.indexed) {
    for (var i = 0; i < 7; i++) {
      final shown = w.values.isEmpty ? w.bits[i] : w.values[i];
      if (shown != '?') expect(int.parse(shown), seen[i][k], reason: '${w.name} $i');
    }
  }
  final steps3 = _blocks(45).whereType<Machine>().single;
  for (final x in ['0', '1']) {
    for (var s = 0; s < 3; s++) {
      expect(steps3.states[s].$2, _bits(1 << s, 3));
      expect(step(steps3, s, x), [1, x == '1' ? 1 : 2, 2][s]);
    }
  }
  _only('ts-one', (o) => _codes(o).single.split('').where((c) => c == '1').length == 1);
  _only('ts-and', (o) {
    final text = code('ts-and').replaceFirst('?', _codes(o).single);
    return [2, 3, 5].every((n) => result(method2(text), n) == n * (n + 1) ~/ 2);
  });
  final long = times2(3, ['t1'], 20).where((r) => r[0] == 1).length;
  _only('ts-long', (o) => int.parse(o) == long);
  final leaves = times2(3, ['t0', 't1', 't2', 't1LEn'], 20);
  expect([for (final r in leaves) r[3]].reduce((a, b) => a + b), 1);
  final last = leaves.indexWhere((r) => r[3] == 1);
  expect((leaves[last][1], leaves[last + 1][2]), (1, 1));
  words('ts-which', 'פעם אחת, במחזור האחרון של הלולאה');
  final round = Verilog(
    'module t(output [3:0] T, input reset, input clk); wire [1:0] cnt; ${_on_(45, 4)} endmodule',
  );
  final turns = _watch(round, ['T'], 9).map((r) => r[0]).toList();
  expect(turns, [1, 2, 4, 8, 1, 2, 4, 8, 1]);
  _only('ts-count', (o) => int.parse(o) == turns.indexOf(1, 1));

  // 46
  final five = Verilog('wire [7:0] out; wire P,Q,R,S,T; ${_on_(46, 1).replaceAll('N', '8')}');
  const keys = ['P', 'Q', 'R', 'S', 'T'];
  final toLine = {
    for (final [rtl, line] in _rows(_blocks(46).whereType<Grid>().single))
      RegExp(r'^\$(\w):').firstMatch(rtl)![1]!: line,
  };
  var a = 0;
  for (final k in ['Q', 'Q', 'Q', 'S', 'S', 'R', 'T', 'Q', 'P', 'Q']) {
    _edge(five, keys, {k});
    a = switch (toLine[k]) {
      'reset' => 0,
      'up' => a + 1,
      'down' => a - 1,
      'left' => 2 * a,
      _ => a ~/ 2,
    };
    expect(five['out'], a, reason: k);
  }
  final two = Verilog(
    'module t #(parameter N=8)(output [N-1:0] out, input P, input Q, input clk);'
    'wire PoQ; ${_on_(46, 2)} endmodule',
  );
  for (final (on, want) in [
    ({'P'}, 5),
    ({'Q'}, 7),
    (<String>{}, 7),
    ({'P'}, 5),
  ]) {
    _edge(two, ['P', 'Q'], on);
    expect(two['out'], want);
  }
  final read = Verilog('wire [3:0] out; wire P,Q,R; ${code('rt-read')}');
  _only('rt-read', (o) {
    int does(String what, int v) => switch (what) {
      'A<<1' => 2 * v,
      'A>>1' => v ~/ 2,
      'A+1' => v + 1,
      'A-1' => v - 1,
      _ => 0,
    };
    final what = {
      for (final m in RegExp(r'([PQR]): ([^,]+)').allMatches(_bare(o))) m[1]!: m[2]!.trim(),
    };
    var v = 0;
    _edge(read, ['P', 'Q', 'R'], {'R'});
    return ['Q', 'Q', 'Q', 'P', 'Q', 'R', 'Q'].every((k) {
      _edge(read, ['P', 'Q', 'R'], {k});
      v = does(what[k]!, v) % 16;
      return read['out'] == v;
    });
  });
  // Both registers of the card, loaded through the only way in.
  final swap = _regs(46);
  expect(_trace(swap, 1, {'R'}).last, [8, 3]);
  expect(_trace(swap, 1).last, [3, 8]);
  final pair = Verilog(
    'module t #(parameter N=4)(output [3:0] e, output [3:0] d, input R, input S, input clk);'
    '${_on_(46, 3).replaceFirst("1'b0,1'b0,R", "1'b0,S,R")} endmodule',
  );
  for (var i = 0; i < 3; i++) {
    _edge(pair, ['R', 'S'], {'S'});
  }
  expect((pair['e'], pair['d']), (3, 0));
  _edge(pair, ['R', 'S'], {'R'});
  expect((pair['e'], pair['d']), (0, 3));

  /// The transfers printed in a question: every right side is the old value.
  Map<String, int> rtl(String id, Map<String, int> r) {
    final tex = _all[id]!.given.whereType<M>().single.tex;
    return {
      ...r,
      for (final m in RegExp(r'(\w)\\leftarrow (\w)(?:\+(\w))?').allMatches(tex))
        m[1]!: r[m[2]]! + (m[3] == null ? 0 : r[m[3]] ?? int.parse(m[3]!)),
    };
  }

  _only('rt-swap', (o) => '${_values(o)}' == '${rtl('rt-swap', {'A': 3, 'B': 8})}');
  final turn = rtl('rt-cycle', {'A': 1, 'B': 2, 'C': 3}).values.toList();
  _only('rt-cycle', (o) => '${_list(o)}' == '$turn');
  _only('rt-load', (o) {
    bool load(bool p, bool q) => switch (o) {
      'or של P ו-Q' => p || q,
      'and של P ו-Q' => p && q,
      'רק את P' => p,
      _ => true,
    };
    return load(true, false) && load(false, true) && !load(false, false);
  });
  var fib = {'A': 1, 'B': 1};
  for (var i = 0; i < 4; i++) {
    fib = rtl('rt-fib', fib);
  }
  _only('rt-fib', (o) => int.parse(o) == fib['A']);
  _only('rt-both', (o) => '${_values(o)}' == '${rtl('rt-both', {'A': 4, 'B': 0})}');

  // 47
  String going(String control) =>
      '''
$dp module sum #(parameter W=8)(output [W-1:0] out, output done, output [1:0] s,
    input [W-1:0] n, input go, input reset, input clk);
  wire iClear, iInc, sumClear, sumAdd, iLEn; $_wires $control
  assign s = seqReg;
  sumDP #(W) dp(out,iLEn,iClear,iInc,sumClear,sumAdd,n,clk);
endmodule''';
  // The card's lines take the place of the slides' own.
  final carded =
      'wire [1:0] seqReg; wire seqUp, seqReset; wire [3:0] t;'
      '${_on_(47, 4)}'
      '${_goControl.split('\n').where((l) => !RegExp(r'wire|cseq|timing|cdone|#\(2\)').hasMatch(l)).join('\n')}';
  final drawn = _regs(47);
  for (final control in [_goControl, carded]) {
    for (final script in [
      '1111111111100011111111110',
      '0001111111111110000111111',
      '1110000000001111111111111',
    ]) {
      final v = Verilog(going(control), top: 'sum')..['n'] = 3;
      v
        ..['reset'] = 1
        ..clock()
        ..['reset'] = 0;
      var r = [0, 0, 0];
      for (final g in script.split('')) {
        final on = {if (g == '1') 'go'};
        v['go'] = int.parse(g);
        expect((v['s'], v['out']), (r[0], r[2]), reason: '$script $r');
        final says = drawn.say!(r, on);
        expect(says, startsWith('done=${v['done']}.'), reason: '$script $r');
        v.clock();
        r = drawn.next(r, on);
      }
    }
  }
  Verilog goes(int n, [String control = _goControl]) => Verilog(going(control), top: 'sum')
    ..['n'] = n
    ..['reset'] = 1
    ..clock()
    ..['reset'] = 0
    ..['go'] = 1;
  final asked = goes(4);
  final wait = _watch(asked, ['done'], 20).indexWhere((r) => r[0] == 1);
  _only('gd-edges', (o) => int.parse(o) == wait);
  expect((asked['out'], asked['done'], asked['s']), (10, 1, 2));
  words('gd-hold', 'המעגל מחכה, והתוצאה נשארת');
  asked['go'] = 0;
  expect(asked['done'], 0);
  asked.clock();
  expect(asked['s'], 0);
  words('gd-order', 'go עולה, done עולה, go יורד, done יורד');
  final dropped = goes(4)
    ..clock()
    ..clock()
    ..['go'] = 0;
  final after = _watch(dropped, ['done', 'out', 's'], 12);
  expect(after.singleWhere((r) => r[0] == 1)[1], 10);
  expect(after.last[2], 0);
  words('gd-drop', 'החישוב יסתיים, ואז המעגל יחזור ל-T0');
  _only('gd-up', (o) {
    final line = code('gd-up').replaceFirst('?', _codes(o).single);
    final v = goes(4, _goControl.replaceFirst('orGate cseqUp(seqUp,t0go,t1GT);', line));
    final rows = _watch(v, ['done', 'out', 's'], 20);
    return '${rows.last}' == '[1, 10, 2]' && rows.indexWhere((r) => r[0] == 1) == wait;
  });

  // 48
  final div = _printed(48)['Div']!;
  (int, int) divide(int n, int k, [String? source]) {
    final v = Verilog(source ?? div, params: {'W': 8})
      ..['n'] = n
      ..['k'] = k
      ..['reset'] = 1
      ..clock()
      ..['reset'] = 0;
    _watch(v, ['r'], 60);
    return (v['out'], v['r']);
  }

  for (final (n, k) in [(25, 7), (40, 6), (21, 7), (5, 9), (50, 1), (200, 13)]) {
    expect(divide(n, k), (n ~/ k, n % k), reason: '$n/$k');
  }
  expect(_trace(_regs(48), 9).last, [25 % 7, 25 ~/ 7]);
  _only('dv-sub', (o) {
    final (i, r) = divide(40, 6);
    return '${_values(o)}' == '{r: $r, i: $i}';
  });
  final strict = div.replaceFirst(
    'comparator #(W) c(lt,,,r,k);',
    'wire e, l; comparator #(W) c(l,e,,r,k); orGate z(lt,l,e);',
  );
  _only('dv-gt', (o) => int.parse(o) == divide(21, 7, strict).$1);
  words('dv-out', 'מוציאים את r במקום את המונה');

  // The exam's own code, typed from the scan.
  const log2 = '''
module log2DP #(parameter W=8)(output [W-1:0] out, output gtz, input iClear, input iInc,
    input sumStart, input sumShift, input [W-1:0] N, input clk);
  wire [W-1:0] sumOut;
  wire [W-1:0] iOut;
  assign out = iOut;
  register #(W) sum(sumOut,N,1'b0, sumShift,1'b0,1'b0,1'b0, sumStart,1'b0,clk);
  register #(W) i(iOut,W'(0),1'b0,1'b0,1'b0,1'b0,iInc,iClear,1'b0,clk);
  comparator #(W) com(lt,eq,gtz,sumOut,W'(1));
endmodule''';
  const levers = ['iClear', 'iInc', 'sumStart', 'sumShift'];
  (int, int) log(int n, [String source = log2, Set<String> turn = const {'iInc', 'sumShift'}]) {
    final v = Verilog(
      source.replaceFirst('wire [W-1:0] sumOut;', 'wire [W-1:0] sumOut; wire lt, eq;'),
    )..['N'] = n;
    _edge(v, levers, {'iClear', 'sumStart'});
    var turns = 0;
    while (v['gtz'] == 1 && turns < 50) {
      _edge(v, levers, turn);
      turns++;
    }
    return (v['out'], turns);
  }

  for (var n = 1; n < 256; n++) {
    expect(log(n).$1, n.bitLength - 1, reason: 'log2 of $n');
  }
  expect(_trace(_regs(48, 1), 9).last, [1, 5]);
  _only('dv-log', (o) => int.parse(o) == log(100).$1);
  _only('dv-lines', (o) {
    final (out, turns) = log(60, log2, {
      for (final l in levers)
        if (o.contains(l)) l,
    });
    return out == 5 && turns == 5;
  });
  final zero = log2.replaceFirst("sumOut,W'(1)", "sumOut,W'(0)");
  expect(log(60, zero).$1, 6);
  expect(log(2, zero).$1, 2);
  _only('dv-zero', (o) => int.tryParse(o) == log(8, zero).$1);
  // Option ב of the exam: sum goes out, and the comparator is left without it.
  final second = log2
      .replaceFirst('assign out = iOut;', '')
      .replaceFirst('sum(sumOut,N', 'sum(out,N');
  expect(log(60, second).$1, isNot(5));
  _only('dv-one', (o) => '${_list(o)}' == '[${log(1).$2}, ${log(1).$1}]');

  // 49
  final fibo = Verilog(_fibo)
    ..['n'] = 6
    ..['reset'] = 1
    ..clock()
    ..['reset'] = 0
    ..clock()
    ..['go'] = 1
    ..clock();
  final rabbits = _regs(49, 1);
  for (final r in _trace(rabbits, 6)) {
    expect([fibo['out'], fibo['regC'], fibo['iReg']], r);
    if (r[2] < 6) fibo.clock();
  }
  expect((fibo['done'], fibo['out']), (1, 8));
  fibo.clock();
  expect(fibo['out'], 8);
  int fibonacci(int n) => n < 2 ? n : fibonacci(n - 1) + fibonacci(n - 2);
  _only('fb-run', (o) => int.parse(o) == fibonacci(7));
  _only(
    'fb-step',
    (o) => '${_values(o).values.toList()}' == '${rabbits.next([5, 8, 0], {}).take(2).toList()}',
  );
  words('fb-mux', 'c מתחיל מ-1, ואת זה reset לא יכול לתת');
  final asks = _regs(49);
  for (final script in [
    '0001000000100000001000',
    '0110011011110111111111',
    '1111111111111111111111',
  ]) {
    final v = Verilog(_asks);
    v
      ..['reset'] = 1
      ..clock()
      ..['reset'] = 0;
    var r = [0, 0];
    for (final d in script.split('')) {
      v['sumDone'] = int.parse(d);
      final says = asks.say!(r, {if (d == '1') 'sumDone'});
      final go = RegExp(r'sumGo=(\d)').firstMatch(says);
      if (go != null) expect(int.parse(go[1]!), v['sumGo'], reason: says);
      expect([v['seqReg'], v['sumMux']], r, reason: script);
      v.clock();
      r = asks.next(r, {if (d == '1') 'sumDone'});
    }
  }
  _only('iv-wait', (o) => int.parse(o) == asks.next([2, 0], {})[0]);
  words('iv-go', 'sum חוזר להתחלה רק כש-go יורד');
}
