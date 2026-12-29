import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mivne/study/ask_claude.dart';
import 'package:mivne/study/content/about.dart';
import 'package:mivne/study/content/course.dart';
import 'package:mivne/study/content/papers.dart';
import 'package:mivne/study/content/terms.dart';
import 'package:mivne/study/logic.dart';
import 'package:mivne/study/model.dart';
import 'package:mivne/study/progress.dart';
import 'package:mivne/study/riscv.dart';

void main() {
  group('every lesson', () {
    final questions = lessons.expand((l) => l.questions).toList();

    test('is numbered in order', () {
      expect(lessons.map((l) => l.n), [for (var i = 1; i <= lessons.length; i++) i]);
    });

    test('question ids are unique, answers and traps point at options', () {
      expect(questions.map((q) => q.id).toSet().length, questions.length);
      for (final q in questions) {
        expect(q.answer, lessThan(q.options.length), reason: q.id);
        expect(q.options.toSet().length, q.options.length, reason: q.id);
        for (final t in q.traps.keys) {
          expect(t, allOf(isNot(q.answer), lessThan(q.options.length)), reason: q.id);
        }
      }
    });

    test('written ones are whole, and their notebook crops exist', () {
      for (final l in lessons.where((l) => l.ready)) {
        expect(l.goal, isNotEmpty, reason: l.title);
        expect(l.summary, isNotEmpty, reason: l.title);
        expect(l.questions.length, inInclusiveRange(4, 8), reason: l.title);
        for (final b in l.cards.expand((c) => c.blocks).whereType<Shot>()) {
          expect(File('assets/notebook/${b.name}.webp').existsSync(), isTrue, reason: b.name);
        }
      }
    });
  });

  /// A rough clock: reading, then thinking time for whatever isn't prose.
  double minutes(Lesson l) {
    int words(String s) => s
        .replaceAll(RegExp(r'\$[^$]+\$'), 'x')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .length;
    double seconds(Block b) => switch (b) {
      P(:final text) => words(text) / 2,
      M() => 6,
      Steps(:final steps) => steps.fold(
        0,
        (s, x) => s + words(x.text) / 2 + (x.tex == null ? 3 : 9),
      ),
      Graph(:final knobs) => knobs.isEmpty ? 10 : 30,
      Plane(:final knobs) => knobs.isEmpty ? 10 : 25,
      LongMul() || ConvLab() => 40,
      Grid(:final rows) => rows.length * 4,
      Code(:final text) => text.split('\n').length * 4,
      Dft() || Waves() => 20,
      Circuit() || LongAdd() || Chip() => 25,
      Asm(:final text) => text.split('\n').length * 6,
      Word() || Address() => 20,
      CacheRun(:final reads) => reads.length * 7,
      Regs() => 30,
      Bits() => 15,
      Machine(:final play) => play ? 30 : 10,
      Stems() || Shot() || Diagram() => 8,
    };
    final cards = l.cards.expand((c) => c.blocks).fold(0.0, (s, b) => s + seconds(b));
    final questions = l.questions.fold(
      0.0,
      (s, q) => s + 25 + (words(q.text) + words(q.why)) / 2 + q.given.length * 10,
    );
    const warmup = 3 * 25;
    return (cards + questions + warmup) / 60;
  }

  test('every sign is in the fonts, and rows of numbers cannot turn around', () {
    for (final f in Directory('lib/study/content').listSync().whereType<File>()) {
      for (final (i, line) in f.readAsLinesSync().indexed) {
        final s = line.replaceFirst(RegExp(r'^\s*//.*'), ''), at = '${f.path}:${i + 1}';
        // What Rubik has. The typewriter font has only what is on a keyboard.
        expect(s, isNot(matches(RegExp('[^ -~א-ת״׳×·–−…½\u200f]'))), reason: at);
        for (final m in RegExp('`[^`]*`').allMatches(s)) {
          expect(m[0], isNot(contains('…')), reason: at);
        }
      }
    }
    // Bare digits with signs between them read from the right in a Hebrew line.
    for (final f in Directory('lib/study/content').listSync().whereType<File>()) {
      for (final (i, line) in f.readAsLinesSync().indexed) {
        if (line.trim().startsWith('//') || !line.contains(RegExp('[א-ת]'))) continue;
        final bare = line.replaceAll(RegExp(r'\$[^$]*\$|`[^`]*`'), '');
        expect(
          bare,
          isNot(matches(RegExp(r'\d×\d|\b[01]{2,} [01]{2,}'))),
          reason: '${f.path}:${i + 1}',
        );
      }
    }
    for (final q in lessons.expand((l) => l.questions)) {
      for (final o in q.options) {
        expect(o, isNot(matches(RegExp(r'^\d+(, \d+)+$'))), reason: q.id);
      }
    }
  });

  test('no Hebrew inside a formula: its fonts have no such letters', () {
    final hebrew = RegExp(r'\\text\{[^}]*[א-ת]');
    for (final f in Directory('lib/study').listSync(recursive: true).whereType<File>()) {
      expect(hebrew.firstMatch(f.readAsStringSync())?[0], isNull, reason: f.path);
    }
  });

  test('what a drawing says is written right, whatever is touched', () {
    void check(String? said) {
      if (said == null) return;
      final maths = said.split(r'$');
      expect(maths.length.isOdd, isTrue, reason: said);
      for (var i = 1; i < maths.length; i += 2) {
        expect(maths[i], isNot(contains(RegExp('[א-ת]'))), reason: said);
      }
      expect(said, isNot(contains(RegExp(r'\bnull\b|Instance'))), reason: said);
    }

    for (final b in [
      for (final l in lessons)
        for (final c in l.cards) ...c.blocks,
      for (final t in terms) ...[t.example, ...t.full],
    ]) {
      if (b case Circuit(:final inputs, :final say?, oneHot: false) when inputs.isNotEmpty) {
        for (var i = 0; i < 1 << inputs.length; i++) {
          check(
            say(
              settle(b, {
                for (final (k, input) in inputs.indexed)
                  if (i >> k & 1 == 1) input.$1,
              }),
            ),
          );
        }
      }
      if (b is Chip) {
        final ins = [...b.ins, ...b.sel];
        for (var i = 0; i < 1 << ins.length; i++) {
          final on = {
            for (final (k, name) in ins.indexed)
              if (i >> k & 1 == 1) name,
          };
          if (b.oneHot && b.ins.where(on.contains).length != 1) continue;
          expect(b.outs, containsAll(b.run(on)), reason: b.name);
          check(b.say?.call(on));
        }
      }
      if (b case Regs(:final names, :final lines, :final start, :final next, :final say)) {
        expect(start, hasLength(names.length));
        for (var i = 0; i < 1 << lines.length; i++) {
          final on = {
            for (final (k, name) in lines.indexed)
              if (i >> k & 1 == 1) name,
          };
          var r = start;
          for (var n = 0; n < 12; n++) {
            check(say?.call(r, on));
            r = next(r, on);
            expect(r, hasLength(names.length));
            expect(r.every((v) => v >= 0), isTrue, reason: '$names $on');
          }
        }
      }
      if (b case Bits(:final bits, :final say?)) {
        for (var i = 0; i < 1 << bits.length; i++) {
          check(say(i.toRadixString(2).padLeft(bits.length, '0')));
        }
      }
      if (b case LongAdd(:final x, :final minus, :final sel, :final say?)) {
        for (var i = 0; i < 1 << 2 * x.length; i++) {
          final both = i.toRadixString(2).padLeft(2 * x.length, '0');
          final (p, q) = (both.substring(0, x.length), both.substring(x.length));
          check(say(add(p, q, minus: minus)));
          if (sel) check(say(add(p, q, invert: true)));
        }
      }
    }
  });

  test('every line of assembly is real, and what is said of it is written right', () {
    final blocks = [
      for (final p in papers)
        for (final q in p.problems) ...[...q.given, for (final a in q.parts) ...a.solution],
      for (final l in lessons) ...[
        l.cover,
        for (final c in l.cards) ...c.blocks,
        for (final q in l.questions) ...q.given,
      ],
      for (final t in terms) ...[t.example, ...t.full],
    ];
    for (final b in blocks) {
      // The lock needs two cores to run on: answers_m.dart has them.
      if (b case Code(lang: Lang.asm, :final text)
          when !text.contains('?') && !text.contains('lr.d')) {
        Cpu(text);
      }
      if (b is Word) {
        final i = Ins.parse(b.text);
        for (final (name, _, _) in i.fields) {
          final s = about(i, name);
          expect(s.split(r'$').length.isOdd && s.split('`').length.isOdd, isTrue, reason: s);
        }
      }
      if (b is! Asm) continue;
      final c = start(b);
      var steps = 0;
      for (; !c.done; c.step()) {
        final s = said(c, (r) => '`x$r`');
        expect(s.split(r'$').length.isOdd && s.split('`').length.isOdd, isTrue, reason: s);
        expect(s, isNot(contains(RegExp(r'\bnull\b|Instance'))), reason: b.text);
        expect(++steps, lessThan(40), reason: b.text);
      }
      // What the table shows is all that changes.
      final (first, shown) = (start(b), {for (final (r, _, _) in b.regs) reg(r)});
      for (var r = 0; r < 32; r++) {
        if (!shown.contains(r)) expect(c.x[r], first.x[r], reason: 'x$r in ${b.text}');
      }
    }
  });

  test('a lesson takes about ten minutes', () {
    final off = {
      for (final l in lessons.where((l) => l.ready))
        if (minutes(l) case final m when m < 7 || m > 12) '${l.n}. ${l.title}': m,
    };
    expect(off, isEmpty);
  });

  group('concepts', () {
    test('are found with prefixes, and not inside a word', () {
      for (final t in terms) {
        final form = t.forms.first;
        expect(termsIn('וב$form'), {t}, reason: form);
        expect(termsIn('ץ$form'), isNot(contains(t)), reason: form);
      }
    });

    test('every form is caught whole, and every lesson exists', () {
      for (final t in terms) {
        expect(lessonAt(t.lesson).n, t.lesson);
        for (final f in t.forms) {
          expect(termsIn('יש $f כאן'), {t}, reason: f);
        }
      }
    });
  });

  test('a question sent to Claude stands on its own', () {
    for (final l in lessons) {
      for (final q in l.questions) {
        final order = [for (var i = q.options.length - 1; i >= 0; i--) i];
        final wrong = q.answer == 0 ? 1 : 0;
        final t = askClaudeText(
          lesson: l,
          question: q,
          order: order,
          picked: wrong,
          doubt: 'למה?',
          pictures: 1,
        );
        for (final part in [
          'למה?', 'שיעור ${l.n}: ${l.title}', chapterOf(l).title, l.source, //
          q.text, ...q.options, q.why, ...l.formulas, 'לא נכון', About.notation.trim(),
          for (final term in termsIn(q.text)) term.short,
        ]) {
          expect(t, contains(part), reason: q.id);
        }
        // Letters follow the order that was on screen.
        const letters = ['א', 'ב', 'ג', 'ד', 'ה'];
        expect(t, contains('התשובה הנכונה: ${letters[order.indexOf(q.answer)]}'));
      }
      for (final c in l.cards) {
        final t = askClaudeText(lesson: l, card: c);
        expect(t, contains(c.title));
        expect(t, isNot(contains('Instance of')));
      }
    }
  });

  test('a past question sent to Claude has its options, and what was circled', () {
    for (final paper in papers) {
      for (final q in paper.problems.where((q) => q.choice)) {
        final part = q.parts.single;
        expect(part.answer, lessThan(part.options.length), reason: '${paper.id}.${q.n}');
        expect(part.options.toSet().length, part.options.length, reason: '${paper.id}.${q.n}');
        final wrong = part.answer == 0 ? 1 : 0;
        final t = askAboutExam(paper: paper, problem: q, part: part, picked: wrong, doubt: 'למה?');
        for (final said in [
          'למה?', paper.title, part.ask, ...part.options, //
          'עניתי: ${optionLetters[wrong]} (לא נכון)',
          'התשובה הנכונה: ${optionLetters[part.answer]}',
          for (final n in q.lessons) lessonAt(n).title,
        ]) {
          expect(t, contains(said), reason: '${paper.id}.${q.n}');
        }
        expect(t, isNot(contains('Instance of')));
        expect(t, isNot(contains('סעיף')), reason: '${paper.id}.${q.n}');
      }
    }
  });

  test('days left count calendar days, never below zero', () {
    final p = Progress.instance..exam = DateTime(2027, 2, 14);
    expect(p.daysLeft(DateTime(2026, 12, 27, 23, 59)), 49);
    expect(p.daysLeft(DateTime(2027, 2, 14, 8)), 0);
    expect(p.daysLeft(DateTime(2027, 3)), 0);
  });
}
