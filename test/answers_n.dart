part of 'answers_test.dart';

// Chapter יד: what is under the main memory, and what is beside the core.

/// Reading from a disk, in ms. [far] is the seek.
double _disk(double far, int turns, int bytes, {double rate = 100e6, double control = 0.2}) =>
    far + 60000 / turns / 2 + bytes / rate * 1000 + control;

/// The physical address, or null when the page is not in memory.
int? _translate(Grid table, int address, {int offset = 12}) {
  final row = _rows(table)[address >> offset];
  expect(int.parse(row[0]), address >> offset);
  return row[1] == '1' ? int.parse(row[2]) << offset | address & (1 << offset) - 1 : null;
}

/// The positions, from 1, that check [p] is over.
List<int> _over(int p, int n) => [
  for (var i = 1; i <= n; i++)
    if (i & p != 0) i,
];

/// The word with its checks, as the lesson builds it.
String _hamming(String data, [int n = 12]) {
  final w = List.filled(n + 1, 0);
  var next = 0;
  for (var i = 1; i <= n; i++) {
    if (i & i - 1 != 0) w[i] = int.parse(data[next++]);
  }
  for (var p = 1; p <= n; p *= 2) {
    w[p] = _over(p, n).fold(0, (t, i) => t + w[i]) % 2;
  }
  return w.skip(1).join();
}

/// The checks of a word that was read, as a number.
int _wrong(String w) => [
  for (var p = 1; p <= w.length; p *= 2)
    if (_over(p, w.length).where((i) => w[i - 1] == '1').length.isOdd) p,
].fold(0, (a, b) => a + b);

String _flip(String w, int at) => w.replaceRange(at - 1, at, w[at - 1] == '1' ? '0' : '1');
int _apart(String a, String b) => [
  for (var i = 0; i < a.length; i++)
    if (a[i] != b[i]) i,
].length;

/// Where the controller goes: its states, and the cycles, when the memory
/// takes [memory].
(List<String>, int) _served(Machine m, List<String> events, int memory) {
  var at = m.states.indexWhere((s) => s.$1 == 'Compare');
  final way = ['Compare'];
  var cycles = 1;
  for (final e in events) {
    at = m.moves.singleWhere((x) => x.from == at && x.on == e).to;
    final name = m.states[at].$1;
    way.add(name);
    cycles += switch (name) {
      'Write' || 'Allocate' => memory,
      'Compare' => 1,
      _ => 0,
    };
  }
  return (way, cycles);
}

/// Two caches and a memory with one variable in it, as the tables show them.
class _Shared {
  _Shared(this.memory, {required this.snoop});
  final bool snoop;
  int memory;
  final copies = <String, int>{};
  String? owner;

  int read(String who) {
    if (copies[who] case final had?) return had;
    // The cache that wrote supplies the value, and the memory hears it too.
    if (owner case final o?) memory = copies[o]!;
    owner = null;
    return copies[who] = memory;
  }

  void write(String who, int n) {
    if (snoop) {
      copies.removeWhere((other, _) => other != who);
      owner = who;
    } else {
      memory = n;
    }
    copies[who] = n;
  }

  List<String> get row => ['${copies['A'] ?? ''}', '${copies['B'] ?? ''}', '$memory'];
}

Machine get _control => _blocks(90).whereType<Machine>().single;

void chapterN() {
  // 87
  double ms(String o) => double.parse(o.replaceFirst('ms', ''));
  _only('ds-turn', (o) => (ms(o) - 60000 / 7200 / 2).abs() < 0.005);
  _only('ds-total', (o) => (ms(o) - _disk(5, 10000, 4096)).abs() < 0.005);
  expect(1000 * _disk(5, 10000, 512), greaterThan(100 * _disk(5, 10000, 512 * 1000)));
  words('ds-row', 'זה אחרי זה: על seek וסיבוב משלמים כמעט רק פעם אחת');
  words('ds-usb', 'NAND, כי הוא צפוף וזול');
  words('ds-wear', 'שאף בלוק לא יתבלה הרבה לפני האחרים');

  // 88
  final table = _all['vm-tr']!.given.whereType<Grid>().single;
  _only('vm-tr', (o) => int.parse(_one(o)) == _translate(table, 0x1F04));
  _only('vm-off', (o) => 1 << _int(o) == 16 * 1024);
  value('vm-rows', C((1 << 32) / 4096));
  words('vm-tlb', 'השורה נטענת מטבלת הדפים, והגישה חוזרת');
  words('vm-back', 'כי כתיבה לדיסק עולה מיליוני מחזורים');
  words('vm-two', 'כל אחת את הנתון שלה, כי לכל אחת טבלת דפים');

  // 89
  _only('rl-avail', (o) => (double.parse(o.replaceFirst('%', '')) - 99000 / 1000).abs() < 1e-9);
  final [a, b] = code('rl-dist').split('\n');
  _only('rl-dist', (o) => _int(o) == _apart(a, b));
  final got = code('rl-find');
  _only('rl-find', (o) => int.tryParse(o) == _wrong(got));
  final data = [
    for (final i in [3, 5, 6, 7, 9, 10, 11, 12]) _flip(got, _wrong(got))[i - 1],
  ].join();
  expect(_flip(_hamming(data), _wrong(got)), got);
  _only('rl-four', (o) => '${_list(o)}' == '${_over(4, 12)}');
  words('rl-two', 'יש שתי שגיאות, ואי אפשר לתקן');
  words('rl-guest', 'המעבד עוצר אותה, וה-VMM מחקה את הפקודה');

  // 90
  final (way, _) = _served(_control, ['dirty', 'ready', 'ready'], 1);
  _only('mc-path', (o) => '${_named2(o)}' == '${way.skip(1).toList()}');
  _only('mc-time', (o) => _int(o) == _served(_control, ['dirty', 'ready', 'ready'], 80).$2);
  final stale = _Shared(3, snoop: false)
    ..read('A')
    ..read('B')
    ..write('B', 8);
  _only('mc-stale', (o) => int.tryParse(o) == stale.read('A'));
  final fresh = _Shared(3, snoop: true)
    ..read('A')
    ..read('B')
    ..write('A', 8);
  expect(fresh.copies, {'A': 8});
  words('mc-inv', 'הוא מתבטל, והקריאה הבאה של B תהיה פספוס');
  final ends = _cores('ld x5, 0(x21)\naddi x5, x5, 1\nsd x5, 0(x21)', x: 3).ends;
  _only('mc-race', (o) => _sameSet(_list(o).toSet(), ends));
  words('mc-sc', 'הכתיבה לא התבצעה, וצריך להתחיל שוב מ-`lr.d`');
}

/// The states named in an option, in order.
List<String> _named2(String o) => [for (final m in RegExp(r'[A-Z]\w+').allMatches(o)) m[0]!];

void cardsN() {
  // 87
  final graph = _blocks(87).whereType<Graph>().single;
  for (final (turns, far) in [(5, 0.0), (10, 5.0), (15, 4.0), (15, 1.0)]) {
    final drawn = graph.traces.single.at(turns.toDouble(), [far]);
    expect(drawn, closeTo(_disk(far, turns * 1000, 512), 0.001));
  }
  expect(_disk(4, 15000, 512).toStringAsFixed(1), '6.2');
  expect(_disk(1, 15000, 512).toStringAsFixed(1), '3.2');
  expect((10000 * 1000 / 60 / 24 / 365).round(), 19);

  // 88
  final table = _blocks(88).whereType<Grid>().firstWhere((g) => g.rows[0][1] == 'valid');
  expect(_translate(table, 0x3A10), 0x7A10);
  expect(_translate(table, 0x2000), isNull);
  final tlb = _blocks(88).whereType<CacheRun>().single;
  final cache = Cache(tlb);
  final seen = [for (final page in tlb.reads) cache.read(page)];
  expect([for (final x in seen) x.hit], [false, false, true, false, false, false, true]);
  expect(seen[5].out, 1);

  // 89: all the words of the code, and what the lesson says of them.
  final code = [for (var d = 0; d < 256; d++) _hamming(_wide(d, 8))];
  expect(_hamming('10011010'), '011100101010');
  String even(String w) => '$w${'1'.allMatches(w).length % 2}';
  int nearest(List<String> words) => [
    for (var i = 0; i < words.length; i++)
      for (var j = 0; j < i; j++) _apart(words[i], words[j]),
  ].reduce(min);
  expect(nearest(code), 3);
  expect(nearest([for (final w in code) even(w)]), 4);
  final bits = _blocks(89).whereType<Bits>().single;
  expect(bits.places, [for (var i = 1; i <= 12; i++) '$i']);
  expect(bits.bits, _hamming('10011010'));
  for (final w in [code[0], bits.bits, code[211]]) {
    expect(bits.say!(w), contains('אין שגיאה'));
    for (var i = 1; i <= 12; i++) {
      final one = _flip(w, i);
      expect(bits.say!(one), endsWith('השגיאה במקום $i.'));
      expect(bits.say!(one), contains('`${_wide(i, 4)}`'));
      expect('1'.allMatches(_flip(even(w), i)).length.isOdd, isTrue);
      for (var j = 1; j < i; j++) {
        // Two: a wrong place or none at all, and the parity of the word is even.
        final two = _flip(one, j);
        expect([0, i, j].contains(_wrong(two)), isFalse);
        expect(bits.say!(two), isNot(contains('אין שגיאה')));
        expect('1'.allMatches(_flip(_flip(even(w), i), j)).length.isEven, isTrue);
      }
    }
  }
  final checks = _blocks(89).whereType<Grid>().firstWhere((g) => g.rows[1][0] == 'p1');
  for (final row in _rows(checks)) {
    expect(_list(row[1]), _over(_digits(row[0]), 12));
  }
  // How many ones each check finds before it is set.
  final w = _hamming('10011010');
  expect(
    [
      for (final p in [1, 2, 4, 8]) _over(p, 12).where((i) => i != p && w[i - 1] == '1').length,
    ],
    [4, 3, 1, 2],
  );
  // 64 bits: seven checks, and one more for the whole word.
  var m = 0;
  while (1 << m < 64 + m + 1) {
    m++;
  }
  expect(m + 1, 8);

  // 90: the way and the cost of every access.
  final paths = _blocks(90).whereType<Grid>().firstWhere((g) => g.rows[0].last == 'מחזורים');
  for (final (i, events) in [
    ['hit'],
    ['clean', 'ready', 'hit'],
    ['dirty', 'ready', 'ready', 'hit'],
  ].indexed) {
    final (way, cycles) = _served(_control, events, 100);
    expect(way.last, 'Idle');
    expect(_named2(_rows(paths)[i][1]), way.take(way.length - 1).toList());
    expect(int.parse(_rows(paths)[i][2]), cycles);
  }
  // Both tables, line by line.
  for (final snoop in [false, true]) {
    final grid = _blocks(90)
        .whereType<Grid>()
        .firstWhere((g) => g.rows[0].contains('A') && g.rows[0].contains('על הפס') == snoop);
    final x = _Shared(0, snoop: snoop);
    for (final row in _rows(grid)) {
      final who = row[0][0], had = x.copies.containsKey(who);
      row[0].contains('כותבת') ? x.write(who, 1) : x.read(who);
      expect(row.sublist(row.length - 3), x.row, reason: row[0]);
      if (snoop) expect(row[1], had ? 'invalidate' : 'miss');
    }
  }
  expect(_sums(87, 90), greaterThan(8));
}

/// Two cores with a memory between them, both at x21 = [x] and a lock at x20,
/// run in every possible order: what x can be when both are done, and whether
/// they were ever both inside, between the lines [inside].
({Set<int> ends, bool together}) _cores(String text, {required int x, (int, int)? inside}) {
  final labels = <String, int>{};
  final program = <List<String>>[];
  for (final line in text.split('\n')) {
    final m = RegExp(r'^\s*(?:(\w+):)?\s*(.*)$').firstMatch(line)!;
    if (m[1] case final name?) labels[name] = program.length;
    if (m[2]!.isNotEmpty) program.add(m[2]!.split(RegExp(r'[\s,]+')));
  }
  int r(String s) => int.parse(RegExp(r'x(\d+)').firstMatch(s)![1]!);

  // pc, x5, x10, x11, x12 and the reservation of each core; the lock; x.
  const own = [5, 10, 11, 12];
  final ends = <int>{};
  final seen = <String>{};
  var together = false;
  final open = [
    [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, x],
  ];
  while (open.isNotEmpty) {
    final s = open.removeLast();
    if (!seen.add('$s')) continue;
    if (s[0] == program.length && s[6] == program.length) ends.add(s[13]);
    if (inside case (final from, final to)) {
      together |= [s[0], s[6]].every((pc) => pc >= from && pc < to);
    }
    for (final me in [0, 6]) {
      if (s[me] == program.length) continue;
      final t = [...s];
      int get(String name) => r(name) == 0 ? 0 : s[me + 1 + own.indexOf(r(name))];
      void set(String name, int n) => t[me + 1 + own.indexOf(r(name))] = n;
      final i = program[s[me]];
      final cell = i.last.contains('(') || i.length > 2 && i[2].contains('(')
          ? 12 + r(i.firstWhere((p) => p.contains('('))) - 20
          : -1;
      void store(int n) {
        t[cell] = n;
        // Whoever has a reservation on the lock loses it.
        if (cell == 12) t[5] = t[11] = 0;
      }

      t[me]++;
      switch (i[0]) {
        case 'addi':
          set(i[1], get(i[2]) + int.parse(i[3]));
        case 'ld':
          set(i[1], s[cell]);
        case 'sd':
          store(get(i[1]));
        case 'lr.d':
          set(i[1], s[cell]);
          t[me + 5] = 1;
        case 'sc.d':
          if (s[me + 5] == 1) store(get(i[3]));
          set(i[1], 1 - s[me + 5]);
        case 'bne':
          if (get(i[1]) != get(i[2])) t[me] = labels[i[3]]!;
        default:
          throw FormatException('no instruction', i[0]);
      }
      open.add(t);
    }
  }
  return (ends: ends, together: together);
}

void lock() {
  const work = 'ld x5, 0(x21)\naddi x5, x5, 1\nsd x5, 0(x21)';
  expect(_cores(work, x: 5).ends, {6, 7});
  final card = lessonAt(90).cards.firstWhere((c) => c.title == 'מנעול');
  final take = card.blocks.whereType<Code>().single.text.trimRight();
  final free = _codes(
    card.blocks.whereType<P>().map((p) => p.text).firstWhere((t) => t.contains('פותחים')),
  ).single;
  final lines = take.split('\n').where((l) => l.trim().isNotEmpty).length;
  final both = _cores('$take\n$work\n$free', x: 5, inside: (lines, lines + 3));
  expect(both.ends, {7});
  expect(both.together, isFalse);
  // Without looking at what sc.d says, both can get in.
  final careless = take.replaceFirst(RegExp(r'\n[^\n]*x11, x0, again'), '');
  expect(_cores('$careless\n$work\n$free', x: 5, inside: (lines - 1, lines + 2)).together, isTrue);
}
