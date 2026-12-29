import 'dart:math';

import 'package:flutter/material.dart' hide Chip, Step;

import '../../study/cache.dart';
import '../../study/logic.dart';
import '../../study/model.dart';
import '../../study/riscv.dart';
import '../theme.dart';
import 'blocks.dart' show CodeView;
import 'graph.dart' show GridBlockView, Say;
import 'notebook.dart';
import 'plots.dart' show ltr;

/// A drawing [w] by [h] squares: on the page's own lines when it fits, smaller
/// when it doesn't. [builder] gets the width up to the margin line, where the
/// drawing starts and how long a square is.
class _Ruled extends StatelessWidget {
  const _Ruled(this.w, this.h, this.builder);
  final double w, h;
  final Widget Function(Size size, double left, double u) builder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final line = box.maxWidth - margin;
      final fits = w * square <= line - 6;
      final u = fits ? square : (line - 6) / w;
      final spare = ((line / square - w.ceil()) / 2).floor();
      final left = fits && spare >= 0
          ? line - (w.ceil() + spare) * square
          : max(3.0, (line - w * u) / 2);
      return Directionality(
        textDirection: TextDirection.ltr,
        child: builder(Size(box.maxWidth, h * u), left, u),
      );
    },
  );
}

/// The clock to press, and the way back to the start.
class _Clock extends StatelessWidget {
  const _Clock({required this.onTick, required this.onReset, this.label = 'פעימת שעון'});
  final String label;

  /// Null at the end.
  final VoidCallback? onTick;

  /// Null at the start.
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) => Padding(
    padding: noteSide.add(const EdgeInsets.symmetric(vertical: 4)),
    child: Row(
      children: [
        Expanded(
          // At the end it is no button, but says how it went.
          child: OutlinedButton(
            onPressed: onTick,
            style: onTick == null
                ? OutlinedButton.styleFrom(
                    disabledForegroundColor: Pens.of(context).ink,
                    side: BorderSide.none,
                  )
                : null,
            child: Text(label),
          ),
        ),
        const SizedBox(width: 6),
        TextButton(onPressed: onReset, child: const Text('מההתחלה')),
      ],
    ),
  );
}

void _write(
  Canvas canvas,
  String text,
  Offset at,
  Color color,
  double size, {
  bool bold = false,
  Color? behind,

  /// -1: ends at [at]; 0: centred on it; 1: starts at it.
  int side = 0,
}) {
  final t = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Rubik',
        fontSize: size,
        height: 1.15,
        color: color,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final box = (at - Offset(t.width * (1 - side) / 2, t.height / 2)) & t.size;
  if (behind != null) canvas.drawRect(box.inflate(2), Paint()..color = behind);
  t.paint(canvas, box.topLeft);
  t.dispose();
}

Paint _pen(Color color, double width) => Paint()
  ..color = color
  ..strokeWidth = width
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

// Bits, and adding them.

/// A box with a bit to flip.
class _Bit extends StatelessWidget {
  const _Bit(this.name, this.bit, this.at, this.u, this.onTap);
  final String name, bit;

  /// Its centre, in pixels.
  final Offset at;
  final double u;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pens = Pens.of(context);
    return Positioned.fromRect(
      rect: Rect.fromCenter(center: at, width: u, height: u),
      child: Semantics(
        button: true,
        label: '$name, $bit',
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Container(
              width: 0.86 * u,
              height: 0.86 * u,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bit == '1' ? pens.marker : pens.paper,
                border: Border.all(color: pens.input, width: 2),
              ),
              child: Text(
                bit,
                style: TextStyle(
                  fontSize: 0.6 * u,
                  height: 1.1,
                  color: pens.ink,
                  fontWeight: bit == '1' ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _flipped(String bits, int i) => bits.replaceRange(i, i + 1, bits[i] == '1' ? '0' : '1');

/// A drawing made of lines and words.
class _Draw extends CustomPainter {
  _Draw(this.draw);
  final void Function(Canvas canvas) draw;
  @override
  void paint(Canvas canvas, Size size) => draw(canvas);
  @override
  bool shouldRepaint(_Draw old) => true;
}

class BitsView extends StatefulWidget {
  const BitsView(this.block, {super.key});
  final Bits block;

  @override
  State<BitsView> createState() => _BitsViewState();
}

class _BitsViewState extends State<BitsView> {
  late var _bits = widget.block.bits;

  @override
  Widget build(BuildContext context) {
    final b = widget.block;
    final pens = Pens.of(context);
    final n = _bits.length;
    // Wide weights need air.
    final step = n <= 6 ? 1.5 : 1.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Ruled(n * step, 2.5, (size, left, u) {
          Offset at(int i, double y) => Offset(left + (i + 0.5) * step * u, y * u);
          return Stack(
            children: [
              CustomPaint(
                size: size,
                painter: _Draw((canvas) {
                  for (var i = 0; b.weights && i < n; i++) {
                    final w = 1 << (n - 1 - i);
                    final on = _bits[i] == '1' && b.places.isEmpty;
                    _write(
                      canvas,
                      b.places.elementAtOrNull(i) ?? (b.signed && i == 0 ? '−$w' : '$w'),
                      at(i, 0.6),
                      on ? pens.accent : pens.muted,
                      (n > 6 ? 0.44 : 0.52) * u,
                      bold: on,
                    );
                  }
                }),
              ),
              for (var i = 0; i < n; i++)
                _Bit(
                  'ביט ${b.places.elementAtOrNull(i) ?? n - 1 - i}',
                  _bits[i],
                  at(i, 1.6),
                  u,
                  () {
                    setState(() => _bits = _flipped(_bits, i));
                  },
                ),
            ],
          );
        }),
        Say(b.say?.call(_bits)),
      ],
    );
  }
}

class WordView extends StatefulWidget {
  const WordView(this.block, {super.key});
  final Word block;

  @override
  State<WordView> createState() => _WordViewState();
}

class _WordViewState extends State<WordView> {
  int? _touched;

  @override
  Widget build(BuildContext context) {
    final ins = Ins.parse(widget.block.text);
    final word = ins.word.toRadixString(2).padLeft(32, '0');
    var from = 0;
    // Under a name: which bits of the constant, a register, or the code.
    (String, String) head(String name, int from, int to) {
      final at = name.indexOf('[');
      if (at > 0) return (name.substring(0, at), name.substring(at));
      final n = int.parse(word.substring(from, to), radix: 2);
      if (name.startsWith('r')) return (name, 'x$n');
      if (name == 'shamt') return (name, '$n');
      return (
        name,
        to - from == 3 ? '$n' : '0x${n.toRadixString(16).padLeft(2, '0').toUpperCase()}',
      );
    }

    final fields = [
      for (final (name, width, _) in ins.fields)
        (head: head(name, from, from + width), from: from, to: from += width),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodeView(Code.asm(widget.block.text)),
        _Fields(
          word,
          fields,
          marked: _touched,
          touch: [
            for (final (i, f) in fields.indexed)
              (
                from: f.from,
                to: f.to,
                label: '${ins.fields[i].$1}, ${word.substring(f.from, f.to)}',
                tap: () => setState(() => _touched = i),
              ),
          ],
        ),
        Say(
          _touched == null
              ? 'נוגעים בשדה כדי לראות מה כתוב בו.'
              : about(ins, ins.fields[_touched!].$1),
        ),
      ],
    );
  }
}

/// Bits in a row, cut into named fields, with the hex digits below.
class _Fields extends StatelessWidget {
  const _Fields(this.word, this.fields, {this.marked, required this.touch});
  final String word;
  final List<({(String, String) head, int from, int to})> fields;
  final int? marked;
  final List<({int from, int to, String label, VoidCallback tap})> touch;

  @override
  Widget build(BuildContext context) {
    final pens = Pens.of(context);
    final n = word.length;
    return _Ruled(11.4, 4, (size, left, u) {
      final bit = 11.4 / n * u;
      double x(num i) => left + i * bit;
      return Stack(
        children: [
          CustomPaint(
            size: size,
            painter: _Draw((canvas) {
              for (final (i, f) in fields.indexed) {
                final box = Rect.fromLTRB(x(f.from), 0, x(f.to), 3 * u);
                if (i == marked) canvas.drawRect(box, Paint()..color = pens.marker);
                final (name, value) = f.head;
                final mid = box.center.dx;
                final light = value.startsWith('[');
                _write(canvas, name, Offset(mid, 0.55 * u), pens.muted, 0.42 * u);
                _write(
                  canvas,
                  value,
                  Offset(mid, 1.45 * u),
                  light ? pens.muted : pens.accent,
                  (light ? 0.38 : 0.46) * u,
                  bold: !light,
                );
                canvas.drawRect(
                  Rect.fromLTRB(x(f.from), 2 * u, x(f.to), 3 * u),
                  _pen(pens.ink, 1.4),
                );
              }
              for (var i = 0; i < n; i++) {
                _write(canvas, word[i], Offset(x(i + 0.5), 2.5 * u), pens.ink, 0.5 * u);
              }
              for (var i = 0; i < n ~/ 4; i++) {
                canvas.drawPath(
                  Path()..addPolygon([
                    Offset(x(4 * i + 0.4), 3.08 * u),
                    Offset(x(4 * i + 0.4), 3.2 * u),
                    Offset(x(4 * i + 3.6), 3.2 * u),
                    Offset(x(4 * i + 3.6), 3.08 * u),
                  ], false),
                  _pen(pens.muted, 1),
                );
                _write(
                  canvas,
                  int.parse(
                    word.substring(4 * i, 4 * i + 4),
                    radix: 2,
                  ).toRadixString(16).toUpperCase(),
                  Offset(x(4 * i + 2), 3.6 * u),
                  pens.ink,
                  0.56 * u,
                  bold: true,
                );
              }
            }),
          ),
          for (final t in touch)
            Positioned(
              left: x(t.from),
              width: (t.to - t.from) * bit,
              top: 0,
              height: 3 * u,
              child: Semantics(
                button: true,
                label: t.label,
                child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: t.tap),
              ),
            ),
        ],
      );
    });
  }
}

class AddressView extends StatefulWidget {
  const AddressView(this.block, {super.key});
  final Address block;

  @override
  State<AddressView> createState() => _AddressViewState();
}

class _AddressViewState extends State<AddressView> {
  late var _value = widget.block.value;

  @override
  Widget build(BuildContext context) {
    final Address(:index, :offset, :bits) = widget.block;
    final word = _value.toRadixString(2).padLeft(bits, '0');
    final line = bits - offset - index;
    ({(String, String) head, int from, int to}) field(String name, int from, int to) =>
        (head: (name, '${int.parse(word.substring(from, to), radix: 2)}'), from: from, to: to);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Fields(
          word,
          [
            field('tag', 0, line),
            if (index > 0) field('index', line, line + index),
            field('offset', line + index, bits),
          ],
          touch: [
            for (var i = 0; i < bits; i++)
              (
                from: i,
                to: i + 1,
                label: 'ביט ${bits - 1 - i}, ${word[i]}',
                tap: () => setState(() => _value ^= 1 << bits - 1 - i),
              ),
          ],
        ),
        Say(cut(widget.block, _value)),
        const SizedBox(height: square),
      ],
    );
  }
}

class CacheView extends StatefulWidget {
  const CacheView(this.block, {super.key});
  final CacheRun block;

  @override
  State<CacheView> createState() => _CacheViewState();
}

class _CacheViewState extends State<CacheView> {
  var _done = 0;

  @override
  Widget build(BuildContext context) {
    final b = widget.block;
    final cache = Cache(b);
    b.reads.take(_done).forEach(cache.read);
    final now = _done == 0 ? null : cache.reads.last;
    final many = cache.sets > 1, words = b.bytes == 1;
    // Only the lines this run comes to, when there are more than a screenful.
    final whole = Cache(b);
    b.reads.forEach(whole.read);
    final sets = b.blocks <= 8
        ? [for (var i = 0; i < cache.sets; i++) i]
        : ({for (final r in whole.reads) r.index}.toList()..sort());
    // As many digits as the longest tag of the run needs.
    final digits = max(1, whole.reads.map((r) => r.tag).reduce(max).bitLength);
    String bits(int n, int width) => '`${n.toRadixString(2).padLeft(width, '0')}`';
    String bold(bool on, String s) => on && s.isNotEmpty ? '**$s**' : s;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridBlockView(
          links: false,
          Grid(ltr: true, [
            [if (many) 'index', 'V', 'tag', 'הבלוק', if (b.ways > 1) 'גישה'],
            for (final i in sets)
              for (final (way, line) in cache.lines[i].indexed)
                [
                  if (many) way == 0 ? bits(i, bitsFor(cache.sets)) : '',
                  line == null ? '0' : '1',
                  for (final s in [
                    line == null ? '' : bits(line.$1, digits),
                    line == null ? '' : '`${shownAt(b, cache.start(line.$1, i))}`',
                    if (b.ways > 1) line == null ? '' : '${line.$2}',
                  ])
                    bold(now?.index == i && now?.way == way, s),
                ],
          ]),
        ),
        GridBlockView(
          links: false,
          Grid(
            ltr: true,
            flex: [1.1, 2, 1.6, if (many) 2, if (!words) 2.4, 2],
            [
              ['', 'כתובת', 'tag', if (many) 'index', if (!words) 'offset', ''],
              for (final (i, address) in b.reads.indexed)
                [
                  '${i + 1}',
                  '`${shownAt(b, address)}`',
                  if (i < _done) ...[
                    bits(cache.reads[i].tag, digits),
                    if (many) bits(cache.reads[i].index, bitsFor(cache.sets)),
                    if (!words) bits(cache.reads[i].offset, bitsFor(b.bytes)),
                    bold(i == _done - 1, cache.reads[i].hit ? 'פגיעה' : 'פספוס'),
                  ] else
                    ...List.filled(2 + (many ? 1 : 0) + (words ? 0 : 1), ''),
                ],
            ],
          ),
        ),
        Say(now == null ? 'המטמון ריק: V הוא 0 בכל השורות.' : told(b, cache)),
        _Clock(
          label: _done < b.reads.length
              ? 'לקרוא מ-${ltr(shownAt(b, b.reads[_done]))}'
              : 'פגיעות: ${cache.hits}, פספוסים: ${_done - cache.hits}',
          onTick: _done < b.reads.length ? () => setState(() => _done++) : null,
          onReset: _done == 0 ? null : () => setState(() => _done = 0),
        ),
      ],
    );
  }
}

class LongAddView extends StatefulWidget {
  const LongAddView(this.block, {super.key});
  final LongAdd block;

  @override
  State<LongAddView> createState() => _LongAddViewState();
}

class _LongAddViewState extends State<LongAddView> {
  late var _x = widget.block.x, _y = widget.block.y;
  var _sel = false;

  @override
  Widget build(BuildContext context) {
    final b = widget.block;
    final s = add(_x, _y, minus: b.minus, invert: _sel);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [b.parts ? _circuit(context, s) : _columns(context, s), Say(b.say?.call(s))],
    );
  }

  void _flipX(int i) => setState(() => _x = _flipped(_x, i));
  void _flipY(int i) => setState(() => _y = _flipped(_y, i));

  Widget _columns(BuildContext context, Sum s) {
    final b = widget.block;
    final pens = Pens.of(context);
    final n = _x.length;
    // A place for the sign, and one for the last carry.
    return _Ruled(n + 2.0, 5, (size, left, u) {
      Offset at(double col, double y) => Offset(left + (col + 2.5) * u, y * u);
      return Stack(
        children: [
          CustomPaint(
            size: size,
            painter: _Draw((canvas) {
              for (var i = 0; i < n; i++) {
                final on = s.carry[i] == '1';
                _write(
                  canvas,
                  s.carry[i],
                  at(i - 1, 0.6),
                  on ? pens.accent : pens.muted,
                  0.5 * u,
                  bold: on,
                );
                final one = s.sum[i] == '1';
                _write(canvas, s.sum[i], at(i * 1.0, 4.5), pens.ink, 0.68 * u, bold: one);
              }
              if (!b.fixed && s.carry[0] == '1' && !b.minus) {
                _write(canvas, '1', at(-1, 4.5), pens.accent, 0.68 * u, bold: true);
              }
              _write(canvas, b.minus ? '−' : '+', at(-1.6, 2.5), pens.ink, 0.8 * u);
              canvas.drawLine(at(-1.9, 3.5), at(n - 0.5, 3.5), _pen(pens.ink, 1.8));
            }),
          ),
          for (var i = 0; i < n; i++) ...[
            _Bit('x${n - 1 - i}', _x[i], at(i * 1.0, 1.5), u, () => _flipX(i)),
            _Bit('y${n - 1 - i}', _y[i], at(i * 1.0, 2.5), u, () => _flipY(i)),
          ],
        ],
      );
    });
  }

  Widget _circuit(BuildContext context, Sum s) {
    final b = widget.block;
    final pens = Pens.of(context);
    final n = _x.length;
    const w = 2.5; // squares to a column
    final right = 1 + n * w;
    return _Ruled(right + (b.sel ? 1.2 : 0.4), 6.6, (size, left, u) {
      Offset at(double x, double y) => Offset(left + x * u, y * u);
      double mid(int i) => 1 + (i + 0.5) * w;
      return Stack(
        children: [
          CustomPaint(
            size: size,
            painter: _Draw((canvas) {
              void wire(List<Offset> through, bool on) => canvas.drawPath(
                Path()..addPolygon(through, false),
                _pen(on ? pens.accent : pens.ink, on ? 3 : 1.4),
              );
              if (b.sel) {
                wire([at(right + 0.6, 1.9), at(right + 0.6, 3.95), at(right - 0.45, 3.95)], _sel);
                wire([at(right + 0.6, 2.55), at(mid(0) + 0.55, 2.55)], _sel);
              }
              for (var i = 0; i < n; i++) {
                final c = mid(i);
                final y = _y[i] == '1', into = y != _sel;
                wire([at(c - 0.55, 1.9), at(c - 0.55, 3.2)], _x[i] == '1');
                wire([at(c + 0.55, 1.9), at(c + 0.55, 2.55)], y);
                wire([at(c + 0.55, 2.55), at(c + 0.55, 3.2)], into);
                if (b.sel) {
                  final o = at(c + 0.55, 2.55);
                  canvas
                    ..drawCircle(o, 0.3 * u, Paint()..color = pens.paper)
                    ..drawCircle(o, 0.3 * u, _pen(pens.system, 2))
                    ..drawLine(
                      o - Offset(0.3 * u, 0),
                      o + Offset(0.3 * u, 0),
                      _pen(pens.system, 1.6),
                    )
                    ..drawLine(
                      o - Offset(0, 0.3 * u),
                      o + Offset(0, 0.3 * u),
                      _pen(pens.system, 1.6),
                    );
                }
                // The carry goes on to the left.
                final on = s.carry[i] == '1';
                wire([at(c - 0.8, 3.95), at(c - w + 0.8, 3.95)], on);
                _write(
                  canvas,
                  s.carry[i],
                  at(c - w / 2, 3.55),
                  on ? pens.accent : pens.muted,
                  0.52 * u,
                  bold: on,
                );
                final box = Rect.fromPoints(at(c - 0.85, 3.2), at(c + 0.85, 4.7));
                canvas
                  ..drawRect(box, Paint()..color = pens.paper)
                  ..drawRect(box, _pen(pens.system, 2.2));
                _write(canvas, 'FA', box.center, pens.system, 0.62 * u, bold: true);
                final one = s.sum[i] == '1';
                wire([at(c, 4.7), at(c, 5.3)], one);
                _write(canvas, s.sum[i], at(c, 5.75), pens.ink, 0.68 * u, bold: one);
                final k = n - 1 - i;
                _write(canvas, 'x$k', at(c - 0.55, 0.5), pens.ink, 0.5 * u);
                _write(canvas, 'y$k', at(c + 0.55, 0.5), pens.ink, 0.5 * u);
              }
              if (b.sel) _write(canvas, 'Sel', at(right + 0.6, 0.5), pens.ink, 0.5 * u);
            }),
          ),
          for (var i = 0; i < n; i++) ...[
            _Bit('x${n - 1 - i}', _x[i], at(mid(i) - 0.55, 1.45), u, () => _flipX(i)),
            _Bit('y${n - 1 - i}', _y[i], at(mid(i) + 0.55, 1.45), u, () => _flipY(i)),
          ],
          if (b.sel)
            _Bit('Sel', _sel ? '1' : '0', at(right + 0.6, 1.45), u, () {
              setState(() => _sel = !_sel);
            }),
        ],
      );
    });
  }
}

// A circuit.

double _wide(Kind k) => switch (k) {
  Kind.mux => 1,
  Kind.dff => 1.7,
  Kind.not => 1.1,
  Kind.nand || Kind.nor || Kind.xnor => 1.8,
  _ => 1.5,
};

/// From the output's height down, and up, to the edge.
(double, double) _reach(Gate g) => switch (g.kind) {
  Kind.dff => (0.6, 1.2),
  Kind.mux => (1, 1),
  Kind.not => (0.45, 0.45),
  _ => (_span(g) + 0.35, _span(g) + 0.35),
};
double _span(Gate g) => g.ins.length > 3 ? 0.75 : 0.5;

/// Where a part takes its wire [i], and whether it comes from below.
(Offset, bool) _pin(Gate g, int i) => switch (g.kind) {
  Kind.mux when i == 2 => (Offset(g.x + 0.5, g.y + 0.8), true),
  Kind.dff || Kind.not => (Offset(g.x, g.y), false),
  Kind.mux => (Offset(g.x, g.y - 0.5 + i), false),
  _ => (Offset(g.x + 0.1, g.y - _span(g) + 2 * _span(g) * i / (g.ins.length - 1)), false),
};

class CircuitView extends StatefulWidget {
  const CircuitView(this.block, {super.key});
  final Circuit block;

  @override
  State<CircuitView> createState() => _CircuitViewState();
}

class _CircuitViewState extends State<CircuitView> {
  late var _on = {...widget.block.on};

  void _flip(String name) => setState(() {
    final was = _on.contains(name);
    if (widget.block.oneHot) {
      _on = {name};
    } else {
      was ? _on.remove(name) : _on.add(name);
    }
  });

  @override
  Widget build(BuildContext context) {
    final c = widget.block;
    final pens = Pens.of(context);
    final v = settle(c, _on);
    final clocked = c.gates.any((g) => g.kind == Kind.dff);
    var w = 0.0, h = 0.0;
    for (final g in c.gates) {
      w = max(w, g.x + _wide(g.kind) + (c.outputs.contains(g.out) ? 2.1 : 0.6));
      h = max(h, g.y + _reach(g).$2 + 0.4);
    }
    for (final (_, _, y) in c.inputs) {
      h = max(h, y + 0.8);
    }
    if (clocked) h += 0.7;
    final start = c.on.length == _on.length && c.on.containsAll(_on);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Ruled(
          w,
          h,
          (size, left, u) => Semantics(
            label: 'מעגל',
            child: Stack(
              children: [
                CustomPaint(size: size, painter: _CircuitPainter(c, v, left, u, pens)),
                for (final (name, x, y) in c.inputs)
                  Positioned(
                    left: left + (x - (c.rails ? 0.62 : 1.4)) * u,
                    top: (y - (c.rails ? 1.3 : 0.8)) * u,
                    width: (c.rails ? 1.24 : 2) * u,
                    height: (c.rails ? 2.2 : 1.6) * u,
                    child: Semantics(
                      button: true,
                      label: '$name, ${v[name]! ? 1 : 0}',
                      child: InkWell(onTap: () => _flip(name)),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Say(c.say?.call(v)),
        if (clocked)
          _Clock(
            onTick: () => setState(() => _on = tick(c, _on)),
            onReset: start ? null : () => setState(() => _on = {...c.on}),
          ),
      ],
    );
  }
}

class _CircuitPainter extends CustomPainter {
  _CircuitPainter(this.c, this.v, this.left, this.u, this.pens);
  final Circuit c;
  final Map<String, bool> v;
  final double left, u;
  final Pens pens;

  Offset _at(Offset p) => Offset(left + p.dx * u, p.dy * u);

  @override
  void paint(Canvas canvas, Size size) {
    // What carries 1 goes on top.
    final names = [for (final (name, _, _) in c.inputs) name, for (final g in c.gates) g.out];
    for (final lit in [false, true]) {
      for (final name in names.where((n) => v[n] == lit)) {
        _wire(canvas, name, lit);
      }
    }
    if (c.gates.any((g) => g.kind == Kind.dff)) _clock(canvas);
    for (final g in c.gates) {
      _part(canvas, g);
    }
    for (final (name, x, y) in c.inputs) {
      final box = Rect.fromCenter(center: _at(Offset(x, y)), width: 0.86 * u, height: 0.86 * u);
      canvas
        ..drawRect(box, Paint()..color = v[name]! ? pens.marker : pens.paper)
        ..drawRect(box, _pen(pens.input, 2));
      _write(canvas, v[name]! ? '1' : '0', box.center, pens.ink, 0.6 * u, bold: v[name]!);
      c.rails
          ? _write(canvas, name, _at(Offset(x, y - 0.85)), pens.ink, 0.56 * u)
          : _write(canvas, name, _at(Offset(x - 0.6, y)), pens.ink, 0.56 * u, side: -1);
    }
  }

  void _line(Canvas canvas, List<Offset> through, Paint pen) =>
      canvas.drawPath(Path()..addPolygon([for (final p in through) _at(p)], false), pen);

  void _dot(Canvas canvas, Offset p, Color color) =>
      canvas.drawCircle(_at(p), 0.13 * u, Paint()..color = color);

  void _wire(Canvas canvas, String name, bool lit) {
    final color = lit ? pens.accent : pens.ink;
    final pen = _pen(color, lit ? 3 : 1.4);
    final sinks = [
      for (final g in c.gates)
        for (final (i, from) in g.ins.indexed)
          if (from == name) (g, i),
    ];
    final input = c.inputs.where((p) => p.$1 == name).firstOrNull;
    if (input case (_, final x, final y) when c.rails) {
      final taps = [for (final (g, i) in sinks) _pin(g, i).$1]
        ..sort((a, b) => a.dy.compareTo(b.dy));
      if (taps.isEmpty) return;
      _line(canvas, [Offset(x, y + 0.43), Offset(x, taps.last.dy)], pen);
      for (final t in taps) {
        _line(canvas, [Offset(x, t.dy), t + const Offset(0.3, 0)], pen);
        if (t != taps.last) _dot(canvas, Offset(x, t.dy), color);
      }
      return;
    }
    final gate = c.gates.where((g) => g.out == name).firstOrNull;
    final s = input != null
        ? Offset(input.$2 + 0.43, input.$3)
        : Offset(gate!.x + _wide(gate.kind), gate.y);
    // Where each branch leaves the straight line out of the source.
    final turns = <double>[];
    for (final (g, i) in sinks) {
      final (t, below) = _pin(g, i);
      final into = t + (below ? const Offset(0, -0.2) : const Offset(0.3, 0));
      if (below) {
        _line(canvas, [s, Offset(t.dx, s.dy), into], pen);
        turns.add(t.dx);
      } else if (t.dx <= s.dx + 0.2) {
        // Back over the top of everything.
        final top = c.gates.map((g) => g.y - _reach(g).$1).reduce(min) - 0.9;
        final (out, back) = (s.dx + 0.4, t.dx - 0.4);
        _line(canvas, [
          s,
          Offset(out, s.dy),
          Offset(out, top),
          Offset(back, top),
          Offset(back, t.dy),
          into,
        ], pen);
        turns.add(out);
      } else if ((t.dy - s.dy).abs() < 0.01) {
        _line(canvas, [s, into], pen);
        turns.add(t.dx);
      } else {
        final x = t.dx - 0.45 - 0.2 * i;
        _line(canvas, [s, Offset(x, s.dy), Offset(x, t.dy), into], pen);
        turns.add(x);
      }
    }
    if (c.outputs.contains(name)) {
      final end = s + const Offset(0.45, 0);
      _line(canvas, [s, end], pen);
      _write(
        canvas,
        '$name=${lit ? 1 : 0}',
        _at(end + const Offset(0.15, 0)),
        pens.ink,
        0.6 * u,
        bold: lit,
        side: 1,
      );
      turns.add(end.dx);
    }
    final furthest = turns.fold(0.0, max);
    for (final x in turns.where((x) => x < furthest).toSet()) {
      _dot(canvas, Offset(x, s.dy), color);
    }
  }

  void _clock(Canvas canvas) {
    final pen = _pen(pens.muted, 1.2);
    final all = c.gates.where((g) => g.kind == Kind.dff);
    final y = all.map((g) => g.y + 1.2).reduce(max) + 0.4;
    final xs = [for (final g in all) g.x - 0.3];
    final from = xs.reduce(min);
    _line(canvas, [Offset(from, y), Offset(xs.reduce(max), y)], pen);
    for (final g in all) {
      _line(canvas, [
        Offset(g.x - 0.3, y),
        Offset(g.x - 0.3, g.y + 0.85),
        Offset(g.x, g.y + 0.85),
      ], pen);
      if (g.x - 0.3 > from) _dot(canvas, Offset(g.x - 0.3, y), pens.muted);
    }
    _write(canvas, 'clk', _at(Offset(from, y + 0.4)), pens.muted, 0.5 * u, side: 1);
  }

  void _part(Canvas canvas, Gate g) {
    final (up, down) = _reach(g);
    final x = g.x, y = g.y, w = _wide(g.kind);
    final fill = Paint()..color = pens.paper;
    final edge = _pen(pens.system, 2.2);
    Offset p(double dx, double dy) => _at(Offset(x + dx, y + dy));
    final bubble = switch (g.kind) {
      Kind.not || Kind.nand || Kind.nor || Kind.xnor => true,
      _ => false,
    };
    final nose = bubble ? w - 0.3 : w;
    final body = Path();
    switch (g.kind) {
      case Kind.and || Kind.nand:
        final r = min(up, nose * 0.6);
        body
          ..moveTo(p(0, -up).dx, p(0, -up).dy)
          ..lineTo(p(nose - r, -up).dx, p(0, -up).dy)
          ..arcToPoint(p(nose - r, down), radius: Radius.elliptical(r * u, up * u))
          ..lineTo(p(0, down).dx, p(0, down).dy)
          ..close();
      case Kind.or || Kind.nor || Kind.xor || Kind.xnor:
        final back = p(0.4, 0), tip = p(nose, 0);
        final (a, b) = (p(nose * 0.62, -up), p(nose * 0.62, down));
        body
          ..moveTo(p(0, -up).dx, p(0, -up).dy)
          ..quadraticBezierTo(a.dx, a.dy, tip.dx, tip.dy)
          ..quadraticBezierTo(b.dx, b.dy, p(0, down).dx, p(0, down).dy)
          ..quadraticBezierTo(back.dx, back.dy, p(0, -up).dx, p(0, -up).dy)
          ..close();
      case Kind.not:
        body.addPolygon([p(0, -up), p(nose, 0), p(0, down)], true);
      case Kind.mux:
        body.addPolygon([p(0, -up), p(w, -up + 0.45), p(w, down - 0.45), p(0, down)], true);
      case Kind.dff:
        body.addRect(Rect.fromPoints(p(0, -up), p(w, down)));
    }
    canvas
      ..drawPath(body, fill)
      ..drawPath(body, edge);
    if (g.kind == Kind.xor || g.kind == Kind.xnor) {
      final back = p(0.18, 0);
      canvas.drawPath(
        Path()
          ..moveTo(p(-0.22, -up).dx, p(0, -up).dy)
          ..quadraticBezierTo(back.dx, back.dy, p(-0.22, down).dx, p(0, down).dy),
        edge,
      );
    }
    if (bubble) {
      canvas
        ..drawCircle(p(nose + 0.15, 0), 0.15 * u, fill)
        ..drawCircle(p(nose + 0.15, 0), 0.15 * u, edge);
    }
    if (g.kind == Kind.mux) {
      _write(canvas, '0', p(0.28, -0.5), pens.muted, 0.5 * u);
      _write(canvas, '1', p(0.28, 0.5), pens.muted, 0.5 * u);
    }
    if (g.kind == Kind.dff) {
      _write(canvas, g.out, p(w / 2, -up - 0.36), pens.ink, 0.56 * u);
      final lit = v[g.out]!;
      final held = Rect.fromCenter(center: p(w / 2, 0.5), width: 0.8 * u, height: 0.95 * u);
      if (lit) canvas.drawRect(held, Paint()..color = pens.marker);
      _write(
        canvas,
        lit ? '1' : '0',
        held.center,
        lit ? pens.accent : pens.muted,
        0.85 * u,
        bold: lit,
      );
      _write(canvas, 'D', p(0.3, -0.05), pens.muted, 0.46 * u);
      _write(canvas, 'Q', p(w - 0.3, -0.05), pens.muted, 0.46 * u);
      canvas.drawPath(
        Path()..addPolygon([p(0, 0.65), p(0.28, 0.85), p(0, 1.05)], false),
        _pen(pens.system, 1.6),
      );
    }
  }

  @override
  bool shouldRepaint(_CircuitPainter old) => true;
}

// A part of the library.

class ChipView extends StatefulWidget {
  const ChipView(this.block, {super.key});
  final Chip block;

  @override
  State<ChipView> createState() => _ChipViewState();
}

class _ChipViewState extends State<ChipView> {
  late var _on = {...widget.block.on};

  @override
  Widget build(BuildContext context) {
    final c = widget.block;
    final pens = Pens.of(context);
    final outs = c.run(_on);
    final (n, m) = (c.ins.length, c.outs.length);
    // The selectors come in on the side that slants, as in the lectures.
    final slant = c.sel.isEmpty ? 0.0 : 0.6;
    final (up, down) = (n < m ? slant : 0.0, m < n ? slant : 0.0);
    final rows = max(max(n, m), 2);
    const x = 2.5, wide = 3.6;
    final h = rows + 0.4 + up + (c.sel.isEmpty ? 0 : 2.1);
    double y(int i, int of) => 0.2 + up + (rows - of) / 2 + i + 0.5;
    final bottom = rows + 0.4 + up;
    double at(int i) => x + wide / 2 + (i - (c.sel.length - 1) / 2) * 1.15;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Ruled(x + wide + 2.7, h, (size, left, u) {
          Offset px(double x, double y) => Offset(left + x * u, y * u);
          return Stack(
            children: [
              CustomPaint(
                size: size,
                painter: _Draw((canvas) {
                  Paint wire(bool lit) => _pen(lit ? pens.accent : pens.ink, lit ? 3 : 1.4);
                  for (final (i, name) in c.ins.indexed) {
                    final lit = _on.contains(name);
                    canvas.drawLine(px(1.7, y(i, n)), px(x, y(i, n)), wire(lit));
                    _write(canvas, name, px(0.75, y(i, n)), pens.ink, 0.56 * u, side: -1);
                  }
                  for (final (i, name) in c.outs.indexed) {
                    final lit = outs.contains(name);
                    canvas.drawLine(px(x + wide, y(i, m)), px(x + wide + 0.5, y(i, m)), wire(lit));
                    _write(
                      canvas,
                      '$name=${lit ? 1 : 0}',
                      px(x + wide + 0.65, y(i, m)),
                      pens.ink,
                      0.56 * u,
                      bold: lit,
                      side: 1,
                    );
                  }
                  for (final (i, name) in c.sel.indexed) {
                    final lit = _on.contains(name);
                    canvas.drawLine(px(at(i), bottom - 0.4), px(at(i), bottom + 0.4), wire(lit));
                    _write(canvas, name, px(at(i), bottom + 1.55), pens.ink, 0.56 * u);
                  }
                  final body = Path()
                    ..addPolygon([
                      px(x, 0.1 + up),
                      px(x + wide, 0.1 + down),
                      px(x + wide, bottom - 0.1 - down),
                      px(x, bottom - 0.1 - up),
                    ], true);
                  canvas
                    ..drawPath(body, Paint()..color = pens.paper)
                    ..drawPath(body, _pen(pens.system, 2.2));
                  _write(canvas, c.name, px(x + wide / 2, bottom / 2), pens.ink, 0.62 * u);
                }),
              ),
              for (final (at, name) in [
                for (final (i, name) in c.ins.indexed) (px(1.3, y(i, n)), name),
                for (final (i, name) in c.sel.indexed) (px(at(i), bottom + 0.8), name),
              ])
                _Bit(name, _on.contains(name) ? '1' : '0', at, u, () {
                  setState(() {
                    if (c.oneHot && c.ins.contains(name)) {
                      _on = {..._on.difference(c.ins.toSet()), name};
                    } else if (!_on.remove(name)) {
                      _on.add(name);
                    }
                  });
                }),
            ],
          );
        }),
        Say(c.say?.call(_on)),
      ],
    );
  }
}

// A state machine.

class MachineView extends StatefulWidget {
  const MachineView(this.block, {super.key});
  final Machine block;

  @override
  State<MachineView> createState() => _MachineViewState();
}

class _MachineViewState extends State<MachineView> {
  late final _inputs = inputsOf(widget.block);
  late String _input = _inputs.firstOrNull ?? '';
  final _been = [0];

  @override
  Widget build(BuildContext context) {
    final m = widget.block;
    final pens = Pens.of(context);
    final n = m.states.length;
    final r = n < 4 ? 2.1 : 1.5 + 0.4 * n;
    var at = m.at.isNotEmpty
        ? [for (final (x, y) in m.at) Offset(x, y)]
        : [for (var i = 0; i < n; i++) Offset.fromDirection(2 * pi * i / n - pi / 2, r)];
    // Room around the outer states: their loops, the arrow into the first.
    final loops = m.moves.any((a) => a.from == a.to);
    final top = at.map((p) => p.dy).reduce(min), left = at.map((p) => p.dx).reduce(min);
    final pad = Offset(_rx + 0.3, _ry + (loops ? 1.3 : 0.9));
    at = [for (final p in at) p - Offset(left, top) + pad];
    final w = at.map((p) => p.dx).reduce(max) + pad.dx;
    final h = at.map((p) => p.dy).reduce(max) + _ry + (loops ? 1.3 : 0.3);
    String shown(int s) => m.shown?.call(m.states[s].$2) ?? m.states[s].$2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Ruled(
          w,
          h,
          (size, left, u) => Semantics(
            label: 'מכונת מצבים. ${m.play ? 'עכשיו במצב ${m.states[_been.last].$1}.' : ''}',
            child: CustomPaint(
              size: size,
              painter: _MachinePainter(
                m,
                at,
                m.play ? _been.last : null,
                m.play && _inputs.length > 1 ? _input : null,
                left,
                u,
                pens,
              ),
            ),
          ),
        ),
        if (m.play) ...[
          Say('יצא עד עכשיו: \$${_been.map(shown).join(',')}\$'),
          if (_inputs.length > 1)
            Padding(
              padding: noteSide,
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final i in _inputs)
                    InkWell(
                      onTap: () => setState(() => _input = i),
                      child: Semantics(
                        button: true,
                        selected: i == _input,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PenRing(
                                color: i == _input ? pens.accent : null,
                                child: const SizedBox.square(dimension: square),
                              ),
                              const SizedBox(width: 8),
                              Text(ltr('${m.input}=$i'), style: noteText(pens)),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          _Clock(
            onTick: () => setState(() {
              if (_been.length > 11) _been.removeAt(0);
              _been.add(step(m, _been.last, _input));
            }),
            onReset: _been.length == 1
                ? null
                : () => setState(
                    () => _been
                      ..clear()
                      ..add(0),
                  ),
          ),
        ],
      ],
    );
  }
}

/// Half a state's width and height, in squares.
const _rx = 1.2, _ry = 0.72;

class _MachinePainter extends CustomPainter {
  _MachinePainter(this.m, this.at, this.now, this.input, this.left, this.u, this.pens);
  final Machine m;
  final List<Offset> at;
  final int? now;

  /// The chosen input: its arrows stand out.
  final String? input;
  final double left, u;
  final Pens pens;

  Offset _px(Offset p) => Offset(left + p.dx * u, p.dy * u);
  bool _in(int s, Offset p, [double more = 0]) {
    final d = p - at[s];
    return pow(d.dx / (_rx + more), 2) + pow(d.dy / (_ry + more), 2) < 1;
  }

  late final _centre = at.reduce((a, b) => a + b) / at.length.toDouble();

  /// The points of an arrow, from edge to edge, in squares.
  List<Offset> _way(Move a) {
    final p = at[a.from], q = at[a.to];
    final List<Offset> k;
    if (a.from == a.to) {
      // Outwards, straight up or down.
      final out = Offset(0, p.dy > _centre.dy + 0.1 ? 1 : -1);
      k = [
        p + Offset(-0.55, out.dy * 0.3),
        p + Offset(-0.95, out.dy * 2.3),
        p + Offset(0.95, out.dy * 2.3),
        p + Offset(0.55, out.dy * 0.3),
      ];
    } else {
      final d = q - p, side = Offset(d.dy, -d.dx) / d.distance;
      final back = m.moves.any((b) => b.from == a.to && b.to == a.from);
      final blocked = [
        for (var s = 0; s < at.length; s++)
          if (s != a.from && s != a.to)
            for (var i = 1; i < 10; i++) _in(s, p + d * (i / 10), 0.2),
      ].any((x) => x);
      final bend =
          side *
          (blocked
              ? 2.1
              : back
              ? 0.9
              : 0);
      k = [p, p + d / 3 + bend, p + d * (2 / 3) + bend, q];
    }
    Offset on(double t) {
      final s = 1 - t;
      return k[0] * (s * s * s) +
          k[1] * (3 * s * s * t) +
          k[2] * (3 * s * t * t) +
          k[3] * (t * t * t);
    }

    return [
      for (var i = 0; i <= 80; i++)
        if (on(i / 80) case final x when !_in(a.from, x) && !_in(a.to, x, 0.06)) x,
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Two inputs that lead to the same state share an arrow.
    final merged = <(int, int), List<String>>{};
    for (final a in m.moves) {
      (merged[(a.from, a.to)] ??= []).add(a.on);
    }
    final ways = [
      for (final MapEntry(key: (from, to), value: on) in merged.entries)
        (
          on: on.join(','),
          chosen: input == null || on.any((x) => x.split(',').contains(input)),
          way: _way(Move(from, to)),
        ),
    ]..sort((a, b) => (a.chosen ? 1 : 0) - (b.chosen ? 1 : 0));
    for (final (on: _, :chosen, :way) in ways) {
      final strong = chosen && input != null;
      final color = strong
          ? pens.accent
          : chosen
          ? pens.ink
          : pens.muted.withValues(alpha: 0.55);
      _arrow(canvas, way, _pen(color, strong ? 2.6 : 1.6));
    }
    for (final (:on, :chosen, :way) in ways) {
      if (on.isEmpty) continue;
      // Where the other arrows are furthest.
      Offset? best;
      var room = -1.0;
      for (final t in [0.5, 0.4, 0.6, 0.3, 0.7]) {
        final p = way[(t * (way.length - 1)).round()];
        final near = [
          for (final o in ways)
            if (!identical(o.way, way))
              for (final x in o.way) (x - p).distance,
          1.0,
        ].reduce(min);
        if (near > room + 0.15) (best, room) = (p, near);
      }
      _write(
        canvas,
        on,
        _px(best!),
        chosen ? pens.ink : pens.muted,
        0.54 * u,
        bold: chosen && input != null,
        behind: pens.paper,
      );
    }
    // Into the state it starts from.
    final first = at.first;
    final from = first.dy <= _centre.dy && m.at.isEmpty
        ? [first - const Offset(0, _ry + 0.75), first - const Offset(0, _ry + 0.08)]
        : [
            first - const Offset(_rx + 0.3, _ry + 0.3),
            first - const Offset(_rx * 0.76, _ry * 0.76),
          ];
    _arrow(canvas, from, _pen(pens.ink, 1.6));
    for (final (i, (name, out)) in m.states.indexed) {
      final oval = Rect.fromCenter(center: _px(at[i]), width: 2 * _rx * u, height: 2 * _ry * u);
      canvas
        ..drawOval(oval, Paint()..color = i == now ? pens.marker : pens.paper)
        ..drawOval(oval, _pen(i == now ? pens.accent : pens.system, i == now ? 3 : 2));
      // A whole word is wider than a letter and its bits.
      final word = out.isEmpty;
      _write(
        canvas,
        word ? name : '$name/$out',
        oval.center,
        pens.ink,
        (word ? 0.5 : 0.56) * u,
        bold: i == now,
      );
    }
  }

  void _arrow(Canvas canvas, List<Offset> way, Paint pen) {
    final p = [for (final x in way) _px(x)];
    canvas.drawPath(Path()..addPolygon(p, false), pen);
    final tip = p.last;
    // A step back along the curve, where it really points.
    final before = p.lastWhere((x) => (x - tip).distance > 6, orElse: () => p.first);
    final d = (tip - before) / (tip - before).distance, side = Offset(-d.dy, d.dx) * 4.5;
    canvas.drawPath(Path()..addPolygon([tip - d * 8 + side, tip, tip - d * 8 - side], false), pen);
  }

  @override
  bool shouldRepaint(_MachinePainter old) => true;
}

// Registers.

class RegsView extends StatefulWidget {
  const RegsView(this.block, {super.key});
  final Regs block;

  @override
  State<RegsView> createState() => _RegsViewState();
}

class _RegsViewState extends State<RegsView> {
  late final _on = {...widget.block.on};
  late final _been = [widget.block.start];

  @override
  Widget build(BuildContext context) {
    final b = widget.block;
    final pens = Pens.of(context);
    final now = _been.last;
    String value(int v) => b.bits == 0 ? '$v' : '$v (${v.toRadixString(2).padLeft(b.bits, '0')})';
    final first = max(0, _been.length - 5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (b.lines.isNotEmpty)
          () {
            // As in the lectures: the lines come in on the left.
            final rows = [b.lines.length, b.names.length, 2].reduce(max);
            const x = 4.4, wide = 5.2;
            double y(int i) => 0.2 + (rows - b.lines.length) / 2 + i + 0.5;
            return _Ruled(x + wide + 0.3, rows + 0.4, (size, left, u) {
              Offset px(double x, double y) => Offset(left + x * u, y * u);
              return Stack(
                children: [
                  CustomPaint(
                    size: size,
                    painter: _Draw((canvas) {
                      for (final (i, name) in b.lines.indexed) {
                        final lit = _on.contains(name);
                        canvas.drawLine(
                          px(3.6, y(i)),
                          px(x, y(i)),
                          _pen(lit ? pens.accent : pens.ink, lit ? 3 : 1.4),
                        );
                        _write(canvas, name, px(2.6, y(i)), pens.ink, 0.56 * u, side: -1);
                      }
                      canvas.drawRect(
                        Rect.fromPoints(px(x, 0.1), px(x + wide, rows + 0.3)),
                        _pen(pens.system, 2.2),
                      );
                      final n = b.names.length, step = min(1.2, (rows + 0.2) / n);
                      for (final (i, name) in b.names.indexed) {
                        final at = px(x + wide / 2, (rows + 0.4) / 2 + (i - (n - 1) / 2) * step);
                        final text = '$name=${value(now[i])}';
                        _write(canvas, text, at, pens.ink, 0.62 * u, bold: true);
                      }
                    }),
                  ),
                  for (final (i, name) in b.lines.indexed)
                    _Bit(name, _on.contains(name) ? '1' : '0', px(3.2, y(i)), u, () {
                      setState(() {
                        if (!_on.remove(name)) _on.add(name);
                      });
                    }),
                ],
              );
            });
          }(),
        if (b.lines.isEmpty || _been.length > 1)
          GridBlockView(
            Grid(ltr: true, [
              ['מחזור', ...b.names],
              for (final (i, row) in _been.indexed.skip(first))
                [
                  '$i',
                  for (final (k, v) in row.indexed)
                    i > 0 && i == _been.length - 1 && v != _been[i - 1][k]
                        ? '**${value(v)}**'
                        : value(v),
                ],
            ]),
          ),
        Say(b.say?.call(now, _on)),
        _Clock(
          onTick: () => setState(() => _been.add(b.next(now, _on))),
          onReset: _been.length == 1 ? null : () => setState(() => _been.length = 1),
        ),
      ],
    );
  }
}

// Signals in time.

class WavesView extends StatelessWidget {
  const WavesView(this.block, {super.key});
  final Waves block;

  @override
  Widget build(BuildContext context) {
    final n = block.rows.map((w) => w.length).reduce(max);
    final rows = block.rows.length + (block.clock ? 1 : 0);
    final pens = Pens.of(context);
    // Two squares to a cycle, or one when there are many.
    final cycle = n <= 5
        ? 2.0
        : n <= 7
        ? 1.5
        : 1.0;
    return Semantics(
      label:
          'צורות גל: ${block.rows.map((w) => '${w.name} ${w.values.isEmpty ? w.bits.split('').join(' ') : w.values.join(' ')}').join('; ')}',
      child: _Ruled(
        _names + n * cycle,
        rows * 2.0,
        (size, left, u) =>
            CustomPaint(size: size, painter: _WavesPainter(block, n, cycle, left, u, pens)),
      ),
    );
  }

  static const _names = 1.5;
}

class _WavesPainter extends CustomPainter {
  _WavesPainter(this.block, this.n, this.cycle, this.left, this.u, this.pens);
  final Waves block;
  final int n;
  final double cycle, left, u;
  final Pens pens;

  @override
  void paint(Canvas canvas, Size size) {
    final x0 = left + WavesView._names * u;
    final w = cycle * u;
    final rows = [if (block.clock) Wave('clk', '10' * n), ...block.rows];
    final dotted = Paint()..color = pens.muted.withValues(alpha: 0.6);
    for (var i = 0; i <= n; i++) {
      for (var y = 4.0; y < size.height; y += 6) {
        canvas.drawCircle(Offset(x0 + i * w, y), 0.9, dotted);
      }
    }
    for (final (i, row) in rows.indexed) {
      final high = (2 * i + 0.6) * u, low = (2 * i + 1.6) * u, middle = (high + low) / 2;
      _write(canvas, row.name, Offset(x0 - 0.3 * u, middle), pens.ink, 0.56 * u, side: -1);
      if (row.values.isNotEmpty) {
        for (final (j, value) in row.values.indexed) {
          final a = x0 + j * w, b = a + w, e = 0.16 * u;
          final cell = Path()
            ..addPolygon([
              Offset(a, middle),
              Offset(a + e, high),
              Offset(b - e, high),
              Offset(b, middle),
              Offset(b - e, low),
              Offset(a + e, low),
            ], true);
          canvas.drawPath(cell, _pen(pens.ink, 1.6));
          _write(canvas, value, Offset((a + b) / 2, middle), pens.ink, 0.62 * u, bold: true);
        }
        continue;
      }
      final clock = block.clock && i == 0;
      final step = clock ? w / 2 : w;
      final bits = row.bits.split('');
      final line = Path();
      for (final (j, bit) in bits.indexed) {
        final a = x0 + j * step, y = bit == '1' ? high : low;
        j == 0 ? line.moveTo(a, y) : line.lineTo(a, y);
        line.lineTo(a + step, y);
        if (bit == '1' && !clock) {
          canvas.drawRect(
            Rect.fromLTRB(a, high, a + step, low),
            Paint()..color = pens.marker.withValues(alpha: 0.55),
          );
        }
      }
      canvas.drawPath(line, _pen(clock ? pens.muted : pens.ink, clock ? 1.5 : 2));
      if (clock) continue;
      for (final (j, bit) in bits.indexed) {
        if (bit != '1') continue;
        canvas.drawLine(
          Offset(x0 + j * step, high),
          Offset(x0 + (j + 1) * step, high),
          _pen(pens.accent, 3),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_WavesPainter old) => old.block != block || old.pens != pens || old.u != u;
}

/// Assembly, a line at a time: the next line is marked, and what the last one
/// changed is bold.
class AsmView extends StatefulWidget {
  const AsmView(this.block, {super.key});
  final Asm block;

  @override
  State<AsmView> createState() => _AsmViewState();
}

class _AsmViewState extends State<AsmView> {
  late Cpu _cpu = start(widget.block);
  Cpu? _before;
  String? _said;

  void _step() => setState(() {
    final names = {for (final (r, _, _) in widget.block.regs) reg(r): r};
    _said = said(_cpu, (r) => '`${names[r] ?? 'x$r'}`');
    _before = _cpu;
    _cpu = Cpu.copy(_cpu)..step();
  });

  void _reset() => setState(() {
    _cpu = start(widget.block);
    _before = null;
    _said = null;
  });

  @override
  Widget build(BuildContext context) {
    final Asm(:text, :regs, :mem) = widget.block;
    final lines = text.split('\n');
    String shown(int Function(Cpu c) read) {
      final now = read(_cpu);
      return _before == null || read(_before!) == now ? ltr('$now') : '**${ltr('$now')}**';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodeView(Code.asm(text, marked: {if (!_cpu.done) _cpu.next.line})),
        GridBlockView(
          Grid(ltr: true, [
            [for (final (r, _, _) in regs) r],
            if (regs.any((r) => r.$2.isNotEmpty)) [for (final (_, holds, _) in regs) holds],
            [for (final (r, _, _) in regs) shown((c) => c[r])],
          ]),
        ),
        if (mem.isNotEmpty)
          GridBlockView(
            Grid([
              ['כתובת', 'בזיכרון', 'ערך'],
              for (final (at, name, size, _) in mem) ['$at', name, shown((c) => c.load(at, size))],
            ]),
          ),
        // A sentence from the start, or the first press moves the button.
        Say(_said ?? 'השורה המסומנת היא הבאה שתרוץ.'),
        // A long program is off the screen by here, so its next line comes along.
        if (lines.length > 12)
          CodeView(
            _cpu.done
                ? const Code.asm('')
                : Code.asm(lines[_cpu.next.line - 1].trim(), marked: const {1}),
          ),
        _Clock(
          label: _cpu.done ? 'הקוד נגמר' : 'להריץ שורה',
          onTick: _cpu.done ? null : _step,
          onReset: _before == null ? null : _reset,
        ),
      ],
    );
  }
}
