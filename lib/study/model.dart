import 'dsp.dart';

/// How much a topic counts in the exam, from the past papers.
enum Weight {
  must('חובה למבחן', 3),
  useful('מועיל', 2),
  background('רקע', 1);

  const Weight(this.label, this.height);
  final String label;
  final int height;
}

/// The notebook's own margin words.
enum Mark {
  none(''),
  definition('הגדרה'),
  theorem('משפט'),
  example('דוגמה'),
  solution('פתרון'),
  exercise('מהמטלה'),
  recitation('מהתרגול'),
  notebook('מהשקפים'),
  fix('תיקון למקור'),
  tip('טיפ'),
  exam('מהמבחן');

  const Mark(this.label);
  final String label;
}

/// A signal's role keeps its colour in every lesson.
enum Role { input, system, output }

/// Text everywhere takes `$math$`, `**bold**` and code between backticks; terms
/// link by themselves.
sealed class Block {
  const Block();
}

class P extends Block {
  const P(this.text);
  final String text;
}

class M extends Block {
  const M(this.tex, {this.note});
  final String tex;

  /// The grey remark beside a step.
  final String? note;
}

class StemRow {
  const StemRow(this.name, this.sig, this.ink);

  /// TeX.
  final String name;
  final Sig sig;
  final Role ink;
}

/// One plot per signal, under each other, on one shared n axis.
class Stems extends Block {
  const Stems(this.rows, {this.caption, this.tall = false});
  final List<StemRow> rows;
  final String? caption;

  /// Two squares to a unit, for halves and thirds.
  final bool tall;
}

/// |F[k]| over Arg F[k] on one k axis: the first period dark, its copies faint.
class Dft extends Block {
  /// Of one period of a signal, from n = 0.
  const Dft(this.name, Sig this.x, {required this.from, required this.to})
    : count = null,
      half = const [];

  /// Of a real signal with period [count], from F[0] to F[⌊N/2⌋].
  const Dft.given(this.name, int this.count, this.half, {required this.from, required this.to})
    : x = null;

  final String name;
  final Sig? x;
  final int? count;
  final List<Cx> half;
  final int from, to;

  int get period => count ?? x!.v.length;
  Cx operator [](int k) {
    if (x case final x?) return fourier(x, k / period);
    final m = k % period;
    if (m < half.length) return half[m];
    final (re, im) = half[period - m];
    return (re, -im);
  }
}

/// A piece of a block diagram, read from left to right.
sealed class Wire {
  const Wire();

  /// The system it makes, in the course's notation.
  String get tex;
}

class Box extends Wire {
  const Box(this.name);
  final String name;
  @override
  String get tex => name;
}

class Gain extends Wire {
  const Gain(this.by);
  final int by;
  @override
  String get tex => '$by';
}

class Chain extends Wire {
  const Chain(this.parts);
  final List<Wire> parts;
  @override
  String get tex =>
      [for (final p in parts.reversed) p is Parallel ? '(${p.tex})' : p.tex].join(r'\circ ');
}

/// Paths side by side, added at the end.
class Parallel extends Wire {
  const Parallel(this.paths);
  final List<Wire> paths;
  @override
  String get tex => paths.map((p) => p.tex).join('+');
}

class Diagram extends Block {
  const Diagram(this.body, {this.frame = '', this.input = 'x', this.output = ''});
  final Wire body;

  /// The name of the whole system, under a dashed frame.
  final String frame;
  final String input, output;
}

class Shot extends Block {
  const Shot(this.name, this.source, {this.caption});

  /// assets/notebook/[name].webp, cut by tool/build_shots.py.
  final String name;
  final String source;
  final String? caption;
}

/// Long multiplication, revealed row by row.
class LongMul extends Block {
  const LongMul(this.a, this.b, {this.aName = 'x_1', this.bName = 'x_2'});
  final Sig a, b;
  final String aName, bName;
}

/// Hands-on convolution: drag x₁'s samples, move n, watch the sum and output.
/// With [corr], cross correlation: x₂ slides without turning over.
class ConvLab extends Block {
  const ConvLab(this.a, this.b, {this.corr = false});
  final Sig a, b;
  final bool corr;
}

/// A number line. With [pi], the numbers are multiples of π; with [frac],
/// they read 1/4 rather than 0.25.
class Ruler {
  const Ruler(
    this.from,
    this.to, {
    this.step = 1,
    this.pi = false,
    this.frac = false,
    this.name = '',
  });
  final double from, to, step;
  final bool pi, frac;
  final String name;
}

/// Something to slide, starting at [at].
class Knob {
  const Knob(this.name, this.from, this.to, this.at, {this.step = 1, this.pi = false});

  /// TeX.
  final String name;
  final double from, to, at, step;

  /// Shown, not passed, as a multiple of π.
  final bool pi;
}

class Trace {
  const Trace(
    this.name,
    this.role,
    this.at, {
    this.every,
    this.faint = false,
    this.holes = const [],
  });

  /// TeX.
  final String name;
  final Role role;

  /// The value at x, given the knobs.
  final double Function(double x, List<double> k) at;

  /// Samples this far apart instead of a line.
  final double Function(List<double> k)? every;

  /// Stays behind the others, for comparison.
  final bool faint;

  /// Open circles: where the line comes to and has no value.
  final List<(double, double)> holes;
}

double everyOne(List<double> k) => 1;

/// Curves and samples computed from functions, with sliders to play with.
class Graph extends Block {
  const Graph(this.traces, {required this.x, required this.y, this.knobs = const [], this.say});
  final List<Trace> traces;
  final Ruler x, y;
  final List<Knob> knobs;

  /// What the picture shows right now.
  final String Function(List<double> k)? say;
}

class Dot {
  const Dot(
    this.re,
    this.im, [
    this.name = '',
    this.role = Role.input,
    this.arm = true,
    this.angle = false,
    this.drop = false,
  ]);
  final double re, im;

  /// TeX.
  final String name;
  final Role role;

  /// A line from 0, the arc of Arg, and dotted lines to the axes.
  final bool arm, angle, drop;
}

/// The complex plane. [moving] draws from the knobs; with [drag] the first two
/// are the point under the finger.
class Plane extends Block {
  const Plane({
    this.dots = const [],
    this.moving,
    this.size = 3,
    this.circle,
    this.closed = false,
    this.knobs = const [],
    this.drag = false,
    this.axes,
    this.say,
  });
  final List<Dot> dots;
  final List<Dot> Function(List<double> k)? moving;

  /// Units from 0 to the edge.
  final double size;
  final double? circle;

  /// Joins the dots into a polygon.
  final bool closed;
  final List<Knob> knobs;
  final bool drag;

  /// For vectors of two samples: what the axes are, instead of Re and Im.
  final (String, String)? axes;
  final String Function(List<double> k)? say;
}

enum Lang { python, verilog, asm, c }

/// Python, and what it prints: tool/check_code.py runs every one of them. Or
/// Verilog, which test/verilog.dart runs. Or C and RISC-V assembly.
class Code extends Block {
  const Code(this.text, {this.out}) : lang = Lang.python, marked = const {};
  const Code.verilog(this.text, {this.marked = const {}}) : lang = Lang.verilog, out = null;
  const Code.asm(this.text, {this.marked = const {}}) : lang = Lang.asm, out = null;
  const Code.c(this.text, {this.marked = const {}}) : lang = Lang.c, out = null;
  final String text;
  final String? out;
  final Lang lang;

  /// Lines under the highlighter, from 1.
  final Set<int> marked;
}

/// Assembly to run a line at a time, by lib/study/riscv.dart. Under it the
/// registers it uses and the memory, as they are now.
class Asm extends Block {
  const Asm(this.text, {required this.regs, this.mem = const []});
  final String text;

  /// Name in the text, what it holds (or nothing), and its value at first.
  final List<(String reg, String holds, int value)> regs;

  /// Address, name, bytes and value.
  final List<(int at, String name, int size, int value)> mem;
}

/// The parts a circuit is drawn from.
enum Kind { and, or, xor, not, nand, nor, xnor, mux, dff }

/// A part that drives the wire [out]. [x] is its left side and [y] the height
/// of its output, in squares of the page.
class Gate {
  const Gate(this.out, this.kind, this.ins, this.x, this.y);
  final String out;
  final Kind kind;

  /// Wires, from the top. A mux: a, b, then Sel from below. A flip-flop: d.
  final List<String> ins;
  final double x, y;
}

/// A digital circuit that works: touching an input flips it, the button is a
/// clock edge, and a wire that carries 1 is drawn in the pen's colour.
class Circuit extends Block {
  const Circuit(
    this.gates, {
    this.inputs = const [],
    this.rails = false,
    this.oneHot = false,
    this.on = const {},
    this.outputs = const [],
    this.say,
  });
  final List<Gate> gates;

  /// Name, x and y where its wire starts. A clock isn't listed: it is drawn
  /// under the flip-flops.
  final List<(String, double, double)> inputs;

  /// The inputs hang from the top as long wires that the gates tap into.
  final bool rails;

  /// Touching an input turns the others off.
  final bool oneHot;

  /// The inputs and flip-flops that start at 1.
  final Set<String> on;

  /// Wires that leave on the right, with their name and value.
  final List<String> outputs;
  final String Function(Map<String, bool> v)? say;
}

/// A part of the library as a box that works: [ins] on the left, [sel] from
/// below, [outs] on the right. Touching an input flips it.
class Chip extends Block {
  const Chip(
    this.name, {
    required this.ins,
    this.sel = const [],
    required this.outs,
    required this.run,
    this.on = const {},
    this.oneHot = false,
    this.say,
  });
  final String name;

  /// From the top; [sel] from the highest bit.
  final List<String> ins, sel, outs;

  /// The outputs that are 1 when these inputs are.
  final Set<String> Function(Set<String> on) run;

  /// The inputs that start at 1.
  final Set<String> on;

  /// Touching one of [ins] turns the others off.
  final bool oneHot;
  final String Function(Set<String> on)? say;
}

/// One instruction as its 32 bits, with the fields above and the hex digits
/// below. Touching a field says what is in it.
class Word extends Block {
  const Word(this.text);

  /// With numbers, not labels: `beq x5, x7, 8`.
  final String text;
}

/// The low bits of an address, cut into tag, index and offset. Touching a bit
/// flips it. Without an index, for a fully associative cache.
class Address extends Block {
  const Address(this.value, {this.index = 0, required this.offset, this.bits = 12});
  final int value;

  /// Widths in bits. What is left of [bits] is the end of the tag.
  final int index, offset;

  /// Drawn; a multiple of 4, for the hex digits below.
  final int bits;
}

/// A cache read from one address after another, one per tap: hit or miss, and
/// what sits in it. The least recently used block leaves.
class CacheRun extends Block {
  const CacheRun(this.reads, {required this.blocks, required this.bytes, this.ways = 1});
  const CacheRun.full(this.reads, {required this.blocks, required this.bytes}) : ways = blocks;
  final List<int> reads;

  /// Powers of 2. [bytes] in a block; 1 when the addresses count words.
  final int blocks, bytes;

  /// 1: direct mapped.
  final int ways;
}

/// A number in bits under their weights. Touching a bit flips it.
class Bits extends Block {
  const Bits(
    this.bits, {
    this.signed = false,
    this.weights = true,
    this.places = const [],
    this.say,
  });
  final String bits;

  /// Two's complement: the highest weight is negative.
  final bool signed;
  final bool weights;

  /// What is over the bits instead of their weights, for example their numbers.
  final List<String> places;
  final String Function(String bits)? say;
}

/// What a long addition comes to: every row in bits, the highest first.
/// [carry] is what each column passes on, a borrow when [minus].
typedef Sum = ({String x, String y, String sum, String carry, bool minus});

/// Long addition with its carries. Touching a bit flips it.
class LongAdd extends Block {
  const LongAdd(
    this.x,
    this.y, {
    this.minus = false,
    this.fixed = false,
    this.parts = false,
    this.sel = false,
    this.say,
  });
  final String x, y;

  /// Long subtraction, with borrows.
  final bool minus;

  /// The sum keeps the width of the numbers; the last carry isn't a digit of it.
  final bool fixed;

  /// As a circuit: a full adder to a column.
  final bool parts;

  /// A circuit with an input that turns it into subtraction: y passes a xor
  /// with it, and it is the first carry.
  final bool sel;
  final String Function(Sum s)? say;
}

/// From one state to the next. [on] is the input that takes it there; empty
/// when every clock edge does.
class Move {
  const Move(this.from, this.to, [this.on = '']);
  final int from, to;
  final String on;
}

/// A Moore machine, each state with its output, as the course draws it: A/00.
class Machine extends Block {
  const Machine(
    this.states,
    this.moves, {
    this.at = const [],
    this.input = '',
    this.play = true,
    this.shown,
  });

  /// Name and output, which may be empty. The first is where it starts.
  final List<(String, String)> states;
  final List<Move> moves;

  /// Centres in squares; without them the states stand in a circle.
  final List<(double, double)> at;

  /// The name of the input whose values are on the arrows.
  final String input;

  /// With a clock to press. Without it, a drawing.
  final bool play;

  /// How the outputs are listed under the drawing, for example as numbers.
  final String Function(String output)? shown;
}

/// Registers and the clock: the control [lines] can be touched, a press moves
/// every register at once, and a table keeps the cycles so far.
class Regs extends Block {
  const Regs(
    this.names,
    this.start,
    this.next, {
    this.lines = const [],
    this.on = const {},
    this.bits = 0,
    this.say,
  });
  final List<String> names;
  final List<int> start;

  /// What the registers [r] hold after the edge, while the lines [on] are 1.
  final List<int> Function(List<int> r, Set<String> on) next;
  final List<String> lines;

  /// The lines that start at 1.
  final Set<String> on;

  /// Also writes the values in this many bits.
  final int bits;

  /// What the next edge will do.
  final String Function(List<int> r, Set<String> on)? say;
}

/// A signal in time: a character a clock cycle.
class Wave {
  const Wave(this.name, this.bits) : values = const [];

  /// Several wires at once, with a value for every cycle.
  const Wave.bus(this.name, this.values) : bits = '';
  final String name, bits;
  final List<String> values;

  int get length => values.isEmpty ? bits.length : values.length;
}

/// Timing diagram, one clock cycle after another, with the clock on top.
class Waves extends Block {
  const Waves(this.rows, {this.clock = true});
  final List<Wave> rows;
  final bool clock;
}

/// A ruled table; the first row is its head.
class Grid extends Block {
  const Grid(this.rows, {this.flex = const [], this.ltr = false});
  final List<List<String>> rows;

  /// First column on the left, for truth tables: that is how bits are read.
  final bool ltr;

  /// Relative column widths.
  final List<double> flex;
}

class Step {
  const Step(this.text, [this.tex]);
  final String text;
  final String? tex;
}

/// A worked solution, one step per tap.
class Steps extends Block {
  const Steps(this.steps);
  final List<Step> steps;
}

class LessonCard {
  const LessonCard(this.title, this.blocks, {this.mark = Mark.none});
  final String title;
  final Mark mark;
  final List<Block> blocks;
}

/// One lettered part of an exam question, with a full answer.
class Part {
  const Part(
    this.letter,
    this.points,
    this.ask,
    this.solution, {
    this.options = const [],
    this.answer = 0,
  });
  final String letter;
  final int points;
  final String ask;

  /// Multiple choice, in the order they are shown. From the second line on an
  /// option is code. None for an open question, which is marked by hand.
  final List<String> options;

  /// The right one of [options].
  final int answer;

  /// At most one [Steps] in it: the heading over them says "פתרון" once.
  final List<Block> solution;
}

/// A question from a past paper: the scan, the same words typed, the parts.
class Problem {
  const Problem(
    this.n, {
    required this.scans,
    required this.given,
    this.fix,
    required this.parts,
    required this.lessons,
  });
  final int n;
  final List<Shot> scans;
  final List<Block> given;

  /// What is misprinted, said up front, the way it is announced in the room.
  final String? fix;
  final List<Part> parts;
  final List<int> lessons;

  int get points => parts.fold(0, (s, p) => s + p.points);

  /// Multiple choice. Such a question has one part.
  bool get choice => parts.first.options.isNotEmpty;
}

class Paper {
  const Paper(this.id, this.title, this.problems);

  /// Never renamed: progress is stored under it.
  final String id;
  final String title;
  final List<Problem> problems;

  bool get choice => problems.every((q) => q.choice);

  String key(Problem q, Part p) => '$id.${q.n}${p.letter}';

  /// Every part's key and points.
  Map<String, int> get worth => {
    for (final q in problems)
      for (final p in q.parts) key(q, p): p.points,
  };
}

class Question {
  const Question(
    this.id,
    this.text, {
    this.given = const [],
    required this.options,
    required this.answer,
    required this.why,
    this.traps = const {},
  });

  /// Never reused or renamed: progress is stored under it.
  final String id;
  final String text;
  final List<Block> given;
  final List<String> options;
  final int answer;
  final String why;

  /// What a wrong option gives away, by its index.
  final Map<int, String> traps;
}

class Lesson {
  const Lesson(
    this.n,
    this.title,
    this.weight,
    this.source, {
    this.goal = '',
    this.exams = const [],
    this.cover,
    this.cards = const [],
    this.questions = const [],
    this.summary = '',
    this.formulas = const [],
  });

  final int n;
  final String title;
  final Weight weight;

  /// Where it comes from: lectures and exercise sheets.
  final String source;
  final String goal;

  /// Past papers that needed it.
  final List<String> exams;

  /// A picture of what the lesson is about, under its goal.
  final Block? cover;
  final List<LessonCard> cards;
  final List<Question> questions;
  final String summary;

  /// TeX, for the summary and for the context sent with a question.
  final List<String> formulas;

  bool get ready => cards.isNotEmpty;
}

class Chapter {
  const Chapter(this.letter, this.title, this.lessons);
  final String letter;
  final String title;
  final List<Lesson> lessons;
}

/// A concept. Its [forms] turn into links wherever they appear in a text.
class Term {
  const Term(
    this.id,
    this.name, {
    required this.forms,
    required this.short,
    this.tex,
    required this.example,
    this.full = const [],
    required this.lesson,
  });

  final String id;
  final String name;

  /// Every spelling to catch, without prefixes (ה, ב, ל, ו, ש, כ, מ).
  final List<String> forms;

  /// One or two sentences for the popup.
  final String short;
  final String? tex;

  /// What it looks like: a drawing, or a small worked example.
  final Block example;
  final List<Block> full;

  /// The lesson that teaches it.
  final int lesson;
}
