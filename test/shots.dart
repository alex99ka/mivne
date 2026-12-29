// Renders the real screens with the real fonts, at a phone's size, in both
// themes. Overflow or a formula that can't be drawn fails; the pictures land in
// build/shots for a look.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Chip;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mivne/study/content/about.dart';
import 'package:mivne/study/content/course.dart';
import 'package:mivne/study/content/papers.dart';
import 'package:mivne/study/content/terms.dart';
import 'package:mivne/study/dsp.dart';
import 'package:mivne/study/model.dart';
import 'package:mivne/study/progress.dart';
import 'package:mivne/study/review.dart';
import 'package:mivne/ui/home_screen.dart';
import 'package:mivne/ui/settings_page.dart';
import 'package:mivne/ui/study/exam_player.dart';
import 'package:mivne/ui/study/lesson_player.dart';
import 'package:mivne/ui/study/logic.dart';
import 'package:mivne/ui/study/term_sheet.dart';
import 'package:mivne/ui/theme.dart';

import 'written.dart';

Future<void> loadFonts() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final f in family['fonts'] as List) {
      loader.addFont(rootBundle.load((f as Map)['asset'] as String));
    }
    await loader.load();
  }
}

final _root = GlobalKey();

Future<void> show(
  WidgetTester t,
  Widget home,
  Brightness b, {
  Size size = const Size(360, 760),
}) async {
  t.view
    ..physicalSize = size * 2
    ..devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    RepaintBoundary(
      key: _root,
      child: MediaQuery(
        data: MediaQueryData(size: size, devicePixelRatio: 2, disableAnimations: true),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: appTheme(b),
          locale: const Locale('he'),
          supportedLocales: const [Locale('he')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (_, child) => MediaQuery(
            data: MediaQueryData(size: size, devicePixelRatio: 2, disableAnimations: true),
            child: child!,
          ),
          home: home,
        ),
      ),
    ),
  );
  // Images decode outside the test's fake clock.
  await t.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await t.pump(const Duration(milliseconds: 400));
}

/// The sheet opens once the page's picture is taken, in real time: a fixed wait
/// is too short on a busy computer.
Future<void> appears(WidgetTester t, Finder what) async {
  for (var i = 0; i < 100 && what.evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pumpAndSettle();
  }
  expect(what, findsOneWidget);
}

/// A dollar sign on the page, except in code, where `$display` is a word.
bool _dollar(InlineSpan s, [String font = '']) {
  if (s is! TextSpan) return false;
  final f = s.style?.fontFamily ?? font;
  return (s.text ?? '').contains(r'$') && !f.contains('Typewriter') ||
      (s.children ?? const []).any((c) => _dollar(c, f));
}

Future<void> snap(WidgetTester t, String name) async {
  debugDisableShadows = false; // the test default paints them as solid blocks
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
  for (final r in t.allRenderObjects) {
    r.markNeedsPaint();
  }
  await t.pump();
  expect(find.textContaining('⚠'), findsNothing, reason: '$name: a formula did not parse');
  expect(
    find.byWidgetPredicate((w) => w is RichText && _dollar(w.text)),
    findsNothing,
    reason: '$name: a formula shown as text',
  );
  await t.runAsync(() async {
    final box = _root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final png = await (await box.toImage(pixelRatio: 2)).toByteData(format: ui.ImageByteFormat.png);
    File('build/shots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
  debugDisableShadows = true;
}

/// One theme per file, so the two run side by side.
void shots(Brightness b) {
  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
    return loadFonts();
  });

  {
    testWidgets('home, exams, concepts (${b.name})', (t) async {
      Progress.instance.done
        ..clear()
        ..addAll([for (var n = 1; n <= lessons.length ~/ 3; n++) n]);
      final today = dayOf(DateTime.now());
      final exam = Progress.instance.exam;
      Progress.instance.exam = DateTime.now().add(const Duration(days: 42));
      for (final days in [1, 14, 30]) {
        Progress.instance.start = today - days;
        await show(t, HomeScreen(key: UniqueKey()), b);
        expect(find.textContaining(Progress.instance.pace()!.words.$1), findsWidgets);
        await snap(t, '${b.name}_pace_$days');
      }
      Progress.instance.exam = exam;
      for (final (i, name) in ['home', 'review', 'exams', 'terms'].indexed) {
        await show(t, HomeScreen(key: ValueKey(i), tab: i), b);
        await snap(t, '${b.name}_$name');
      }
      await show(t, HomeScreen(key: UniqueKey()), b, size: const Size(360, 1900));
      expect(find.text(About.credit), findsOneWidget);
      await snap(t, '${b.name}_home_all');
      // One lesson left in the middle is the next one, another is further on.
      const place = (at: 6, seed: 1, drawn: <String>[], picked: <String, int>{});
      final next = Progress.instance.next.n;
      Progress.instance.places.addAll({'$next': place, '${next + 1}': place});
      await show(t, HomeScreen(key: UniqueKey()), b, size: const Size(360, 1100));
      expect(find.text('המשך השיעור מעמוד 7'), findsOneWidget);
      expect(find.textContaining('נעצר באמצע'), findsOneWidget);
      await snap(t, '${b.name}_home_halfway');
      Progress.instance.places.clear();
      await show(t, const SettingsPage(), b);
      await snap(t, '${b.name}_settings');
      await show(t, TermPage(terms.first), b);
      await snap(t, '${b.name}_term');
    });

    testWidgets('in a window on the PC (${b.name})', (t) async {
      const size = Size(1000, 820);
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        for (final (i, name) in ['home', 'review', 'exams', 'terms'].indexed) {
          await show(
            t,
            HomeScreen(key: UniqueKey(), tab: i),
            b,
            size: size,
          );
          await snap(t, '${b.name}_pc_$name');
        }
        await show(t, const SettingsPage(), b, size: size);
        expect(find.text('מקלדת'), findsOneWidget);
        await snap(t, '${b.name}_pc_settings');
        final l = lessons.firstWhere((l) => l.ready);
        final cards = 1 + Progress.instance.warmup(l).length;
        for (final (name, at) in [
          ('cover', 0),
          ('card', cards + 1),
          ('question', cards + l.cards.length),
        ]) {
          await show(
            t,
            LessonPlayer(l, key: UniqueKey(), start: at, shuffle: false),
            b,
            size: size,
          );
          await snap(t, '${b.name}_pc_$name');
        }
        await t.tap(find.text('שאל את Claude'));
        await appears(t, find.text('העתקת התמונה'));
        await snap(t, '${b.name}_pc_ask');
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    for (var part = 0; part < 3; part++) {
      testWidgets('concept drawings $part (${b.name})', (t) async {
        for (final (i, term) in terms.indexed) {
          if (i % 3 != part) continue;
          await show(t, TermPage(term, key: UniqueKey()), b, size: const Size(360, 1000));
          await snap(t, '${b.name}_term_${term.id}');
          showTerm(t.element(find.byType(TermPage)), term).ignore();
          await t.pumpAndSettle();
          await snap(t, '${b.name}_peek_${term.id}');
          Navigator.pop(t.element(find.byType(TermPage)));
          await t.pumpAndSettle();
        }
      });
    }

    testWidgets('code that runs line by line (${b.name})', (t) async {
      final asm = lessonAt(53).cards.expand((c) => c.blocks).whereType<Asm>().first;
      await show(
        t,
        Scaffold(
          body: SafeArea(child: ListView(children: [AsmView(asm)])),
        ),
        b,
      );
      for (var i = 0; i < 3; i++) {
        await t.tap(find.text('להריץ שורה'));
        await t.pumpAndSettle();
        await snap(t, '${b.name}_run_$i');
      }
      expect(find.text('הקוד נגמר'), findsOneWidget);
      await t.tap(find.text('מההתחלה'));
      await t.pumpAndSettle();
      expect(find.text('להריץ שורה'), findsOneWidget);

      // A program longer than the screen: its next line is by the button too.
      final long = lessonAt(65).cards.expand((c) => c.blocks).whereType<Asm>().single;
      await show(t, Scaffold(body: SingleChildScrollView(child: AsmView(long))), b);
      for (var i = 0; i < 9; i++) {
        await t.ensureVisible(find.text('להריץ שורה'));
        await t.tap(find.text('להריץ שורה'));
        await t.pumpAndSettle();
      }
      await snap(t, '${b.name}_run_long');
    });

    testWidgets('instructions in bits (${b.name})', (t) async {
      for (final (i, (text, field)) in [
        ('add x5, x7, x19', 'rs1'),
        ('ld x3, 65(x27)', 'imm[11:0]'),
        ('sd x9, 96(x22)', 'rs2'),
        ('beq x5, x7, -8', 'imm[12|10:5]'),
        ('jal x1, -56', 'rd'),
        ('srai x5, x6, 2', 'fnc6'),
      ].indexed) {
        await show(t, Scaffold(body: SafeArea(child: WordView(Word(text)))), b);
        await t.tap(find.bySemanticsLabel(RegExp('^${RegExp.escape(field)},')));
        await t.pumpAndSettle();
        await snap(t, '${b.name}_word_$i');
      }
    });

    testWidgets('parts to touch (${b.name})', (t) async {
      final chips = [
        for (final n in [23, 24, 25, 27, 28, 29])
          lessonAt(n).cards.expand((c) => c.blocks).whereType<Chip>().last,
      ];
      for (final (i, chip) in chips.indexed) {
        await show(
          t,
          Scaffold(
            body: SafeArea(
              child: ListView(children: [ChipView(key: UniqueKey(), chip)]),
            ),
          ),
          b,
        );
        await snap(t, '${b.name}_chip_$i');
        final name = [...chip.ins, ...chip.sel].firstWhere((n) => !chip.on.contains(n));
        await t.tap(find.bySemanticsLabel('$name, 0'));
        await t.pumpAndSettle();
        expect(find.bySemanticsLabel('$name, 1'), findsOneWidget);
        await snap(t, '${b.name}_chip_${i}_touched');
      }
    });

    testWidgets('a cache, read after read (${b.name})', (t) async {
      await show(
        t,
        Scaffold(
          body: SafeArea(
            child: ListView(
              children: const [
                AddressView(Address(0x4B0, index: 6, offset: 4)),
                AddressView(Address(0xB4, offset: 3, bits: 8)),
              ],
            ),
          ),
        ),
        b,
      );
      await t.tap(find.bySemanticsLabel('ביט 10, 1'));
      await t.pumpAndSettle();
      expect(find.bySemanticsLabel('ביט 10, 0'), findsOneWidget);
      await snap(t, '${b.name}_address');

      const exam = [0x120, 0x1A0, 0x124, 0x220, 0x1A0, 0x222, 0x2A0, 0x1A3];
      for (final (name, run, hits) in [
        ('direct', const CacheRun(exam, blocks: 32, bytes: 8), 3),
        ('words', const CacheRun([0, 8, 0, 6, 8], blocks: 4, bytes: 1, ways: 2), 1),
        ('full', const CacheRun.full([4, 0xC, 0x14, 5, 0x24, 0xE, 0x34], blocks: 4, bytes: 4), 2),
      ]) {
        await show(
          t,
          Scaffold(
            body: SafeArea(child: ListView(children: [CacheView(run)])),
          ),
          b,
        );
        for (var i = 0; i < run.reads.length; i++) {
          if (i == 4) await snap(t, '${b.name}_cache_${name}_4');
          await t.ensureVisible(find.byType(OutlinedButton));
          await t.tap(find.byType(OutlinedButton));
          await t.pumpAndSettle();
        }
        expect(find.text('פגיעות: $hits, פספוסים: ${run.reads.length - hits}'), findsOneWidget);
        await snap(t, '${b.name}_cache_$name');
        await t.tap(find.text('מההתחלה'));
        await t.pumpAndSettle();
        expect(find.textContaining('לקרוא מ-'), findsOneWidget);
      }
    });

    testWidgets('registers after a few edges (${b.name})', (t) async {
      for (final (n, taps) in [(42, 7), (43, 3), (47, 6)]) {
        final lesson = lessons.firstWhere((l) => l.n == n);
        final regs = [for (final c in lesson.cards) ...c.blocks].whereType<Regs>().first;
        await show(
          t,
          Scaffold(
            body: SafeArea(
              child: ListView(children: [RegsView(regs, key: ValueKey(n))]),
            ),
          ),
          b,
        );
        for (var i = 0; i < taps; i++) {
          await t.ensureVisible(find.byType(OutlinedButton));
          await t.tap(find.byType(OutlinedButton));
          await t.pumpAndSettle();
        }
        await snap(t, '${b.name}_regs_$n');
      }
    });

    testWidgets('the whole list of concepts (${b.name})', (t) async {
      await show(t, const Scaffold(body: GlossaryPage()), b, size: const Size(360, 7000));
      await snap(t, '${b.name}_terms_all');
    });

    testWidgets('a chapter quiz, questions that wait (${b.name})', (t) async {
      final p = Progress.instance;
      final c = course.first;
      p.done.addAll(c.lessons.map((l) => l.n));
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      for (final l in c.lessons) {
        for (final (i, q) in l.questions.indexed) {
          await p.answer(q, right: i > 0, now: yesterday);
        }
      }
      expect(p.openQuiz, c);
      for (final (i, name) in ['quiz_card', 'waiting'].indexed) {
        await show(t, HomeScreen(key: UniqueKey(), tab: i), b);
        await snap(t, '${b.name}_$name');
      }
      final quiz = p.quiz(c);
      await show(t, LessonPlayer.quiz(quiz, key: UniqueKey(), shuffle: false), b);
      await snap(t, '${b.name}_quiz_first');
      await show(t, LessonPlayer.quiz(quiz, key: UniqueKey(), start: quiz.length), b);
      await snap(t, '${b.name}_quiz_end');
      p.recalls.clear();
    }, skip: waits != null);

    testWidgets('an answer, a peek at a concept, the export (${b.name})', (t) async {
      final l = lessons.firstWhere((l) => l.ready);
      await show(
        t,
        LessonPlayer(
          l,
          start: 1 + Progress.instance.warmup(l).length + l.cards.length,
          shuffle: false,
        ),
        b,
      );
      await snap(t, '${b.name}_q_open');
      await t.tap(find.text('ב'));
      await t.pumpAndSettle();
      await snap(t, '${b.name}_q_answered');
      expect(Progress.instance.recalls, contains(l.questions.first.id));
      await t.tap(find.text('שאל את Claude'));
      await appears(t, find.text('לשאול את Claude'));
      await snap(t, '${b.name}_ask');

      await show(t, TermPage(terms.first, key: UniqueKey()), b);
      showTerm(t.element(find.byType(TermPage)), terms.last).ignore();
      await t.pumpAndSettle();
      await snap(t, '${b.name}_peek');
    });

    testWidgets('a multiple-choice paper, start to grade (${b.name})', (t) async {
      final p = Progress.instance;
      final paper = papers.firstWhere((p) => p.choice);
      const size = Size(360, 1150);
      await show(t, ExamPlayer(paper, key: UniqueKey()), b, size: size);
      await snap(t, '${b.name}_x_cover');
      await t.tap(find.text('להתחיל, ${About.examLength}'));
      await t.pumpAndSettle();
      final whole = 'נשארו ${clock(About.examTime.inMinutes)}';
      expect(find.text(whole), findsOneWidget);
      expect(find.text('שאל את Claude'), findsNothing);
      // The first right, the second wrong, the third changed to right, and the
      // rest left empty.
      Future<void> pick(int i) async {
        final option = find.byType(OptionRow).at(i);
        await t.ensureVisible(option);
        await t.pumpAndSettle();
        await t.tap(option);
        await t.pumpAndSettle();
      }

      final [one, two, three, ...] = paper.problems.map((q) => q.parts.single).toList();
      await pick(one.answer);
      expect(find.text('נכון'), findsNothing);
      expect(p.marks, isEmpty);
      await snap(t, '${b.name}_x_sitting');
      await t.tap(find.text('השאלה הבאה'));
      await t.pumpAndSettle();
      await pick(two.answer == 0 ? 1 : 0);
      await t.tap(find.text('השאלה הבאה'));
      await t.pumpAndSettle();
      await pick(three.answer == 0 ? 1 : 0);
      await pick(three.answer);
      for (var i = 3; i < paper.problems.length; i++) {
        await t.tap(find.text('השאלה הבאה'));
        await t.pumpAndSettle();
      }
      await t.tap(find.text('הגשה ובדיקה'));
      await t.pumpAndSettle();
      expect(find.textContaining('שאלות בלי תשובה: 4, 5'), findsOneWidget);
      await snap(t, '${b.name}_x_sure');
      await t.tap(find.text('הגשה'));
      await t.pumpAndSettle();
      expect(p.sitting, isNull);
      expect(find.text('הציון: 20'), findsOneWidget);
      await snap(t, '${b.name}_x_graded');
      // Straight to a question from the table, with its solution open.
      await t.tap(find.text('2').first);
      await t.pumpAndSettle();
      expect(find.text('לא נכון'), findsOneWidget);
      expect(find.text('פתרון'), findsOneWidget);
      await t.tap(find.text('שאל את Claude'));
      await appears(t, find.textContaining('השאלה המלאה מהמבחן'));
      await t.tapAt(const Offset(20, 20));
      await t.pumpAndSettle();
      await show(t, HomeScreen(key: UniqueKey(), tab: 2), b);
      await snap(t, '${b.name}_x_list');
      expect(find.text('ציון 20'), findsOneWidget);
      // The time ran out: nothing can be circled any more.
      await p.sit(paper);
      p.sitting = (paper.id, DateTime.now().subtract(About.examTime * 2));
      await show(t, ExamPlayer(paper, key: UniqueKey()), b, size: size);
      expect(find.text('נגמר הזמן'), findsOneWidget);
      await pick(one.answer);
      expect(p.picks, isEmpty);
      // Without the clock a question is told at once.
      p.sitting = null;
      await show(t, ExamPlayer(paper, key: UniqueKey(), start: 1), b, size: size);
      await pick(one.answer);
      expect(find.text('נכון'), findsOneWidget);
      p.marks.clear();
      p.picks.clear();
      p.took.clear();
    }, skip: !papers.any((p) => p.choice));

    testWidgets('a past paper, start to grade (${b.name})', (t) async {
      final p = Progress.instance;
      final paper = papers.firstWhere((p) => !p.choice);
      const size = Size(360, 1150);
      await show(t, ExamPlayer(paper, key: UniqueKey()), b, size: size);
      await snap(t, '${b.name}_x_cover');
      await t.tap(find.text('להתחיל, ${About.examLength}'));
      await t.pumpAndSettle();
      final whole = 'נשארו ${clock(About.examTime.inMinutes)}';
      expect(find.text(whole), findsOneWidget);
      expect(find.text('שאל את Claude'), findsNothing);
      expect(find.text('לפתרון המלא'), findsNothing);
      await snap(t, '${b.name}_x_sitting');
      for (var i = 1; i < paper.problems.length; i++) {
        await t.tap(find.text('השאלה הבאה'));
        await t.pumpAndSettle();
      }
      await t.tap(find.text('הגשה ובדיקה'));
      await t.pumpAndSettle();
      await snap(t, '${b.name}_x_sure');
      await t.tap(find.text('הגשה'));
      await t.pumpAndSettle();
      expect(p.sitting, isNull);
      await snap(t, '${b.name}_x_unmarked');
      // Straight to a part from the table, and a mark for it.
      final asked = paper.problems.first, part = asked.parts.last;
      await t.tap(find.text(part.letter).first);
      await t.pumpAndSettle();
      await t.tap(find.text('לפתרון המלא'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.textContaining('בערך חצי'));
      await t.tap(find.textContaining('בערך חצי'));
      await t.pumpAndSettle();
      expect(p.marks, {paper.key(asked, part): 0.5});
      await snap(t, '${b.name}_x_marked');
      await t.tap(find.text('שאל את Claude'));
      await appears(t, find.textContaining('השאלה המלאה מהמבחן'));
      await t.tapAt(const Offset(20, 20));
      await t.pumpAndSettle();
      for (final key in paper.worth.keys) {
        await p.mark(key, key == paper.worth.keys.first ? 0 : 1);
      }
      await show(t, ExamPlayer(paper, key: UniqueKey()), b, size: size);
      await snap(t, '${b.name}_x_graded');
      await show(t, HomeScreen(key: UniqueKey(), tab: 2), b);
      await snap(t, '${b.name}_x_list');
      // The list follows along without being opened anew.
      expect(find.text('ציון ${short(p.grade(paper)!.$1)}'), findsOneWidget);
      await p.sit(paper);
      await t.pump();
      expect(find.text(whole), findsOneWidget);
      p.sitting = (paper.id, DateTime.now().subtract(About.examTime * 2));
      await t.pump(const Duration(seconds: 6));
      await t.pump();
      expect(find.text('נגמר הזמן'), findsOneWidget);
      await p.handIn();
      await t.pump();
      expect(find.text('מחכה לבדיקה'), findsOneWidget);
      p.marks.clear();
      p.took.clear();
    }, skip: papers.every((p) => p.choice));

    for (final paper in papers) {
      testWidgets('paper ${paper.id} (${b.name})', (t) async {
        final pages = 1 + paper.worth.length + paper.problems.where((q) => !q.choice).length;
        for (var i = 1; i < pages; i++) {
          if (paper.choice) {
            final q = paper.problems[i - 1];
            await Progress.instance.pick(paper, q, q.parts.single.options.length - 1);
          }
          await show(
            t,
            ExamPlayer(paper, key: ValueKey(i), start: i),
            b,
            size: Size(360, paper.choice ? 5200 : 1900),
          );
          final open = find.text('לפתרון המלא');
          if (open.evaluate().isNotEmpty) {
            await t.tap(open);
            await t.pumpAndSettle();
          }
          expect(t.takeException(), isNull, reason: '${paper.id}, page $i');
          await snap(t, '${b.name}_x${paper.id}_${'$i'.padLeft(2, '0')}');
        }
        Progress.instance
          ..marks.clear()
          ..picks.clear();
      });
    }

    // LESSONS=28,29 renders only those.
    final only = Platform.environment['LESSONS']?.split(',');
    for (final l in lessons.where((l) => l.ready && (only?.contains('${l.n}') ?? true))) {
      testWidgets('lesson ${l.n} (${b.name})', (t) async {
        // Tall enough to see each page whole.
        const size = Size(360, 1150);
        final pages = 2 + Progress.instance.warmup(l).length + l.cards.length + l.questions.length;
        for (var i = 0; i < pages; i++) {
          await show(
            t,
            LessonPlayer(l, key: ValueKey(i), start: i, shuffle: false),
            b,
            size: size,
          );
          for (final label in [
            'לנסות לבד, ואז הצעד הראשון',
            'הצעד הבא',
            'עוד שורה',
            'שורה אחרונה וסכום',
          ]) {
            while (find.text(label).evaluate().isNotEmpty) {
              await t.ensureVisible(find.text(label));
              await t.tap(find.text(label));
              await t.pump(const Duration(milliseconds: 300));
            }
          }
          final wrong = t.takeException();
          expect(wrong, isNull, reason: 'lesson ${l.n}, page $i');
          await snap(t, '${b.name}_l${l.n}_${'$i'.padLeft(2, '0')}');
        }
      });
    }
  }
}
