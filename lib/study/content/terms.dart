import '../logic.dart';
import '../model.dart';
import 'ch05_parts.dart' show cmpSays, decSays, demuxSays, encSays;

/// The course's concepts. Order doesn't matter: the longest form wins.
/// `forms` hold no prefixes (ה, ב, ל, ו, ש, כ, מ), but a form with ה that
/// belongs to it ("תגובת ההלם") is a form of its own.
const terms = <Term>[
  Term(
    'truth',
    'טבלת אמת',
    forms: ['טבלת אמת', 'טבלת האמת', 'טבלאות אמת'],
    short:
        'טבלה עם שורה לכל צירוף של הכניסות, ובה הערך של הפונקציה. ל-n כניסות יש 2 בחזקת n שורות.',
    lesson: 1,
    example: Grid([
      ['x', 'y', r'$\overline{x}\cdot y$'],
      ['0', '0', '0'],
      ['0', '1', '1'],
      ['1', '0', '0'],
      ['1', '1', '0'],
    ], ltr: true),
    full: [P('לשתי נוסחאות יש אותה טבלה בדיוק כשהן אותה פונקציה.')],
  ),
  Term(
    'morgan',
    'דה מורגן',
    forms: ['דה מורגן'],
    short: 'not של מכפלה הוא סכום של not-ים, ו-not של סכום הוא מכפלה של not-ים.',
    tex: r'\overline{xy}=\overline{x}+\overline{y}',
    lesson: 2,
    example: Grid([
      ['x', 'y', r'$\overline{xy}$', r'$\overline{x}+\overline{y}$'],
      ['0', '0', '1', '1'],
      ['0', '1', '1', '1'],
      ['1', '0', '1', '1'],
      ['1', '1', '0', '0'],
    ], ltr: true),
    full: [M(r'\overline{x+y}=\overline{x}\cdot\overline{y}')],
  ),
  Term(
    'nand',
    'nand',
    forms: ['nand'],
    short: 'and ואחריו not: יוצא 0 רק כשכל הכניסות 1. במתגים הוא זול יותר מ-and.',
    lesson: 3,
    example: Circuit(
      [
        Gate('z', Kind.nand, ['x', 'y'], 4, 2),
      ],
      inputs: [('x', 1.7, 1), ('y', 1.7, 3)],
      on: {'x'},
      outputs: ['z'],
    ),
  ),
  Term(
    'nor',
    'nor',
    forms: ['nor'],
    short: 'or ואחריו not: יוצא 1 רק כשכל הכניסות 0.',
    lesson: 3,
    example: Circuit(
      [
        Gate('z', Kind.nor, ['x', 'y'], 4, 2),
      ],
      inputs: [('x', 1.7, 1), ('y', 1.7, 3)],
      outputs: ['z'],
    ),
  ),
  Term(
    'wave',
    'צורת גל',
    forms: ['צורת גל', 'צורות גל', 'צורת הגל'],
    short: 'ציור של ערך הקו לאורך הזמן, משמאל לימין. קו גבוה הוא 1 וקו נמוך הוא 0.',
    lesson: 3,
    example: Waves([Wave('x', '01101'), Wave('y', '01011'), Wave('x·y', '01001')], clock: false),
  ),
  Term(
    'minterm',
    'מינטרם',
    forms: ['מינטרם', 'מינטרמים', 'המינטרמים'],
    short: 'מכפלה של כל המשתנים, ששווה 1 בשורה אחת בלבד. משתנה ששווה 0 בשורה מקבל קו.',
    tex: r'm_2=x\cdot\overline{y}',
    lesson: 5,
    example: Grid([
      ['x', 'y', r'$x\cdot\overline{y}$'],
      ['0', '0', '0'],
      ['0', '1', '0'],
      ['1', '0', '1'],
      ['1', '1', '0'],
    ], ltr: true),
  ),
  Term(
    'sop',
    'סכום מכפלות',
    forms: ['סכום מכפלות', 'סכום המכפלות'],
    short: 'נוסחה שמחברת ב-or את המינטרמים של כל השורות שבהן הפונקציה שווה 1.',
    tex: r'x\oplus y=\overline{x}y+x\overline{y}',
    lesson: 5,
    example: Grid(
      [
        ['x', 'y', r'$\overline{x}y$', r'$x\overline{y}$', r'$\overline{x}y+x\overline{y}$'],
        ['0', '0', '0', '0', '0'],
        ['0', '1', '1', '0', '1'],
        ['1', '0', '0', '1', '1'],
        ['1', '1', '0', '0', '0'],
      ],
      flex: [1, 1, 1, 1, 2],
      ltr: true,
    ),
  ),
  Term(
    'maxterm',
    'מקסטרם',
    forms: ['מקסטרם', 'מקסטרמים', 'המקסטרמים'],
    short: 'סכום של כל המשתנים, ששווה 0 בשורה אחת בלבד. משתנה ששווה 1 בשורה מקבל קו.',
    tex: r'M_2=\overline{x}+y',
    lesson: 6,
    example: Grid([
      ['x', 'y', r'$\overline{x}+y$'],
      ['0', '0', '1'],
      ['0', '1', '1'],
      ['1', '0', '0'],
      ['1', '1', '1'],
    ], ltr: true),
  ),
  Term(
    'hex',
    'הקסה',
    forms: ['הקסה'],
    short: 'כתיבה בבסיס 16. הספרות הן 0 עד 9 ואז A עד F, וכל ספרה היא ארבעה ביטים.',
    lesson: 7,
    example: Grid([
      ['0x', '3', 'C', 'A'],
      ['', '0011', '1100', '1010'],
    ], ltr: true),
  ),
  Term(
    'carry',
    'נשא',
    forms: ['נשא', 'נשאים'],
    short: 'ה-1 שעובר מעמודה לעמודה שמשמאלה, כשבעמודה יש שתי אחדות או יותר.',
    lesson: 8,
    example: LongAdd('0111', '0011'),
    full: [P('השורה הקטנה למעלה היא הנשאים.')],
  ),
  Term(
    'twos',
    'משלים ל-2',
    forms: ['משלים ל-2'],
    short: 'הדרך לכתוב מספרים עם סימן: המשקל של הביט השמאלי הוא שלילי, ושאר המשקלים רגילים.',
    tex: r'-x=\overline{x}+1',
    lesson: 9,
    example: Bits('1011', signed: true, say: _signedSay),
  ),
  Term(
    'overflow',
    'גלישה',
    forms: ['גלישה'],
    short:
        'תוצאה שלא נכנסת במספר הביטים. בלי סימן: יוצא נשא אחרון. '
        'עם סימן: שני מספרים באותו סימן נותנים סימן הפוך.',
    lesson: 10,
    example: LongAdd('0110', '0011', fixed: true, say: _overflowSays),
  ),
  Term(
    'signext',
    'הרחבת סימן',
    forms: ['הרחבת סימן', 'הרחבת הסימן'],
    short: 'כותבים מספר עם סימן ביותר ביטים על ידי שכפול הביט השמאלי. הערך לא משתנה.',
    lesson: 10,
    example: Grid(
      [
        ['4 ביטים', '8 ביטים', 'ערך'],
        [r'$0110$', r'$00000110$', '6'],
        [r'$1010$', r'$11111010$', r'$-6$'],
      ],
      flex: [2, 3, 1],
    ),
  ),
  Term(
    'half',
    'חצי מחבר',
    forms: ['חצי מחבר', 'חצאי מחבר', 'halfAdder'],
    short: 'מחבר שני ביטים. הספרה היא xor שלהם, והנשא הוא and.',
    lesson: 11,
    example: Circuit(
      [
        Gate('f0', Kind.xor, ['x', 'y'], 5, 2.7),
        Gate('f1', Kind.and, ['x', 'y'], 5, 4.8),
      ],
      inputs: [('x', 1.2, 1.6), ('y', 2.7, 1.6)],
      rails: true,
      on: {'x'},
      outputs: ['f0', 'f1'],
    ),
  ),
  Term(
    'full',
    'מחבר מלא',
    forms: ['מחבר מלא', 'מחברים מלאים', 'המחברים המלאים', 'fullAdder'],
    short: 'מחבר שלושה ביטים ומוציא שניים: כמה אחדות יש בכניסות. כך מחברים עמודה עם הנשא שלה.',
    tex: r'xy+xz+yz=xy+z(x\oplus y)',
    lesson: 11,
    example: LongAdd('011', '001', parts: true),
    full: [P('כל תיבה FA היא מחבר מלא. הנשא עובר שמאלה, למחבר הבא.')],
  ),
  Term(
    'machine',
    'מכונת מצבים',
    forms: ['מכונת מצבים', 'מכונת המצבים', 'מכונות מצבים'],
    short:
        'מעגל שזוכר באיזה מצב הוא נמצא. בכל פעימת שעון הוא עובר למצב הבא, לפי הקלט. '
        'במכונת Moore הפלט תלוי רק במצב.',
    lesson: 31,
    example: Machine(
      [('A', '00'), ('B', '01'), ('C', '10')],
      [
        Move(0, 0, '0'), Move(0, 1, '1'), Move(1, 1, '0'), //
        Move(1, 2, '1'), Move(2, 2, '0'), Move(2, 0, '1'),
      ],
      at: [(0, 0), (3.6, 0), (7.2, 0)],
      input: 'x',
    ),
    full: [
      P(
        'זו מכונה שסופרת כמה פעמים הגיע 1, ואחרי שלוש פעמים חוזרת להתחלה. בתוך כל מצב כתובים השם שלו והפלט.',
      ),
    ],
  ),
  Term(
    'onehot',
    'one-hot',
    forms: ['one-hot'],
    short: 'קידוד שבו לכל מצב יש flip-flop משלו, ובכל רגע בדיוק אחד מהם מחזיק 1.',
    lesson: 33,
    example: Grid([
      ['מצב', 'one-hot', 'בינארי'],
      ['0', '0001', '00'],
      ['1', '0010', '01'],
      ['2', '0100', '10'],
      ['3', '1000', '11'],
    ]),
    full: [
      P(
        'הקידוד הזה צריך יותר flip-flops מקידוד בינארי, אבל המעגל שביניהם פשוט: כדי לדעת אם המכונה במצב 2 מסתכלים על ביט אחד.',
      ),
    ],
  ),
  Term(
    'dff',
    'flip-flop',
    forms: ['flip-flop', 'flip-flops', 'dffi'],
    short: 'רכיב שזוכר ביט אחד. בכל פעימת שעון היציאה q מקבלת את מה שהיה בכניסה d, ונשארת כך עד הפעימה הבאה.',
    lesson: 30,
    example: Waves([Wave('d', '10110'), Wave('q', '01011')]),
    full: [
      P('בציור q היא אותה צורה כמו d, מחזור אחד אחריה.'),
      P('ל-dffi יש גם set, שקובע 1, ו-reset, שקובע 0.'),
    ],
  ),
  Term(
    'mux',
    'מרבב',
    forms: ['מרבב', 'המרבב', 'מרבבים', 'mux21', 'mux'],
    short: 'רכיב שבוחר אחת מהכניסות ומעביר אותה ליציאה. כניסת הבחירה Sel אומרת איזו מהן.',
    tex: r'd=\overline{Sel}\cdot a+Sel\cdot b',
    lesson: 25,
    example: Circuit(
      [
        Gate('d', Kind.mux, ['a', 'b', 'Sel'], 4, 2),
      ],
      inputs: [('a', 1.7, 1), ('b', 1.7, 3), ('Sel', 1.7, 4.4)],
      on: {'b'},
      outputs: ['d'],
      say: _muxSays,
    ),
  ),
  Term(
    'xor',
    'xor',
    forms: ['xor'],
    short: 'שער שמוציא 1 כשמספר האחדות בכניסות שלו אי-זוגי. עם שתי כניסות: כשהן שונות זו מזו.',
    lesson: 3,
    example: Circuit(
      [
        Gate('y', Kind.xor, ['a', 'b'], 4, 2),
      ],
      inputs: [('a', 1.7, 1), ('b', 1.7, 3)],
      on: {'a'},
      outputs: ['y'],
    ),
    full: [
      Grid([
        ['a', 'b', 'a xor b'],
        ['0', '0', '0'],
        ['0', '1', '1'],
        ['1', '0', '1'],
        ['1', '1', '0'],
      ], ltr: true),
    ],
  ),
  Term(
    'clock',
    'פעימת שעון',
    forms: ['פעימת שעון', 'פעימת השעון', 'פעימה', 'הפעימה', 'עליית שעון', 'עליית השעון'],
    short: 'הרגע שבו השעון עולה מ-0 ל-1. רק אז ה-flip-flops מתעדכנים, וכולם יחד.',
    lesson: 30,
    example: Waves([
      Wave.bus('X', ['0', '1', '2', '3', '0']),
    ]),
  ),
  Term(
    'pseudo',
    'פסאודו-פקודה',
    forms: ['פסאודו-פקודה', 'פסאודו-פקודות'],
    short: 'שורה שמותר לכתוב בשפת סף אבל אין לה פקודת מכונה. האסמבלר מחליף אותה בפקודה אמיתית.',
    lesson: 50,
    example: Grid([
      ['כותבים', 'האסמבלר מייצר'],
      ['`mv x5, x6`', '`addi x5, x6, 0`'],
      ['`sgt x5, x6, x7`', '`slt x5, x7, x6`'],
    ]),
  ),
  Term(
    'mask',
    'מסכה',
    forms: ['מסכה', 'מסכות'],
    short: 'מספר שבו 1 מסמן את הביטים שרוצים לטפל בהם. מפעילים אותו עם and, or או xor.',
    lesson: 52,
    example: Grid([
      ['', 'ביטים'],
      ['המספר', r'$11010110$'],
      ['המסכה', r'$00001111$'],
      ['and', r'$00000110$'],
    ]),
  ),
  Term(
    'endian',
    'little endian',
    forms: ['little endian', 'big endian'],
    short: 'הסדר של הבתים בזיכרון. ב-little endian הבית הנמוך של המספר נמצא בכתובת הנמוכה. כך עובד RISC-V.',
    lesson: 54,
    example: Grid([
      ['כתובת', '0', '1', '2', '3'],
      ['little', '`12`', '`EF`', '`CD`', '`AB`'],
      ['big', '`AB`', '`CD`', '`EF`', '`12`'],
    ]),
    full: [P('זה המספר `0xABCDEF12` בשני הסדרים.')],
  ),
  Term(
    'branch',
    'הסתעפות',
    forms: ['הסתעפות', 'הסתעפויות'],
    short:
        'פקודה שבודקת תנאי על שני אוגרים. אם הוא מתקיים קופצים לתווית, ואם לא ממשיכים לשורה הבאה.',
    lesson: 56,
    example: Asm(
      '''
  beq x5, x6, same
  addi x7, x0, 1
same:''',
      regs: [('x5', '', 4), ('x6', '', 4), ('x7', '', 0)],
    ),
  ),
  Term(
    'label',
    'תווית',
    forms: ['תווית', 'תוויות'],
    short: 'שם למקום בקוד. האסמבלר מחליף אותו במרחק בבתים, ולכן היא לא תופסת מקום בזיכרון.',
    lesson: 56,
    example: Code.asm('''
loop: addi x5, x5, -1
      bne  x5, x0, loop'''),
    full: [P(r'כאן `loop` הופכת להיסט $-4$: שורה אחת אחורה.')],
  ),
  Term(
    'stack',
    'מחסנית',
    forms: ['מחסנית'],
    short: 'אזור בזיכרון לשמירה זמנית. `sp` מצביע על הראש שלה, והיא גדלה לכיוון הכתובות הנמוכות.',
    lesson: 59,
    example: Asm(
      '''
addi sp, sp, -8
sd   ra, 0(sp)
ld   ra, 0(sp)
addi sp, sp, 8''',
      regs: [('sp', '', 1000), ('ra', '', 44)],
      mem: [(992, '`ra`', 8, 0)],
    ),
    full: [P('מקצים בחיסור מ-`sp`, ומשחררים בחיבור של אותו מספר.')],
  ),
  Term(
    'frame',
    'מסגרת',
    forms: ['מסגרת', 'מסגרות'],
    short: 'המקום במחסנית ששייך לקריאה אחת לפונקציה. הוא מוקצה בכניסה ומשוחרר בחזרה.',
    lesson: 59,
    example: Grid([
      ['היסט', 'מה שמור'],
      ['`0(sp)`', '`ra`'],
      ['`8(sp)`', 'n'],
    ]),
    full: [P('ברקורסיה לכל קריאה יש מסגרת משלה, ולכן הערכים לא מתערבבים.')],
  ),
  Term(
    'tail',
    'רקורסיית זנב',
    forms: ['רקורסיית זנב', 'רקורסיית הזנב'],
    short: 'פונקציה שהקריאה לעצמה היא הדבר האחרון שהיא עושה. אפשר להחליף אותה בקפיצה להתחלה, בלי מחסנית.',
    lesson: 63,
    example: Code.c('return f(n-1, s+n);'),
    full: [P('כאן זה לא מתקיים, כי אחרי הקריאה עוד צריך לכפול:'), Code.c('return n * f(n-1);')],
  ),
  Term(
    'recursion',
    'רקורסיה',
    forms: ['רקורסיה'],
    short: 'פונקציה שקוראת לעצמה על בעיה קטנה יותר, עד שמגיעים למקרה קל שהתשובה שלו ידועה.',
    lesson: 63,
    example: Code.c('''
if (n == 0) return 1;
return n * fact(n-1);'''),
  ),
  Term(
    'opcode',
    'opcode',
    forms: ['opcode'],
    short:
        'שבעת הביטים האחרונים של פקודה. הם אומרים מה סוג הפקודה, ולכן גם איך לקרוא את שאר הביטים.',
    lesson: 67,
    example: Word('add x5, x7, x19'),
  ),
  Term(
    'struct',
    'struct',
    forms: ['struct'],
    short: 'כמה שדות שנשמרים בזיכרון זה אחרי זה. ההיסט של שדה הוא סכום הגדלים של מי שלפניו.',
    lesson: 62,
    example: Code.c('''
struct node {
  struct node *left;    // 0
  struct node *right;   // 8
  long long value;      // 16
};'''),
  ),
  Term(
    'cache',
    'מטמון',
    forms: ['מטמון', 'המטמונים', 'מטמונים'],
    short: 'זיכרון קטן ומהיר בין המעבד לזיכרון הראשי. הוא שומר בלוקים שנגעו בהם לאחרונה.',
    lesson: 73,
    example: CacheRun([0x00, 0x04, 0x08], blocks: 2, bytes: 8),
  ),
  Term(
    'locality',
    'מקומיות',
    forms: ['מקומיות'],
    short: 'תוכנית חוזרת לאותן כתובות (בזמן) ולכתובות השכנות להן (במרחב). לכן מטמון עוזר.',
    lesson: 73,
    example: Code.c('''
for (i = 0; i < n; i++)
  sum += a[i];
// sum, i: time
// a[0], a[1]...: space'''),
  ),
  Term(
    'block',
    'בלוק',
    forms: ['בלוק', 'בלוקים', 'הבלוקים'],
    short:
        'כמה בתים שכנים שעוברים יחד בין הזיכרון למטמון. הוא מתחיל תמיד בכפולה של הגודל שלו, '
        'וגודלו הוא רוחב פס הנתונים.',
    lesson: 73,
    example: Address(0x34, offset: 3, bits: 8),
  ),
  Term(
    'miss',
    'פגיעה ופספוס',
    forms: ['פגיעה', 'פגיעות', 'הפגיעות', 'פספוס', 'פספוסים', 'הפספוסים', 'hit', 'miss'],
    short: 'פגיעה (hit): הבלוק כבר במטמון. פספוס (miss): הוא לא שם, ומביאים אותו מהזיכרון.',
    lesson: 73,
    example: CacheRun([0x10, 0x14, 0x30], blocks: 4, bytes: 8),
  ),
  Term(
    'tag',
    'tag',
    forms: ['tag', 'tags'],
    short:
        'הביטים הגבוהים של הכתובת. הם נשמרים ליד הבלוק, ואומרים איזה מהבלוקים שמתאימים לשורה '
        'נמצא שם עכשיו.',
    lesson: 75,
    example: Address(0x2C4, index: 4, offset: 4),
  ),
  Term(
    'index',
    'index',
    forms: ['index'],
    short: 'הביטים באמצע הכתובת. הם אומרים באיזו שורה (או קבוצה) של המטמון הבלוק יושב.',
    lesson: 75,
    example: Address(0x1A0, index: 5, offset: 3),
  ),
  Term(
    'offset',
    'offset',
    forms: ['offset'],
    short: 'הביטים הנמוכים של הכתובת. הם אומרים איזה בית בתוך הבלוק.',
    lesson: 75,
    example: Address(0x3C, offset: 4, bits: 8),
  ),
  Term(
    'valid',
    'valid',
    forms: ['valid'],
    short: 'ביט אחד בכל שורה של המטמון. 0 אומר שהשורה עוד לא מולאה, ומה שכתוב בה זבל.',
    lesson: 75,
    example: CacheRun([0x00, 0x08], blocks: 4, bytes: 4),
  ),
  Term(
    'direct',
    'מיפוי ישיר',
    forms: ['מיפוי ישיר', 'המיפוי הישיר'],
    short: 'לכל בלוק יש שורה אחת אפשרית במטמון: מספר הבלוק מודולו מספר השורות.',
    lesson: 75,
    example: CacheRun([0x04, 0x14, 0x04], blocks: 4, bytes: 4),
  ),
  Term(
    'full',
    'אסוציאטיבי מלא',
    forms: ['אסוציאטיבי מלא', 'אסוציאטיבי'],
    short: 'מטמון שבו בלוק יכול לשבת בכל שורה. אין index, ומשווים את ה-tag לכל השורות.',
    lesson: 79,
    example: CacheRun.full([0x04, 0x14, 0x04], blocks: 4, bytes: 4),
  ),
  Term(
    'lru',
    'LRU',
    forms: ['LRU'],
    short: 'כשאין שורה פנויה מוציאים את הבלוק שלא נגעו בו הכי הרבה זמן. גם פגיעה היא נגיעה.',
    lesson: 79,
    example: CacheRun.full([0x00, 0x04, 0x00, 0x08], blocks: 2, bytes: 4),
  ),
  Term(
    'way',
    'n-way',
    forms: ['n-way', '2-way', '4-way', '8-way', '1-way'],
    short: 'מטמון שמחולק לקבוצות של n שורות. ה-index בוחר קבוצה, והבלוק יושב בכל שורה בה.',
    lesson: 80,
    example: CacheRun([0, 8, 0, 6], blocks: 4, bytes: 1, ways: 2),
  ),
  Term(
    'through',
    'write-through',
    forms: ['write-through', 'write through'],
    short: 'כל כתיבה הולכת גם למטמון וגם לזיכרון. שניהם תמיד שווים, אבל כל כתיבה איטית.',
    lesson: 81,
    example: Grid([
      ['כתיבות לבלוק', 'לזיכרון'],
      ['1', '1'],
      ['3', '3'],
    ]),
  ),
  Term(
    'back',
    'write-back',
    forms: ['write-back', 'write back', 'dirty'],
    short:
        'כותבים רק למטמון ומדליקים ביט dirty. לזיכרון כותבים רק כשהבלוק יוצא, '
        'ורק אם dirty דולק.',
    lesson: 81,
    example: Grid([
      ['כתיבות לבלוק', 'dirty', 'לזיכרון ביציאה'],
      ['0', '0', '0'],
      ['3', '1', '1'],
    ]),
  ),
  Term(
    'amat',
    'AMAT',
    forms: ['AMAT'],
    short: 'זמן הגישה הממוצע: זמן פגיעה, ועוד יחס הפספוסים כפול עונש הפספוס.',
    tex: r'1+0.05\cdot20=2',
    lesson: 82,
    example: Grid([
      ['מתוך 100 גישות', 'כל אחת', 'ביחד'],
      ['95 פגיעות', '1', '95'],
      ['5 פספוסים', '21', '105'],
      ['100', 'ממוצע 2', '200'],
    ]),
  ),
  Term(
    'cpi',
    'CPI',
    forms: ['CPI'],
    short: 'כמה מחזורי שעון לוקחת פקודה בממוצע. פספוסים במטמון מוסיפים לו.',
    lesson: 82,
    example: Grid([
      ['CPI בסיסי', 'המתנה לזיכרון', 'סך הכול'],
      ['2', '3.44', '5.44'],
    ]),
  ),
  Term(
    'sram',
    'SRAM ו-DRAM',
    forms: ['SRAM', 'DRAM'],
    short:
        'שני סוגי זיכרון. SRAM: שישה טרנזיסטורים לביט, מהיר ויקר. DRAM: קבל אחד לביט, זול ואיטי, '
        'וצריך ריענון.',
    lesson: 74,
    example: Grid(
      [
        ['', 'SRAM', 'DRAM'],
        ['לביט', '6 טרנזיסטורים', 'טרנזיסטור וקבל'],
        ['גישה', '0.5–2.5ns', '50–70ns'],
        ['תפקיד', 'מטמון', 'זיכרון ראשי'],
      ],
      flex: [2, 3, 3],
    ),
  ),
  Term(
    'module',
    'מודול',
    forms: ['מודול', 'המודול', 'מודולים', 'module'],
    short: 'רכיב ב-Verilog: שם, חוטים שיוצאים ונכנסים, ובפנים רכיבים וחוטים שקיימים כולם יחד.',
    lesson: 17,
    example: Code.verilog('''
module F(output f,
  input x, input y, input z);
  wire t;
  andGate g1(t, x, y);
  orGate  g2(f, t, z);
endmodule'''),
    full: [P('כדי להשתמש בו כותבים את שמו, שם לעותק, ואת החוטים לפי הסדר: `F f1(p, a, b, c);`.')],
  ),
  Term(
    'bench',
    'testbench',
    forms: ['testbench'],
    short: 'מודול בלי כניסות ויציאות, שמחזיק עותק של מעגל, נותן לו ערכים ומדפיס מה יצא.',
    lesson: 18,
    example: Code.verilog(r'''
initial begin
  x = 1; y = 0;
  #20ns;
  $display(x, y, f);
  $finish();
end'''),
  ),
  Term(
    'genvar',
    'genvar',
    forms: ['genvar', 'generate'],
    short: 'משתנה של לולאה שמשכפלת חומרה. בזמן ההידור היא הופכת לשורה נפרדת לכל ערך.',
    lesson: 20,
    example: Code.verilog('''
for (genvar i = 0; i < 2; i++)
  notGate n(y[i], x[i]);
// notGate n(y[0], x[0]);
// notGate n(y[1], x[1]);'''),
  ),
  Term(
    'param',
    'פרמטר',
    forms: ['פרמטר', 'פרמטרי', 'parameter'],
    short: 'מספר שנקבע כשמניחים עותק של מודול, בדרך כלל הרוחב. כותבים אותו אחרי הסימן #.',
    lesson: 20,
    example: Code.verilog("binaryAdder #(8) a(c, v, s, x, y, 1'b0);"),
  ),
  Term(
    'concat',
    'שרשור',
    forms: ['שרשור'],
    short: 'הדבקה של חוטים לחוט רחב אחד. מה שכתוב משמאל מקבל את הביטים הגבוהים.',
    lesson: 21,
    example: Grid(
      [
        ['ביטוי', 'תוצאה'],
        ["`{2'b10, 3'b011}`", '`10011`'],
        ["`{4{1'b1}}`", '`1111`'],
        ["`{{3{1'b0}}, 1'b1}`", '`0001`'],
      ],
      flex: [7, 5],
    ),
  ),
  Term(
    'tristate',
    'חוצץ תלת-מצבי',
    forms: ['חוצץ תלת-מצבי', 'חוצץ', 'חוצצים'],
    short: 'מתג על חוט. כשהוא פתוח הערך עובר, וכשהוא סגור היציאה מנותקת, והיא Z ולא 0 או 1.',
    lesson: 17,
    example: Grid([
      ['c', 'x', 'y'],
      ['0', '0', 'Z'],
      ['0', '1', 'Z'],
      ['1', '0', '0'],
      ['1', '1', '1'],
    ], ltr: true),
  ),
  Term(
    'decoder',
    'מפענח',
    forms: ['מפענח', 'מפענחים'],
    short: 'רכיב שמקבל מספר בן n ביטים, ומדליק מבין 2 בחזקת n היציאות רק את זו שזה המספר שלה.',
    lesson: 23,
    example: Chip(
      'dec 2×4',
      ins: ['s1', 's0'],
      outs: ['m0', 'm1', 'm2', 'm3'],
      run: decoded,
      on: {'s1'},
      say: decSays,
    ),
    full: [P('היציאות הן המינטרמים של הכניסות.')],
  ),
  Term(
    'encoder',
    'מקודד',
    forms: ['מקודד'],
    short: 'ההפך ממפענח: מבין 2 בחזקת n כניסות דולקת אחת, ויוצא המספר שלה ב-n ביטים.',
    lesson: 24,
    example: Chip(
      'enc 4×2',
      ins: ['m0', 'm1', 'm2', 'm3'],
      outs: ['s1', 's0'],
      run: encoded,
      on: {'m2'},
      oneHot: true,
      say: encSays,
    ),
  ),
  Term(
    'demux',
    'מפלג',
    forms: ['מפלג', 'מפלגים', 'demux'],
    short: 'רכיב שמעביר כניסה אחת ליציאה שמספרה כתוב על קווי הבחירה. בשאר היציאות יש 0.',
    lesson: 27,
    example: Chip(
      'demux 1×4',
      ins: ['x'],
      sel: ['s1', 's0'],
      outs: ['d0', 'd1', 'd2', 'd3'],
      run: demuxed,
      on: {'x', 's0'},
      say: demuxSays,
    ),
  ),
  Term(
    'compare',
    'משווה',
    forms: ['המשווה', 'comparator'],
    short: 'רכיב שמקבל שני מספרים בלי סימן ומדליק lt, eq או gt. הביט השמאלי ששונה מחליט.',
    lesson: 28,
    example: Chip(
      'cmp',
      ins: ['x2', 'x1', 'x0', 'y2', 'y1', 'y0'],
      outs: ['lt', 'eq', 'gt'],
      run: compared,
      on: {'x2', 'x0', 'y2', 'y1'},
      say: cmpSays,
    ),
  ),
  Term(
    'bcd',
    'BCD',
    forms: ['BCD'],
    short: 'כתיבה של מספר עשרוני שבה כל ספרה נכתבת בנפרד, ב-4 ביטים.',
    lesson: 28,
    example: Grid([
      ['מספר', 'BCD', 'בינארי'],
      ['5', '`0101`', '`101`'],
      ['27', '`0010 0111`', '`11011`'],
      ['49', '`0100 1001`', '`110001`'],
    ]),
  ),
  Term(
    'alu',
    'ALU',
    forms: ['ALU'],
    short: 'היחידה שמחשבת במעבד. היא מקבלת שני מספרים ומספר פעולה, ומרבב בוחר את התוצאה.',
    lesson: 29,
    example: Grid([
      ['op', 'מ-1100 ומ-1010', 'פעולה'],
      ['0', '0110', 'חיבור'],
      ['1', '0110', 'xor'],
      ['2', '1000', 'and'],
      ['3', '1110', 'or'],
    ]),
  ),
  Term(
    'sequential',
    'מעגל סדרתי',
    forms: ['מעגל סדרתי'],
    short: 'מעגל עם זיכרון. היציאה תלויה גם במה ששמור בו, ולא רק בכניסות של אותו רגע.',
    lesson: 30,
    example: Grid(
      [
        ['', 'צירופי', 'סדרתי'],
        ['זיכרון', 'אין', 'יש'],
        ['שעון', 'אין', 'יש'],
        ['למשל', 'מחבר, מרבב', 'מונה'],
      ],
      flex: [2, 3, 3],
    ),
  ),
  Term(
    'latch',
    'latch',
    forms: ['latch', 'latches'],
    short: 'זיכרון של ביט אחד ששקוף כל עוד השעון 1, ושומר כשהוא 0. flip-flop בנוי משניים כאלה.',
    lesson: 30,
    example: Shot('l09_latch', 'הרצאה 9, שקף 10'),
  ),
  Term(
    'init',
    'init',
    forms: ['init'],
    short:
        'הקו שמכניס את המעגל למצב הראשון. מחברים אותו ל-set של מי שמתחיל ב-1, ול-reset של כל השאר.',
    lesson: 30,
    example: Code.verilog(
      "//   q  qn d   set   reset clk\n"
      "dffi a(q1,, d1, 1'b0, init, clk);\n"
      "dffi b(q0,, d0, init, 1'b0, clk);",
    ),
    full: [P('כאן אחרי ה-init יש ב-q1 אפס וב-q0 אחד.')],
  ),
  Term(
    'moore',
    'מכונת Moore',
    forms: ['Moore'],
    short: 'מכונת מצבים שהיציאה שלה תלויה רק במצב. לכן כותבים את היציאה בתוך העיגול.',
    lesson: 31,
    example: Machine(
      [('A', '0'), ('B', '1')],
      [Move(0, 0, '0'), Move(0, 1, '1'), Move(1, 1, '0'), Move(1, 0, '1')],
      input: 'x',
      at: [(0, 0), (4.4, 0)],
    ),
    full: [
      P('B/1 הוא מצב B, ובו יוצא 1. במכונת Mealy היציאה תלויה גם בכניסה, ולכן היא כתובה על החץ.'),
    ],
  ),
  Term(
    'statetable',
    'טבלת מצבים',
    forms: ['טבלת מצבים', 'טבלת המצבים'],
    short: 'הדיאגרמה בשורות: לכל מצב, לאן עוברים בעליית השעון הבאה ומה יוצא עכשיו.',
    lesson: 31,
    example: Grid([
      ['מצב', 'x=0', 'x=1', 'יציאה'],
      ['A', 'A', 'B', '0'],
      ['B', 'B', 'A', '1'],
    ], ltr: true),
  ),
  Term(
    'mod',
    'שארית',
    forms: ['שארית', 'השארית', 'שאריות', 'השאריות'],
    short: r'מה שנשאר אחרי חלוקה. השארית של 23 בחלוקה ב-3 היא 2, וכותבים $23\bmod 3=2$.',
    lesson: 35,
    example: Grid([
      ['N', r'$N\bmod 3$', r'$N\bmod 4$'],
      ['4', '1', '0'],
      ['5', '2', '1'],
      ['6', '0', '2'],
      ['7', '1', '3'],
    ], ltr: true),
    full: [P('בחלוקה ב-3 השארית היא תמיד 0, 1 או 2.')],
  ),
  Term(
    'register',
    'אוגר',
    forms: ['אוגר', 'אוגרים'],
    short: 'משתנה בחומרה. הערך מתחלף בעליית השעון, ורק אם קו כמו load אומר לו.',
    lesson: 38,
    example: Grid([
      ['load', 'in', 'out אחרי העלייה'],
      ['1', '6', '6'],
      ['0', '3', '6'],
      ['1', '2', '2'],
    ]),
    full: [P('גם 32 המקומות שהמעבד מחשב בהם, x0 עד x31, הם אוגרים.')],
  ),
  Term(
    'shiftreg',
    'אוגר הזזה',
    forms: ['אוגר הזזה', 'אוגרי הזזה'],
    short: 'אוגר שכל הביטים שלו זזים מקום אחד. ביט אחד נופל, ובקצה השני נכנס shiftIn.',
    lesson: 41,
    example: Grid([
      ['', 'לפני', 'אחרי, shiftIn=0'],
      ['left', '`0110`', '`1100`'],
      ['right', '`0110`', '`0011`'],
    ], ltr: true),
    full: [P('עם shiftIn=0 שמאלה זה כפול 2, וימינה זה חלקי 2.')],
  ),
  Term(
    'datapath',
    'מסלול נתונים',
    forms: ['מסלול נתונים', 'מסלול הנתונים', 'data path', 'DATAPATH'],
    short: 'החלק של המעגל שיודע לעשות את הפעולות: אוגרים, מחברים ומשווים. הבקרה אומרת לו מתי.',
    lesson: 43,
    example: Grid(
      [
        ['הפעולה', 'מה יש במסלול'],
        [r'$i\leftarrow i+1$', 'אוגר עם up'],
        [r'$sum\leftarrow sum+i$', 'מחבר ואוגר עם load'],
        [r'$i\le n$', 'משווה'],
      ],
      flex: [4, 5],
    ),
  ),
  Term(
    'mealy',
    'מכונת Mealy',
    forms: ['Mealy'],
    short: 'מכונת מצבים שהיציאה שלה תלויה במצב וגם בכניסה. לכן כותבים את היציאה על החץ.',
    lesson: 44,
    example: Grid([
      ['מצב', 'x', 'הבא', 'יוצא'],
      ['loop', '1', 'loop', '1'],
      ['loop', '0', 'done', '0'],
    ], ltr: true),
    full: [P('באותו מצב, loop, יוצא פעם 1 ופעם 0, לפי x. ב-Moore זה לא אפשרי.')],
  ),
  Term(
    'timing',
    'אותות זמן',
    forms: ['אות זמן', 'אותות זמן', 'אותות הזמן'],
    short: 'חוטים T0, T1, T2 שאומרים באיזה שלב נמצאים. בכל מחזור דולק בדיוק אחד מהם.',
    lesson: 45,
    example: Waves([Wave('T0', '10001'), Wave('T1', '01000'), Wave('T2', '00110')]),
    full: [P('מקבלים אותם מ-one-hot, או מאוגר שסופר ואחריו מפענח.')],
  ),
  Term(
    'rtl',
    'RTL',
    forms: ['RTL'],
    short: 'כתיב קצר למה שקורה לאוגרים: תנאי, נקודתיים, ופעולה שקורית בעליית השעון.',
    lesson: 46,
    tex: r'R:\ A\leftarrow B,\ B\leftarrow A',
    example: Grid([
      ['', 'A', 'B'],
      ['לפני', '3', '8'],
      ['אחרי, R=1', '8', '3'],
    ]),
    full: [P('ראשי תיבות של Register Transfer Level. צד ימין הוא תמיד הערך שלפני העלייה.')],
  ),
  Term(
    'bank',
    'בנק האוגרים',
    forms: ['בנק האוגרים', 'בנק אוגרים'],
    short: 'כל האוגרים של המעבד יחד. שני מרבבים בוחרים ממי לקרוא, ומפענח בוחר למי לכתוב.',
    lesson: 83,
    example: Grid([
      ['מעבד', 'אוגרים', 'ביטים'],
      ['RV64', '32', '64'],
      ['x86-64', '16', '64'],
    ]),
    full: [P('האוגר x0 הוא לא אוגר אמיתי, אלא חוטים שמחוברים ל-0.')],
  ),
  Term(
    'ir',
    'IR',
    forms: ['IR'],
    short: 'Instruction Register: אוגר פנימי שמחזיק את הפקודה עצמה בזמן שהיא מתבצעת.',
    lesson: 84,
    example: Grid([
      ['ביטים', 'לאן הם הולכים ב-add'],
      ['`IR[19:15]`', 'בוחרים את rs1'],
      ['`IR[24:20]`', 'בוחרים את rs2'],
      ['`IR[11:7]`', 'בוחרים את rd'],
    ]),
  ),
  Term(
    'pc',
    'PC',
    forms: ['PC'],
    short: 'Program Counter: אוגר שמחזיק את הכתובת של הפקודה שמתבצעת עכשיו.',
    lesson: 86,
    example: Grid([
      ['הפקודה', 'ה-PC הבא'],
      ['`add`', r'$PC+4$'],
      ['`beq`, והתנאי מתקיים', r'$PC+imm$'],
      ['`jalr`', r'$x[rs1]+imm$'],
    ]),
  ),
  Term(
    'seek',
    'seek',
    forms: ['seek'],
    short: 'ההזזה של ראש הקריאה בדיסק אל המסלול הנכון, והזמן שהיא לוקחת.',
    lesson: 87,
    example: Grid([
      ['חלק בקריאה', 'זמן'],
      ['seek', '4ms'],
      ['חצי סיבוב', '2ms'],
      ['העברה', '0.005ms'],
      ['בקר', '0.2ms'],
    ]),
  ),
  Term(
    'virtual',
    'זיכרון וירטואלי',
    forms: ['זיכרון וירטואלי', 'זיכרון הווירטואלי'],
    short:
        'לכל תוכנית כתובות משלה, והמעבד מתרגם אותן למקום האמיתי. הזיכרון הראשי משמש מטמון לדיסק.',
    lesson: 88,
    example: Grid([
      ['כתובת', 'דף', 'מקום בדף'],
      ['של התוכנית', '3', '`A10`'],
      ['בזיכרון', '7', '`A10`'],
    ]),
  ),
  Term(
    'pagetable',
    'טבלת דפים',
    forms: ['טבלת דפים', 'טבלת הדפים'],
    short: 'טבלה בזיכרון הראשי, אחת לכל תוכנית. מספר הדף הווירטואלי הוא מספר השורה, ובשורה כתוב הדף הפיזי.',
    lesson: 88,
    example: Grid([
      ['דף וירטואלי', 'valid', 'דף פיזי'],
      ['0', '1', '5'],
      ['1', '1', '2'],
      ['2', '0', 'בדיסק'],
    ]),
  ),
  Term(
    'fault',
    'page fault',
    forms: ['page fault'],
    short: 'התוכנית ניגשה לדף שלא נמצא בזיכרון הראשי. מערכת ההפעלה מביאה אותו מהדיסק.',
    lesson: 88,
    example: Grid([
      ['valid בטבלה', 'מה קורה'],
      ['1', 'מתרגמים וממשיכים'],
      ['0', 'page fault, מיליוני מחזורים'],
    ]),
  ),
  Term(
    'tlb',
    'TLB',
    forms: ['TLB'],
    short: 'מטמון קטן במעבד ששומר שורות אחרונות מטבלת הדפים, כדי לא לקרוא אותה מהזיכרון בכל גישה.',
    lesson: 88,
    example: CacheRun.full([3, 1, 3, 7], blocks: 4, bytes: 1),
    full: [P('כל מספר כאן הוא דף. דף שכבר תורגם לאחרונה הוא פגיעה.')],
  ),
  Term(
    'parity',
    'ביט זוגיות',
    forms: ['ביט זוגיות', 'ביטי זוגיות'],
    short: 'ביט שמוסיפים למילה כדי שמספר האחדות בה יהיה זוגי. ביט אחד שהתהפך מתגלה, אבל לא יודעים איזה.',
    lesson: 89,
    example: Grid([
      ['הנתונים', 'ביט הזוגיות'],
      ['`1011001`', '0'],
      ['`1011000`', '1'],
    ]),
  ),
  Term(
    'hamming',
    'קוד האמינג',
    forms: ['קוד האמינג'],
    short: 'ביטי בדיקה במקומות 1, 2, 4, 8 וכן הלאה. התוצאות שלהם יחד הן המקום של הביט שהתהפך.',
    lesson: 89,
    example: Grid([
      ['ביט', 'המקומות שלו'],
      ['p1', '`1 3 5 7 9 11`'],
      ['p2', '`2 3 6 7 10 11`'],
      ['p4', '`4 5 6 7 12`'],
      ['p8', '`8 9 10 11 12`'],
    ]),
  ),
  Term(
    'coherence',
    'עקביות',
    forms: ['עקביות'],
    short:
        'כשלכל ליבה מטמון משלה: קריאה מחזירה תמיד את הערך האחרון שנכתב, גם אם ליבה אחרת כתבה אותו.',
    lesson: 90,
    example: Grid(
      [
        ['מה קרה', 'A', 'B', 'זיכרון'],
        ['שתיהן קראו', '0', '0', '0'],
        ['A כתבה 1', '1', '0', '1'],
      ],
      flex: [4, 2, 2, 3],
    ),
    full: [P('זה מצב בלי עקביות: B ממשיכה לראות 0. עם snooping הכתיבה של A מבטלת את העותק של B.')],
  ),
];

String _muxSays(Map<String, bool> v) => v['Sel']! ? 'Sel=1, ולכן יוצא b.' : 'Sel=0, ולכן יוצא a.';

String _signedSay(String b) => 'הערך הוא \$${signed(b)}\$.';

String _overflowSays(Sum s) {
  final want = signed(s.x) + signed(s.y), got = signed(s.sum);
  return want == got
      ? 'עם סימן יוצא \$$got\$, וזה נכון.'
      : 'עם סימן צריך לצאת \$$want\$, אבל יוצא \$$got\$. זו גלישה.';
}

Term termById(String id) => terms.firstWhere((t) => t.id == id);

final _formToTerm = {
  for (final t in terms)
    for (final f in t.forms) f: t,
};

/// Any term in running Hebrew, with up to three prefix letters before it, as
/// few as it can: a ה that belongs to the term stays in it.
/// Longest form first, so "תגובת הלם" wins over "הלם".
final termPattern = RegExp(
  '(?<![א-תA-Za-z0-9_])([ובלכמשה]{0,3}?)(${(_formToTerm.keys.toList()..sort((a, b) => b.length - a.length)).map(RegExp.escape).join('|')})(?![א-תA-Za-z0-9_])',
);

Term termOf(RegExpMatch m) => _formToTerm[m[2]]!;

Set<Term> termsIn(String text) => {for (final m in termPattern.allMatches(text)) termOf(m)};
