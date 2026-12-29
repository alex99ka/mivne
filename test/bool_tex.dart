import 'tex_value.dart' show NotMaths;

/// The value of a Boolean formula as the lessons print it: + is or, letters
/// side by side or \cdot are and, \oplus is xor and a line above is not.
bool boolTex(String tex, Map<String, bool> vars) {
  final t = _tokens(tex);
  final p = _Bool(t, vars);
  final v = p.or();
  if (p.i < t.length) throw NotMaths('left over: ${t.sublist(p.i).join()} in $tex');
  return v;
}

/// The names in it: x, x_1, x_{10}.
Set<String> boolVars(String tex) => {
  for (final s in _tokens(tex))
    if (RegExp('^[a-zA-Z]').hasMatch(s)) s,
};

/// Every way to give [names] a value, the first name the highest bit.
Iterable<Map<String, bool>> assignments(List<String> names) sync* {
  for (var i = 0; i < 1 << names.length; i++) {
    yield {for (final (j, n) in names.indexed) n: i >> (names.length - 1 - j) & 1 == 1};
  }
}

/// The rows where [tex] is 1, numbered with the first of [names] highest.
Set<int> ones(String tex, List<String> names) => {
  for (final (i, v) in assignments(names).indexed)
    if (boolTex(tex, v)) i,
};

List<String> _tokens(String tex) => [
  for (final m in RegExp(
    r'\\[a-zA-Z]+|\\.|[a-zA-Z]_\{\w+\}|[a-zA-Z]_\w|\S',
  ).allMatches(tex.replaceAll(RegExp(r'\\[,!;: ]|\\(left|right)(?![a-zA-Z])'), '')))
    m[0]!.replaceAll(RegExp('[{}](?=.)|(?<=_.*)}'), ''),
];

class _Bool {
  _Bool(this.t, this.vars);
  final List<String> t;
  final Map<String, bool> vars;
  var i = 0;
  String get now => i < t.length ? t[i] : '';

  bool or() {
    var v = xor();
    while (now == '+') {
      i++;
      final w = xor();
      v = v || w;
    }
    return v;
  }

  bool xor() {
    var v = and();
    while (now == r'\oplus') {
      i++;
      v = and() != v;
    }
    return v;
  }

  bool and() {
    var v = one();
    while (true) {
      if (now == r'\cdot') {
        i++;
      } else if (!RegExp(r'^([a-zA-Z(01]|\\overline|\\bar)').hasMatch(now)) {
        return v;
      }
      final w = one();
      v = v && w;
    }
  }

  bool one() {
    final s = now;
    i++;
    if (s == r'\overline' || s == r'\bar') {
      if (now != '{') return !one();
      i++;
      final v = or();
      _close('}');
      return !v;
    }
    if (s == '(') {
      final v = or();
      _close(')');
      return v;
    }
    if (s == '0' || s == '1') return s == '1';
    return vars[s] ?? (throw NotMaths(s));
  }

  void _close(String what) {
    if (now != what) throw NotMaths('no $what');
    i++;
  }
}
