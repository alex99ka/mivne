part of 'answers_test.dart';

// Chapter יג: the processor from the inside. What a circuit on a card does is
// compared with lib/study/riscv.dart, which knows the encoding and the machine.

/// The bits that tell the processor which instruction this is.
int _known(String text) =>
    Ins.parse(text).fields
        .where((f) => f.$1.startsWith('fnc') || f.$1 == 'opcode')
        .fold(0, (n, f) => n + f.$2);

/// The lines named in an option.
Set<String> _named(String o) => {for (final m in RegExp(r'[a-z]\w+').allMatches(o)) m[0]!};

/// Slide 49 of lecture 13, typed from the page.
const _slide49 = {
  'add': {'rdLoad', 'aluAdd'},
  'sub': {'rdLoad', 'aluSub'},
  'addi': {'rdLoad', 'aluAdd', 'imm'},
  'lui': {'rdLoad', 'aluIdB', 'imm', 'imm20'},
};

void chapterM() {
  // 83
  words('cp-soft', 'את הפקודות שבזיכרון');
  _only('cp-16', (o) => 1 << _int(o) == 16);
  _only('cp-bits', (o) => _int(o) == [for (var i = 1; i < 32; i++) 64].reduce(_add));
  words('cp-switch', 'מעבר בין תוכניות לוקח יותר זמן');
  final zero = _run(code('cp-zero'), regs: {'x5': 99});
  _only('cp-zero', (o) => int.tryParse(o) == zero['x5']);
  words('cp-control', 'מה שהיא עושה תלוי בפקודה שנקראה מהזיכרון');

  // 84: the lines of an option, pulled in the circuit of the card.
  final r = _regs(84);
  _only('rp-lines', (o) => r.next(r.start, _named(o)).first == r.start[1] - r.start[2]);
  final fields = _all['rp-a']!.given.whereType<Grid>().single;
  final widths = {'fnc7': 7, 'rs2': 5, 'rs1': 5, 'fnc3': 3, 'rd': 5, 'opcode': 7};
  final ir = [
    for (final (i, name) in fields.rows[0].indexed) (widths[name]!, int.parse(fields.rows[1][i])),
  ].fold(0, (w, f) => w << f.$1 | f.$2);
  expect(Ins.decode(ir).op, 'add');
  _only('rp-a', (o) => reg(o) == (ir >> 15 & 31));
  final none = _run('add x0, x5, x6', regs: {'x5': 3, 'x6': 4});
  expect(none.x[0], 0);
  words('rp-zero', 'אף אחד');
  _only('rp-id', (o) => _int(o) == _known('add x5, x6, x7'));
  expect(r.next(r.start, {'aluAdd'}), r.start);
  words('rp-stuck', 'הסכום מחושב, אבל לא נשמר');
  words('rp-and', 'משווה שמזהה אותה, ששולח קווים ל-ALU ול-rdLoad');

  // 85
  _only('im-lines', (o) => _sameNames(_named(o), _slide49['addi']!));
  final sext = Verilog(_printed(85)['sext12']!)..['b'] = Ins.parse('addi x5, x6, -1').imm & 4095;
  expect(sext['d'], -1);
  words('im-ones', '64 ביטים של 1');
  final lui = _run('lui x5, 0x90001')['x5'];
  _only('im-luisign', (o) => BigInt.parse(_one(o)) == BigInt.from(lui).toUnsigned(64));
  words('im-a', 'מגיע אליה אוגר מקרי, וה-ALU מתעלמת ממנו');
  _only('im-id', (o) => _int(o) == _known('lui x5, 1'));
  _only(
    'im-xori',
    (o) => _sameNames(_named(o), {
      ..._slide49['addi']!.difference({'aluAdd'}),
      'aluXor',
    }),
  );

  // 86
  _only('pc-back', (o) => int.parse(_one(o)) == 0x1000 + Ins.parse('beq x5, x5, -16').imm);
  final stay = Cpu('bne x5, x6, 8\nnop\nnop', regs: {'x5': 1, 'x6': 1})..step();
  expect(stay.pc, 4);
  words('pc-not', 'plus4');
  final ret = Ins.parse('ret');
  expect((ret.op, ret.rd, ret.rs1, ret.imm), ('jalr', 0, 1, 0));
  words('pc-ret', 'setPC');
  words('pc-both', 'שני חוצצים מזינים אותו חוט, והערך לא מוגדר');
  words('pc-now', '`0x40`');
}

bool _sameNames(Set<String> a, Set<String> b) => a.length == b.length && a.containsAll(b);

void cardsM() {
  // 83: the program adds 0 to n, and x0 stays 0.
  final sum = _blocks(83).whereType<Asm>().single;
  for (var n = 0; n < 20; n++) {
    final c = Cpu(sum.text, regs: {'x7': n})..run();
    expect(c['x5'], n * (n + 1) ~/ 2);
  }
  // The bank: load picks the one that changes, and nothing changes x0.
  final bank = Verilog('''
module bank(output [63:0] a, input [63:0] in, input [4:0] rd, input [4:0] rs, input clk);
  wire [31:0] load;
  decoder #(5) pick(load, rd);
${_blocks(83).whereType<Code>().single.text}
  for (genvar k = 0; k < 32; k++) assign a = rs == k ? x[k] : a;
endmodule''');
  final kept = List.filled(32, 0);
  for (var i = 0; i < 64; i++) {
    final (rd, value) = (i * 7 % 32, (i + 1) * 0x0123456789ABCD);
    bank
      ..['rd'] = rd
      ..['in'] = value
      ..clock();
    if (rd != 0) kept[rd] = value;
    for (final rs in [0, rd, (rd + 5) % 32]) {
      bank['rs'] = rs;
      expect(bank['a'], kept[rs], reason: 'x$rs after $i');
    }
  }

  // 84: only add turns insAdd on, and only sub insSub.
  final ids = Verilog('''
module ids(output rdLoad, output aluAdd, output aluSub, input [31:0] ir);
  wire insAdd, insSub;
${_blocks(84).whereType<Code>().single.text}
endmodule''');
  for (final MapEntry(key: op, value: (format, _, _, _)) in operations.entries) {
    if (format != 'R') continue;
    for (final (rd, rs1, rs2) in [(5, 7, 19), (31, 0, 1), (0, 31, 31)]) {
      ids['ir'] = Ins(op, rd: rd, rs1: rs1, rs2: rs2).word;
      expect(ids['aluAdd'] == 1, op == 'add');
      expect(ids['aluSub'] == 1, op == 'sub');
      expect(ids['rdLoad'] == 1, op == 'add' || op == 'sub');
    }
  }
  final r = _regs(84);
  expect(r.next(r.start, {'rdLoad', 'aluAdd'}), [26, 20, 6]);
  expect(r.next(r.start, {'rdLoad', 'aluSub'}), [14, 20, 6]);
  for (final on in _choices(r.lines)) {
    if (on.length == 2 && on.contains('rdLoad')) continue;
    expect(r.next(r.start, on), r.start, reason: '$on');
  }
  expect(_run('sub x9, x20, x21', regs: {'x20': 50, 'x21': 8})['x9'], 42);

  // 85: the table of the slide, the wires of sext12, and what is said about them.
  final lines = _blocks(85).whereType<Chip>().single;
  for (final MapEntry(key: op, value: want) in _slide49.entries) {
    expect(lines.run({op}), want);
  }
  final sext = Verilog(_printed(85)['sext12']!);
  final bits = _blocks(85).whereType<Bits>().single;
  expect(bits.places, [for (var i = 11; i >= 0; i--) '$i']);
  for (var b = 0; b < 4096; b += 13) {
    sext['b'] = b;
    expect(sext['d'], b.toSigned(12));
    final says = bits.say!(_wide(b, 12)).split('. יוצא ').last;
    final numbers = [for (final m in RegExp(r'-?\d+').allMatches(says)) int.parse(m[0]!)];
    // The first is what comes out; zext12 is named by its own number.
    expect(numbers.first, b.toSigned(12), reason: says);
    if (b >= 2048) expect(numbers.last, b, reason: says);
  }
  String hex(int n) => BigInt.from(n).toUnsigned(64).toRadixString(16).toUpperCase();
  expect(hex(_run('lui x5, 0x12345')['x5']), '12345000');
  expect(hex(_run('lui x5, 0x80000')['x5']), 'FFFFFFFF80000000');
  final formats = _blocks(85).whereType<Grid>().single;
  expect(
    [for (final row in _rows(formats)) int.parse(row[2])],
    [_known('add x5, x6, x7'), _known('addi x5, x6, 7'), _known('lui x5, 7')],
  );
  expect(operations['srli']!.$3, operations['srai']!.$3);
  expect(Ins.parse('srli x5, x6, 7').word ^ Ins.parse('srai x5, x6, 7').word, 1 << 30);

  // 86: the distance of every branch, out of the bits of its instruction.
  final ext = Verilog('''
module ext(output [63:0] d, input [31:0] ir);
${_blocks(86).whereType<Code>().single.text}
endmodule''');
  for (var far = -4096; far < 4096; far += 62) {
    ext['ir'] = Ins('beq', rs1: 5, rs2: 6, imm: far).word;
    expect(ext['d'], far);
  }
  final pc = _regs(86);
  int after(String line) => pc.next(pc.start, {line}).single;
  expect([for (final l in pc.lines) after(l)], [204, 192, 240, 400]);
  for (final on in _choices(pc.lines)) {
    if (on.length != 1) expect(pc.next(pc.start, on), pc.start);
    if (on.length == 1) expect(pc.say!(pc.start, on), contains('${after(on.single)}'));
  }
  _sums(83, 86);
}
