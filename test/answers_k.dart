part of 'answers_test.dart';

// Chapter יא: every code is made again from its instruction.

String _hexOf(String text) => Ins.parse(text).hex;
int _wordOf(String text) => Ins.parse(text).word;
Ins _decoded(String hex) => Ins.decode(int.parse(hex));

/// The machine codes a question asks about.
List<String> _hexIn(String id) => [
  for (final m in RegExp(r'0x[0-9A-F]{8}').allMatches(_all[id]!.text)) m[0]!,
];

String _bitsOf(int word, int high, int low) =>
    (word >> low & (1 << high - low + 1) - 1).toRadixString(2).padLeft(high - low + 1, '0');

void chapterK() {
  // 67
  _only('en-hex', (o) => _one(o) == _hexOf('or x6, x7, x8'));
  expect(_wordOf('sub x5, x6, x7') ^ _wordOf('add x5, x6, x7'), 1 << 30);
  words('en-bit', 'בביט אחד, ביט 30');
  _only('en-field', (o) => o == _bitsOf(_wordOf('and x10, x11, x12'), 19, 15));
  _only(
    'en-order',
    (o) => _one(o) == Ins.parse('add x9, x21, x9').fields.map((f) => f.$3).join(', '),
  );
  _only(
    'en-tail',
    (o) => ['x1, x2', 'x30, x9'].every((s) => _hexOf('add x5, $s').endsWith(_one(o))),
  );
  expect(Ins.decode(1 << 25 | 0x33).op, 'mul');
  words('en-mul', 'כופלת');

  // 68
  for (final id in ['de-add', 'de-and', 'de-neg']) {
    _only(id, (o) => _works(() => _hexOf(_one(o)) == _hexIn(id).single));
  }
  expect(operations['sd']!.$2 | 0x80, 0xA3);
  words('de-last', 'שומרת לזיכרון');
  _only('de-rd', (o) => _one(o) == 'x${_decoded(_hexIn('de-rd').single).rd}');
  _only('de-fields', (o) => _wordOf(_one(o)) == 0x14 << 20 | 8 << 15 | 2 << 12 | 9 << 7 | 0x03);
  final [less, more] = [for (final h in _hexIn('de-pair')) _decoded(h)];
  expect((less.op, more.op), ('sub', 'add'));
  expect((less.rd, less.rs1, less.rs2), (more.rd, more.rs1, more.rs2));
  words('de-pair', 'הראשונה מחסרת והשנייה מחברת');

  // 69
  _only(
    'ie-imm',
    (o) => int.parse(o.replaceAll(r'$', '')) == _decoded(_hexIn('ie-imm').single).imm,
  );
  _only('ie-hex', (o) => _one(o) == _hexOf('ld x6, 8(x5)'));
  _only('ie-split', (o) => o == _bitsOf(_wordOf('sd x5, 40(x10)'), 11, 7));
  expect(_wordOf('ld x5, 8(x6)') ^ _wordOf('lw x5, 8(x6)'), 1 << 12);
  words('ie-size', 'לפי fnc3');
  _only('ie-rd', (o) => Ins.parse('sd x5, 40(x10)').fields.every((f) => f.$1 != o));
  words('ie-why', 'כדי ש-rs1 ו-rs2 יישארו במקום הקבוע שלהם');

  // 70
  for (final id in ['be-off', 'be-back']) {
    final jump = Cpu(code(id)).program.singleWhere((i) => i.op == 'bne');
    _only(id, (o) => jump.imm == int.parse(o.replaceAll(r'$', '')));
  }
  expect(Ins.decode(0xFE731CE3).imm, isNegative);
  words('be-sign', 'אחורה');
  words('be-far', '`bne` שמדלגת מעל `j far`');
  expect(() => Ins.parse('beq x5, x6, 7'), throwsFormatException);
  words('be-zero', 'כי הוא תמיד 0');
  final c = Cpu('${'addi x0, x0, 0\n' * 25}jal ra, -56');
  while (c.pc != 100) {
    c.step();
  }
  c.step();
  _only('be-jal', (o) {
    final [to, back] = [for (final m in RegExp(r'\d+').allMatches(o)) int.parse(m[0]!)];
    return (to, back) == (c.pc, c['ra']);
  });
  _only('be-lui', (o) => _one(o) == _hexOf('lui x6, 0xABCDE'));

  // 71
  expect(_run('lhu x5, 0(x6)', mem: {0: (2, -1)})['x5'], 0xFFFF);
  words('ls-what', '`lhu`');
  _only(
    'ls-bgt',
    (o) => _pairs.every(
      (p) =>
          _run('${_one(o)}\naddi x7, x0, 1\nL:', regs: {'x5': p.$1, 'x6': p.$2})['x7'] ==
          (p.$1 > p.$2 ? 0 : 1),
    ),
  );
  expect((0x7FFFFFFF + 0x7FFFFFFF).toRadixString(16), 'fffffffe');
  expect((0x7FFFFFFF + 0x7FFFFFFF).toSigned(32), isNegative);
  words('ls-addw', 'שלילי');
  _only('ls-m', (o) => operations[_one(o)]!.$2 == 0x33 && operations[_one(o)]!.$4 == 1);
  final sw = [for (final f in Ins.parse('sw x5, 0(x6)').fields) f.$1];
  expect(sw, containsAll(['rs1', 'rs2']));
  expect(sw, isNot(contains('rd')));
  words('ls-s', 'יש לה שני מקורות ואין לה rd');

  // 72
  words('cc-link', 'המקשר');
  words('cc-order', 'מהדר, אסמבלר, מקשר, טוען');
  words('cc-risc', 'רק טעינה ושמירה ניגשות לזיכרון');
  words('cc-mips', 'שמים את תוצאת ההשוואה באוגר עם `slt`, ואז `bne` מול 0');
  words('cc-dynamic', 'גרסה חדשה של הספרייה נכנסת בלי לבנות שוב');
  words('cc-local', 'המקום כבר שוחרר, והקריאה הבאה תכתוב עליו');
}

void cardsK() {
  List<List<String>> table(int lesson, String head) => [
    for (final g in _blocks(lesson).whereType<Grid>())
      if (g.rows.first.contains(head))
        for (final r in g.rows.skip(1)) [for (final c in r) c.replaceAll('`', '')],
  ];

  // The bits written out in steps: in fours, and in the fields of the format.
  for (final (lesson, text) in [
    (67, 'sub x7, x5, x6'),
    (68, 'addi x10, x8, 20'),
    (69, 'ld s1, 16(sp)'),
  ]) {
    final ins = Ins.parse(text);
    final rows = [
      for (final s in _blocks(lesson).whereType<Steps>().expand((s) => s.steps))
        if (s.tex case final tex? when RegExp(r'^[01 \\]+$').hasMatch(tex)) tex.split(r'\ '),
    ];
    expect(rows, isNotEmpty);
    for (final r in rows) {
      expect(int.parse(r.join(), radix: 2), ins.word);
      expect([
        for (final part in r) part.length,
      ], anyOf(equals(List.filled(8, 4)), equals([for (final f in ins.fields) f.$2])));
    }
  }

  // 67
  final r = table(67, 'fnc7');
  expect(r, hasLength(10));
  for (final [op, f3, f7] in r) {
    expect(operations[op], ('R', 0x33, int.parse(f3), int.parse(f7)));
  }
  for (final (op, f3) in [('mul', 0), ('div', 4), ('rem', 6)]) {
    expect(operations[op], ('R', 0x33, f3, 1));
  }
  expect(_hexOf('add x9, x20, x21'), '0x015A04B3');

  // 68
  const kinds = {
    'שלושה אוגרים': 'add',
    'אוגר וקבוע': 'addi',
    'טעינה': 'ld',
    'שמירה': 'sd',
    'הסתעפות': 'beq',
  };
  final ends = table(68, 'סוג');
  expect(ends, hasLength(8));
  for (final [end, kind, format] in ends) {
    final (f, code, _, _) = operations[kinds[kind] ?? kind]!;
    expect(end.split(', ').map((h) => int.parse(h, radix: 16)), [code, code | 0x80]);
    expect(format, f == 'L' ? 'I' : f);
  }
  Map<String, int?> side(int column) => {
    for (final row in table(68, 'סעיף א')) row[0]: int.tryParse(row[column]),
  };
  final (a, b) = (side(1), side(2));
  final [sub, load] = [Ins.parse('sub x6, x7, x5'), Ins.parse('ld x3, 65(x27)')];
  for (final (name, _, v) in sub.fields) {
    expect(a[name], v, reason: name);
  }
  for (final (name, _, v) in load.fields) {
    expect(b[name.split('[').first], v, reason: name);
  }

  // 69
  final lines = table(69, 'בהקסה');
  for (final [text, hex] in lines) {
    expect(_hexOf(text), hex);
  }
  expect(
    _same(
      'A[30] = h + A[30] + 1',
      lines.map((l) => l.first).join('\n'),
      vars: {'h': 'x21'},
      arrays: {'A': 'x10'},
    ),
    isTrue,
  );
  expect(_hexOf('ld s1, 16(sp)'), '0x01013483');
  for (final n in [-2048, 2047]) {
    expect(_run('addi x5, x0, $n')['x5'], n);
  }

  // What a sentence says a command looks like in hex.
  var told = 0;
  for (var n = 67; n <= 72; n++) {
    for (final p in lessonAt(n).cards.expand((c) => c.blocks).whereType<P>()) {
      final said = RegExp(r'`(jalr|slli|ld|sd|addi?) ([^`]+)`,? היא `(0x[0-9A-F]{8})`');
      for (final m in said.allMatches(p.text)) {
        expect(_hexOf('${m[1]} ${m[2]}'), m[3]);
        told++;
      }
    }
  }
  expect(told, 2);

  // 70
  for (final [text, hex] in table(70, 'בהקסה')) {
    expect(_hexOf(text), hex);
  }
  expect(_hexOf('jal x1, ${500 - 1012}'), '0xE01FF0EF');
  final jumps = Cpu(_asm(70, 'same: add')).program;
  expect(
    [
      for (final i in jumps)
        if (i.format == 'B') i.imm,
    ],
    [12, 8],
  );
  bool reaches(String text) =>
      _works(() => Ins.decode(_wordOf(text)).imm.toString() == text.split(' ').last);
  expect([-4096, 4094].every((n) => reaches('beq x5, x6, $n')), isTrue);
  expect([-4098, 4096].any((n) => reaches('beq x5, x6, $n')), isFalse);
  expect([-1048576, 1048574].every((n) => reaches('jal x1, $n')), isTrue);
  expect(_hexOf('jal x1, -56'), '0xFC9FF0EF');
  for (final (p, q) in _pairs) {
    final c = Cpu(_asm(70, 'jal  x0, 20000'), regs: {'x5': p, 'x6': q})..run();
    expect(c.pc, p == q ? 4 + 20000 : 8);
  }
  const examples = {
    ...{'R': 'add x1, x2, x3', 'I': 'addi x1, x2, 3', 'S': 'sd x1, 8(x2)'},
    ...{'B': 'beq x1, x2, 8', 'U': 'lui x1, 5', 'J': 'jal x1, 8'},
  };
  final places = table(70, '31:25');
  expect(places, hasLength(6));
  for (final [format, ...cells] in places) {
    var high = 31;
    final at = <int, String>{};
    for (final (name, width, _) in Ins.parse(examples[format]!).fields) {
      for (var i = 0; i < width; i++) {
        at[high--] = name.split('[').first;
      }
    }
    expect(cells, [
      for (final bit in [31, 24, 19, 14, 11]) at[bit],
    ], reason: format);
  }

  // 71
  final plain = table(71, 'כותבים');
  expect(plain, hasLength(7));
  for (final [short, full] in plain) {
    int word(String s) => Ins.parse(s, at: 8, labels: {'L': 40}).word;
    expect(word(short), word(full), reason: short);
  }
}
