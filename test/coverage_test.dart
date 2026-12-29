import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mivne/study/content/course.dart';
import 'package:mivne/study/content/papers.dart';
import 'package:mivne/study/model.dart';

/// Counted in the sources themselves, before anything is written. A page with
/// nothing on it still counts; say so here. 0 for a number that doesn't exist.
/// 1–15 are the lecture files by their number, counted by the printed slide
/// number. There is no 16 or 17:
/// the numbers come from an older course. 18 is the memory lecture, 19
/// the book's chapter 5, 20 its version with quizzes (pages of two slides), 21
/// the book's chapter 2 (pages of two slides), 22 the two instruction lists, 23
/// the introduction.
const pages = [
  13,
  13,
  18,
  30,
  9,
  21,
  42,
  56,
  11,
  36,
  41,
  104,
  66,
  37,
  5,
  0,
  0,
  23,
  106,
  39,
  68,
  13,
  6,
];

/// Pages, or questions where the sheet has questions. 7 is code only: its three
/// versions, the lecture's demos and the module library. 14 is the review before
/// the exam.
const recitations = [5, 13, 17, 2, 4, 6, 5, 7, 7, 7, 4, 2, 4, 6];
const exercises = [1, 3, 3, 2, 5, 8, 3]; // questions per homework sheet
const exams = {'26א': 10, '26ב': 10}; // questions per paper, in the order of `papers`

/// What each part is worth, read off the scans: ten questions of ten points.
final points = {
  for (final e in exams.entries)
    for (var q = 1; q <= e.value; q++) 'ב${e.key}.$q': [10],
};

Set<int> numbers(String s) => {
  for (final m in RegExp(r'(\d+)(?:–(\d+))?').allMatches(s))
    for (var i = int.parse(m[1]!); i <= int.parse(m[2] ?? m[1]!); i++) i,
};

/// The numbers after "הרצאה/הרצאות", "תרגול/תרגולים" or "מטלה/מטלות" in a label.
Set<int> labelled(String label, String word) =>
    numbers(RegExp('$word(?:ה|ות|ים)? ([\\d–, ]+)').firstMatch(label)?[1] ?? '');

void main() {
  // One page, or pages in a row that belong to the same lessons: ה3.2–5.
  final row = RegExp(r'^\| ([התמב][\dאבג]+)\.(\d+(?:–\d+)?) \| ([\d, ]+) \| .+ \|$');
  final rows = [
    for (final line in File(
      'docs/material.md',
    ).readAsStringSync().split('## טעויות').first.split('\n'))
      if (row.firstMatch(line) case final m?)
        for (final page in numbers(m[2]!)) ('${m[1]}.$page', numbers(m[3]!)),
  ];

  test('every page and every question has a lesson, once', () {
    expect(rows.map((r) => r.$1), [
      for (final (i, n) in pages.indexed)
        for (var p = 1; p <= n; p++) 'ה${i + 1}.$p',
      for (final (i, n) in recitations.indexed)
        for (var p = 1; p <= n; p++) 'ת${i + 1}.$p',
      for (final (i, n) in exercises.indexed)
        for (var q = 1; q <= n; q++) 'מ${i + 1}.$q',
      for (final MapEntry(key: e, value: n) in exams.entries)
        for (var q = 1; q <= n; q++) 'ב$e.$q',
    ]);
  });

  test('every past question is there whole, with its lessons from the table', () {
    final lessonsOf = {for (final (source, to) in rows) source: to};
    final seen = <String, List<int>>{};
    for (final (i, p) in papers.indexed) {
      final exam = exams.keys.elementAt(i);
      expect(p.title, '20${exam.substring(0, 2)}, מועד ${exam[2]}');
      for (final q in p.problems) {
        final label = 'ב$exam.${q.n}';
        seen[label] = [for (final a in q.parts) a.points];
        expect(q.lessons.toSet(), lessonsOf[label], reason: label);
        expect(q.parts.map((a) => a.letter).join(), 'אבגדהוזחטי'.substring(0, q.parts.length));
        for (final s in q.scans) {
          expect(File('assets/notebook/${s.name}.webp').existsSync(), isTrue, reason: s.name);
          expect(s.source, contains(p.title.replaceFirst(',', '')));
        }
        for (final a in q.parts) {
          expect(a.solution.whereType<Steps>().length, lessThan(2), reason: label);
          expect(a.solution, isNotEmpty, reason: label);
        }
      }
    }
    expect(seen, points);
  }, skip: papers.isEmpty ? 'the past papers are not written yet' : null);

  test('every lesson teaches something from the material, and says from where', () {
    for (final l in lessons) {
      final from = [
        for (final (source, to) in rows)
          if (to.contains(l.n)) source,
      ];
      expect(from, isNotEmpty, reason: l.title);
      Set<int> of(String kind) => {
        for (final s in from)
          if (s[0] == kind) int.parse(s.substring(1).split('.').first),
      };
      expect(labelled(l.source, 'הרצא'), of('ה'), reason: '${l.n} ${l.source}');
      expect(labelled(l.source, 'תרגול'), of('ת'), reason: '${l.n} ${l.source}');
      expect(labelled(l.source, 'מטל'), of('מ'), reason: '${l.n} ${l.source}');
      for (final m in RegExp(r'20(\d\d) (?:מועד )?([אבג])').allMatches('${l.source} ${l.exams}')) {
        expect(from.any((s) => s.startsWith('ב${m[1]}${m[2]}.')), isTrue, reason: '${l.n} ${m[0]}');
      }
    }
    expect(rows.expand((r) => r.$2).toSet().difference({for (final l in lessons) l.n}), isEmpty);
  });
}
