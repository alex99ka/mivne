/// What the app says about this course and its exam. A new course starts here,
/// from the cover of a real past paper, not from memory.
abstract final class About {
  /// As written on the exam.
  static const course = 'מבנה המחשב';

  /// The heading of the home screen: one or two short lines.
  static const title = 'מבנה המחשב';

  /// With the title: ד״ר, פרופ׳.
  static const lecturer = 'ד״ר כרמי מרימוביץ';

  /// At the end of the home screen. Says whose the material is, and that they
  /// didn't check what was written here.
  static const credit =
      'החומר מבוסס על הקורס "$course" של $lecturer. '
      'ההסברים והפתרונות נכתבו לאפליקציה ולא נבדקו על ידי צוות הקורס.';

  static final exam = DateTime(2027, 2, 19);
  static const examTime = Duration(hours: 2, minutes: 30);
  static const examLength = 'שעתיים וחצי';

  /// The rules on the exam's own cover. `**bold**` works.
  static const examRules = [
    'עשר שאלות אמריקאיות, 10 נקודות כל אחת. בכל שאלה מסמנים **תשובה אחת**, הנכונה ביותר.',
    'המחברת היא טיוטה ולא נבדקת.',
    'חומר עזר: במועד א 2026 צורפו דפי עזר, ובמועד ב 2026 לא היה חומר עזר.',
    'לפי שקפי הפתיחה של הקורס, משנת 2025: המבחן הוא 85% מהציון, וצריך בו **60 לפחות** כדי לעבור. '
        '15% הם שלושת הבחנים הטובים מתוך ארבעה, והגשת המטלות חובה.',
    'סדר התשובות כאן שונה מהשאלון הסרוק. '
        'את השאלות של מועד א פותרים בשיעורים, ואת אלה של מועד ב לא: כדאי לשמור אותו לניסיון אמיתי.',
  ];

  /// The same, for someone who is asked about a question of it.
  static const examFacts =
      'שעתיים וחצי, עשר שאלות אמריקאיות של 10 נקודות, תשובה אחת הכי נכונה לכל שאלה.';

  /// The course's own notation, wherever it differs from the textbooks. Sent
  /// with every question, so the answer comes back in it. A line each.
  static const notation = r'''
- באלגברה בוליאנית $+$ הוא or, $\cdot$ הוא and, קו מעל הוא not ו-$\oplus$ הוא xor.
- ב-Verilog היציאות של מודול כתובות לפני הכניסות: orGate g(y, a, b) אומר y = a or b.
- dffi(q, qn, d, set, reset, clk) הוא flip-flop. mux21(d, Sel, a, b) מוציא a אם Sel=0 ו-b אם Sel=1.
- בדיאגרמת מצבים A/00 הוא שם המצב, ואחריו הפלט שלו.
- RISC-V של 64 ביט: ld ו-sd, מילה כפולה היא 8 בתים. חזרה מפונקציה: jalr x0, 0(ra).''';
}
