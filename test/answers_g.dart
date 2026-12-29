part of 'answers_test.dart';

// Chapter ז: the registers of the lectures, typed from the slides, against the
// drawings, the code on the cards and the options.

/// Slides 13, 20 and 32–36 of lecture 11.
const _slides = '''
module reg1bit(output out, input in, input load, input reset, input clk);
  wire d, q;
  dffi dff(q,,d,1'b0,1'b0,clk);
  assign out = q;
  wire [3:0] options;
  assign options[0] = q;
  assign options[1] = in;
  assign options[2] = 1'b0;
  assign options[3] = 1'b0;
  mux #(2) m(d,options,{reset,load});
endmodule
module regNbit #(parameter WIDTH=1)(output [WIDTH-1:0] out, input [WIDTH-1:0] in,
    input load, input reset, input clk);
  for (genvar i=0; i<WIDTH; i++) reg1bit r(out[i],in[i],load,reset,clk);
endmodule
''';
const _full = '''
module full #(parameter WIDTH=1)(output [WIDTH-1:0] out, input [WIDTH-1:0] in,
    input shiftIn, input right, input left, input down, input up,
    input load, input reset, input clk);
  wire realLoad;
  wire [WIDTH-1:0] d, value;
  regNbit #(WIDTH) rN(d, value, realLoad, reset, clk);
  assign out = d;
  assign realLoad = load | up | down | right | left;
  wire [4:0] sel;
  wire [WIDTH-1:0] options [31:0];
  muxMulti #(5,WIDTH) m(value, options, sel);
  assign sel[4] = load;
  assign sel[3] = up;
  assign sel[2] = down;
  assign sel[1] = left;
  assign sel[0] = right;
  wire [WIDTH-1:0] oneMore, oneLess;
  wire [WIDTH-1:0] shiftLeft, shiftRight;
  for (genvar i=16; i<32; i++) assign options[i] = in;
  for (genvar i=8; i<16; i++) assign options[i] = oneMore;
  for (genvar i=4; i<8; i++) assign options[i] = oneLess;
  for (genvar i=2; i<4; i++) assign options[i] = shiftLeft;
  assign options[1] = shiftRight;
  assign options[0] = d;
  binaryAdder #(WIDTH) a(,,oneMore,d,{{WIDTH-1{1'b0}},1'b1},1'b0);
  binaryAdder #(WIDTH) s(,,oneLess,d,{WIDTH{1'b1}},1'b0);
  assign shiftLeft[0] = shiftIn;
  for (genvar i=0; i<WIDTH-1; i++) assign shiftLeft[i+1] = d[i];
  assign shiftRight[WIDTH-1] = shiftIn;
  for (genvar i=0; i<WIDTH-1; i++) assign shiftRight[i] = d[i+1];
endmodule
''';

/// Every choice of [lines].
Iterable<Set<String>> _choices(List<String> lines) => [
  for (var i = 0; i < 1 << lines.length; i++)
    {
      for (final (k, l) in lines.indexed)
        if (i >> k & 1 == 1) l,
    },
];

/// One edge of [v] with [on] lit out of [lines].
void _edge(Verilog v, List<String> lines, Set<String> on) {
  for (final l in lines) {
    v[l] = on.contains(l) ? 1 : 0;
  }
  v.clock();
}

/// The code on card [i] of [lesson].
String _on_(int lesson, int i) =>
    lessonAt(lesson).cards[i].blocks.whereType<Code>().map((c) => c.text).join('\n');

/// The option whose text is [want], when nothing but words tells them apart.
int _digits(String o) => int.parse(RegExp(r'\d+').firstMatch(o)![0]!);

List<int> _list(String o) => [for (final m in RegExp(r'\d+').allMatches(o)) int.parse(m[0]!)];

void chapterG() {
  // The library of the simulator, and what the drawings do, are the lecture's.
  const lines = ['shiftIn', 'right', 'left', 'down', 'up', 'load', 'reset'];
  const ports = '(out,in,shiftIn,right,left,down,up,load,reset,clk)';
  final ours = Verilog('wire [3:0] out, in; register #(4) r$ports;');
  final theirs = Verilog(
    '$_slides$_full module t(output [3:0] out, input [3:0] in, ${lines.map((l) => 'input $l, ').join()}'
    'input clk); full #(4) r$ports; endmodule',
    top: 't',
  );
  for (final on in _choices(lines)) {
    for (final v in [0, 6, 9, 15]) {
      final after = [
        for (final m in [ours, theirs])
          () {
            m['in'] = v;
            _edge(m, lines, {'load'});
            m['in'] = 5;
            _edge(m, lines, on);
            return m['out'];
          }(),
        register4(v, on, put: 5),
      ];
      expect(after.toSet(), hasLength(1), reason: '$v $on: $after');
    }
  }

  // 38
  final printed = _printed(38).values.join('\n');
  final four = Verilog(
    '$printed module t(output [3:0] out, input [3:0] in, input load, input clk);'
    ' regNbit #(4) r(out,in,load,clk); endmodule',
    top: 't',
  );
  List<int> run(List<String> load, List<String> ins) => [
    for (final (i, l) in load.indexed)
      () {
        four['load'] = int.parse(l);
        four['in'] = int.parse(ins[i]);
        four.clock();
        return four['out'];
      }(),
  ];
  final walk = _blocks(38).whereType<Grid>().last.rows;
  expect(run(walk[1].sublist(1), walk[2].sublist(1)), [
    for (final o in walk[3].skip(1)) int.parse(o),
  ]);
  for (final l in ['0', '1']) {
    final [_, before] = _blocks(38).whereType<Regs>().single.start;
    run(['1'], ['$before']);
    expect(
      run([l], ['5']).single,
      _blocks(38).whereType<Regs>().single.next([5, before], {if (l == '1') 'load'})[1],
    );
  }
  run(['1'], ['0']);
  final given = _all['reg-wave']!.given.whereType<Grid>().single.rows;
  final seen = run(given[1].sublist(1), given[2].sublist(1));
  _only('reg-wave', (o) => '${_list(o)}' == '$seen');
  for (final (load, stays) in [(0, false), (1, true)]) {
    final v = Verilog(
      "wire d, q, in; wire [1:0] options; dffi f(q,,d,1'b0,1'b0,clk); ${code('reg-swap')}",
    );
    for (final (q, into) in [(0, 1), (1, 0)]) {
      v['q'] = q;
      v['in'] = into;
      v['load'] = load;
      v.clock();
      expect(v['q'], stays ? q : into);
    }
  }
  words('reg-swap', 'טוען כש-load=0 ושומר כש-load=1');
  expect(run(['1', '1', '1', '1'], ['3', '8', '0', '5']), [3, 8, 0, 5]);
  words('reg-always', 'ל-flip-flop רגיל');
  _only('reg-count', (o) => o.split(' ').first == '32' && o.endsWith('וקו אחד'));
  _only('reg-line', (o) {
    try {
      final v = Verilog(
        '${_printed(38)['reg1bit']} module t #(parameter WIDTH=4)(output [3:0] out, '
        'input [3:0] in, input load, input clk);'
        '${code('reg-line').replaceAll('?', _codes(o).single)} endmodule',
        top: 't',
      );
      v['load'] = 1;
      return [6, 9, 1].every((n) {
        v['in'] = n;
        v.clock();
        return v['out'] == n;
      });
    } on Object {
      return false;
    }
  });
  run(['1'], ['6']);
  four
    ..['in'] = 9
    ..['load'] = 1
    ..['load'] = 0
    ..clock();
  expect(four['out'], 6);
  words('reg-late', 'כלום, הערך נשאר');

  // 39: the register put together from the two cards of code.
  String second({String? real}) =>
      '''
$_slides module register #(parameter WIDTH=1)(output [WIDTH-1:0] out,
    input [WIDTH-1:0] in, input down, input up, input load, input reset, input clk);
  wire realLoad; wire [WIDTH-1:0] value, d, oneMore, oneLess, options [7:0];
  for (genvar i=4; i<8; i++) assign options[i] = in;
  for (genvar i=2; i<4; i++) assign options[i] = oneMore;
  assign options[1] = oneLess; assign options[0] = d;
  ${real == null ? _on_(39, 2) : _on_(39, 2).replaceFirst('or3Gate o(realLoad,load,up,down);', real)}
  ${_on_(39, 3)}
endmodule ''';
  const some = ['load', 'reset', 'up', 'down'];
  Verilog small([String? real]) => Verilog(
    '${second(real: real)} module t(output [3:0] out, input [3:0] in, input down, input up,'
    ' input load, input reset, input clk); register #(4) r(out,in,down,up,load,reset,clk); endmodule',
    top: 't',
  );
  final counter = small();
  final drawn = _blocks(39).whereType<Regs>().single;
  expect(drawn.lines, some);
  for (final on in _choices(some)) {
    for (var v = 0; v < 16; v++) {
      counter['in'] = v;
      _edge(counter, some, {'load'});
      counter['in'] = 9;
      _edge(counter, some, on);
      expect(counter['out'], drawn.next([9, v], on)[1], reason: '$v $on');
    }
  }
  final stuck = small('assign realLoad = load;')..['in'] = 6;
  _edge(stuck, some, {'load'});
  stuck['in'] = 3;
  _edge(stuck, some, {'up'});
  expect(stuck['out'], 6);
  words('ud-real', 'האוגר לא ישתנה');
  var at = 14;
  for (final l in code('ud-walk').split(', ')) {
    at = register4(at, {l});
  }
  _only('ud-walk', (o) => int.parse(o) == at);
  _only('ud-less', (o) {
    final add = _base2(_codes(o).single);
    return [for (var v = 0; v < 256; v++) (v + add) % 256 == (v - 1) % 256].every((x) => x);
  });
  final both = Verilog("wire d, q, in; wire [3:0] options; ${code('ud-both')}");
  for (final q in [0, 1]) {
    both
      ..['q'] = q
      ..['in'] = 1
      ..['load'] = 1
      ..['reset'] = 1;
    expect(both['d'], 0);
  }
  words('ud-both', '0');
  _only('ud-wrap', (o) => int.parse(o) == 10 % 8);
  List<int> nines(String last) {
    final v = Verilog(
      '${second()} module t(output [3:0] q, input init, input clk); wire nine, zero, more;'
      "${_on_(39, 4).replaceFirst("4'd9", last)} endmodule",
      top: 't',
    );
    v
      ..['init'] = 1
      ..clock()
      ..['init'] = 0;
    return [
      for (var i = 0; i < 20; i++)
        () {
          final q = v['q'];
          v.clock();
          return q;
        }(),
    ];
  }

  expect(nines("4'd9"), [for (var i = 0; i < 20; i++) i % 10]);
  final twelve = nines(RegExp(r"4'd12").firstMatch(_all['ud-mod']!.text)![0]!).toSet();
  _only('ud-mod', (o) {
    final [from, to, n] = _list(o);
    return from == twelve.reduce(min) && to == twelve.reduce(max) && n == twelve.length;
  });

  // 40
  List<int> five(String text, String first) {
    final v = Verilog(
      'module t(output [2:0] q, input init, input clk); wire [2:0] d; wire eq;'
      '${[for (var i = 0; i < 3; i++) 'dffi f$i(q[$i],,d[$i],${first[2 - i] == '1' ? "init,1'b0" : "1'b0,init"},clk);'].join()}'
      '$text endmodule',
    );
    v
      ..['init'] = 1
      ..['init'] = 0;
    return [
      for (var i = 0; i < 12; i++)
        () {
          final q = v['q'];
          v.clock();
          return q;
        }(),
    ];
  }

  expect(five(_on_(40, 0), '001'), [for (var i = 0; i < 12; i++) i % 5 + 1]);
  final range = five(code('st-range'), '010');
  _only('st-range', (o) {
    final l = _list(o);
    return [for (var i = 0; i < 12; i++) range[i] == l[i % l.length]].every((x) => x);
  });
  const lever = ['Count', 'UD', 'Step', 'load', 'reset'];
  Verilog jumps(String text) => Verilog(
    '$_slides module t #(parameter WIDTH=4)(output [3:0] out, input [3:0] in,'
    ' ${lever.map((l) => 'input $l, ').join()}input clk); $text endmodule',
    top: 't',
  );
  int jump(Verilog v, int from, Set<String> on) {
    v['in'] = from;
    _edge(v, lever, {'load'});
    v['in'] = 7;
    _edge(v, lever, on);
    return v['out'];
  }

  final right = jumps(_on_(40, 4));
  final steps = _blocks(40).whereType<Regs>().single;
  for (final on in _choices(lever.take(3).toList())) {
    for (var v = 0; v < 16; v++) {
      expect(jump(right, v, on), steps.next([v], on).single, reason: '$v $on');
      expect(jump(right, v, {...on, 'load'}), 7);
      expect(jump(right, v, {...on, 'reset'}), 0);
    }
  }
  expect(jump(right, 9, {'Count', 'Step'}), 4);
  for (final [ud, step, bits, by] in _rows(_blocks(40).whereType<Grid>().last)) {
    final add = _base2(_codes(bits).single);
    final n = int.parse(_bare(by));
    expect(n, (step == '1' ? 5 : 1) * (ud == '1' ? 1 : -1));
    expect((n - add) % 16, 0);
  }
  _only('st-wrap', (o) => int.parse(o) == jump(right, 14, {'Count', 'UD', 'Step'}));
  _only('st-minus', (o) => (9 + _base2(_codes(o).single)) % 16 == 4);
  final noCarry = jumps(_on_(40, 4).replaceFirst('out,y,down);', "out,y,1'b0);"));
  expect(jump(noCarry, 9, {'Count'}), 7);
  words('st-cin', 'יורדים ב-2');
  _only('st-go', (o) {
    final v = jumps(
      _on_(40, 4).replaceFirst(
        'orGate o(go,load,Count);',
        code('st-go').split('\n').first.replaceFirst('?', _codes(o).single),
      ),
    );
    return _choices(lever).every(
      (on) => on.contains('load') && on.contains('reset') || jump(v, 9, on) == jump(right, 9, on),
    );
  });
  final [_, ud, step] = _all['st-seq']!.given.whereType<Grid>().single.rows;
  var out = 0;
  final trail = [
    for (var i = 1; i < ud.length; i++)
      out = steps.next([out], {'Count', if (ud[i] == '1') 'UD', if (step[i] == '1') 'Step'}).single,
  ];
  _only('st-seq', (o) => '${_list(o)}' == '$trail');

  // 41
  final table = _rows(_blocks(41).whereType<Grid>().single);
  for (final [line, _, bits] in table) {
    expect(_codes(bits).single, _wide(register4(6, {line, 'shiftIn'}), 4));
  }
  for (var v = 0; v < 16; v++) {
    for (final s in [0, 1]) {
      final put = {if (s == 1) 'shiftIn'};
      expect(register4(v, {'left', ...put}), (2 * v + s) % 16);
      expect(register4(v, {'right', ...put}), v ~/ 2 + s * 8);
    }
  }
  _only('sh-left', (o) => _codes(o).single == _wide(register4(11, {'left'}), 4));
  var q = 0;
  for (final b in [1, 0, 1, 1]) {
    q = register4(q, {'left', if (b == 1) 'shiftIn'});
  }
  _only('sh-serial', (o) => _codes(o).single == _wide(q, 4));
  _only('sh-div', (o) => int.parse(o) == 45 ~/ 4);
  final eight = Verilog('wire [7:0] out, in; ${code('sh-line')}');
  for (final v in [0, 5, 200]) {
    eight
      ..['in'] = v
      ..['init'] = 1
      ..clock()
      ..['init'] = 0
      ..['go'] = 1
      ..clock()
      ..['go'] = 0;
    expect(eight['out'], (2 * v + 1) % 256);
  }
  words('sh-line', 'מזיז שמאלה ומכניס 1');
  final four41 = code('sh-which').split(RegExp(r'// \d\n')).skip(1).toList();
  _only('sh-which', (o) {
    final v = Verilog('wire [3:0] q; ${four41[_digits(o) - 1]}');
    final after = [
      for (final on in ['a', 'b', 'b', 'a', 'b'])
        () {
          _edge(v, ['a', 'b'], {on});
          return v['q'];
        }(),
    ];
    return '$after' == '[0, 15, 14, 0, 15]';
  });
  _only(
    'sh-sign',
    (o) => [
      for (var v = 0; v < 16; v++)
        () {
          final bit = switch (_codes(o).single) {
            'out[W-1]' => v >> 3,
            'out[0]' => v & 1,
            final c => c == "1'b1" ? 1 : 0,
          };
          return signed(_wide(register4(v, {'right', if (bit == 1) 'shiftIn'}), 4)) ==
              (signed(_wide(v, 4)) / 2).floor();
        }(),
    ].every((x) => x),
  );
  final exam = Verilog(
    'module t #(parameter W=8)(output [7:0] sumOut, output [7:0] iOut, input [7:0] N,'
    ' input sumStart, input sumShift, input iInc, input iClear, input clk);${_on_(41, 4)} endmodule',
  );
  const levers = ['sumStart', 'sumShift', 'iInc', 'iClear'];
  exam['N'] = 60;
  _edge(exam, levers, {'sumStart', 'iClear'});
  expect((exam['sumOut'], exam['iOut']), (60, 0));
  _edge(exam, levers, {'sumShift', 'iInc'});
  expect((exam['sumOut'], exam['iOut']), (30, 1));
  _edge(exam, levers, {'iClear'});
  expect((exam['sumOut'], exam['iOut']), (30, 0));
}
