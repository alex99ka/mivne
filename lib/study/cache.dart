/// A cache that only knows which block sits where: enough for hit or miss.
library;

import 'dart:math';

import 'model.dart';

String hex(int n, [int digits = 2]) =>
    '0x${n.toRadixString(16).toUpperCase().padLeft(digits, '0')}';

/// How many bits it takes to number [n] things, when n is a power of 2.
int bitsFor(int n) => n.bitLength - 1;

/// What happened to one address.
typedef Read = ({int address, int tag, int index, int offset, bool hit, int way, int? out});

class Cache {
  Cache(CacheRun r) : bytes = r.bytes, ways = r.ways, sets = r.blocks ~/ r.ways;
  final int bytes, ways, sets;

  /// In every set, the tag in each way and which read touched it last.
  late final lines = [for (var i = 0; i < sets; i++) List<(int tag, int last)?>.filled(ways, null)];
  final reads = <Read>[];

  Read read(int address) {
    final (block, offset) = (address ~/ bytes, address % bytes);
    final (tag, index) = (block ~/ sets, block % sets);
    final set = lines[index];
    var way = set.indexWhere((l) => l?.$1 == tag);
    final hit = way >= 0;
    if (!hit) way = set.indexOf(null);
    int? out;
    if (way < 0) {
      final oldest = set.map((l) => l!.$2).reduce(min);
      way = set.indexWhere((l) => l!.$2 == oldest);
      out = start(set[way]!.$1, index);
    }
    set[way] = (tag, reads.length + 1);
    final r = (
      address: address, tag: tag, index: index, offset: offset, hit: hit, way: way, out: out, //
    );
    reads.add(r);
    return r;
  }

  int get hits => reads.where((r) => r.hit).length;

  /// Where the block with this tag begins.
  int start(int tag, int index) => (tag * sets + index) * bytes;
}

/// [address] in digits, as the exercise writes it: blocks of one byte are
/// addresses of words, and those the slides count in decimal.
String shownAt(CacheRun r, int address) => r.bytes == 1 ? '$address' : hex(address);

/// The last read, in words.
String told(CacheRun r, Cache c) {
  final x = c.reads.last;
  final block = '`${shownAt(r, c.start(x.tag, x.index))}`';
  final where = c.sets == 1 ? 'באחת השורות' : 'ב-index ${x.index}';
  if (x.hit) return 'tag ${x.tag} כבר נמצא $where: **פגיעה**.';
  if (x.out case final out?) {
    final gone = '`${shownAt(r, out)}`';
    return c.ways == 1
        ? '$where יש tag אחר: **פספוס**. בלוק $gone יוצא, ו-$block נכנס.'
        : '**פספוס**, ואין שורה פנויה. יוצא $gone, שלא נגעו בו הכי הרבה זמן, ונכנס $block.';
  }
  return '${c.ways == 1 ? '$where ריק' : 'tag ${x.tag} לא נמצא, ויש שורה פנויה'}: **פספוס**. '
      'בלוק $block נכנס.';
}

/// What is said under an address that was cut.
String cut(Address a, int value) {
  final (bytes, sets) = (1 << a.offset, 1 << a.index);
  final block = value ~/ bytes;
  final from = block * bytes;
  return [
    'tag ${block ~/ sets}, ',
    if (a.index > 0) 'index ${block % sets}, ',
    'offset ${value % bytes}. ',
    'בלוק מספר $block, מ-`${hex(from)}` עד `${hex(from + bytes - 1)}`.',
  ].join();
}
