import 'cache.dart';
import 'content/about.dart';
import 'content/course.dart';
import 'content/terms.dart';
import 'dsp.dart';
import 'logic.dart';
import 'model.dart';
import 'riscv.dart' show Ins;

/// What the options of a question are called.
const optionLetters = ['א', 'ב', 'ג', 'ד', 'ה', 'ו'];

/// The words of a block, for someone who can't see the screen. Graphs become
/// the numbers behind them.
String plain(Block b) => switch (b) {
  P(:final text) => text,
  M(:final tex) => '\$\$$tex\$\$',
  Stems(:final rows) => [
    for (final r in rows) 'גרף דגימות: \$${r.name}=${seqTex(r.sig)}\$',
  ].join('\n'),
  Dft b =>
    'ה-DFT של \$${b.name}\$, מחזור \$N=${b.period}\$. גודל ופאזה: '
        '${[for (var k = 0; k < b.period; k++) '\$|\\mathcal{F}_${b.name}[$k]|=${short(mag(b[k]))},\\ \\mathrm{Arg}=${short(phase(b[k]))}\$'].join('; ')}.',
  Diagram(:final body, :final frame) =>
    'דיאגרמת בלוקים: \$${frame.isEmpty ? '' : '$frame='}${body.tex}\$ (כתוב כהרכבה, הימנית פועלת ראשונה).',
  Shot(:final source, :final caption) => '[צילום, $source. ${caption ?? ''}]',
  LongMul(:final a, :final b, :final aName, :final bName) =>
    'טבלת כפל ארוך של \$$aName=${seqTex(a)}\$ ו-\$$bName=${seqTex(b)}\$. '
        'התוצאה \$${seqTex(conv(a, b))}\$.',
  ConvLab(:final a, :final b, :final corr) =>
    '[הדגמה אינטראקטיבית של ${corr ? 'מתאם צולב' : 'קונבולוציה'}, בהתחלה \$x_1=${seqTex(a)}\$ ו-\$x_2=${seqTex(b)}\$]',
  Graph(:final traces, :final x, :final knobs, :final say) => [
    'גרף בתחום ${_range(x)}: ${traces.where((t) => t.name.isNotEmpty).map((t) => '\$${t.name}\$${t.every == null ? '' : ' (דגימות)'}').join(', ')}.',
    if (knobs.isNotEmpty) _knobs(knobs),
    if (say != null) 'כתוב מתחתיו: ${say([for (final k in knobs) k.at])}',
  ].join(' '),
  Plane(:final dots, :final moving, :final knobs, :final say, :final axes) => [
    '${axes == null ? 'המישור המרוכב, עם הנקודות' : 'חצים במישור (שתי דגימות לכל אות):'} '
        '${(moving?.call([for (final k in knobs) k.at]) ?? dots).map((d) => '\$${d.name.isEmpty ? '' : '${d.name}='}${axes != null ? '(${short(d.re)},${short(d.im)})' : '${short(d.re)}${d.im < 0 ? '-' : '+'}${short(d.im.abs())}j'}\$').join(', ')}.',
    if (knobs.isNotEmpty) _knobs(knobs),
    if (say != null) 'כתוב מתחתיו: ${say([for (final k in knobs) k.at])}',
  ].join(' '),
  Circuit(:final gates, :final on, :final say) => [
    'מעגל: ${gates.map(_gate).join('; ')}.',
    if (on.isNotEmpty) 'בהתחלה 1 נמצא ב-${on.join(', ')}.',
    if (say != null) 'כתוב מתחתיו: ${say(settle(b, on))}',
  ].join(' '),
  Bits(:final bits, :final signed, :final say) => [
    'מספר בבינארי${signed ? ' (משלים ל-2)' : ''}: $bits.',
    ?say?.call(bits),
  ].join(' '),
  LongAdd(:final x, :final y, :final minus, :final sel, :final say) => () {
    final s = add(x, y, minus: minus);
    return [
      '${minus ? 'חיסור' : 'חיבור'} ארוך: $x ${minus ? '-' : '+'} $y = ${s.sum}, ${minus ? 'לווים' : 'נשאים'}: ${s.carry}.',
      if (sel) 'כניסה Sel הופכת אותו לחיסור.',
      ?say?.call(s),
    ].join(' ');
  }(),
  Chip(:final name, :final ins, :final sel, :final outs, :final on, :final say) => [
    'הרכיב $name. נכנסים ${[...ins, ...sel].join(', ')}, יוצאים ${outs.join(', ')}. '
        'בציור דולקים בכניסה: ${on.isEmpty ? 'אין' : on.join(', ')}. ביציאה: ${b.run(on).isEmpty ? 'אין' : b.run(on).join(', ')}.',
    ?say?.call(on),
  ].join(' '),
  Machine(:final states, :final moves, :final input) => [
    'מכונת מצבים (שם המצב/הפלט): ${states.map((s) => '${s.$1}/${s.$2}').join(', ')}. מתחילים ב-${states.first.$1}.',
    'מעברים: ${moves.map((m) => '${states[m.from].$1}→${states[m.to].$1}${m.on.isEmpty ? '' : ' ($input=${m.on})'}').join(', ')}.',
  ].join(' '),
  Waves(:final rows) =>
    'צורות גל, תו לכל מחזור שעון: '
        '${rows.map((w) => '${w.name}=${w.values.isEmpty ? w.bits : w.values.join(',')}').join('; ')}.',
  Word(:final text) => () {
    final i = Ins.parse(text);
    return 'הפקודה `$text` היא ${i.hex}, פורמט ${const {'H': 'I', 'L': 'I'}[i.format] ?? i.format}. '
        'השדות משמאל לימין: ${i.fields.map((f) => '${f.$1}=${f.$3.toRadixString(2).padLeft(f.$2, '0')}').join(', ')}.';
  }(),
  Address(:final value) => 'הכתובת ${hex(value)}: ${cut(b, value)}',
  CacheRun(:final reads, :final blocks, :final bytes, :final ways) => () {
    final cache = Cache(b);
    reads.forEach(cache.read);
    return [
      'מטמון ריק עם $blocks בלוקים של ${bytes == 1 ? 'מילה (הכתובות הן של מילים)' : '$bytes בתים'}, '
          '${ways == 1
              ? 'מיפוי ישיר'
              : ways == blocks
              ? 'אסוציאטיבי מלא, LRU'
              : '$ways-way, LRU'}.',
      for (final r in cache.reads)
        '- ${shownAt(b, r.address)}: tag=${r.tag}${cache.sets > 1 ? ', index=${r.index}' : ''}, '
            'offset=${r.offset}, ${r.hit ? 'פגיעה' : 'פספוס'}'
            '${r.out == null ? '' : ', יוצא ${shownAt(b, r.out!)}'}',
    ].join('\n');
  }(),
  Regs(:final names, :final start, :final next, :final lines, :final on, :final say) => () {
    String row(List<int> r) => [for (final (i, v) in r.indexed) '${names[i]}=$v'].join(', ');
    final rows = [start];
    for (var i = 0; i < 4; i++) {
      rows.add(next(rows.last, on));
    }
    return [
      'אוגרים שמתעדכנים יחד בכל עליית שעון.',
      if (lines.isNotEmpty)
        'קווי הבקרה: ${lines.join(', ')}. דולקים: ${on.isEmpty ? 'אין' : on.join(', ')}.',
      'הערכים מחזור אחרי מחזור: ${rows.map(row).join('; ')}.',
      ?say?.call(start, on),
    ].join(' ');
  }(),
  Asm(:final text, :final regs, :final mem) => [
    '```asm\n$text\n```',
    'בהתחלה: ${regs.map((r) => '${r.$1}${r.$2.isEmpty ? '' : ' (${r.$2})'}=${r.$3}').join(', ')}.',
    if (mem.isNotEmpty)
      'בזיכרון: ${mem.map((m) => '${m.$2} בכתובת ${m.$1} (${m.$3} בתים) = ${m.$4}').join(', ')}.',
  ].join('\n'),
  Code(:final text, :final out, :final lang) =>
    '```${lang.name}\n$text\n```${out == null ? '' : '\nמודפס:\n```\n$out\n```'}',
  Grid(:final rows) => rows.map((r) => '| ${r.join(' | ')} |').join('\n'),
  Steps(:final steps) => [
    for (final (i, s) in steps.indexed)
      'צעד ${i + 1}: ${s.text}${s.tex == null ? '' : '\n\$\$${s.tex}\$\$'}',
  ].join('\n'),
};

String _gate(Gate g) => switch (g.kind) {
  Kind.mux => '${g.out} = ${g.ins[2]} ? ${g.ins[1]} : ${g.ins[0]}',
  Kind.dff => '${g.out} = flip-flop(d=${g.ins.first})',
  _ => '${g.out} = ${g.kind.name}(${g.ins.join(', ')})',
};

String _range(Ruler a) =>
    '\$[${a.pi ? piTex(a.from) : short(a.from)},${a.pi ? piTex(a.to) : short(a.to)}]\$';

String _knobs(List<Knob> knobs) =>
    'אפשר להזיז את ${knobs.map((k) => '\$${k.name}\$ (בהתחלה \$${k.pi ? piTex(k.at) : short(k.at)}\$)').join(', ')}.';

const _hello =
    'יש לי מבחן בקורס "${About.course}", ומשהו לא ברור לי. '
    'אשמח להסבר בעברית, שלב אחרי שלב, בסימונים של הקורס שמופיעים כאן. '
    'אם יש טעות בחומר עצמו, חשוב לי לדעת.';

String _pictures(int n) => n == 1
    ? '## תמונה\nמצורף צילום המסך שלי.'
    : '## תמונות\nמצורפות $n תמונות: המסך שלי וצילומים מהשקפים או מהשאלון.';

String _concepts(String body) =>
    '### מושגים שמופיעים כאן\n${termsIn(body).map((t) => '- ${t.name}: ${t.short}').join('\n')}';

/// A question from a past paper, whole, with the solution of one [part] or of
/// all of them.
String askAboutExam({
  required Paper paper,
  required Problem problem,
  Part? part,
  int? picked,
  String doubt = '',
  int pictures = 0,
}) {
  final parts = part == null ? problem.parts : [part];
  final question = [
    ...problem.given.map(plain),
    if (problem.fix case final fix?) 'תיקון לשאלון: $fix',
    for (final p in problem.parts)
      if (problem.choice) ...[
        p.ask,
        for (final (i, o) in p.options.indexed) '${optionLetters[i]}. $o',
        '',
        if (picked != null)
          'עניתי: ${optionLetters[picked]}${picked == p.answer ? ' (נכון)' : ' (לא נכון)'}',
        'התשובה הנכונה: ${optionLetters[p.answer]}',
      ] else
        '(${p.letter}) (${p.points} נק׳) ${p.ask}',
  ].join('\n');
  final solution = [
    for (final p in parts)
      '${problem.choice ? '' : '### סעיף ${p.letter}\n'}${p.solution.map(plain).join('\n')}',
  ].join('\n\n');
  final from = problem.lessons.map(lessonAt);
  return [
    _hello,
    '## מה לא הבנתי\n${doubt.trim().isEmpty ? 'את הדרך לפתרון${part == null || problem.choice ? '' : ' של סעיף ${part.letter}'}. הסבר מאיפה מתחילים ולמה כל צעד נכון.' : doubt.trim()}',
    [
      '## ההקשר',
      'שאלה ${problem.n} ממבחן ${paper.title}, ${problem.points} נקודות מתוך 100. ${About.examFacts}',
      'השיעורים שמלמדים את זה: ${from.map((l) => l.title).join('; ')}.',
      if (from.any((l) => l.formulas.isNotEmpty))
        'נוסחאות:\n${from.expand((l) => l.formulas).toSet().map((f) => '- \$$f\$').join('\n')}',
    ].join('\n'),
    '### סימונים בקורס\n${About.notation.trim()}',
    if (termsIn('$question\n$solution').isNotEmpty) _concepts('$question\n$solution'),
    '## השאלה המלאה\n$question',
    '## הפתרון שקיבלתי\n$solution',
    if (pictures > 0) _pictures(pictures),
  ].join('\n\n');
}

/// Everything needed to answer without having seen the app: the course and
/// its notation, the lesson and what it covered so far, the whole question
/// with what was picked and the solution, or the card on screen.
String askClaudeText({
  required Lesson lesson,
  LessonCard? card,
  Question? question,
  List<int>? order,
  int? picked,
  String doubt = '',
  int pictures = 0,
}) {
  final body = question != null
      ? [question.text, ...question.given.map(plain), ...question.options, question.why].join('\n')
      : card == null
      ? lesson.goal
      : [card.title, ...card.blocks.map(plain)].join('\n');
  final shown = order ?? [for (var i = 0; i < (question?.options.length ?? 0); i++) i];
  final at = card == null ? lesson.cards.length : lesson.cards.indexOf(card);
  final chapter = chapterOf(lesson);

  return [
    _hello,
    '## מה לא הבנתי\n${doubt.trim().isEmpty ? (question == null ? 'את הכרטיס הזה. הסבר אותו אחרת, עם דוגמה.' : 'את הדרך לתשובה. הסבר למה היא נכונה ולמה האחרות לא.') : doubt.trim()}',
    [
      '## ההקשר',
      'פרק ${chapter.letter}, ${chapter.title}. שיעור ${lesson.n}: ${lesson.title}.',
      if (lesson.goal.isNotEmpty) 'מטרת השיעור: ${lesson.goal}',
      'מקור: ${lesson.source}.',
      if (lesson.exams.isNotEmpty) 'הופיע במבחנים: ${lesson.exams.join('; ')}.',
      if (at > 0) 'מה השיעור כבר הסביר: ${lesson.cards.take(at).map((c) => c.title).join('; ')}.',
      if (lesson.formulas.isNotEmpty)
        'נוסחאות השיעור:\n${lesson.formulas.map((f) => '- \$$f\$').join('\n')}',
    ].join('\n'),
    '### סימונים בקורס\n${About.notation.trim()}',
    if (termsIn(body).isNotEmpty) _concepts(body),
    if (question != null)
      [
        '## השאלה המלאה',
        question.text,
        ...question.given.map(plain),
        for (final (i, o) in shown.indexed) '${optionLetters[i]}. ${question.options[o]}',
        '',
        if (picked != null)
          'עניתי: ${optionLetters[shown.indexOf(picked)]}${picked == question.answer ? ' (נכון)' : ' (לא נכון)'}'
        else
          'עוד לא עניתי.',
        'התשובה הנכונה: ${optionLetters[shown.indexOf(question.answer)]}',
        'ההסבר שקיבלתי: ${question.why}',
      ].join('\n')
    else if (card != null)
      '## הכרטיס שעל המסך\n**${card.title}**\n${card.blocks.map(plain).join('\n')}',
    if (pictures > 0) _pictures(pictures),
  ].join('\n\n');
}
