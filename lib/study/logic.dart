import 'model.dart';

bool _value(Kind kind, List<bool> v) => switch (kind) {
  Kind.and => v.every((x) => x),
  Kind.nand => !v.every((x) => x),
  Kind.or => v.any((x) => x),
  Kind.nor => !v.any((x) => x),
  Kind.xor => v.where((x) => x).length.isOdd,
  Kind.xnor => v.where((x) => x).length.isEven,
  Kind.not => !v.first,
  Kind.mux => v[2] ? v[1] : v[0],
  Kind.dff => throw StateError('a flip-flop holds its value'),
};

/// Every wire's value, from the inputs and flip-flops that are [on].
Map<String, bool> settle(Circuit c, Set<String> on) {
  final v = {
    for (final (name, _, _) in c.inputs) name: on.contains(name),
    for (final g in c.gates) g.out: on.contains(g.out),
  };
  // Once per gate is enough for a change to pass through all of them.
  for (final _ in c.gates) {
    for (final g in c.gates.where((g) => g.kind != Kind.dff)) {
      v[g.out] = _value(g.kind, [for (final i in g.ins) v[i]!]);
    }
  }
  return v;
}

/// What is on after a clock edge: every flip-flop takes its d at the same time.
Set<String> tick(Circuit c, Set<String> on) {
  final v = settle(c, on);
  return {
    for (final (name, _, _) in c.inputs)
      if (on.contains(name)) name,
    for (final g in c.gates)
      if (g.kind == Kind.dff && v[g.ins.first]!) g.out,
  };
}

/// Adds, or with [invert] adds the complement and 1, as the circuit does.
/// [minus] subtracts by hand, with borrows.
Sum add(String x, String y, {bool minus = false, bool invert = false}) {
  final n = x.length;
  final sum = List.filled(n, 0), carry = List.filled(n, 0);
  var c = invert ? 1 : 0;
  for (var i = n - 1; i >= 0; i--) {
    final a = int.parse(x[i]), b = int.parse(y[i]) ^ (invert ? 1 : 0);
    final s = minus ? a - b - c : a + b + c;
    sum[i] = s & 1;
    c = carry[i] = s < 0 || s > 1 ? 1 : 0;
  }
  return (x: x, y: y, sum: sum.join(), carry: carry.join(), minus: minus || invert);
}

/// The value of [bits], also as two's complement.
int unsigned(String bits) => int.parse(bits, radix: 2);
int signed(String bits) => unsigned(bits) - (bits[0] == '1' ? 1 << bits.length : 0);

/// Where the machine goes from state [s] on [input].
int step(Machine m, int s, String input) => m.moves
    .firstWhere(
      (a) => a.from == s && (a.on.isEmpty || a.on.split(',').contains(input)),
      orElse: () => Move(s, s),
    )
    .to;

/// The inputs a machine knows, in order: 0, 1 or 00, 01, 10, 11.
List<String> inputsOf(Machine m) => {
  for (final a in m.moves)
    if (a.on.isNotEmpty) ...a.on.split(','),
}.toList()..sort();

// The parts of the library, on wires that are called m0, m1…

/// The number on the wires [name]0, [name]1…
int held(Set<String> on, String name) => on.fold(0, (n, wire) {
  final i = wire.startsWith(name) ? int.tryParse(wire.substring(name.length)) : null;
  return i == null ? n : n | 1 << i;
});

Set<String> _bits(String name, int value) => {
  for (var i = 0; value >> i > 0; i++)
    if (value >> i & 1 == 1) '$name$i',
};

/// s → m
Set<String> decoded(Set<String> on) => {'m${held(on, 's')}'};

/// The same with an enable, E.
Set<String> decodedE(Set<String> on) => on.contains('E') ? decoded(on) : {};

/// m → s, as the circuit does: every 1 adds its own bits.
Set<String> encoded(Set<String> on) {
  var s = 0;
  for (var m = held(on, 'm'), i = 0; m >> i > 0; i++) {
    if (m >> i & 1 == 1) s |= i;
  }
  return _bits('s', s);
}

/// d → s and v: the highest 1 wins.
Set<String> ranked(Set<String> on) {
  final d = held(on, 'd');
  return d == 0 ? {} : {'v', ..._bits('s', d.bitLength - 1)};
}

/// x, s → d
Set<String> muxed(Set<String> on) => {if (on.contains('x${held(on, 's')}')) 'd'};

/// x, s → d0, d1…
Set<String> demuxed(Set<String> on) => {if (on.contains('x')) 'd${held(on, 's')}'};

/// x, y → lt, eq, gt
Set<String> compared(Set<String> on) => {
  const ['lt', 'eq', 'gt'][held(on, 'x').compareTo(held(on, 'y')) + 1],
};
