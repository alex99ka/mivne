// The runner the other tests lean on, against modules of the course's library
// and recitations, typed as they are there, and plain arithmetic.
import 'package:flutter_test/flutter_test.dart';

import 'bool_tex.dart';
import 'verilog.dart';

const adderSubtractor = '''
module adderSubtractor(output [3:0]z, input [3:0]a, input [3:0]b, input sel);
	wire [3:0] bn, muxB, c;
	for (genvar i = 0; i < 4; i = i + 1)
	begin
		wire [1:0] bIn;
		notGate n(bn[i], b[i]);
		assign bIn[0] = b[i];
		assign bIn[1] = bn[i];
		mux #(1) m(muxB[i], bIn, sel);
	end
	fullAdder fa(c[0], z[0], muxB[0], a[0], sel);
	for (genvar i = 1; i < 4; i = i + 1)
	begin
		fullAdder fa(c[i], z[i], muxB[i], a[i], c[i-1]);
	end
endmodule''';

const chain = '''
module chain #(parameter WIDTH=1) (
  output cOut, output v, output [WIDTH-1:0] sum,
  input  [WIDTH-1:0] x, input  [WIDTH-1:0] y, input cIn
);
  wire [WIDTH-1:0] c;
  assign cOut = c[WIDTH-1];
  generate
    if (WIDTH > 1)
      xorGate xg(v,c[WIDTH-1], c[WIDTH-2]);
    else
      xorGate xg(v,c[WIDTH-1], cIn);
  endgenerate
  fullAdder fa(c[0],sum[0],x[0],y[0],cIn);
  for (genvar i = 1; i < WIDTH; i = i + 1)
  begin
    fullAdder fa(c[i],sum[i],x[i],y[i], c[i-1]);
  end
endmodule
module both(output cOut, output v, output [4:0] s, output c2, output v2, output [4:0] s2,
  input [4:0] x, input [4:0] y, input cIn);
  chain #(5) a(cOut, v, s, x, y, cIn);
  binaryAdder #(.WIDTH(5)) b(c2, v2, s2, x, y, cIn);
endmodule''';

void main() {
  test('adds and subtracts, with loops, muxes and wires inside them', () {
    final m = Verilog(adderSubtractor);
    for (var i = 0; i < 512; i++) {
      final (a, b, sel) = (i & 15, i >> 4 & 15, i >> 8);
      m
        ..['a'] = a
        ..['b'] = b
        ..['sel'] = sel;
      expect(m['z'], (sel == 0 ? a + b : a - b) & 15);
    }
  });

  test('parameters, generate if and named ports', () {
    final m = Verilog(chain, top: 'both');
    for (var i = 0; i < 2048; i += 7) {
      final (x, y, c) = (i & 31, i >> 5 & 31, i >> 10);
      m
        ..['x'] = x
        ..['y'] = y
        ..['cIn'] = c;
      expect([m['cOut'], m['v'], m['s']], [m['c2'], m['v2'], m['s2']]);
      expect(m['cOut'] * 32 + m['s'], x + y + c);
    }
  });

  test('Boolean formulas read as the lessons print them', () {
    expect(ones(r'\overline{x}y+x\overline{y}', ['x', 'y']), {1, 2});
    expect(ones(r'\overline{x+y}\cdot z', ['x', 'y', 'z']), {1});
    expect(ones(r'x_{1}\oplus x_0\oplus y_0', ['x_1', 'x_0', 'y_0']), {1, 2, 4, 7});
    expect(boolVars(r'\overline{x_1}y_{10}+xz'), {'x_1', 'y_10', 'x', 'z'});
  });
}
