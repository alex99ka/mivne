part of 'answers_test.dart';

// Chapter יב: a cache kept as plain lists of block numbers, the one touched
// last at the end. It shares nothing with the one that draws.

typedef _Try = ({bool hit, int? out});

List<_Try> _runs(List<int> addresses, {required int blocks, required int bytes, int ways = 1}) {
  final held = <int, List<int>>{};
  return [
    for (final a in addresses)
      () {
        final block = a ~/ bytes;
        final row = held.putIfAbsent(block % (blocks ~/ ways), () => []);
        final hit = row.remove(block);
        final out = !hit && row.length == ways ? row.removeAt(0) * bytes : null;
        row.add(block);
        return (hit: hit, out: out);
      }(),
  ];
}

int _hits(List<_Try> t) => t.where((r) => r.hit).length;

List<int> _hexes(String s) => [
  for (final m in RegExp(r'0x[0-9A-F]+').allMatches(s)) int.parse(m[0]!),
];

/// "2 פגיעות, 5 פספוסים".
(int, int) _score(String o) {
  final [h, m] = [
    for (final s in o.split(', '))
      s.endsWith('אחת') || s.endsWith('אחד') ? 1 : int.parse(s.split(' ').first),
  ];
  return (h, m);
}

int _log(int n) {
  var bits = 0;
  while (1 << bits < n) {
    bits++;
  }
  expect(1 << bits, n);
  return bits;
}

/// Every bit of a cache: the block, its tag and valid, in each line.
int _storage(int lines, int blockBytes, int address, {int ways = 1, int more = 0}) =>
    lines * (8 * blockBytes + address - _log(lines ~/ ways) - _log(blockBytes) + 1 + more);

void _number(String id, num want) =>
    _only(id, (o) => ((num.tryParse(o.split(' ').first) ?? double.nan) - want).abs() < 1e-9);

void chapterL() {
  // 73
  _number('mh-ratio', (200 - 30) / 200);
  words('mh-local', 'באיברים של `a`, שנקראים אחד אחרי השני');
  words('mh-why', 'הוא יקר מאוד ותופס הרבה מקום');
  words('mh-key', 'הכתובת');
  words('mh-level', 'הוא קטן יותר ומהיר יותר');
  words('mh-block', 'כי כנראה יבקשו גם את השכנים שלו');

  // 74
  _number('dr-lines', _log((1 << 30) ~/ 8));
  words('dr-refresh', 'הקבל דולף');
  words('dr-use', 'מטמון מ-SRAM, זיכרון מ-DRAM');
  words('dr-rom', 'בהדלקה ה-RAM ריק, והמעבד צריך פקודות');
  words('dr-read', 'הוא מתרוקן, וצריך לכתוב בחזרה');
  words('dr-ddr', 'נתון עובר בעליית השעון וגם בירידה');

  // 75
  _number('ad-index', _hexes(_all['ad-index']!.text).single ~/ 16 % 16);
  _number('ad-tag', 32 - _log(64) - _log(32));
  _number('ad-offset', _log(8 * 64 ~/ 8));
  _only('ad-same', (o) => int.parse(_one(o)) ~/ 16 % 16 == 0x140 ~/ 16 % 16);
  _number('ad-block', 45 % 8);
  words('ad-valid', 'שורה שעוד לא מילאו יכולה להכיל במקרה את אותו tag');

  // 76
  final list = _hexes(_all['dm-count']!.text);
  expect(list, hasLength(7));
  final count = _hits(_runs(list, blocks: 16, bytes: 8));
  _only('dm-count', (o) => _score(o) == (count, 7 - count));
  _number('dm-rec', _hits(_runs(_hexes(_all['dm-rec']!.text), blocks: 8, bytes: 16)));
  expect(0x120 ~/ 8, 0x124 ~/ 8);
  words('dm-why', 'היא באותו בלוק כמו `0x120`');
  _only('dm-pair', (o) {
    final [a, b] = _hexes(o);
    return _runs([a, b], blocks: 32, bytes: 8).last.out == a;
  });
  _only('dm-split', (o) => o == 'tag ${0x2A0 ~/ 256}, index ${0x2A0 ~/ 8 % 32}');
  expect(_runs([0x10, 0x30, 0x10], blocks: 8, bytes: 4).last, (hit: false, out: 0x30));
  words('dm-after', 'פספוס, כי `0x30` הוציאה אותה');

  // 77
  _number('bw-blocks', 32 * 32 / 256);
  final eight = _hexes(_all['bw-rec']!.text);
  expect(eight, _hexes(_all['dm-rec']!.text));
  _number('bw-rec', _hits(_runs(eight, blocks: 8 * 4 ~/ 16, bytes: 16)));
  _only('bw-next', (o) => _runs([0x30, int.parse(_one(o))], blocks: 64, bytes: 16).last.hit);
  _number('bw-read', (1 << 11 - 6 + 1) * (1 << 5 - 0 + 1));
  words('bw-big', 'יש פחות בלוקים, והם מתחרים על אותן שורות');
  _only('bw-out', (o) => _runs([0x84, int.parse(_one(o))], blocks: 32, bytes: 32).last.out == 0x80);

  // 78
  _number('cb-total', _storage(32 * 32 ~/ 64, 8, 32));
  _number('cb-tag', 32 - _log(8 * 1024 ~/ 32) - _log(32));
  _number('cb-line', 8 * (1 << 5) + (63 - 10 + 1) + 1);
  expect(_storage(32, 32, 32), lessThan(_storage(64, 16, 32)));
  words('cb-double', 'קטן, כי יש פחות שורות עם tag ו-valid');
  _number('cb-lines', 4 * 1024 * 8 / 128);
  words('cb-saved', 'רק ה-tag');

  // 79
  final fully = _hexes(_all['lr-count']!.text);
  expect(fully, hasLength(8));
  final found = _hits(_runs(fully, blocks: 4, bytes: 8, ways: 4));
  _only('lr-count', (o) => _score(o) == (found, 8 - found));
  final gone = _runs(_hexes(_all['lr-out']!.text), blocks: 4, bytes: 16, ways: 4).last.out;
  _only('lr-out', (o) => _hexes(o).firstOrNull == gone);
  _number('lr-tag', 32 - _log(16));
  _number('lr-bits', _storage(4, 4, 32, ways: 4));
  words('lr-cost', 'צריך משווה לכל שורה');
  final two = _hexes(_all['lr-direct']!.text);
  _only(
    'lr-direct',
    (o) => o == [1, 4].map((w) => _hits(_runs(two, blocks: 4, bytes: 4, ways: w))).join(' ו-'),
  );

  // 80
  _number('nw-index', _log(64 ~/ 4));
  _number('nw-set', 45 % (16 ~/ 2));
  words('nw-tag', 'מתארך בביט אחד');
  _number('nw-comp', 4);
  _number('nw-run', _hits(_runs([0, 4, 0, 4, 2, 0], blocks: 4, bytes: 1, ways: 2)));

  // 81
  _number('wr-count', 1);
  words('wr-dirty', 'פשוט דורסים אותו');
  _number('wr-cpi', 1 + 0.2 * 60);
  words('wr-buffer', 'כשהתור מלא');
  words('wr-around', 'כשכותבים בלוק שלם בלי לקרוא אותו קודם');
  _number('wr-bits', _storage(1024, 16, 32, more: 1));

  // 82
  _only('am-amat', (o) => o == '${1 + 50 ~/ 10}ns');
  _number('am-cpi', 1 + 0.01 * 100 + 0.4 * 0.05 * 100);
  _number('am-l2', 1 + 0.04 * 10 + 0.01 * 200);
  words('am-conflict', 'יותר שורות בקבוצה');
  final walk = _runs([for (var i = 0; i < 64; i++) 4 * i], blocks: 64, bytes: 16);
  _number('am-loop', 64 - _hits(walk));
  words('am-first', 'ראשון');
}

void cardsL() {
  void same(CacheRun r) {
    final cache = Cache(r);
    final mine = _runs(r.reads, blocks: r.blocks, bytes: r.bytes, ways: r.ways);
    for (final (i, a) in r.reads.indexed) {
      final x = cache.read(a);
      expect((hit: x.hit, out: x.out), mine[i], reason: '${r.reads} at $i');
      expect(cache.start(x.tag, x.index) + x.offset, a);
      expect(told(r, cache), contains(x.hit ? 'פגיעה' : 'פספוס'));
    }
  }

  // The cache that is drawn against the plain one, on lists nobody chose.
  final dice = Random(12);
  for (var i = 0; i < 400; i++) {
    final blocks = 1 << dice.nextInt(5);
    same(
      CacheRun(
        [for (var k = 0; k < 40; k++) dice.nextInt(1 << 8)],
        blocks: blocks,
        bytes: 1 << dice.nextInt(5),
        ways: 1 << dice.nextInt(_log(blocks) + 1),
      ),
    );
  }

  // What the text says of each run, in order.
  final hits = {
    76: [3, 3, 5],
    77: [7, 4, 4],
    79: [1, 4, 4, 6],
    80: [1],
  };
  for (final MapEntry(key: n, value: want) in hits.entries) {
    final runs = [for (final c in lessonAt(n).cards) ...c.blocks.whereType<CacheRun>()];
    expect(
      [for (final r in runs) _hits(_runs(r.reads, blocks: r.blocks, bytes: r.bytes, ways: r.ways))],
      want,
      reason: 'lesson $n',
    );
    runs.forEach(same);
  }
  for (final t in terms) {
    if (t.example case final CacheRun r) same(r);
  }

  List<int> of(int lesson, int card) =>
      lessonAt(lesson).cards[card].blocks.whereType<CacheRun>().single.reads;

  // 76: only two lines are touched.
  expect({for (final a in of(76, 4)) a ~/ 8 % 32}, {4, 20});

  // 77: the three widths, and the four blocks that left in question 2.
  for (final (blocks, bytes, want) in [(16, 8, 5), (8, 16, 7), (4, 32, 4)]) {
    expect(blocks * bytes, 16 * 8);
    expect(_hits(_runs(of(77, 1), blocks: blocks, bytes: bytes)), want);
  }
  expect(_runs(of(77, 5), blocks: 32, bytes: 32).map((r) => r.out).nonNulls, [0, 0x400, 0, 0x80]);

  // 78
  expect(_storage(4, 16, 32), 620);
  expect([4 * (128 + 26), 4 * 128, 4 * (16 + 26 + 1)], [616, 512, 172]);
  expect([_storage(1024, 16, 32), _storage(1024, 16, 64)], [150528, 183296]);
  expect(_storage(32, 32, 64) / (32 * 256), closeTo(1.21, 0.005));

  // 78: the FastMATH example says its size twice.
  expect(256 * 16 * 4, 16 * 1024);

  // 79: who leaves at 0x34, and that nobody does in the homework.
  int? leaves(int bytes) => _runs(of(79, 2), blocks: 4, bytes: bytes, ways: 4)[7].out;
  expect([leaves(4), leaves(8)], [0x04, 0x00]);
  for (final bytes in [8, 16]) {
    final run = _runs(of(79, 4), blocks: 8, bytes: bytes, ways: 8);
    expect(run.every((r) => r.out == null), isTrue);
    expect(run.where((r) => !r.hit), hasLength(bytes == 8 ? 8 : 6));
  }

  final [word, pair] = [
    for (final bytes in [8, 16]) _runs(of(79, 4), blocks: 8, bytes: bytes, ways: 8),
  ];
  expect(_hits(pair), 8);
  expect(
    [
      for (final (i, a) in of(79, 4).indexed)
        if (word[i].hit != pair[i].hit) a,
    ],
    [0x0E, 0xB5],
  );

  // 80: the same reads in three caches.
  expect(
    [
      for (final w in [1, 2, 4]) _hits(_runs(of(80, 0), blocks: 4, bytes: 1, ways: w)),
    ],
    [0, 1, 2],
  );

  // 81
  expect(_storage(1024, 16, 32, more: 1), 151552);

  expect(_sums(73, 82), greaterThan(50));
}

/// Every sum on a card and in a solution of these lessons is right. How many
/// there are.
int _sums(int first, int last) {
  var sums = 0;
  for (var n = first; n <= last; n++) {
    final l = lessonAt(n);
    final tex = [
      for (final c in l.cards)
        for (final b in c.blocks) ...[
          if (b case M(:final tex)) tex,
          if (b case Steps(:final steps)) ...[for (final s in steps) ?s.tex],
          if (b case P(:final text)) ...[
            for (final m in RegExp(r'\$([^$]+)\$').allMatches(text)) m[1]!,
          ],
        ],
      if (l.cover case M(:final tex)) tex,
      for (final q in l.questions)
        for (final m in RegExp(r'\$([^$]+)\$').allMatches(q.why)) m[1]!,
    ];
    for (final written in tex) {
      // Milliseconds, whatever the units.
      final t = written.replaceAll(r'\,ms', '').replaceAll(r'\,s', r'\cdot 1000');
      // Only numbers: a letter is a unit or a name.
      final named = t.replaceAll(RegExp(r'\\[a-z]+'), '').contains(RegExp('[A-Za-z]'));
      if (named || t.contains(RegExp(r'\\text|\\ |bmod')) || !t.contains(RegExp('=|approx'))) {
        continue;
      }
      final sides = t.split(RegExp(r'=|\\approx')).map((s) => texValue(s).re).toList();
      for (final s in sides.skip(1)) {
        expect(s, closeTo(sides.first, t.contains('approx') ? 0.006 : 1e-6), reason: '$n: $t');
      }
      sums++;
    }
  }
  return sums;
}
