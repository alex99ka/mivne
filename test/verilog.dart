/// Runs the Verilog that the lessons print, from its text: modules with
/// parameters, wires and arrays, for and if of generate, assign, and the parts
/// of the course's library. Every value starts at 0; there is no x and no z.
/// shortcut: what the lessons use and no more; an unknown thing throws.
class Verilog {
  Verilog(String source, {String? top, Map<String, int> params = const {}}) {
    _t = _tokens('$_library\n$source');
    final starts = _tokens(_library).length;
    String? first;
    for (var i = 0; i < _t.length; i++) {
      if (_t[i] != 'module') continue;
      _modules[_t[i + 1]] = i + 2;
      if (i >= starts) first ??= _t[i + 1];
    }
    _top = _Scope(null);
    if (top ?? first case final name?) {
      _i = _modules[name]!;
      _header(_top, params, null);
      _body(_top);
    } else {
      _loose = true;
      _i = starts;
      _body(_top);
    }
    _settle();
  }

  late final List<String> _t;
  var _i = 0;
  final _modules = <String, int>{};
  final _v = <int>[];
  final _run = <void Function()>[];
  final _ffs = <(int q, _Expr d)>[];
  late final _Scope _top;

  /// Lines with no module around them.
  var _loose = false;

  // From outside: a wire by its name, or one bit of it.

  /// In loose lines any name is a wire, also one they don't use.
  _Wire _named(String name) =>
      _top.wires[name] ??
      (_loose ? _declare(_top, name, (0, 0)) : throw ArgumentError('no wire $name'));

  List<int> _nets(String wire) {
    final m = RegExp(r'^(\w+)(?:\[(\d+)\])?$').firstMatch(wire)!;
    final w = _named(m[1]!);
    return m[2] == null ? w.all : [w.bit(int.parse(m[2]!))];
  }

  int operator [](String wire) => _read(_nets(wire));
  void operator []=(String wire, int value) {
    _write(_nets(wire), value);
    _settle();
  }

  /// The wires as one number, the first the highest.
  int number(List<String> wires) => wires.fold(0, (n, w) => 2 * n + this[w]);

  void clock() {
    final next = [for (final (q, d) in _ffs) (q, d.eval() & 1)];
    for (final (q, d) in next) {
      _v[q] = d;
    }
    _settle();
  }

  /// init, then what comes out on x2 x1 x0 in [n] cycles.
  List<int> series(int n, {Map<String, int> inputs = const {}}) {
    inputs.forEach((name, value) => this[name] = value);
    this['init'] = 1;
    this['init'] = 0;
    return [
      for (var i = 0; i < n; i++)
        () {
          final x = number(['x2', 'x1', 'x0']);
          clock();
          return x;
        }(),
    ];
  }

  int _read(List<int> nets) => nets.fold(0, (n, k) => 2 * n + _v[k]);
  void _write(List<int> nets, int value) {
    for (final (i, k) in nets.reversed.indexed) {
      _v[k] = value >> i & 1;
    }
  }

  void _settle() {
    for (var pass = 0; pass < 2000; pass++) {
      final before = [..._v];
      for (final f in _run) {
        f();
      }
      var same = true;
      for (var i = 0; same && i < before.length; i++) {
        same = before[i] == _v[i];
      }
      if (same) return;
    }
    throw StateError('the circuit never settles');
  }

  // Reading the text.

  String get _now => _i < _t.length ? _t[_i] : '';
  String _next() => _t[_i++];
  bool _got(String s) {
    if (_now != s) return false;
    _i++;
    return true;
  }

  void _want(String s) {
    if (_got(s)) return;
    throw FormatException('expected $s after ${_t.sublist(_i < 6 ? 0 : _i - 6, _i).join(' ')}');
  }

  /// `[a:b]`, or a single bit.
  (int, int) _range(_Scope s) {
    if (!_got('[')) return (0, 0);
    final a = _expr(s).eval();
    _want(':');
    final b = _expr(s).eval();
    _want(']');
    return (a, b);
  }

  _Wire _declare(_Scope s, String name, (int, int) range, [int count = 1]) {
    final width = (range.$1 - range.$2).abs() + 1;
    final from = _v.length;
    _v.addAll(List.filled(width * count, 0));
    return s.wires[name] = _Wire(from, width, range.$2, count);
  }

  /// The parameters and ports, then what the instance connects to them.
  void _header(_Scope s, Map<String, int> given, List<(String?, _Expr?)>? ports) {
    if (_got('#')) {
      _want('(');
      var k = 0;
      while (!_got(')')) {
        _got('parameter');
        final name = _next();
        _want('=');
        final own = _expr(s).eval();
        s.params[name] = given[name] ?? given['${k++}'] ?? own;
        _got(',');
      }
    }
    if (!_got('(')) return;
    final names = <(String, bool)>[];
    var out = false, wide = false;
    var range = (0, 0);
    while (!_got(')')) {
      if (_now == 'output' || _now == 'input') {
        out = _next() == 'output';
        _got('wire') || _got('logic') || _got('reg');
        wide = _now == '[';
        range = _range(s);
      }
      final name = _next();
      if (_now != '[') {
        _declare(s, name, range);
      } else if (wide) {
        final (a, b) = _range(s);
        _declare(s, name, range, (a - b).abs() + 1);
      } else {
        // `output y[5:0]`, as some of the sheets write it.
        _declare(s, name, _range(s));
      }
      names.add((name, out));
      _got(',');
    }
    _want(';');
    if (ports == null) return;
    for (final (k, (called, outer)) in ports.indexed) {
      final (name, isOut) = called == null ? names[k] : names.firstWhere((n) => n.$1 == called);
      if (outer == null) continue;
      final inner = s.wires[name]!.all;
      if (outer.nets case final nets? when nets.length == inner.length) {
        // Wire by wire: an array can be wider than a number.
        final (to, from) = isOut ? (nets, inner) : (inner, nets);
        _run.add(() {
          for (var i = 0; i < to.length; i++) {
            _v[to[i]] = _v[from[i]];
          }
        });
        continue;
      }
      _run.add(isOut ? () => _write(outer.nets!, _read(inner)) : () => _write(inner, outer.eval()));
    }
  }

  void _body(_Scope s) {
    while (_i < _t.length && _now != 'endmodule' && _now != 'module') {
      _item(s);
    }
  }

  void _skip() {
    if (_got('begin')) {
      if (_got(':')) _next();
      while (!_got('end')) {
        _skip();
      }
      return;
    }
    if (_now == 'for' || _now == 'if') {
      final isIf = _next() == 'if';
      _brackets();
      _skip();
      if (isIf && _got('else')) _skip();
      return;
    }
    while (_next() != ';') {}
  }

  void _brackets() {
    var depth = 0;
    do {
      final s = _next();
      if (s == '(') depth++;
      if (s == ')') depth--;
    } while (depth > 0);
  }

  void _item(_Scope s) {
    final word = _now;
    if (_got('generate') || _got('endgenerate') || _got(';')) return;
    if (_got('begin')) {
      if (_got(':')) _next();
      final inside = _Scope(s);
      while (!_got('end')) {
        _item(inside);
      }
      return;
    }
    if (_got('genvar')) {
      while (_next() != ';') {}
      return;
    }
    if (_got('parameter') || _got('localparam')) {
      final name = _next();
      _want('=');
      s.params[name] = _expr(s).eval();
      _want(';');
      return;
    }
    if (_got('wire') || _got('logic') || _got('reg')) {
      final range = _range(s);
      do {
        final name = _next();
        var count = 1;
        if (_got('[')) {
          count = _expr(s).eval();
          if (_got(':')) count = (count - _expr(s).eval()).abs() + 1;
          _want(']');
        }
        final w = _declare(s, name, range, count);
        if (_got('=')) _drive(w.all, _expr(s));
      } while (_got(','));
      _want(';');
      return;
    }
    if (_got('assign')) {
      final to = _expr(s, true);
      _want('=');
      _drive(to.nets!, _expr(s));
      _want(';');
      return;
    }
    if (_got('if')) {
      _want('(');
      final yes = _expr(s).eval() != 0;
      _want(')');
      yes ? _item(s) : _skip();
      if (_got('else')) yes ? _skip() : _item(s);
      return;
    }
    if (_got('for')) {
      _want('(');
      _got('genvar');
      final name = _next();
      final loop = _Scope(s);
      _want('=');
      loop.params[name] = _expr(s).eval();
      _want(';');
      final test = _i;
      for (var turn = 0; ; turn++) {
        if (turn > 300) throw StateError('a loop on $name that does not end');
        _i = test;
        final go = _expr(loop).eval() != 0;
        _want(';');
        _want(name);
        int then;
        if (_got('++')) {
          then = loop.params[name]! + 1;
        } else if (_got('--')) {
          then = loop.params[name]! - 1;
        } else {
          _want('=');
          then = _expr(loop).eval();
        }
        _want(')');
        if (!go) return _skip();
        _item(loop);
        loop.params[name] = then;
      }
    }
    _instance(s, word);
  }

  void _drive(List<int> nets, _Expr e) => _run.add(() => _write(nets, e.eval()));

  void _instance(_Scope s, String kind) {
    _next();
    final params = <String, int>{};
    if (_got('#')) {
      if (_got('(')) {
        for (var k = 0; !_got(')'); k++) {
          if (_got('.')) {
            final name = _next();
            _want('(');
            params[name] = _expr(s).eval();
            _want(')');
          } else {
            params['$k'] = _expr(s).eval();
          }
          _got(',');
        }
      } else {
        params['0'] = int.parse(_next());
      }
    }
    if (_now != '(') _next(); // its name
    _want('(');
    final ports = <(String?, _Expr?)>[];
    while (!_got(')')) {
      if (_got(',')) {
        ports.add((null, null));
        continue;
      }
      if (_got('.')) {
        final name = _next();
        _want('(');
        ports.add((name, _now == ')' ? null : _expr(s, true)));
        _want(')');
      } else {
        ports.add((null, _expr(s, true)));
      }
      if (_now != ')') _want(',');
    }
    _want(';');
    final gate = RegExp(r'^(and|or|xor|nand|nor|xnor|not|buf)(\d?Gate|Multi)$').firstMatch(kind);
    if (gate != null) {
      final ins = [for (final p in ports.skip(1)) p.$2!];
      final want = kind.endsWith('Multi')
          ? 1
          : gate[1] == 'not' || gate[1] == 'buf'
          ? 1
          : int.tryParse(kind[gate[1]!.length]) ?? 2;
      if (ins.length != want) throw FormatException('$kind with ${ins.length} inputs');
      final width = kind.endsWith('Multi') ? params['0'] ?? 1 : 1;
      _run.add(() {
        final bits = [
          for (final e in ins)
            for (var i = 0; i < width; i++) e.eval() >> i & 1,
        ];
        final ones = bits.where((b) => b == 1).length;
        final v = switch (gate[1]!) {
          'and' || 'nand' => ones == bits.length,
          'or' || 'nor' => ones > 0,
          'xor' || 'xnor' => ones.isOdd,
          _ => ones == 1,
        };
        final flip = const {'nand', 'nor', 'xnor', 'not'}.contains(gate[1]);
        _write(ports.first.$2!.nets!, v != flip ? 1 : 0);
      });
      return;
    }
    if (kind == 'dffi') {
      final [q, qn, d, set, reset, _] = [for (final p in ports) p.$2];
      final net = q!.nets!.single;
      _ffs.add((net, d!));
      _run.add(() {
        // set and reset don't wait for the clock.
        if (set!.eval() & 1 == 1) _v[net] = 1;
        if (reset!.eval() & 1 == 1) _v[net] = 0;
        if (qn != null) _write(qn.nets!, 1 - _v[net]);
      });
      return;
    }
    final at = _modules[kind] ?? (throw UnsupportedError('no module $kind'));
    final back = _i;
    _i = at;
    final inside = _Scope(null);
    _header(inside, params, ports);
    _body(inside);
    _i = back;
  }

  // Expressions.

  static const _levels = [
    ['||'],
    ['&&'],
    ['|'],
    ['^'],
    ['&'],
    ['==', '!=', '===', '!=='],
    ['<', '<=', '>', '>='],
    ['<<', '>>'],
    ['+', '-'],
    ['*', '/', '%'],
    ['**'],
  ];

  /// With [implicit], a name nobody declared is a new wire.
  _Expr _expr(_Scope s, [bool implicit = false]) {
    final test = _binary(s, 0, implicit);
    if (!_got('?')) return test;
    final yes = _expr(s);
    _want(':');
    final no = _expr(s);
    return _Expr(
      yes.width > no.width ? yes.width : no.width,
      () => test.eval() != 0 ? yes.eval() : no.eval(),
    );
  }

  _Expr _binary(_Scope s, int level, bool implicit) {
    if (level == _levels.length) return _unary(s, implicit);
    var a = _binary(s, level + 1, implicit);
    while (_levels[level].contains(_now)) {
      final op = _next(), x = a, y = _binary(s, level + 1, implicit);
      final one = level < 2 || level == 5 || level == 6;
      a = _Expr(one ? 1 : (x.width > y.width ? x.width : y.width), () {
        final p = x.eval(), q = y.eval();
        int bit(bool b) => b ? 1 : 0;
        return switch (op) {
          '||' => bit(p != 0 || q != 0),
          '&&' => bit(p != 0 && q != 0),
          '|' => p | q,
          '^' => p ^ q,
          '&' => p & q,
          '==' || '===' => bit(p == q),
          '!=' || '!==' => bit(p != q),
          '<' => bit(p < q),
          '<=' => bit(p <= q),
          '>' => bit(p > q),
          '>=' => bit(p >= q),
          '<<' => p << q,
          '>>' => p >> q,
          '+' => p + q,
          '-' => p - q,
          '*' => p * q,
          '/' => p ~/ q,
          '%' => p % q,
          _ => [for (var i = 0; i < q; i++) p].fold(1, (a, b) => a * b),
        };
      });
    }
    return a;
  }

  _Expr _unary(_Scope s, bool implicit) {
    if (_got('-')) {
      final e = _unary(s, implicit);
      return _Expr(e.width, () => -e.eval());
    }
    if (_got('~')) {
      final e = _unary(s, implicit);
      return _Expr(e.width, () => ~e.eval() & ((1 << e.width) - 1));
    }
    if (_got('!')) {
      final e = _unary(s, implicit);
      return _Expr(1, () => e.eval() == 0 ? 1 : 0);
    }
    if (_got('(')) {
      final e = _expr(s, implicit);
      _want(')');
      return e;
    }
    if (_got('{')) {
      final parts = <_Expr>[];
      while (!_got('}')) {
        final e = _expr(s, implicit);
        if (_got('{')) {
          final inside = _expr(s, implicit);
          _want('}');
          parts.addAll([for (var i = 0; i < e.eval(); i++) inside]);
        } else {
          parts.add(e);
        }
        _got(',');
      }
      return _Expr(
        parts.fold(0, (n, p) => n + p.width),
        () => parts.fold(0, (n, p) => n << p.width | p.eval() & ((1 << p.width) - 1)),
        parts.every((p) => p.nets != null) ? [for (final p in parts) ...p.nets!] : null,
      );
    }
    // A cast to a width: W'(0).
    if (_i + 1 < _t.length && _t[_i + 1] == "'") {
      final word = _next(), width = int.tryParse(word) ?? s.param(word)!;
      _next();
      _want('(');
      final e = _expr(s);
      _want(')');
      return _Expr(width, () => e.eval() & ((1 << width) - 1));
    }
    final word = _next();
    final sized = RegExp(r"^(\d*)'([bdh])(\w+)$").firstMatch(word);
    if (sized != null) {
      final v = int.parse(
        sized[3]!.replaceAll('_', ''),
        radix: const {'b': 2, 'd': 10, 'h': 16}[sized[2]]!,
      );
      return _Expr(int.tryParse(sized[1]!) ?? 32, () => v);
    }
    if (int.tryParse(word) case final v?) return _Expr(32, () => v);
    if (!RegExp(r'^[A-Za-z_]').hasMatch(word)) throw FormatException('unexpected $word');
    if (s.param(word) case final v?) return _Expr(32, () => v);
    var w = s.wire(word);
    if (w == null) {
      if (!implicit && !_loose) throw FormatException('nobody declared $word');
      w = _declare(s.module, word, _now == '[' ? (63, 0) : (0, 0));
    }
    final wire = w;
    if (wire.count > 1) {
      if (_now != '[') {
        return _of(wire.all);
      }
      _want('[');
      final i = _expr(s).eval();
      _want(']');
      if (_now != '[') return _of(wire.element(i));
      _want('[');
      final j = _expr(s).eval();
      _want(']');
      return _of([wire.element(i)[wire.width - 1 - (j - wire.low)]]);
    }
    if (!_got('[')) return _of(wire.all);
    final a = _expr(s).eval();
    if (_got(':')) {
      final b = _expr(s).eval();
      _want(']');
      return _of([for (var i = a; i >= b; i--) wire.bit(i)]);
    }
    _want(']');
    return _of([wire.bit(a)]);
  }

  _Expr _of(List<int> nets) => _Expr(nets.length, () => _read(nets), nets);
}

class _Expr {
  _Expr(this.width, this.eval, [this.nets]);
  final int width;
  final int Function() eval;

  /// The wires it is made of, the highest first, when it is only wires.
  final List<int>? nets;
}

class _Wire {
  _Wire(this.from, this.width, this.low, this.count);
  final int from, width, low, count;

  int bit(int i) {
    if (i < low || i >= low + width) throw RangeError('bit $i of a wire of $width');
    return from + i - low;
  }

  List<int> element(int i) => [for (var b = width - 1; b >= 0; b--) from + i * width + b];
  List<int> get all => [for (var b = width * count - 1; b >= 0; b--) from + b];
}

class _Scope {
  _Scope(this.outer);
  final _Scope? outer;
  final params = <String, int>{};
  final wires = <String, _Wire>{};
  _Scope get module => outer?.module ?? this;
  int? param(String name) => params[name] ?? outer?.param(name);
  _Wire? wire(String name) => wires[name] ?? outer?.wire(name);
}

List<String> _tokens(String source) => [
  for (final m in RegExp(
    r"\d*'[bdh]\w+|\d+|[A-Za-z_$]\w*|<=|>=|===|!==|==|!=|&&|\|\||<<|>>|\*\*|\+\+|--|\S",
  ).allMatches(source.replaceAll(RegExp(r'//.*|`.*'), '')))
    m[0]!,
];

/// The signatures of the course's library; the insides are written here again.
const _library = '''
module mux21(output d, input Sel, input a, input b);
  assign d = Sel ? b : a;
endmodule
module halfAdder(output f1, output f0, input x, input y);
  assign f1 = x & y;
  assign f0 = x ^ y;
endmodule
module fullAdder(output f1, output f0, input x, input y, input z);
  assign {f1, f0} = {1'b0, x} + {1'b0, y} + {1'b0, z};
endmodule
module FullAdder(output f1, output f0, input x, input y, input z);
  assign {f1, f0} = {1'b0, x} + {1'b0, y} + {1'b0, z};
endmodule
module binaryAdder #(parameter WIDTH = 1)(output cOut, output v, output [WIDTH-1:0] sum,
    input [WIDTH-1:0] x, input [WIDTH-1:0] y, input cIn);
  assign {cOut, sum} = {1'b0, x} + {1'b0, y} + {1'b0, cIn};
  assign v = (x[WIDTH-1] == y[WIDTH-1]) && (x[WIDTH-1] != sum[WIDTH-1]);
endmodule
module mux #(parameter SEL = 1)(output out, input [2**SEL-1:0] in, input [SEL-1:0] s);
  assign out = in >> s;
endmodule
module decoder #(parameter SEL = 1)(output [2**SEL-1:0] m, input [SEL-1:0] sel);
  assign m = 1 << sel;
endmodule
module decoderE #(parameter SEL = 1)(output [2**SEL-1:0] m, input [SEL-1:0] sel, input E);
  assign m = E ? 1 << sel : 0;
endmodule
module muxMulti #(parameter SEL = 1, WIDTH = 1)(output [WIDTH-1:0] out,
    input [WIDTH-1:0] in [2**SEL-1:0], input [SEL-1:0] sel);
  for (genvar i = 0; i < 2**SEL; i++) assign out = sel == i ? in[i] : out;
endmodule
module demux #(parameter SEL = 1)(output [2**SEL-1:0] out, input in, input [SEL-1:0] sel);
  assign out = in << sel;
endmodule
module register #(parameter WIDTH = 1)(output [WIDTH-1:0] out, input [WIDTH-1:0] in,
    input shiftIn, input right, input left, input down, input up,
    input load, input reset, input clk);
  wire [WIDTH-1:0] d;
  assign d = reset ? 0 : load ? in : up ? out + 1 : down ? out - 1
    : left ? {out, shiftIn} : right ? {shiftIn, out} >> 1 : out;
  for (genvar i = 0; i < WIDTH; i++) dffi f(out[i],, d[i], 1'b0, 1'b0, clk);
endmodule
module comparator #(parameter N = 1)(output lt, output eq, output gt,
    input [N-1:0] x, input [N-1:0] y);
  assign lt = x < y;
  assign eq = x == y;
  assign gt = x > y;
endmodule
''';
