import '../model.dart';
import 'ch01_logic.dart';
import 'ch02_numbers.dart';
import 'ch03_adders.dart';
import 'ch04_verilog.dart';
import 'ch05_parts.dart';
import 'ch06_machines.dart';
import 'ch07_registers.dart';
import 'ch08_datapath.dart';
import 'ch09_assembly.dart';
import 'ch10_functions.dart';
import 'ch11_encoding.dart';
import 'ch12_cache.dart';
import 'ch13_processor.dart';
import 'ch14_beyond.dart';

/// The whole course in study order. Lessons without cards are still being
/// written and show as such.
final course = <Chapter>[
  ch01, ch02, ch03, ch04, ch05, ch06, ch07, ch08, ch09, ch10, ch11, ch12, ch13, ch14, //
];

final lessons = [for (final c in course) ...c.lessons];
Lesson lessonAt(int n) => lessons[n - 1];
Lesson lessonOf(Question q) => lessons.firstWhere((l) => l.questions.contains(q));
Chapter chapterOf(Lesson l) => course.firstWhere((c) => c.lessons.contains(l));

/// What the past papers asked: one row per exam topic, one flag per paper, in
/// the order of `papers`. Each name is a year and a sitting: "2025 א".
const examPapers = ['2026 א', '2026 ב'];
const examTopics = <(String, List<bool>)>[
  ('מכונת מצבים שמחשבת שארית', [true, true]),
  ('מונה one-hot: איזו סדרה יוצאת', [true, true]),
  ('מעגל שמחשב נוסחה', [true, true]),
  ('קוד Verilog של רכיב צירופי', [true, true]),
  ('אוגר ומסלול נתונים ב-Verilog', [true, true]),
  ('כמה ביטים יש במטמון', [true, true]),
  ('פגיעות ופספוסים במטמון', [true, true]),
  ('כתובת של איבר במטריצה', [true, true]),
  ('פונקציה רקורסיבית בשפת סף', [true, true]),
  ('שפת מכונה בהקסה', [true, true]),
];

/// What the course teaches and no paper has asked yet.
const notAsked =
    'לא נשאלו עד עכשיו: הוכחות באלגברה בוליאנית, CMOS, BCD, פקודות מסוף, '
    'המעגלים הפנימיים של המעבד, זיכרון וירטואלי וביצועי מטמון.';
