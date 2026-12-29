/// RV64 the way the course writes it: assembly text in, registers, memory and
/// machine code out. Lessons step through it, and the tests run every program
/// a lesson shows.
/// shortcut: a large `li` and `la` count as one instruction and have no code,
/// until a lesson has to show what they turn into.
library;

import 'model.dart';

const _names = [
  ...['zero', 'ra', 'sp', 'gp', 'tp', 't0', 't1', 't2', 's0', 's1'],
  ...['a0', 'a1', 'a2', 'a3', 'a4', 'a5', 'a6', 'a7'],
  ...['s2', 's3', 's4', 's5', 's6', 's7', 's8', 's9', 's10', 's11'],
  ...['t3', 't4', 't5', 't6'],
];

/// The number of a register, by either of its names.
int reg(String name) {
  final n = name == 'fp' ? 8 : _names.indexOf(name);
  if (n >= 0) return n;
  final m = RegExp(r'^x(\d+)$').firstMatch(name);
  final x = m == null ? 32 : int.parse(m[1]!);
  if (x > 31) throw FormatException('no register', name);
  return x;
}

/// Format, opcode, funct3, funct7. A shift by a constant is `H`, a load `L`.
const operations = <String, (String, int, int, int)>{
  'add': ('R', 0x33, 0, 0),
  'sub': ('R', 0x33, 0, 0x20),
  'sll': ('R', 0x33, 1, 0),
  'slt': ('R', 0x33, 2, 0),
  'sltu': ('R', 0x33, 3, 0),
  'xor': ('R', 0x33, 4, 0),
  'srl': ('R', 0x33, 5, 0),
  'sra': ('R', 0x33, 5, 0x20),
  'or': ('R', 0x33, 6, 0),
  'and': ('R', 0x33, 7, 0),
  'mul': ('R', 0x33, 0, 1),
  'mulh': ('R', 0x33, 1, 1),
  'mulhsu': ('R', 0x33, 2, 1),
  'mulhu': ('R', 0x33, 3, 1),
  'div': ('R', 0x33, 4, 1),
  'divu': ('R', 0x33, 5, 1),
  'rem': ('R', 0x33, 6, 1),
  'remu': ('R', 0x33, 7, 1),
  'addi': ('I', 0x13, 0, 0),
  'slli': ('H', 0x13, 1, 0),
  'slti': ('I', 0x13, 2, 0),
  'sltiu': ('I', 0x13, 3, 0),
  'xori': ('I', 0x13, 4, 0),
  'srli': ('H', 0x13, 5, 0),
  'srai': ('H', 0x13, 5, 0x20),
  'ori': ('I', 0x13, 6, 0),
  'andi': ('I', 0x13, 7, 0),
  'lb': ('L', 0x03, 0, 0),
  'lh': ('L', 0x03, 1, 0),
  'lw': ('L', 0x03, 2, 0),
  'ld': ('L', 0x03, 3, 0),
  'lbu': ('L', 0x03, 4, 0),
  'lhu': ('L', 0x03, 5, 0),
  'lwu': ('L', 0x03, 6, 0),
  'jalr': ('L', 0x67, 0, 0),
  'sb': ('S', 0x23, 0, 0),
  'sh': ('S', 0x23, 1, 0),
  'sw': ('S', 0x23, 2, 0),
  'sd': ('S', 0x23, 3, 0),
  'beq': ('B', 0x63, 0, 0),
  'bne': ('B', 0x63, 1, 0),
  'blt': ('B', 0x63, 4, 0),
  'bge': ('B', 0x63, 5, 0),
  'bltu': ('B', 0x63, 6, 0),
  'bgeu': ('B', 0x63, 7, 0),
  'lui': ('U', 0x37, 0, 0),
  'auipc': ('U', 0x17, 0, 0),
  'jal': ('J', 0x6f, 0, 0),
};

/// What the assembler turns a pseudo instruction into. The slides spell some
/// branches with a q (bneq), and those are here too.
(String, List<String>) _plain(String op, List<String> a) => switch ((op, a)) {
  ('nop', []) => ('addi', ['x0', 'x0', '0']),
  ('mv', [final d, final s]) => ('addi', [d, s, '0']),
  ('not', [final d, final s]) => ('xori', [d, s, '-1']),
  ('neg', [final d, final s]) => ('sub', [d, 'x0', s]),
  ('seqz', [final d, final s]) => ('sltiu', [d, s, '1']),
  ('snez', [final d, final s]) => ('sltu', [d, 'x0', s]),
  ('sgt', [final d, final p, final q]) => ('slt', [d, q, p]),
  ('beqz', [final s, final to]) => ('beq', [s, 'x0', to]),
  ('bnez', [final s, final to]) => ('bne', [s, 'x0', to]),
  ('bltz', [final s, final to]) => ('blt', [s, 'x0', to]),
  ('bgez', [final s, final to]) => ('bge', [s, 'x0', to]),
  ('bgtz', [final s, final to]) => ('blt', ['x0', s, to]),
  ('blez', [final s, final to]) => ('bge', ['x0', s, to]),
  ('bneq', _) => ('bne', a),
  ('bgeq', _) => ('bge', a),
  ('bgequ', _) => ('bgeu', a),
  ('bgt', [final p, final q, final to]) => ('blt', [q, p, to]),
  ('bgtu', [final p, final q, final to]) => ('bltu', [q, p, to]),
  ('ble' || 'bleq', [final p, final q, final to]) => ('bge', [q, p, to]),
  ('bleu' || 'blequ', [final p, final q, final to]) => ('bgeu', [q, p, to]),
  ('b', [final to]) => ('beq', ['x0', 'x0', to]),
  ('j', [final to]) => ('jal', ['x0', to]),
  ('jal' || 'call', [final to]) => ('jal', ['x1', to]),
  ('jr', [final s]) => ('jalr', ['x0', '0($s)']),
  ('ret', []) => ('jalr', ['x0', '0(x1)']),
  ('li', [final d, final n]) when _fits(_number(n), 12) => ('addi', [d, 'x0', n]),
  _ => (op, a),
};

int _number(String s) => int.tryParse(s) ?? (throw FormatException('not a number', s));
bool _fits(int n, int bits) => n >= -(1 << bits - 1) && n < 1 << bits - 1;

/// One instruction, after the assembler: no labels and no pseudo names left.
class Ins {
  const Ins(this.op, {this.rd = 0, this.rs1 = 0, this.rs2 = 0, this.imm = 0, this.line = 0});

  /// From its text. [at] is its address and [labels] the addresses of the
  /// labels it may name.
  factory Ins.parse(String text, {int at = 0, Map<String, int> labels = const {}, int line = 0}) {
    final m = RegExp(r'^(\w+)\s*(.*)$').firstMatch(text.trim())!;
    final written = [
      for (final s in m[2]!.split(','))
        if (s.trim().isNotEmpty) s.trim(),
    ];
    final (op, a) = _plain(m[1]!, written);
    int offset(String to) => labels.containsKey(to) ? labels[to]! - at : _number(to);
    (int, int) place(String s) {
      final p = RegExp(r'^(-?\w*)\((\w+)\)$').firstMatch(s);
      if (p == null) throw FormatException('not offset(register)', text);
      return (p[1]!.isEmpty ? 0 : _number(p[1]!), reg(p[2]!));
    }

    if (op == 'li' || op == 'la') {
      return Ins(op, rd: reg(a[0]), imm: labels[a[1]] ?? _number(a[1]), line: line);
    }
    final format = operations[op]?.$1 ?? (throw FormatException('no instruction', text));
    final want = const {'L': 2, 'S': 2, 'U': 2, 'J': 2}[format] ?? 3;
    if (a.length != want) throw FormatException('$want operands, not ${a.length}', text);
    final ins = switch (format) {
      'R' => Ins(op, rd: reg(a[0]), rs1: reg(a[1]), rs2: reg(a[2]), line: line),
      'I' || 'H' => Ins(op, rd: reg(a[0]), rs1: reg(a[1]), imm: _number(a[2]), line: line),
      'L' => Ins(op, rd: reg(a[0]), rs1: place(a[1]).$2, imm: place(a[1]).$1, line: line),
      'S' => Ins(op, rs2: reg(a[0]), rs1: place(a[1]).$2, imm: place(a[1]).$1, line: line),
      'B' => Ins(op, rs1: reg(a[0]), rs2: reg(a[1]), imm: offset(a[2]), line: line),
      'U' => Ins(op, rd: reg(a[0]), imm: _number(a[1]), line: line),
      _ => Ins(op, rd: reg(a[0]), imm: offset(a[1]), line: line),
    };
    final fits = switch (format) {
      'I' || 'L' || 'S' => _fits(ins.imm, 12),
      'H' => ins.imm >= 0 && ins.imm < 64,
      'B' => _fits(ins.imm, 13) && ins.imm.isEven,
      'U' => ins.imm >= 0 && ins.imm < 1 << 20,
      'J' => _fits(ins.imm, 21) && ins.imm.isEven,
      _ => true,
    };
    if (!fits) throw FormatException('the constant does not fit', text);
    return ins;
  }

  /// From its 32 bits.
  factory Ins.decode(int word) {
    int f(int high, int low) => word >> low & (1 << high - low + 1) - 1;
    int s(int n, int bits) => n.toSigned(bits);
    for (final MapEntry(key: op, value: (format, code, f3, f7)) in operations.entries) {
      if (f(6, 0) != code) continue;
      if (!'UJ'.contains(format) && f(14, 12) != f3) continue;
      if (format == 'R' && f(31, 25) != f7) continue;
      if (format == 'H' && f(31, 26) != f7 >> 1) continue;
      final (rd, rs1, rs2) = (f(11, 7), f(19, 15), f(24, 20));
      return switch (format) {
        'R' => Ins(op, rd: rd, rs1: rs1, rs2: rs2),
        'H' => Ins(op, rd: rd, rs1: rs1, imm: f(25, 20)),
        'I' || 'L' => Ins(op, rd: rd, rs1: rs1, imm: s(f(31, 20), 12)),
        'S' => Ins(op, rs1: rs1, rs2: rs2, imm: s(f(31, 25) << 5 | rd, 12)),
        'B' => Ins(
          op,
          rs1: rs1,
          rs2: rs2,
          imm: s(f(31, 31) << 12 | f(7, 7) << 11 | f(30, 25) << 5 | f(11, 8) << 1, 13),
        ),
        'U' => Ins(op, rd: rd, imm: f(31, 12)),
        _ => Ins(
          op,
          rd: rd,
          imm: s(f(31, 31) << 20 | f(19, 12) << 12 | f(20, 20) << 11 | f(30, 21) << 1, 21),
        ),
      };
    }
    throw FormatException('no instruction', word.toRadixString(16));
  }

  final String op;
  final int rd, rs1, rs2, imm;

  /// In the text it came from, from 1.
  final int line;

  String get format => operations[op]!.$1;

  /// Its fields from the left, each with its width.
  List<(String, int width, int value)> get fields {
    final (format, code, f3, f7) = operations[op]!;
    int i(int high, int low) => imm >> low & (1 << high - low + 1) - 1;
    return switch (format) {
      'R' => [
        ('fnc7', 7, f7),
        ('rs2', 5, rs2),
        ('rs1', 5, rs1),
        ('fnc3', 3, f3),
        ('rd', 5, rd),
        ('opcode', 7, code),
      ],
      'I' || 'L' => [
        ('imm[11:0]', 12, i(11, 0)),
        ('rs1', 5, rs1),
        ('fnc3', 3, f3),
        ('rd', 5, rd),
        ('opcode', 7, code),
      ],
      'H' => [
        ('fnc6', 6, f7 >> 1),
        ('shamt', 6, imm),
        ('rs1', 5, rs1),
        ('fnc3', 3, f3),
        ('rd', 5, rd),
        ('opcode', 7, code),
      ],
      'S' => [
        ('imm[11:5]', 7, i(11, 5)),
        ('rs2', 5, rs2),
        ('rs1', 5, rs1),
        ('fnc3', 3, f3),
        ('imm[4:0]', 5, i(4, 0)),
        ('opcode', 7, code),
      ],
      'B' => [
        ('imm[12|10:5]', 7, i(12, 12) << 6 | i(10, 5)),
        ('rs2', 5, rs2),
        ('rs1', 5, rs1),
        ('fnc3', 3, f3),
        ('imm[4:1|11]', 5, i(4, 1) << 1 | i(11, 11)),
        ('opcode', 7, code),
      ],
      'U' => [('imm[31:12]', 20, imm), ('rd', 5, rd), ('opcode', 7, code)],
      _ => [
        ('imm[20|10:1|11|19:12]', 20, i(20, 20) << 19 | i(10, 1) << 9 | i(11, 11) << 8 | i(19, 12)),
        ('rd', 5, rd),
        ('opcode', 7, code),
      ],
    };
  }

  int get word => fields.fold(0, (w, f) => w << f.$2 | f.$3);
  String get hex => '0x${word.toRadixString(16).toUpperCase().padLeft(8, '0')}';

  @override
  String toString() => switch (operations[op]?.$1) {
    'R' => '$op x$rd, x$rs1, x$rs2',
    'I' || 'H' => '$op x$rd, x$rs1, $imm',
    'L' => '$op x$rd, $imm(x$rs1)',
    'S' => '$op x$rs2, $imm(x$rs1)',
    'B' => '$op x$rs1, x$rs2, $imm',
    _ => '$op x$rd, $imm',
  };
}

/// What a field of the instruction says, in a sentence.
String about(Ins i, String field) {
  final format = i.format;
  final kind = switch (format) {
    'R' => 'פעולה בין שני אוגרים, פורמט R',
    'I' || 'H' => 'פעולה עם קבוע, פורמט I',
    'L' when i.op == 'jalr' => '`jalr`, פורמט I',
    'L' => 'טעינה, פורמט I',
    'S' => 'שמירה, פורמט S',
    'B' => 'הסתעפות, פורמט B',
    'U' => '`${i.op}`, פורמט U',
    _ => '`jal`, פורמט J',
  };
  final whole = switch (format) {
    'U' => '`0x${i.imm.toRadixString(16).toUpperCase()}`',
    _ => '\$${i.imm}\$',
  };
  return switch (field) {
    'opcode' =>
      'opcode הוא `0x${operations[i.op]!.$2.toRadixString(16).padLeft(2, '0').toUpperCase()}`: $kind.',
    'rd' => 'rd הוא ${i.rd}: כותבים ל-`x${i.rd}`.',
    'rs1' when 'LS'.contains(format) => 'rs1 הוא ${i.rs1}: הכתובת מתחילה מ-`x${i.rs1}`.',
    'rs1' => 'rs1 הוא ${i.rs1}: המקור הראשון הוא `x${i.rs1}`.',
    'rs2' when format == 'S' => 'rs2 הוא ${i.rs2}: שומרים את `x${i.rs2}`.',
    'rs2' => 'rs2 הוא ${i.rs2}: המקור השני הוא `x${i.rs2}`.',
    'fnc3' when format == 'R' =>
      'fnc3 הוא ${operations[i.op]!.$3}. יחד עם fnc7 הוא בוחר את `${i.op}`.',
    'fnc3' => 'fnc3 הוא ${operations[i.op]!.$3}, והוא בוחר את `${i.op}`.',
    'fnc7' || 'fnc6' =>
      '$field הוא `0x${(field == 'fnc7' ? operations[i.op]!.$4 : operations[i.op]!.$4 >> 1).toRadixString(16).padLeft(2, '0')}`. '
          'הוא מבדיל בין פעולות עם אותו fnc3.',
    'shamt' => 'גודל ההזזה: \$${i.imm}\$.',
    _ when 'SBJ'.contains(format) => 'חלק מהקבוע. הקבוע כולו הוא $whole.',
    _ => 'הקבוע הוא $whole.',
  };
}

/// The machine of a lesson, before its first line.
Cpu start(Asm b) => Cpu(
  b.text,
  regs: {for (final (r, _, value) in b.regs) r: value},
  mem: {for (final (at, _, size, value) in b.mem) at: (size, value)},
);

/// What the next line is about to do, in a sentence. [name] is how the lesson
/// calls a register.
String said(Cpu c, String Function(int r) name) {
  final i = c.next;
  final at = c.x[i.rs1] + i.imm;
  final after = Cpu.copy(c)..step();
  final got = '${name(i.rd)} מקבל \$${after.x[i.rd]}\$';
  final label = c.labels.entries.where((l) => l.value == after.pc).firstOrNull?.key;
  final to = after.done
      ? 'קופצים אל הסוף'
      : 'קופצים אל ${label == null ? 'שורה \$${after.next.line}\$' : '`$label`'}';
  return switch (operations[i.op]?.$1) {
    'S' => 'כותבים \$${c.x[i.rs2]}\$ לכתובת \$$at\$.',
    'B' when after.pc == c.pc + 4 => 'התנאי לא מתקיים, ממשיכים לשורה הבאה.',
    'B' when i.rs1 == i.rs2 => '$to.',
    'B' => 'התנאי מתקיים, $to.',
    'J' when i.rd != 0 => '$got, הכתובת לחזרה. $to.',
    'J' => '$to.',
    'L' when i.op == 'jalr' => 'חוזרים לכתובת \$${after.pc}\$.',
    'L' => 'קוראים מכתובת \$$at\$: $got.',
    _ => '$got.',
  };
}

/// Runs a program. It starts at the first line and stops when it leaves the
/// text; `ra` starts there, so a lone function stops when it returns.
class Cpu {
  Cpu(String source, {Map<String, int> regs = const {}, Map<int, (int, int)> mem = const {}}) {
    final texts = <(String, int)>[];
    for (final (i, line) in source.split('\n').indexed) {
      var rest = line.replaceFirst(RegExp(r'(//|#).*'), '').trim();
      if (RegExp(r'^(\w+)\s*:+\s*').firstMatch(rest) case final m?) {
        labels[m[1]!] = 4 * texts.length;
        rest = rest.substring(m.end);
      }
      if (rest.isNotEmpty) texts.add((rest, i + 1));
    }
    program = [
      for (final (i, (text, line)) in texts.indexed)
        Ins.parse(text, at: 4 * i, labels: labels, line: line),
    ];
    this['ra'] = end;
    this['sp'] = 0x10000;
    regs.forEach((r, n) => this[r] = n);
    mem.forEach((at, cell) => store(at, cell.$1, cell.$2));
  }

  /// The same machine at the same moment.
  Cpu.copy(Cpu c) : program = c.program, pc = c.pc {
    labels.addAll(c.labels);
    x.setAll(0, c.x);
    memory.addAll(c.memory);
  }

  late final List<Ins> program;

  /// Where each label stands.
  final labels = <String, int>{};
  final x = List.filled(32, 0);

  /// A byte an address; what was never written is 0.
  final memory = <int, int>{};
  int pc = 0;

  int get end => 4 * program.length;
  bool get done => pc < 0 || pc >= end;
  Ins get next => program[pc ~/ 4];

  int operator [](String r) => x[reg(r)];
  void operator []=(String r, int n) => _set(reg(r), n);
  void _set(int r, int n) {
    if (r != 0) x[r] = n;
  }

  int load(int at, int size, {bool signed = true}) {
    var n = 0;
    for (var i = size - 1; i >= 0; i--) {
      n = n << 8 | (memory[at + i] ?? 0);
    }
    return size == 8 || !signed ? n : n.toSigned(8 * size);
  }

  void store(int at, int size, int n) {
    for (var i = 0; i < size; i++) {
      memory[at + i] = n >> 8 * i & 255;
    }
  }

  void run([int limit = 100000]) {
    for (var i = 0; !done; i++) {
      if (i == limit) throw StateError('still running after $limit steps');
      step();
    }
  }

  static bool _below(int a, int b) => a ^ 1 << 63 < (b ^ 1 << 63);
  static BigInt _big(int n, bool signed) => signed ? BigInt.from(n) : BigInt.from(n).toUnsigned(64);
  static int _high(int a, int b, bool sa, bool sb) =>
      (_big(a, sa) * _big(b, sb) >> 64).toSigned(64).toInt();

  void step() {
    final i = next;
    final (a, b) = (x[i.rs1], x[i.rs2]);
    var to = pc + 4;
    int alu(String op, int b) => switch (op) {
      'add' => a + b,
      'sub' => a - b,
      'sll' => a << (b & 63),
      'slt' => a < b ? 1 : 0,
      'sltu' => _below(a, b) ? 1 : 0,
      'xor' => a ^ b,
      'srl' => a >>> (b & 63),
      'sra' => a >> (b & 63),
      'or' => a | b,
      'and' => a & b,
      'mul' => a * b,
      'mulh' => _high(a, b, true, true),
      'mulhsu' => _high(a, b, true, false),
      'mulhu' => _high(a, b, false, false),
      'div' => b == 0 ? -1 : a ~/ b,
      'rem' => b == 0 ? a : a.remainder(b),
      'divu' => b == 0 ? -1 : (_big(a, false) ~/ _big(b, false)).toSigned(64).toInt(),
      _ => b == 0 ? a : _big(a, false).remainder(_big(b, false)).toSigned(64).toInt(),
    };
    switch (operations[i.op]?.$1) {
      case null:
        _set(i.rd, i.imm);
      case 'R':
        _set(i.rd, alu(i.op, b));
      case 'I' || 'H':
        _set(i.rd, alu(i.op == 'sltiu' ? 'sltu' : i.op.substring(0, i.op.length - 1), i.imm));
      case 'L' when i.op == 'jalr':
        to = a + i.imm & ~1;
        _set(i.rd, pc + 4);
      case 'L':
        final (_, _, f3, _) = operations[i.op]!;
        _set(i.rd, load(a + i.imm, 1 << (f3 & 3), signed: f3 < 4));
      case 'S':
        store(a + i.imm, 1 << operations[i.op]!.$3, b);
      case 'B':
        final taken = switch (i.op) {
          'beq' => a == b,
          'bne' => a != b,
          'blt' => a < b,
          'bge' => a >= b,
          'bltu' => _below(a, b),
          _ => !_below(a, b),
        };
        if (taken) to = pc + i.imm;
      case 'U':
        _set(i.rd, (i.imm << 12).toSigned(32) + (i.op == 'auipc' ? pc : 0));
      case 'J':
        _set(i.rd, pc + 4);
        to = pc + i.imm;
    }
    pc = to;
  }
}
