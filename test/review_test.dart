import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mivne/study/content/about.dart';
import 'package:mivne/study/content/course.dart';
import 'package:mivne/study/content/papers.dart';
import 'package:mivne/study/model.dart';
import 'package:mivne/study/pace.dart';
import 'package:mivne/study/progress.dart';
import 'package:mivne/study/reminder.dart';
import 'package:mivne/study/review.dart';

import 'written.dart';

void main() {
  final p = Progress.instance;
  final day1 = DateTime(2027, 1, 1, 18);
  final today = dayOf(day1);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    p
      ..done.clear()
      ..recalls.clear()
      ..quizzes.clear()
      ..places.clear()
      ..exam = DateTime(2027, 2, 14)
      ..start = null
      ..remindAt = 19 * 60
      ..sitting = null
      ..marks.clear()
      ..picks.clear()
      ..took.clear();
  });

  test('known: 1, 3, 7, 14 days. Missed: tomorrow, from the start', () {
    const exam = 100000;
    Recall? r;
    final gaps = <int>[];
    var day = 0;
    for (var i = 0; i < 5; i++) {
      r = recall(r, right: true, today: day, exam: exam);
      gaps.add(r.due - day);
      day = r.due;
    }
    expect(gaps, [1, 3, 7, 14, 14]);
    r = recall(r, right: false, today: day, exam: exam);
    expect((r.box, r.due - day), (0, 1));
    // Answering it again the same day doesn't win back the days.
    expect(recall(r, right: true, today: day, exam: exam).due - day, 1);
  });

  test('nothing is put off past the exam', () {
    for (var left = 1; left < 40; left++) {
      for (var box = 0; box < 4; box++) {
        final was = Recall(box: box, due: 0, right: true, asked: 0);
        final r = recall(was, right: true, today: 0, exam: left);
        expect(r.due, inInclusiveRange(1, left), reason: '$left days left, box $box');
      }
    }
    p.recalls['x'] = Recall(box: 3, due: today + 14, right: true, asked: today);
    p.setExam(DateTime(2027, 1, 10), now: day1);
    expect(p.recalls['x']!.due, dayOf(DateTime(2027, 1, 9)));
  });

  test('a lesson feeds the review, skipped questions too', () async {
    final l = lessonAt(1);
    await p.answer(l.questions.first, right: true, now: day1);
    await p.finish(l, now: day1);
    expect(p.recalls.keys, containsAll(l.questions.map((q) => q.id)));
    expect(p.due(today), isEmpty);
    expect(p.due(today + 1), hasLength(l.questions.length));
    // Not as a warm-up on the same evening, nor for its own lesson.
    final tomorrow = day1.add(const Duration(days: 1));
    expect(p.warmup(lessonAt(2), now: day1), isEmpty);
    expect(p.warmup(lessonAt(2), now: tomorrow), hasLength(3));
    expect(p.warmup(l, now: tomorrow), isEmpty);
  }, skip: waits);

  test('a chapter quiz: ten different questions, four from before it', () {
    final written = course.takeWhile((c) => c.lessons.every((l) => l.ready)).take(4).toList();
    for (final c in written) {
      p.done.addAll(c.lessons.map((l) => l.n));
      expect(p.finished(c), isTrue);
      final quiz = p.quiz(c, Random(1));
      expect(quiz.toSet(), hasLength(10), reason: c.title);
      final own = quiz.where((q) => c.lessons.contains(lessonOf(q)));
      expect(own, hasLength(c == course.first ? 10 : 6), reason: c.title);
    }
    expect(p.openQuiz, course.first);
    p.finishQuiz(course.first, 8, 10);
    expect(p.openQuiz, written.length > 1 ? course[1] : null);
    // The ones missed last time are always in.
    final missed = lessonAt(2).questions.first;
    for (final l in course.first.lessons) {
      for (final q in l.questions) {
        p.answer(q, right: q != missed, now: day1);
      }
    }
    expect(p.quiz(course.first), contains(missed));
  }, skip: waits);

  test('everything survives a restart', () async {
    await p.answer(lessonAt(1).questions.first, right: true);
    await p.finishQuiz(course.first, 7, 10);
    await p.setReminder(null);
    final [one, two, ...] = [for (final q in lessonAt(2).questions) q.id];
    await p.leave('2', (at: 4, seed: 7, drawn: [one], picked: {one: 2}));
    final saved = jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>;
    p
      ..recalls.clear()
      ..quizzes.clear()
      ..places.clear()
      ..remindAt = 0
      ..read(saved);
    expect(jsonDecode(jsonEncode(p.toJson())), saved);
    expect(p.quizzes, {course.first.letter: (7, 10)});
    expect((p.places['2']!.at, p.halfway), (4, lessonAt(2)));
    expect(p.remindAt, isNull);

    // The first version kept only right or wrong.
    p.recalls.clear();
    p.read({
      'done': [2],
      'answers': {one: true, two: false},
      'exam': '2027-02-14T00:00:00.000',
    });
    expect(p.done, contains(2));
    expect(p.due().map((q) => q.id), unorderedEquals([one, two]));
  }, skip: waits);

  test('a past paper: the clock, the marks, and a clean start again', () async {
    final paper = papers.first;
    final start = DateTime(2027, 2, 5, 9);
    DateTime after(int minutes) => start.add(Duration(minutes: minutes));
    final total = paper.worth.values.reduce((a, b) => a + b);
    expect(p.grade(paper), isNull);

    await p.sit(paper, now: start);
    expect(p.timeLeft(after(10)), About.examTime - const Duration(minutes: 10));
    expect(p.timeLeft(after(500)), Duration.zero);
    // The app may close in the middle: the clock goes on from where it was.
    final saved = jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>;
    p.sitting = null;
    p.read(saved);
    expect(p.sitting, (paper.id, start));

    await p.handIn(now: after(50));
    expect((p.sitting, p.took[paper.id]), (null, 50));
    for (final key in paper.worth.keys) {
      await p.mark(key, 1);
    }
    expect(p.grade(paper), (min(100, total), 0));
    final [half, ..., none] = paper.worth.keys.toList();
    await p.mark(half, 0.5);
    await p.mark(none, 0);
    final left = min(100, total - paper.worth[half]! / 2 - paper.worth[none]!);
    expect(p.grade(paper), (left, 0));
    await p.mark('other.1א', 1);
    final again = jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>;
    p.marks.clear();
    p.read(again);
    expect(p.grade(paper), (left, 0));

    await p.sit(paper, now: start);
    expect(p.grade(paper), isNull);
    expect(p.marks, {'other.1א': 1.0});
    // Forgotten for a day: the time of the exam, not twenty four hours.
    await p.handIn(now: after(60 * 24));
    expect(p.took[paper.id], About.examTime.inMinutes);
  }, skip: papers.isEmpty);

  test('multiple choice: circled in the exam, checked when it is handed in', () async {
    final paper = papers.firstWhere((p) => p.choice);
    final [right, wrong, empty, ...] = paper.problems;
    String key(Problem q) => paper.key(q, q.parts.single);
    int miss(Problem q) => q.parts.single.answer == 0 ? 1 : 0;
    await p.sit(paper, now: day1);
    await p.pick(paper, right, miss(right));
    await p.pick(paper, right, right.parts.single.answer); // changed their mind
    await p.pick(paper, wrong, miss(wrong));
    expect(p.marks, isEmpty);
    // The app may close in the middle.
    final saved = jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>;
    p.picks.clear();
    p.read(saved);
    await p.handIn(now: day1.add(const Duration(minutes: 80)));
    expect((p.marks[key(right)], p.marks[key(wrong)], p.marks[key(empty)]), (1, 0, 0));
    expect(p.picks.containsKey(key(empty)), isFalse);
    expect(p.grade(paper), (right.points, 0));
    // Again from the start, and once without the clock: told at once.
    await p.sit(paper, now: day1);
    expect((p.picks.length, p.marks.length), (0, 0));
    p.sitting = null;
    await p.pick(paper, right, right.parts.single.answer);
    expect(p.grade(paper), (right.points, paper.problems.length - 1));
  }, skip: !papers.any((p) => p.choice));

  group('the pace', () {
    Pace pace(int day, int done, {int sat = 0, int exam = 49}) =>
        Pace(start: 0, exam: exam, today: day, lessons: 67, done: done, papers: 5, sat: sat);

    test('49 days: the lessons end ten days before the exam', () {
      expect(pace(0, 0).finish, 39);
      expect(
        [
          for (final d in [0, 1, 2, 3, 19, 37, 38, 45]) pace(d, 0).goal,
        ],
        [
          2, 4, 6, 7, 35, 66, 67, 67, //
        ],
      );
      expect([for (var d = 39; d < 49; d++) pace(d, 67).goal], [1, 1, 2, 2, 3, 3, 4, 4, 5, 5]);
    });

    test('doing what it says always ends in time, from any day and any gap', () {
      for (var exam = 1; exam <= 60; exam++) {
        for (var from = 0; from < exam; from++) {
          for (final had in [0, 10, 40, 66]) {
            var done = had;
            final end = from < pace(from, had, exam: exam).finish
                ? pace(from, had, exam: exam).finish
                : exam;
            for (var d = from; d < end && done < 67; d++) {
              done += pace(d, done, exam: exam).perDay.ceil();
            }
            expect(done, greaterThanOrEqualTo(67), reason: '$had done, day $from of $exam');
            // Keeping to the line never counts as behind.
            final p = pace(from, had, exam: exam);
            if (from + 1 < exam && p.left > 0 && p.goal < 67) {
              expect(pace(from + 1, had + p.left, exam: exam).behind, 0);
            }
          }
        }
      }
    });

    test('says behind, on pace or ahead, and what to do', () {
      expect(pace(0, 0).words.$1, 'בקצב');
      expect(pace(0, 0).words.$2, startsWith('להיום: שני שיעורים.'));
      expect(pace(0, 1).words.$2, startsWith('להיום: שיעור אחד.'));
      expect(pace(0, 2).words, ('בקצב', 'המנה של היום הושלמה.'));
      expect(pace(0, 5).words.$1, 'יתרון של 3 שיעורים');
      // Missing yesterday's share is a gap, missing today's is not yet.
      expect(pace(1, 1).words.$1, 'פיגור של שיעור אחד');
      expect(pace(1, 2).words.$1, 'בקצב');
      expect(pace(42, 60).words, (
        'פיגור של 7 שיעורים',
        'להשלמה היום: 7 שיעורים. אפשר גם אחד ביום עד המבחן.',
      ));
      expect(pace(20, 67).words.$1, 'כל השיעורים הושלמו');
      expect(pace(39, 67).words, ('בקצב', 'להיום: מבחן אחד.'));
      expect(pace(43, 67).words, (
        'פיגור של שני מבחנים',
        'להשלמה היום: 3 מבחנים. אפשר גם אחד ביום עד המבחן.',
      ));
      expect(pace(43, 67, sat: 5).words.$1, 'הכול הושלם');
    });

    test('is counted from the first day, on the real dates', () async {
      p.start = dayOf(DateTime(2026, 12, 27));
      expect(p.pace(DateTime(2027, 2, 3))!.words.$1, startsWith('פיגור'));
      expect(p.pace(DateTime(2027, 2, 13)), isNotNull);
      expect(p.pace(DateTime(2027, 2, 14)), isNull);

      // An update from a trial without it starts the count once, and keeps it.
      final old = p.toJson()..remove('start');
      SharedPreferences.setMockInitialValues({'study': jsonEncode(old)});
      p.start = null;
      await p.load();
      expect(p.start, dayOf(DateTime.now()));
      p.start = 5;
      await p.setReminder(null);
      p.start = null;
      await p.load();
      expect(p.start, 5);
    });
  });

  group('the daily reminder', () {
    test('names the next lesson and what waits that day', () async {
      final l = lessonAt(1);
      await p.finish(l, now: day1);
      final plan = planReminders(p, day1);
      // Studied today, so the first is tomorrow; the last is the eve of the exam.
      expect(plan.first.at, DateTime(2027, 1, 2, 19));
      expect(plan.last.at, DateTime(2027, 2, 13, 19));
      expect(plan.first.title, 'השיעור הבא: ${lessonAt(2).title}');
      expect(plan.first.body, contains('${l.questions.length} שאלות לחזרה'));
      expect(plan.first.body, contains('43 יום למבחן'));
      expect(plan.last.body, contains('המבחן מחר'));
    }, skip: waits);

    test('comes today if today is still empty, and not once its hour passed', () {
      expect(planReminders(p, day1).first.at, DateTime(2027, 1, 1, 19));
      expect(planReminders(p, DateTime(2027, 1, 1, 20)).first.at, DateTime(2027, 1, 2, 19));
      p.remindAt = null;
      expect(planReminders(p, day1), isEmpty);
    });

    test('is quiet when nothing is left to do', () {
      p.done.addAll(lessons.map((l) => l.n));
      expect(planReminders(p, day1), isEmpty);
    });
  });
}
