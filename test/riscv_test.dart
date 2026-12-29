import 'package:flutter_test/flutter_test.dart';
import 'package:mivne/study/riscv.dart';

void main() {
  test('codes printed in the course', () {
    for (final (text, hex) in [
      ('add x5, x7, x19', '0x013382B3'), // lecture 13, slide 12
      ('add x9, x20, x21', '0x015A04B3'), // the book, slide 24
      ('sub x7, x5, x6', '0x406283B3'), // recitation 8
      ('addi x10, x8, 20', '0x01440513'), // recitation 8
      ('xor x9, x5, x20', '0x0142C4B3'), // exam 2026 B
    ]) {
      expect(Ins.parse(text).hex, hex);
      expect('${Ins.decode(int.parse(hex))}', text);
    }
    // The book, slide 43, field by field.
    int bits(String s) => int.parse(s.replaceAll(' ', ''), radix: 2);
    expect(Ins.parse('ld x9, 64(x22)').word, bits('000001000000 10110 011 01001 0000011'));
    expect(Ins.parse('sd x9, 96(x22)').word, bits('0000011 01001 10110 011 00000 0100011'));
    // Lecture 14, slide 8: how the offset of a branch is cut.
    final offset = bits('1000011100110').toSigned(13);
    final branch = Ins('beq', rs1: 1, rs2: 2, imm: offset).fields;
    expect([branch[0].$3, branch[4].$3], [bits('1000111'), bits('00110')]);
  });

  test('every instruction survives being coded and read back', () {
    for (final MapEntry(key: op, value: (format, _, _, _)) in operations.entries) {
      for (final imm in switch (format) {
        'R' => [0],
        'H' => [0, 1, 63],
        'U' => [0, 1, 0xFFFFF],
        'B' => [-4096, -2, 0, 8, 2048, 4094],
        'J' => [-1048576, -4, 0, 2048, 4096, 1048574],
        _ => [-2048, -1, 0, 31, 32, 2047],
      }) {
        final ins = Ins(
          op,
          rd: 'SB'.contains(format) ? 0 : 21,
          rs1: 'UJ'.contains(format) ? 0 : 30,
          rs2: 'RSB'.contains(format) ? 13 : 0,
          imm: imm,
        );
        expect('${Ins.decode(ins.word)}', '$ins');
        expect(Ins.parse('$ins').word, ins.word);
      }
    }
    for (final wrong in ['addi x1, x1, 2048', 'subi x1, x1, 5', 'add x1, x2', 'add x32, x1, x1']) {
      expect(() => Ins.parse(wrong), throwsFormatException, reason: wrong);
    }
  });

  test('programs run', () {
    // Lecture 14, slide 21: while (save[i]==k) i++, with the slides' spelling.
    final loop = Cpu(
      '''
loop: slli x30,x20,3   // i*8
      add  x30,x25,x30
      ld   x30,0(x30)
      bneq x30,x22,done
      addi x20,x20,1
      b    loop
done:''',
      regs: {'x22': 7, 'x25': 1000},
      mem: {1000: (8, 7), 1008: (8, 7), 1016: (8, 3)},
    )..run();
    expect(loop['x20'], 2);

    final fib = Cpu(
      '''
fib:  li   t0, 2
      blt  a0, t0, out
      addi sp, sp, -16
      sd   ra, 8(sp)
      sd   a0, 0(sp)
      addi a0, a0, -1
      jal  ra, fib
      ld   t0, 0(sp)
      sd   a0, 0(sp)
      addi a0, t0, -2
      jal  ra, fib
      ld   t0, 0(sp)
      add  a0, a0, t0
      ld   ra, 8(sp)
      addi sp, sp, 16
out:  ret''',
      regs: {'a0': 10},
    )..run();
    expect((fib['a0'], fib['sp']), (55, 0x10000));

    int one(String text, {int a = 0, int b = 0}) =>
        (Cpu(text, regs: {'x5': a, 'x6': b})..run())['x7'];
    expect(one('sltu x7, x5, x6', a: 1, b: -1), 1);
    expect(one('slt x7, x5, x6', a: 1, b: -1), 0);
    expect(one('sltiu x7, x5, -1', a: 5), 1);
    expect(one('rem x7, x5, x6', a: -7, b: 2), -1);
    expect(one('div x7, x5, x6', a: -7, b: 2), -3);
    expect(one('divu x7, x5, x6', a: -1, b: 2), 0x7FFFFFFFFFFFFFFF);
    expect(one('mulhu x7, x5, x6', a: -1, b: -1), -2);
    expect(one('srli x7, x5, 60', a: -1), 15);
    expect(one('srai x7, x5, 60', a: -1), -1);
    expect(one('lui x7, 0x90000'), -0x70000000);
    expect(one('sd x5, 0(x0)\nlb x7, 1(x0)', a: 0xF234), -14);
    expect(one('sd x5, 0(x0)\nlbu x7, 1(x0)', a: 0xF234), 0xF2);
    expect(one('addi x0, x0, 5\nadd x7, x0, x0'), 0);
  });
}
