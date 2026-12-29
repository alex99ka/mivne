import '../model.dart';

const ch08 = Chapter('ח', 'מסלול נתונים ובקרה', [
  Lesson(
    42,
    'מתוכנית למעגל',
    Weight.useful,
    'הרצאה 12',
    goal: 'להבין איך לולאה הופכת לחומרה: מה מחשבים, ומי מחליט מתי.',
    cover: Regs(['i', 'sum'], [0, 0], _add4),
    cards: [
      LessonCard('בלי שעון: מחבר לכל מספר', [
        P('רוצים את הסכום של 0 עד n. הדרך הישירה היא שרשרת מחברים, כאן עד 5:'),
        Shot('l12_chain', 'הרצאה 12, שקף 4'),
        Code.verilog('''
module sum #(parameter W=5, N=5)(
    output [W-1:0] out);
  wire [W-1:0] s[N+1];
  assign s[0] = 0;
  for (genvar i=1; i<=N; i++)
    binaryAdder #(W) a(,,s[i],s[i-1],
      W'(i),1'b0);
  assign out = s[N];
endmodule'''),
        P(
          'זה כנראה הכי מהיר, אבל ל-1000 צריך 1000 מחברים. '
          'והמספר N נקבע כשבונים את המעגל, ולכן אי אפשר לשנות אותו אחר כך.',
        ),
      ], mark: Mark.notebook),
      LessonCard('עם שעון: מחבר אחד', [
        P('תוכנית עושה את זה עם פעולה אחת שחוזרת:'),
        Code.c('sum = 0;\nfor (i = 0; i <= n; i++)\n  sum = sum + i;'),
        P(
          'בחומרה: i ו-sum הם אוגרים, ומחבר אחד עובד בכל מחזור. '
          'כאן n=4. לוחצים על השעון עד שהערכים מפסיקים להשתנות:',
        ),
        Regs(['i', 'sum'], [0, 0], _add4, say: _add4Says),
      ], mark: Mark.example),
      LessonCard('הכול באותה עלייה', [
        P(
          'בכל מחזור קורים שני דברים **יחד**: ל-sum נכנס sum+i, ול-i נכנס i+1. '
          'שניהם מחושבים מהערכים הישנים.',
        ),
        P('למשל כש-i הוא 3 ו-sum הוא 3, אחרי העלייה i הוא 4 ו-sum הוא 6, לא 7.'),
        P(
          'בתוכנית הסדר בין שתי השורות חשוב. כאן אין סדר, כי אף אחד מהאוגרים לא רואה את הערך החדש '
          'של השני.',
        ),
      ], mark: Mark.tip),
      LessonCard('מצבים במקום שורות', [
        P('את הסדר נותנת מכונת מצבים. בכל עיגול כתוב מה קורה בו, ועל החץ מתי עוברים:'),
        Shot('l12_states', 'הרצאה 12, שקף 12'),
        P('קודם מאפסים. אחר כך חוזרים על הלולאה כל עוד התנאי מתקיים. בסוף נשארים במקום.'),
      ], mark: Mark.notebook),
      LessonCard('מה ומתי', [
        P(
          'מחלקים את המעגל לשניים. **מסלול הנתונים** (data path) יודע לעשות את הפעולות. '
          '**הבקרה** (control) מחליטה מתי כל אחת קורית.',
        ),
        P('קודם רושמים את כל הפעולות, ולכל אחת מה היא דורשת:'),
        Grid(
          [
            ['הפעולה', 'מה צריך'],
            [r'$i\leftarrow 0$', 'אוגר i שמתאפס'],
            [r'$sum\leftarrow 0$', 'אוגר sum שמתאפס'],
            [r'$i\leftarrow i+1$', 'קו up ב-i'],
            [r'$sum\leftarrow sum+i$', 'מחבר, ו-load ב-sum'],
            [r'$i\le n$', 'משווה'],
          ],
          flex: [4, 5],
        ),
        P('הרשימה הזאת היא מסלול הנתונים. החצים של הדיאגרמה הם הבקרה.'),
      ], mark: Mark.definition),
    ],
    questions: [
      Question(
        'pr-adders',
        'שרשרת מחברים מחשבת את הסכום של 0 עד 100. כמה מחברים יש בה?',
        options: ['100', '1', '101', '50'],
        answer: 0,
        why: 'מחבר אחד לכל מספר מ-1 עד 100. ה-0 הוא רק נקודת ההתחלה.',
        traps: {1: 'כך בגרסה עם השעון.', 2: 'את 0 לא צריך לחבר.'},
      ),
      Question(
        'pr-old',
        'במחזור אחד קורות שתי הפעולות האלה, כש-i=3 ו-sum=3. מה יש באוגרים אחרי העלייה?',
        given: [M(r'i\leftarrow i+1,\quad sum\leftarrow sum+i')],
        options: ['`i=4, sum=6`', '`i=4, sum=7`', '`i=3, sum=6`', '`i=4, sum=3`'],
        answer: 0,
        why: 'שתי הפעולות קוראות את הערכים הישנים, ולכן מתווסף 3.',
        traps: {1: 'כך אם i היה מתעדכן קודם, כמו בתוכנית.'},
      ),
      Question(
        'pr-cycles',
        'במעגל עם מחבר אחד, n=1000. בכמה עליות שעון מתבצע חיבור?',
        options: ['1001', '1000', '1', '500500'],
        answer: 0,
        why: 'i עובר על כל המספרים מ-0 עד 1000, וגם ה-0 מתווסף.',
        traps: {1: 'שוכחים את המחזור של i=0.', 3: 'זה הסכום עצמו.'},
      ),
      Question(
        'pr-when',
        'מה מהדברים האלה הוא תפקיד של הבקרה?',
        options: [
          'להחליט אם לחזור על הלולאה או לעצור',
          'לחשב את sum+i',
          'לשמור את הערך של i',
          'להשוות בין i ל-n',
        ],
        answer: 0,
        why: 'הבקרה קובעת מתי. החישוב, השמירה וההשוואה עצמה הם במסלול הנתונים.',
        traps: {3: 'המשווה במסלול הנתונים. הבקרה רק מקבלת ממנו את התשובה.'},
      ),
      Question(
        'pr-bits',
        'כמה ביטים צריך האוגר sum, כדי להחזיק את הסכום של 0 עד 1000?',
        options: ['19', '10', '20', '16'],
        answer: 0,
        why: r'הסכום הוא $\frac{1000\cdot 1001}{2}=500500$, ומתקיים $2^{18}\le 500500<2^{19}$.',
        traps: {1: '10 ביטים מספיקים ל-n עצמו, לא לסכום.'},
      ),
      Question(
        'pr-flex',
        'n מגיע כקלט בזמן שהמעגל עובד. למה שרשרת המחברים לא מתאימה?',
        options: [
          'מספר המחברים נקבע כשבונים את המעגל',
          'היא איטית יותר מהגרסה עם השעון',
          'אין בה flip-flops, ולכן היא לא יודעת לחבר',
          'היא מחשבת סכום שגוי כש-n קטן',
        ],
        answer: 0,
        why: 'N הוא פרמטר, והלולאה של genvar נפרשת לחומרה פעם אחת.',
        traps: {1: 'היא דווקא מהירה יותר.'},
      ),
    ],
    summary: 'לולאה הופכת לאוגרים ולמחבר אחד שעובד בכל מחזור. מסלול הנתונים הוא מה עושים, והבקרה היא מתי.',
  ),
  Lesson(
    43,
    'מסלול נתונים',
    Weight.must,
    'הרצאה 12, תרגול 7',
    goal: 'לבנות מסלול נתונים מרשימת פעולות, ולדעת איזה קו מדליקים לכל פעולה.',
    cover: Regs(
      ['i', 'sum'],
      [2, 1],
      _dp,
      lines: ['iClear', 'iInc', 'sumClear', 'sumAdd'],
      on: {'iInc', 'sumAdd'},
    ),
    cards: [
      LessonCard('החלקים', [
        P('הסכום של 0 עד n צריך שני אוגרים, מחבר (BA) ומשווה (CO):'),
        Shot('l12_dp', 'הרצאה 12, שקף 15'),
        P(
          'היציאה של i ושל sum נכנסת למחבר, והתוצאה חוזרת ל-in של sum. '
          'רוב הכניסות של register הן 0 קבוע, ונשארים ארבעה קווים.',
        ),
        P(
          r'**טעות בציור:** במשווה n מחובר ל-a ו-i ל-b, וכך iLEn היה אומר $n\le i$. '
          'צריך הפוך, i ראשון ו-n שני, וכך זה גם בקוד שבשקף 18.',
        ),
      ], mark: Mark.fix),
      LessonCard('קו לכל פעולה', [
        Grid(
          [
            ['הפעולה', 'הקו שדולק'],
            [r'$i\leftarrow 0$', 'iClear'],
            [r'$i\leftarrow i+1$', 'iInc'],
            [r'$sum\leftarrow 0$', 'sumClear'],
            [r'$sum\leftarrow sum+i$', 'sumAdd'],
          ],
          flex: [4, 3],
        ),
        P(
          'כל הקווים האלה **נכנסים** למסלול הנתונים. קו אחד יוצא ממנו אל הבקרה: iLEn, שהוא 1 כל עוד '
          r'$i\le n$.',
        ),
      ], mark: Mark.definition),
      LessonCard('להפעיל ביד', [
        P('כאן n=4, ואתם הבקרה. קודם מאפסים את שניהם, ואז מדליקים את הקווים של הלולאה:'),
        Regs(
          ['i', 'sum'],
          [9, 6],
          _dp,
          lines: ['iClear', 'iInc', 'sumClear', 'sumAdd'],
          say: _dpSays,
        ),
        P('בסוף אמור להיות ב-sum הערך 10. אם יצא 15, חיברתם פעם אחת יותר מדי.'),
      ], mark: Mark.example),
      LessonCard('הקוד', [
        Code.verilog('''
module sumDP #(parameter W=1)(
    output [W-1:0] out, output iLEn,
    input iClear, input iInc,
    input sumClear, input sumAdd,
    input [W-1:0] n, input clk);
  wire [W-1:0] sumOut, sumPi, iOut;
  register #(W) sum(sumOut,sumPi,1'b0,
    1'b0,1'b0,1'b0,1'b0,
    sumAdd,sumClear,clk);
  assign out = sumOut;
  register #(W) i(iOut,W'(0),1'b0,
    1'b0,1'b0,1'b0,iInc,
    iClear,1'b0,clk);
  binaryAdder #(W) ba(,,sumPi,
    sumOut,iOut,1'b0);
  comparator #(W) com(lt,eq,,iOut,n);
  orGate o(iLEn,eq,lt);
endmodule'''),
        P('שימו לב ש-sum מתאפס דרך reset, ו-i דרך load של 0. שתי הדרכים נכונות.'),
      ], mark: Mark.notebook),
      LessonCard('התרגול: n פעמים k', [
        P('כפל בחיבור חוזר. מחשבים n פעמים k עם אותו מסלול, ומשנים שתי שורות:'),
        Code.verilog('''
register #(W) i(iOut,W'(1),1'b0,
  1'b0,1'b0,1'b0,iInc,
  iClear,1'b0,clk);
binaryAdder #(W) ba(,,sumPi,
  sumOut,k,1'b0);'''),
        P(
          'למחבר נכנס k במקום i, כי מוסיפים אותו מספר בכל פעם. i רק סופר כמה פעמים, ולכן הוא מתחיל מ-1: '
          'מ-1 עד n יש בדיוק n חזרות.',
        ),
        P('הבקרה לא משתנה בכלל. זה הרווח מהחלוקה לשני חלקים.'),
      ], mark: Mark.recitation),
      LessonCard('איך בונים מסלול נתונים', [
        P('**1. אוגר לכל משתנה.** מה חייבים לזכור ממחזור למחזור.'),
        P('**2. לכל פעולה, קו.** איפוס, הוספת 1 והזזה כבר נמצאים בתוך register.'),
        P(
          '**3. חישוב אחר עובר דרך load.** בונים מחבר או רכיב אחר, ומחברים אותו ל-in. '
          'אם יש שני ערכים אפשריים, מוסיפים מרבב.',
        ),
        P('**4. לכל תנאי, משווה.** התשובה שלו יוצאת אל הבקרה.'),
      ], mark: Mark.tip),
    ],
    questions: [
      Question(
        'dp-lines',
        'אילו קווים צריכים לדלוק במחזור רגיל של הלולאה?',
        options: ['iInc ו-sumAdd', 'iClear ו-sumClear', 'רק sumAdd', 'כל הארבעה'],
        answer: 0,
        why: 'בכל סיבוב מוסיפים את i לסכום, ומקדמים את i.',
        traps: {1: 'אלה הקווים של ההתחלה.', 2: 'אז i לא יתקדם, והלולאה לא תיגמר.'},
      ),
      Question(
        'dp-hold',
        'i=2 ו-sum=1, ורק sumAdd דולק. מה יש ב-sum אחרי שלוש עליות שעון?',
        options: ['7', '10', '3', '6'],
        answer: 0,
        why: 'i נשאר 2, ולכן מתווסף 2 שלוש פעמים.',
        traps: {1: 'כך אם גם iInc היה דולק.', 2: 'זו עלייה אחת בלבד.'},
      ),
      Question(
        'dp-cmp',
        'במשווה החליפו את סדר הכניסות. מתי iLEn דולק עכשיו?',
        given: [Code.verilog('comparator #(W) com(lt,eq,,n,iOut);\norGate o(iLEn,eq,lt);')],
        options: [r'$n\le i$', r'$i\le n$', r'$i<n$', r'$n<i$'],
        answer: 0,
        why: 'lt אומר שהכניסה הראשונה קטנה מהשנייה. הראשונה היא n.',
        traps: {1: 'כך בקוד הנכון.', 3: 'eq נכנס גם הוא ל-or.'},
      ),
      Question(
        'dp-start',
        "במעגל שמחשב n פעמים k השאירו `W'(0)` בהתחלה של i, במקום `W'(1)`. מה ייצא עבור n=4 ו-k=5?",
        options: ['25', '20', '15', '5'],
        answer: 0,
        why: 'i עובר על 0, 1, 2, 3, 4. אלה חמישה חיבורים של 5.',
        traps: {1: 'כך כשמתחילים מ-1.'},
      ),
      Question(
        'dp-fact',
        'רוצים לחשב את המכפלה של 1 עד n באותו מבנה. מה צריך לשנות?',
        options: [
          'כופל במקום מחבר, ו-i ו-sum מתחילים מ-1',
          'רק כופל במקום מחבר',
          'רק ש-i ו-sum יתחילו מ-1',
          'כופל במקום מחבר, ורק i מתחיל מ-1',
        ],
        answer: 0,
        why: 'מכפלה שמתחילה מ-0 נשארת 0, וגם כפל ב-i=0 מאפס אותה.',
        traps: {3: 'sum=0 כפול כל מספר נשאר 0.'},
      ),
      Question(
        'dp-clear',
        'בקוד, iClear מחובר ל-load של i ולא ל-reset. למה הוא מאפס בכל זאת?',
        options: [
          'כי הכניסה in של i היא 0',
          'כי load מאפס את האוגר לפני שהוא טוען',
          'כי iInc כבוי באותו זמן',
          'הוא לא מאפס, וזו טעות בקוד',
        ],
        answer: 0,
        why: 'load טוען את מה שיש ב-in, וכאן מחובר שם 0 קבוע.',
        traps: {3: 'אפשר לאפס דרך load או דרך reset.'},
      ),
    ],
    summary: 'מסלול הנתונים הוא אוגרים, מחבר ומשווה. לכל פעולה יש קו שנכנס אליו, ולכל תנאי קו שיוצא ממנו.',
  ),
  Lesson(
    44,
    'הבקרה',
    Weight.useful,
    'הרצאה 12, תרגול 7',
    goal: 'לבנות מכונת מצבים שמפעילה את מסלול הנתונים בזמן הנכון.',
    cover: Regs(['T', 'i', 'sum'], [0, 9, 6], _sum4),
    cards: [
      LessonCard('מכונת Mealy', [
        P(
          'במכונת **Mealy** היציאה תלויה במצב **וגם בכניסה**. לכן היא כתובה על החץ, אחרי התנאי. '
          'ארבע הספרות הן iClear, iInc, sumClear, sumAdd:',
        ),
        Shot('l12_mealy', 'הרצאה 12, שקף 19'),
        P(
          r'ב-init מאפסים, `1010`. ב-loop מוסיפים, `0101`, אבל רק אם $i\le n$. '
          'ב-done לא דולק כלום, והתוצאה נשארת.',
        ),
      ], mark: Mark.definition),
      LessonCard('כל המעגל יחד', [
        P('T הוא מספר המצב: 0 הוא init, 1 הוא loop, 2 הוא done. באוגרים נשארו ערכים ישנים, ו-n=4:'),
        Regs(['T', 'i', 'sum'], [0, 9, 6], _sum4, say: _sum4Says),
        P(
          'במחזור האחרון של loop, כש-i הוא 5, לא דולק כלום. אילו sumAdd היה דולק בכל loop, '
          'היה מתווסף גם 5, והתוצאה הייתה 15.',
        ),
      ], mark: Mark.example),
      LessonCard('טבלה ומשוואות', [
        P(r'one-hot, עם flip-flop לכל מצב. x הוא iLEn, כלומר $i\le n$:'),
        Grid(
          [
            ['T2 T1 T0', 'x', 'הבא', 'יוצא'],
            ['`001`', '-', '`010`', '`1010`'],
            ['`010`', '0', '`100`', '`0000`'],
            ['`010`', '1', '`010`', '`0101`'],
            ['`100`', '-', '`100`', '`0000`'],
          ],
          ltr: true,
          flex: [4, 2, 3, 3],
        ),
        M(r'D_0=0'),
        M(r'D_1=T_0+T_1\cdot x'),
        M(r'D_2=T_2+T_1\cdot\overline{x}'),
        P(r'iClear ו-sumClear הם $T_0$. iInc ו-sumAdd הם $T_1\cdot x$.'),
        P('בשקף 21 כתוב שם iLTn. צריך iLEn, כמו בטבלה ובקוד: הלולאה רצה גם כש-i שווה ל-n.'),
      ], mark: Mark.fix),
      LessonCard('המעגל', [
        Shot('l12_ctl', 'הרצאה 12, שקף 22'),
        P(
          r'שני שערי and מחשבים את $T_1\cdot x$ ואת $T_1\cdot\overline{x}$, ושני שערי or בונים את D1 ואת D2. '
          'היציאות יוצאות מאותם חוטים, בלי שערים נוספים.',
        ),
        P('reset מחובר ל-set של T0 ול-reset של השניים האחרים, ולכן מתחילים ב-init.'),
      ], mark: Mark.notebook),
      LessonCard('הקוד של הבקרה', [
        Code.verilog('''
module sumCTL(
    output iClear, output iInc,
    output sumClear, output sumAdd,
    input iLEn,
    input reset, input clk);
  wire t0, t1, t2, d0, d1, d2;
  dffi f0(t0,,d0,reset,1'b0,clk);
  dffi f1(t1,,d1,1'b0,reset,clk);
  dffi f2(t2,,d2,1'b0,reset,clk);
  assign d0 = 0;
  wire iLEnn, t1LE, t1LEn;
  notGate c1(iLEnn,iLEn);
  andGate c2(t1LE,t1,iLEn);
  andGate c3(t1LEn,t1,iLEnn);
  orGate c4(d1,t0,t1LE);
  orGate c5(d2,t2,t1LEn);
  assign iClear = t0;
  assign sumClear = t0;
  assign iInc = t1LE;
  assign sumAdd = t1LE;
endmodule'''),
      ], mark: Mark.notebook),
      LessonCard('לחבר את שני החלקים', [
        Shot('l12_join', 'הרצאה 12, שקף 26'),
        Code.verilog('''
sumCTL ctl(iClear,iInc,sumClear,
  sumAdd,iLEn,reset,clk);
sumDP #(W) dp(out,iLEn,iClear,iInc,
  sumClear,sumAdd,n,clk);'''),
        P(
          'זה מעגל סגור: הבקרה שולחת קווים, ומסלול הנתונים עונה ב-iLEn. '
          'reset נכנס רק לבקרה. האוגרים מתאפסים כי הבקרה עוברת ב-init.',
        ),
      ], mark: Mark.notebook),
    ],
    questions: [
      Question(
        'ct-lines',
        r'הבקרה במצב loop, ו-$i>n$. אילו קווים דולקים?',
        options: ['אף אחד', 'iInc ו-sumAdd', 'iClear ו-sumClear', 'רק iInc'],
        answer: 0,
        why: 'על החץ מ-loop ל-done כתוב `0000`.',
        traps: {1: r'אלה דולקים רק כש-$i\le n$.'},
      ),
      Question(
        'ct-d1',
        'x הוא iLEn. מהי משוואת הכניסה של T1?',
        options: [
          r'$T_0+T_1\cdot x$',
          r'$T_1\cdot x$',
          r'$T_0+T_1\cdot\overline{x}$',
          r'$T_0\cdot x+T_1$',
        ],
        answer: 0,
        why: 'נכנסים ל-loop מ-init תמיד, ומ-loop עצמו כל עוד התנאי מתקיים.',
        traps: {1: 'אז לא נכנסים ל-loop אף פעם.', 2: 'זה התנאי ליציאה מהלולאה.'},
      ),
      Question(
        'ct-edges',
        'n=4, והבקרה במצב init. אחרי כמה עליות שעון היא תהיה ב-done?',
        options: ['7', '5', '6', '4'],
        answer: 0,
        why: 'אחת מ-init ל-loop, חמש כש-i הוא 0 עד 4, ועוד אחת כשרואים ש-i הוא 5.',
        traps: {1: 'אלה רק החיבורים.', 2: 'שוכחים את המעבר האחרון.'},
      ),
      Question(
        'ct-always',
        'בקוד כתבו `assign iInc = t1;` ו-`assign sumAdd = t1;`. מה ייצא עבור n=4?',
        options: ['15', '10', '14', '20'],
        answer: 0,
        why: 'גם במחזור האחרון, כש-i הוא 5, מתבצע חיבור: 10 ועוד 5.',
        traps: {1: 'כך בקוד הנכון.'},
      ),
      Question(
        'ct-set',
        'לאיזה flip-flop מחברים את reset של המעגל לכניסת ה-set?',
        options: ['T0', 'T1', 'T2', 'לכל השלושה'],
        answer: 0,
        why: 'ב-one-hot בדיוק אחד דולק, ובהתחלה זה המצב הראשון.',
        traps: {3: 'אז ידלקו שלושה מצבים יחד.'},
      ),
      Question(
        'ct-mealy',
        'למה זו מכונת Mealy ולא Moore?',
        options: [
          'כי sumAdd תלוי גם ב-iLEn, לא רק במצב',
          'כי המצב הבא תלוי ב-iLEn',
          'כי המצבים בקידוד one-hot',
          'כי יש יותר מיציאה אחת',
        ],
        answer: 0,
        why: 'ההבדל הוא רק ביציאות. ב-Mealy הן תלויות גם בכניסה.',
        traps: {1: 'גם ב-Moore המצב הבא תלוי בכניסה.'},
      ),
    ],
    summary: 'הבקרה היא מכונת מצבים: init מאפס, loop מוסיף כל עוד התנאי מתקיים, done עוצר. ב-Mealy היציאה תלויה גם בכניסה.',
    formulas: [r'D_1=T_0+T_1\cdot x', r'D_2=T_2+T_1\cdot\overline{x}'],
  ),
  Lesson(
    45,
    'אותות זמן',
    Weight.useful,
    'הרצאה 12, תרגול 7',
    goal: 'לקרוא מעגל שבו הבקרה שולחת רק את מספר השלב.',
    cover: Machine(_steps3, _steps3Moves, input: 'x', at: _steps3At, play: false),
    cards: [
      LessonCard('שולחים רק את השלב', [
        P(
          'זו שיטה 2. במקום לחשב ארבעה קווים, הבקרה מוציאה רק את T0, T1, T2. אלה **אותות זמן**: '
          'בכל מחזור דולק בדיוק אחד מהם, והוא אומר באיזה שלב אנחנו.',
        ),
        P(r'היציאה היא המצב עצמו, ולכן זו מכונת Moore. x הוא $i\le n$:'),
        Machine(_steps3, _steps3Moves, input: 'x', at: _steps3At),
        P('בקוד של הבקרה לא נשארו משוואות יציאה. המשוואות של D1 ו-D2 לא השתנו.'),
      ], mark: Mark.definition),
      LessonCard('מסלול הנתונים מפענח', [
        P('מה שהבקרה הפסיקה לחשב עובר לכאן: שער and אחד.'),
        Shot('l12_dp2', 'הרצאה 12, שקף 33'),
        Code.verilog('''
wire tmp;
andGate incAdd(tmp,t1,iLEn);
register #(W) sum(sumOut,sumPi,1'b0,
  1'b0,1'b0,1'b0,1'b0,
  tmp,t0,clk);
register #(W) i(iOut,W'(0),1'b0,
  1'b0,1'b0,1'b0,tmp,
  t0,1'b0,clk);'''),
        P(
          't0 מאפס את שניהם, ו-tmp גם מוסיף לסכום וגם מקדם את i. '
          'גם בציור הזה הכניסות של המשווה הפוכות, והקוד נכון.',
        ),
      ], mark: Mark.fix),
      LessonCard('בזמן', [
        P('n=2. כל שורה של T דולקת בזמן שלה, והאוגרים משתנים בעלייה שאחרי:'),
        Waves([
          Wave('T0', '1000000'),
          Wave('T1', '0111100'),
          Wave('T2', '0000011'),
          Wave.bus('i', ['?', '0', '1', '2', '3', '3', '3']),
          Wave.bus('sum', ['?', '0', '0', '1', '3', '3', '3']),
        ]),
        P(
          'T1 דולק ארבעה מחזורים: שלושה לחיבורים של 0, 1, 2, ועוד אחד שבו רואים ש-i הוא 3 ועוצרים.',
        ),
      ], mark: Mark.example),
      LessonCard('השוואה בין השיטות', [
        Grid(
          [
            ['', 'שיטה 1', 'שיטה 2'],
            ['הבקרה מוציאה', 'קו לכל פעולה', 'את השלב'],
            ['סוג המכונה', 'Mealy', 'Moore'],
            [r'מי מחשב $T_1\cdot x$', 'הבקרה', 'מסלול הנתונים'],
            ['מחזורים', 'אותו מספר', 'אותו מספר'],
          ],
          flex: [4, 4, 4],
        ),
        P('זה אותו מעגל. רק הגבול בין שני החלקים זז.'),
      ], mark: Mark.notebook),
      LessonCard('אותות זמן ממונה', [
        P('אפשר לקבל את אותם אותות גם בלי one-hot: אוגר שסופר, ואחריו מפענח:'),
        Code.verilog('''
register #(2) r(cnt,2'd0,1'b0,
  1'b0,1'b0,1'b0,1'b1,
  1'b0,reset,clk);
decoder #(2) d(T,cnt);'''),
        P(
          'כש-cnt הוא 2 דולק T[2]. כאן up דולק תמיד, ולכן השלבים רצים בסיבוב 0, 1, 2, 3. '
          'בשיעור 47 נחליט מתי להתקדם ומתי להישאר.',
        ),
      ], mark: Mark.recitation),
    ],
    questions: [
      Question(
        'ts-one',
        'מה יכול להופיע על `T2 T1 T0` אחרי שהמעגל אותחל?',
        options: ['`010`', '`011`', '`000`', '`111`'],
        answer: 0,
        why: 'בכל מחזור דולק בדיוק אות אחד.',
        traps: {2: 'תמיד נמצאים בשלב כלשהו.'},
      ),
      Question(
        'ts-and',
        'מה צריך לבוא במקום סימן השאלה, כדי שהסכום יהיה נכון?',
        given: [Code.verilog('andGate incAdd(tmp,t1,?);')],
        options: ['`iLEn`', '`t0`', '`t2`', "`1'b1`"],
        answer: 0,
        why: r'מוסיפים רק בשלב 1, ורק כש-$i\le n$.',
        traps: {1: 't0 ו-t1 לא דולקים יחד אף פעם, ולכן לא יתווסף כלום.', 3: 'יתווסף גם n+1.'},
      ),
      Question(
        'ts-long',
        'n=3. כמה מחזורים T1 דולק?',
        options: ['5', '3', '4', '6'],
        answer: 0,
        why: 'ארבעה חיבורים, של 0 עד 3, ועוד מחזור שבו רואים ש-i הוא 4.',
        traps: {2: 'אלה רק המחזורים שבהם מתבצע חיבור.'},
      ),
      Question(
        'ts-which',
        r'מתי הביטוי $T_1\cdot\overline{iLEn}$ שווה ל-1?',
        options: [
          'פעם אחת, במחזור האחרון של הלולאה',
          'בכל מחזור של הלולאה',
          'בכל המחזורים שאחרי הלולאה',
          'במחזור הראשון, לפני הלולאה',
        ],
        answer: 0,
        why: 'בשלב 1 התנאי מפסיק להתקיים פעם אחת, ומיד אחרי זה עוברים לשלב 2.',
        traps: {2: 'שם T1 כבר כבוי.'},
      ),
      Question(
        'ts-count',
        'מונה של 2 ביטים סופר בלי הפסקה, ויציאתו נכנסת למפענח. T0 דלק עכשיו. בעוד כמה מחזורים הוא ידלק שוב?',
        options: ['4', '2', '3', '8'],
        answer: 0,
        why: 'המונה עובר על 0, 1, 2, 3 וחוזר.',
        traps: {1: 'שני ביטים נותנים ארבעה ערכים.'},
      ),
    ],
    summary: 'אותות זמן אומרים באיזה שלב אנחנו, ובכל מחזור דולק אחד מהם. מסלול הנתונים מחשב מהם את הקווים שלו.',
  ),
  Lesson(
    46,
    'כתיב RTL',
    Weight.useful,
    'הרצאה 12',
    goal: 'לתרגם שורה של RTL לשורה של register, ולהפך.',
    cover: Regs(['A', 'B'], [3, 8], _swap, lines: ['R'], on: {'R'}),
    cards: [
      LessonCard('תנאי: פעולה', [
        P(
          'RTL הוא רמה אחת מעל השערים: כתיב קצר למה שקורה לאוגרים, בלי לומר אילו שערים עושים את זה. '
          'לפני הנקודתיים כתוב מתי, ואחריהן מה:',
        ),
        M(r'P:\ A\leftarrow 0'),
        P(
          'כלומר: אם P הוא 1, אז בעליית השעון הבאה A מקבל 0. '
          'אם אף תנאי לא מתקיים, האוגר נשאר כמו שהיה.',
        ),
      ], mark: Mark.definition),
      LessonCard('חמש פעולות, חמישה קווים', [
        P('לכל אחת מהפעולות האלה כבר יש קו ב-register. התנאי פשוט מתחבר אליו:'),
        Grid([
          ['RTL', 'הקו'],
          [r'$P:\ A\leftarrow 0$', 'reset'],
          [r'$Q:\ A\leftarrow A+1$', 'up'],
          [r'$R:\ A\leftarrow A-1$', 'down'],
          [r'$S:\ A\leftarrow A<<1$', 'left'],
          [r'$T:\ A\leftarrow A>>1$', 'right'],
        ], ltr: true),
        Shot('l12_five', 'הרצאה 12, שקף 54'),
        Code.verilog("register #(N) A(out,N'(0),1'b0,\n  T,S,R,Q,1'b0,P,clk);"),
        P('מניחים שבכל רגע מתקיים לכל היותר אחד מהתנאים.'),
      ], mark: Mark.notebook),
      LessonCard('לטעון מספר', [
        P('ערך אחר נכנס דרך in, והתנאי מתחבר ל-load. כשיש שני ערכים, מרבב בוחר ביניהם:'),
        M(r'P:\ A\leftarrow 5,\quad Q:\ A\leftarrow 7'),
        Code.verilog('''
wire [N-1:0] options[2], d;
assign options[0] = N'(7);
assign options[1] = N'(5);
muxMulti #(1,N) m(d,options,P);
orGate o(PoQ,P,Q);
register #(N) A(out,d,1'b0,
  1'b0,1'b0,1'b0,1'b0,
  PoQ,1'b0,clk);'''),
        P(
          'load דולק אם **אחד** מהתנאים מתקיים, ולכן or. המרבב לא צריך להכיר את Q: '
          'אם טוענים ו-P כבוי, הסיבה היא Q.',
        ),
        P("בשקף 57 כתוב `N'(d7)`. הכוונה היא `N'(7)`."),
      ], mark: Mark.fix),
      LessonCard('להחליף בין שני אוגרים', [
        P('בתוכנית צריך משתנה עזר. כאן שני האוגרים נטענים באותה עלייה, מהערכים הישנים:'),
        M(r'R:\ A\leftarrow B,\ B\leftarrow A'),
        Regs(['A', 'B'], [3, 8], _swap, lines: ['R'], on: {'R'}, say: _swapSays),
        Code.verilog('''
register #(N) A(e,d,1'b0,1'b0,1'b0,
  1'b0,1'b0,R,1'b0,clk);
register #(N) B(d,e,1'b0,1'b0,1'b0,
  1'b0,1'b0,R,1'b0,clk);'''),
        P('היציאה e של A היא הכניסה של B, והיציאה d של B היא הכניסה של A.'),
      ], mark: Mark.notebook),
      LessonCard('איך קוראים RTL', [
        P('**צד ימין הוא הישן.** כל מה שכתוב מימין לחץ נקרא לפני עליית השעון.'),
        P('**פסיק הוא באותו זמן.** שתי פעולות באותה שורה, או באותו תנאי, קורות יחד.'),
        P(
          '**סדר השורות לא משנה.** אלה לא שורות של תוכנית. לכל שורה יש התנאי שלה, '
          'ואפשר לכתוב אותן בכל סדר.',
        ),
      ], mark: Mark.tip),
    ],
    questions: [
      Question(
        'rt-read',
        'מה עושה האוגר הזה?',
        given: [Code.verilog("register #(4) A(out,4'd0,1'b0,\n  1'b0,P,1'b0,Q,1'b0,R,clk);")],
        options: [
          r'$P: A<<1,\ Q: A+1,\ R: 0$',
          r'$P: A>>1,\ Q: A+1,\ R: 0$',
          r'$P: A<<1,\ Q: A-1,\ R: 0$',
          r'$P: A+1,\ Q: 0,\ R: A<<1$',
        ],
        answer: 0,
        why: 'אחרי shiftIn הסדר הוא right, left, down, up, load, reset. P ב-left, Q ב-up ו-R ב-reset.',
        traps: {1: 'right בא לפני left, ושם יש כאן 0.', 2: 'down בא לפני up, ושם יש כאן 0.'},
      ),
      Question(
        'rt-swap',
        'A=3 ו-B=8, ו-R=1. מה יש אחרי עלייה אחת?',
        given: [M(r'R:\ A\leftarrow B,\ B\leftarrow A')],
        options: ['`A=8, B=3`', '`A=8, B=8`', '`A=3, B=3`', '`A=3, B=8`'],
        answer: 0,
        why: 'שניהם קוראים את הערך הישן של השני.',
        traps: {1: 'כך בתוכנית שמריצה שורה אחרי שורה.'},
      ),
      Question(
        'rt-cycle',
        'A, B, C מחזיקים 1, 2, 3. מה הם מחזיקים אחרי עלייה אחת עם R=1?',
        given: [M(r'R:\ A\leftarrow B,\ B\leftarrow C,\ C\leftarrow A')],
        options: ['`2, 3, 1`', '`2, 3, 2`', '`3, 1, 2`', '`2, 2, 2`'],
        answer: 0,
        why: 'כל אחד מקבל את הערך הישן של הבא אחריו, ו-C מקבל את A הישן, 1.',
        traps: {1: 'כך אם C היה רואה את A החדש.', 2: 'זה סיבוב לכיוון השני.'},
      ),
      Question(
        'rt-load',
        'אלה שתי הפעולות של A. מה מחברים ל-load שלו?',
        given: [M(r'P:\ A\leftarrow B,\quad Q:\ A\leftarrow C')],
        options: ['or של P ו-Q', 'and של P ו-Q', 'רק את P', '1 קבוע'],
        answer: 0,
        why: 'טוענים כשאחד מהם מתקיים. מה טוענים, קובע המרבב.',
        traps: {
          1: 'שניהם לא דולקים יחד, ולכן לא ייטען כלום.',
          3: 'אז A ישתנה גם כשאף תנאי לא מתקיים.',
        },
      ),
      Question(
        'rt-fib',
        'A=1 ו-B=1, ו-R=1 כל הזמן. מה יש ב-A אחרי 4 עליות?',
        given: [M(r'R:\ A\leftarrow A+B,\ B\leftarrow A')],
        options: ['8', '16', '5', '13'],
        answer: 0,
        why: 'A הולך 2, 3, 5, 8, ו-B הוא בכל פעם ה-A הקודם.',
        traps: {1: 'כך אם B היה מקבל את A החדש, ואז A מוכפל ב-2.', 2: 'זה אחרי 3 עליות.'},
      ),
      Question(
        'rt-both',
        'A=4. מה יש ב-A וב-B אחרי עלייה אחת עם P=1?',
        given: [M(r'P:\ A\leftarrow A+1,\ B\leftarrow A')],
        options: ['`A=5, B=4`', '`A=5, B=5`', '`A=4, B=4`', '`A=5, B=0`'],
        answer: 0,
        why: 'B מקבל את A הישן, באותו רגע שבו A עולה ל-5.',
        traps: {1: 'צד ימין של כל פעולה הוא הערך שלפני העלייה.'},
      ),
    ],
    summary: 'ב-RTL כתוב תנאי ואחריו פעולה. צד ימין הוא תמיד הערך הישן, הכול קורה יחד, והתנאי מתחבר לקו המתאים ב-register.',
  ),
  Lesson(
    47,
    'פרוטוקול go ו-done',
    Weight.useful,
    'הרצאה 12, תרגול 7',
    goal: 'לדעת מתי תוצאה של מעגל מוכנה, ואיך מפעילים אותו שוב.',
    cover: Regs(['seq', 'i', 'sum'], [0, 9, 6], _go3, lines: ['go'], on: {'go'}),
    cards: [
      LessonCard('הסכום ב-RTL', [
        P(r'במקום one-hot שומרים את מספר השלב באוגר בשם `seq`. הסימון $T_1$ אומר ש-seq הוא 1:'),
        Grid(
          [
            ['מתי', 'מה'],
            [r'$reset$', r'$seq\leftarrow 0$'],
            [r'$T_0$', r'$sum\leftarrow 0,\ i\leftarrow 0,\ seq\leftarrow 1$'],
            [r'$T_1(i\le n)$', r'$i{+}{+},\ sum\leftarrow sum+i$'],
            [r'$T_1(i>n)$', r'$seq\leftarrow 2$'],
            [r'$T_2$', r'$seq\leftarrow 2$'],
          ],
          ltr: true,
          flex: [3, 7],
        ),
        P('השורות יכולות להופיע בכל סדר. מי שמפעיל את המעגל עדיין לא יודע מתי sum מוכן.'),
      ], mark: Mark.notebook),
      LessonCard('הפרוטוקול', [
        P('מוסיפים שני קווים. **go** נכנס למעגל ומבקש להתחיל. **done** יוצא ואומר שהתוצאה מוכנה.'),
        P('**1.** המפעיל מכין את n ומעלה את go.'),
        P('**2.** המעגל מחשב. כשהוא מסיים הוא מעלה את done.'),
        P('**3.** המפעיל לוקח את התוצאה ומוריד את go.'),
        P('**4.** המעגל מוריד את done וחוזר להתחלה. עכשיו אפשר לבקש שוב.'),
        P('אף צד לא סופר מחזורים. כל אחד מחכה לקו של השני.'),
        P('בקובץ הבדיקה שורה אחת משחקת את המפעיל:'),
        Code.verilog('''
always @(posedge clk)
  if (done == 1) go = 0;'''),
      ], mark: Mark.definition),
      LessonCard('לנסות', [
        P('n=3. מפעילים, ואחרי ש-done עולה מכבים את go:'),
        Regs(['seq', 'i', 'sum'], [0, 9, 6], _go3, lines: ['go'], on: {'go'}, say: _go3Says),
        P('כל עוד go דולק, המעגל נשאר ב-T2 והתוצאה לא זזה. כשהוא יורד, חוזרים ל-T0 ומאפסים.'),
      ], mark: Mark.example),
      LessonCard('הטבלה עם go', [
        Grid(
          [
            ['מתי', 'מה'],
            [r'$T_0$', r'$sum\leftarrow 0,\ i\leftarrow 0$'],
            [r'$T_0\cdot go$', r'$seq\leftarrow 1$'],
            [r'$T_1(i\le n)$', r'$i{+}{+},\ sum\leftarrow sum+i$'],
            [r'$T_1(i>n)$', r'$done\leftarrow 1,\ seq\leftarrow 2$'],
            [r'$T_2\cdot\overline{go}$', r'$done\leftarrow 0,\ seq\leftarrow 0$'],
          ],
          ltr: true,
          flex: [3, 7],
        ),
        P(r'בכל תנאי אחר seq נשאר. למשל ב-$T_0\cdot\overline{go}$ מחכים, וב-$T_2\cdot go$ מחכים.'),
        Shot('l12_go', 'הרצאה 12, שקף 65'),
        P(
          'בשקף כתוב שזו מכונת Moore, ו-`0101` מופיע בתוך T1. לפי הטבלה ולפי הקוד הקווים האלה דולקים '
          r'רק כש-$i\le n$, ולכן זו Mealy. אחרת היה מתווסף גם n+1.',
        ),
      ], mark: Mark.fix),
      LessonCard('בקרה עם seq', [
        P('seq הוא register של 2 ביטים, ומפענח מייצר ממנו את אותות הזמן:'),
        Code.verilog('''
register #(2) seq(seqReg,2'd0,1'b0,
  1'b0,1'b0,1'b0,seqUp,
  1'b0,seqReset,clk);
decoder #(2) timing(t,seqReg);
orGate g1(seqUp,t0go,t1GT);
or3Gate g2(seqReset,reset,t0gon,
  t2gon);
orGate g3(done,t1GT,t2go);'''),
        P(
          'השלבים באים בסדר, ולכן להתקדם זה up. לחזור להתחלה זה reset. '
          r't0go הוא $t[0]\cdot go$, ו-t1GT הוא $t[1]$ כש-$i>n$.',
        ),
        P('done הוא חוט ולא אוגר: הוא עולה כבר במחזור שבו רואים ש-i עבר את n.'),
      ], mark: Mark.recitation),
    ],
    questions: [
      Question(
        'gd-order',
        'מה הסדר הנכון של האירועים?',
        options: [
          'go עולה, done עולה, go יורד, done יורד',
          'go עולה, go יורד, done עולה, done יורד',
          'done עולה, go עולה, done יורד, go יורד',
          'go עולה, done עולה, done יורד, go יורד',
        ],
        answer: 0,
        why: 'כל צד מחכה לשני: מבקשים, מקבלים תשובה, מאשרים, וחוזרים להתחלה.',
        traps: {3: 'המעגל מוריד את done רק אחרי ש-go ירד.'},
      ),
      Question(
        'gd-edges',
        'המעגל ב-T0, n=4, ומעלים את go. אחרי כמה עליות שעון done יהיה 1?',
        options: ['6', '5', '7', '4'],
        answer: 0,
        why: 'עלייה אחת ל-T1, וחמש לחיבורים של 0 עד 4. אז i הוא 5, ו-done דולק מיד.',
        traps: {2: 'done הוא חוט, ולכן לא מחכים למעבר ל-T2.'},
      ),
      Question(
        'gd-hold',
        'done עלה, והמפעיל משאיר את go דולק. מה קורה?',
        options: [
          'המעגל מחכה, והתוצאה נשארת',
          'המעגל מחשב שוב מההתחלה',
          'done יורד אחרי מחזור אחד',
          'sum ממשיך לגדול',
        ],
        answer: 0,
        why: r'ב-$T_2\cdot go$ נשארים באותו שלב, ו-done נשאר דולק.',
        traps: {1: 'כדי להתחיל מחדש צריך קודם להוריד את go.'},
      ),
      Question(
        'gd-drop',
        'המפעיל הוריד את go באמצע הלולאה. מה יקרה?',
        options: [
          'החישוב יסתיים, ואז המעגל יחזור ל-T0',
          'החישוב ייעצר מיד',
          'המעגל יחכה באמצע הלולאה',
          'המעגל יישאר ב-T2 עד reset',
        ],
        answer: 0,
        why: 'ב-T1 אף תנאי לא מסתכל על go. ב-T2 רואים שהוא כבוי, וחוזרים.',
      ),
      Question(
        'gd-up',
        'מה חסר, כדי ש-seq יתקדם מ-1 ל-2 בזמן הנכון?',
        given: [Code.verilog('orGate g1(seqUp,t0go,?);')],
        options: ['`t1GT`', '`t1LE`', '`t2go`', '`t0gon`'],
        answer: 0,
        why: r'יוצאים מהלולאה כש-$i>n$, וזה t1GT.',
        traps: {1: 'זה התנאי להישאר בלולאה.', 2: 'כך seq יתקדם מ-2 ל-3.'},
      ),
    ],
    summary: 'go מבקש ו-done עונה. seq שומר את השלב, מפענח נותן את אותות הזמן, ומתקדמים עם up.',
  ),
  Lesson(
    48,
    'חלוקה ולוגריתם בחומרה',
    Weight.must,
    'מטלה 5',
    goal: 'לבנות חישוב חוזר מהמטלה, ולפתור את השאלה מאותו סוג שהייתה בבחינה.',
    exams: ['2026 א, שאלה 1'],
    cover: Regs(['sum', 'i'], [60, 0], _log2),
    cards: [
      LessonCard('חלוקה היא חיסור שחוזר', [
        P('המטלה: רכיב שמקבל n ו-k חיוביים, ומוציא את n/k בשלמים. למשל 25 חלקי 7 הוא 3.'),
        P('סופרים כמה פעמים אפשר להוריד k:'),
        Code.c('r = n;  i = 0;\nwhile (r >= k) {\n  r = r - k;\n  i = i + 1;\n}'),
        Regs(['r', 'i'], [25, 0], _div7, say: _div7Says),
        P('בסוף i הוא המנה, ו-r הוא השארית.'),
      ], mark: Mark.exercise),
      LessonCard('ממשתנים לחלקים', [
        Steps([
          Step('r מתחיל מ-n ואחר כך מקבל r-k. אלה שני ערכים שונים, ולכן מרבב לפני in.'),
          Step('i מתאפס ועולה ב-1. זה reset ו-up.'),
          Step(r'r-k הוא מחבר עם ההיפוך של k ועם נשא נכנס 1.'),
          Step(r'התנאי $r\ge k$ הוא ההיפוך של lt במשווה.'),
        ]),
        P(
          'אין כאן go, ולכן הבקרה פשוטה: כש-reset דולק מתחילים, ואחר כך ממשיכים כל עוד התנאי מתקיים.',
        ),
      ], mark: Mark.exercise),
      LessonCard('הקוד', [
        Code.verilog('''
module Div #(parameter W=1)(
    output [W-1:0] out,
    input [W-1:0] n, input [W-1:0] k,
    input reset, input clk);
  wire [W-1:0] r, in, opt[2];
  comparator #(W) c(lt,,,r,k);
  norGate g1(go,lt,reset);
  orGate g2(put,go,reset);
  binaryAdder #(W) s(,,opt[0],
    r,~k,1'b1);
  assign opt[1] = n;
  muxMulti #(1,W) m(in,opt,reset);
  register #(W) a(r,in,1'b0,1'b0,
    1'b0,1'b0,1'b0,put,1'b0,clk);
  register #(W) b(out,W'(0),1'b0,
    1'b0,1'b0,1'b0,go,
    1'b0,reset,clk);
endmodule'''),
        P(
          'go דולק כשמותר לחסר: לא lt, ולא באמצע reset. '
          'כשהתנאי מפסיק להתקיים שני האוגרים נעצרים, והתוצאה נשארת.',
        ),
      ], mark: Mark.exercise),
      LessonCard('השאלה מהבחינה', [
        Shot('26a_q1', 'מבחן 2026 א, שאלה 1'),
        Shot('26a_q1c', 'מבחן 2026 א, שאלה 1'),
        P('אותו רעיון בדיוק, עם חלוקה ב-2 בכל פעם במקום חיסור. sum מתחיל מ-N ומוזז ימינה:'),
        Regs(['sum', 'i'], [60, 0], _log2, say: _log2Says),
        P(r'60, 30, 15, 7, 3, 1: חמש הזזות. ואכן $2^5=32\le 60<64$.'),
      ], mark: Mark.exam),
      LessonCard('לעבור שורה שורה', [
        Shot('26a_q1o', 'מבחן 2026 א, שאלה 1'),
        Steps([
          Step('שורה 3: התשובה היא מספר ההזזות, והוא ב-i. לכן `assign out = iOut` נכון.'),
          Step('שורה 4: sumStart במקום של load וטוען את N. sumShift במקום של right וחוצה.'),
          Step('שורה 5: iInc במקום של up. iClear במקום של load, עם in=0, ולכן מאפס.'),
          Step(
            'שורה 6: היציאה השלישית של המשווה היא gt, ולכן gtz הוא 1 כל עוד sum גדול מ-1. '
            'כש-sum מגיע ל-1 מפסיקים.',
          ),
        ]),
        P('**תשובה: א**, הקוד נכון במלואו.'),
      ], mark: Mark.exam),
      LessonCard('למה האחרות לא נכונות', [
        P(
          '**ב.** כך out הוא הערך של sum, ולא מספר ההזזות. '
          'וגם sumOut כבר לא מחובר לכלום, ולכן המשווה לא יודע מתי לעצור.',
        ),
        P('**ג.** gtz הוא ביט אחד שאומר אם להמשיך. הוא לא התוצאה.'),
        P(
          '**ד.** השוואה ל-0 מוסיפה סיבוב: גם 1 מוזז ל-0, ו-60 היה נותן 6. '
          'השם gtz מטעה כאן, כי הוא נשמע כמו גדול מ-0.',
        ),
        P(
          'בשאלות כאלה מריצים מספר קטן. עם N=2 צריך לצאת 1: מ-2 ל-1, וזהו. '
          'עם השוואה ל-0 היה יוצא 2.',
        ),
      ], mark: Mark.tip),
    ],
    questions: [
      Question(
        'dv-log',
        'מה יוציא המעגל של log2 עבור N=100?',
        options: ['6', '7', '5', '50'],
        answer: 0,
        why: r'100, 50, 25, 12, 6, 3, 1: שש הזזות. $2^6=64\le 100<128$.',
        traps: {1: 'זה מספר הביטים של 100, אחד יותר.'},
      ),
      Question(
        'dv-lines',
        'אילו קווים הבקרה מדליקה בכל סיבוב של log2, כש-gtz הוא 1?',
        options: ['iInc ו-sumShift', 'iInc ו-sumStart', 'iClear ו-sumStart', 'רק sumShift'],
        answer: 0,
        why: 'בכל סיבוב חוצים את sum וסופרים אחד.',
        traps: {1: 'sumStart טוען שוב את N, והלולאה לא נגמרת.', 2: 'אלה הקווים של ההתחלה.'},
      ),
      Question(
        'dv-zero',
        "בשורה 6 משווים ל-`W'(0)`. מה יוצא עבור N=8?",
        options: ['4', '3', '8', 'הלולאה לא נגמרת'],
        answer: 0,
        why: '8, 4, 2, 1, 0: ארבע הזזות במקום שלוש.',
        traps: {1: 'כך בהשוואה ל-1.', 3: 'הזזה ימינה מגיעה תמיד ל-0.'},
      ),
      Question(
        'dv-sub',
        'n=40 ו-k=6. מה יש ב-r וב-i בסוף החלוקה?',
        options: ['`r=4, i=6`', '`r=6, i=4`', '`r=0, i=7`', '`r=10, i=5`'],
        answer: 0,
        why: r'$40=6\cdot 6+4$. השארית קטנה מ-k, ולכן עוצרים.',
        traps: {3: '10 עדיין גדול מ-6, ואפשר לחסר עוד פעם.'},
      ),
      Question(
        'dv-gt',
        r'בטעות כתבו את התנאי $r>k$ במקום $r\ge k$. מה יוצא עבור n=21 ו-k=7?',
        options: ['2', '3', '1', '0'],
        answer: 0,
        why: '21, 14, 7, וכאן עוצרים כי 7 לא גדול מ-7. הטעות מתגלה רק כשאין שארית.',
        traps: {1: 'כך בתנאי הנכון.'},
      ),
      Question(
        'dv-out',
        'רוצים רכיב שמוציא את השארית של n בחלוקה ב-k. מה משנים ב-Div?',
        options: [
          'מוציאים את r במקום את המונה',
          'מתחילים את המונה מ-1',
          r'משנים את התנאי ל-$r>k$',
          'טוענים את k במקום את n',
        ],
        answer: 0,
        why: 'כשהלולאה נגמרת, מה שנשאר ב-r הוא השארית.',
      ),
      Question(
        'dv-one',
        'N=1. כמה הזזות יבצע המעגל של log2, ומה ייצא?',
        options: ['0 הזזות, יוצא 0', '1 הזזה, יוצא 1', '1 הזזה, יוצא 0', '0 הזזות, יוצא 1'],
        answer: 0,
        why: r'1 לא גדול מ-1, ולכן הלולאה לא מתחילה. ואכן $2^0=1$.',
        traps: {1: 'כך אם היו משווים ל-0.'},
      ),
    ],
    summary: 'חלוקה היא חיסור חוזר, ו-log2 הוא חצייה חוזרת. סופרים את הסיבובים ב-i, ובודקים את התנאי עם מספר קטן.',
  ),
  Lesson(
    49,
    'מעגל שמפעיל מעגל, ופיבונאצ׳י בחומרה',
    Weight.background,
    'הרצאה 12, תרגול 7',
    goal: 'לראות את אותם כללים בשתי דוגמאות גדולות יותר.',
    cover: Regs(['b', 'c', 'i'], [0, 1, 0], _fib6),
    cards: [
      LessonCard('להפעיל את sum שלוש פעמים', [
        P(
          'עכשיו אנחנו בצד של המפעיל. מעגל חיצוני מבקש מ-sum שלושה סכומים, של 10, 20 ו-30. '
          'sumMux בוחר מה ייכנס כ-n:',
        ),
        Grid(
          [
            ['מתי', 'מה'],
            [r'$T_0$', r'$sumMux\leftarrow 0$'],
            [r'$T_1$', r'$sumGo\leftarrow 1$'],
            [r'$T_2\cdot\overline{sumDone}$', r'$seq\leftarrow 2$'],
            [r'$T_3$', r'$sumGo\leftarrow 0,\ sumMux\leftarrow 1$'],
          ],
          ltr: true,
          flex: [4, 6],
        ),
        P(
          'כאן ברירת המחדל היא ש-seq עולה ב-1. רק ב-T2 מחכים, עד ש-sumDone עולה. '
          'שלבים 4 עד 9 חוזרים על אותו דבר עם n הבא.',
        ),
      ], mark: Mark.notebook),
      LessonCard('להיות sum', [
        P('כאן אתם הצד השני: מדליקים את sumDone כשהמעגל מחכה לתשובה, ומכבים אחר כך:'),
        Regs(['seq', 'sumMux'], [0, 0], _invoke, lines: ['sumDone'], say: _invokeSays),
        P('sumGo יורד ל-0 בין הפעלה להפעלה. בלי זה sum היה נשאר בשלב האחרון שלו ולא מתחיל שוב.'),
      ], mark: Mark.example),
      LessonCard('פיבונאצ׳י', [
        P('b ו-c הם שני מספרים סמוכים בסדרה. בכל סיבוב מתקדמים צעד:'),
        Code.c('b = 0;  c = 1;\nfor (i = 0; i < n; i++) {\n  t = b + c;\n  b = c;\n  c = t;\n}'),
        P('ב-RTL לא צריך את t, כי שני האוגרים נטענים יחד:'),
        M(r'T_2(i<n):\ b\leftarrow c,\ c\leftarrow b+c,\ i{+}{+}'),
        Regs(['b', 'c', 'i'], [0, 1, 0], _fib6, say: _fib6Says),
      ], mark: Mark.notebook),
      LessonCard('מסלול הנתונים שלו', [
        Grid(
          [
            ['אוגר', 'מה נכנס', 'הקווים'],
            ['b', 'c, או איפוס', 'bLoad, bReset'],
            ['c', '1 או b+c', 'cLoad, cMux'],
            ['i', 'איפוס או +1', 'iReset, iUp'],
          ],
          flex: [2, 4, 4],
        ),
        P('c מתחיל מ-1 ולא מ-0. reset לא יכול לתת 1, ולכן צריך מרבב לפני in:'),
        Code.verilog('''
assign optC[0] = W'(1);
assign optC[1] = sumBC;
muxMulti #(1,W) muxC(inC,optC,cMux);
register #(W) c(regC,inC,1'b0,
  1'b0,1'b0,1'b0,1'b0,
  cLoad,1'b0,clk);'''),
        P(
          'הבקרה כמו ב-sum: seq, מפענח, go ו-done. ההבדל הוא שהשלב הראשון מאפס פעם אחת, '
          'ורק אחריו מחכים ל-go.',
        ),
      ], mark: Mark.notebook),
    ],
    questions: [
      Question(
        'fb-run',
        'b=0 ו-c=1. מה יש ב-b אחרי 7 סיבובים?',
        given: [M(r'b\leftarrow c,\ c\leftarrow b+c')],
        options: ['13', '8', '21', '12'],
        answer: 0,
        why: 'b עובר על 1, 1, 2, 3, 5, 8, 13.',
        traps: {1: 'זה אחרי 6 סיבובים.', 2: 'זה מה שיש ב-c.'},
      ),
      Question(
        'fb-step',
        'b=5 ו-c=8. מה יש בהם אחרי עוד סיבוב אחד?',
        options: ['`b=8, c=13`', '`b=8, c=16`', '`b=13, c=8`', '`b=5, c=13`'],
        answer: 0,
        why: 'b מקבל את c הישן, ו-c מקבל את הסכום של הישנים.',
        traps: {1: 'כך אם c היה משתמש ב-b החדש.'},
      ),
      Question(
        'iv-go',
        'למה המעגל החיצוני מוריד את sumGo בין הפעלה להפעלה?',
        options: [
          'sum חוזר להתחלה רק כש-go יורד',
          'כדי לחסוך חשמל',
          'כדי ש-sumMux יוכל להתחלף',
          'כי sumGo הוא אוגר, ו-seq לא',
        ],
        answer: 0,
        why: 'בשלב האחרון של sum מחכים ש-go יהיה 0, ואז חוזרים ל-T0.',
      ),
      Question(
        'iv-wait',
        'seq הוא 2, ו-sumDone הוא 0. מה יהיה seq אחרי עליית השעון?',
        options: ['2', '3', '0', '1'],
        answer: 0,
        why: 'ב-T2 מחכים. seq לא עולה עד ש-sumDone יהיה 1.',
        traps: {1: 'כך בשאר השלבים, וכאן רק כש-sumDone=1.'},
      ),
      Question(
        'fb-mux',
        'למה לפני c יש מרבב, ולפני b אין?',
        options: [
          'c מתחיל מ-1, ואת זה reset לא יכול לתת',
          'c מחובר גם למחבר',
          'c גדול יותר מ-b',
          'ל-b אין load',
        ],
        answer: 0,
        why: 'ל-c נכנסים שני ערכים דרך load: ה-1 של ההתחלה והסכום. ל-b נכנס רק c, וה-0 בא מ-reset.',
      ),
    ],
    summary: 'מעגל שמפעיל מעגל אחר מעלה go, מחכה ל-done ומוריד את go. בפיבונאצ׳י שני אוגרים מתעדכנים יחד, בלי משתנה עזר.',
  ),
]);

// The sum of 0 to 4, by itself.
List<int> _add4(List<int> r, Set<String> on) => r[0] <= 4 ? [r[0] + 1, r[1] + r[0]] : r;

String _add4Says(List<int> r, Set<String> on) => r[0] <= 4
    ? 'i לא גדול מ-4. בעלייה הבאה sum יהיה ${r[1]}+${r[0]}, ו-i יעלה ב-1.'
    : 'i גדול מ-4, ולכן הלולאה נגמרה. הסכום הוא ${r[1]}.';

/// The same with its lines in the reader's hands.
List<int> _dp(List<int> r, Set<String> on) => [
  on.contains('iClear')
      ? 0
      : on.contains('iInc')
      ? r[0] + 1
      : r[0],
  on.contains('sumClear')
      ? 0
      : on.contains('sumAdd')
      ? r[1] + r[0]
      : r[1],
];

String _dpSays(List<int> r, Set<String> on) {
  final twice = on.containsAll({'iClear', 'iInc'}) || on.containsAll({'sumClear', 'sumAdd'});
  return twice
      ? 'שני קווים של אותו אוגר דולקים יחד. כך לא עושים.'
      : 'iLEn=${r[0] <= 4 ? 1 : 0}. ${on.isEmpty ? 'אף קו לא דולק, ולכן כלום לא ישתנה.' : 'אחרי העלייה הבאה: i=${_dp(r, on)[0]}, sum=${_dp(r, on)[1]}.'}';
}

/// With its control: init, loop, done.
List<int> _sum4(List<int> r, Set<String> on) => switch (r) {
  [0, _, _] => [1, 0, 0],
  [1, final i, final sum] when i <= 4 => [1, i + 1, sum + i],
  [1, final i, final sum] => [2, i, sum],
  _ => r,
};

String _sum4Says(List<int> r, Set<String> on) => switch (r) {
  [0, _, _] => 'init: דולקים iClear ו-sumClear.',
  [1, final i, _] when i <= 4 => 'loop, ו-i לא גדול מ-4: דולקים iInc ו-sumAdd.',
  [1, _, _] => 'loop, ו-i גדול מ-4: לא דולק כלום, ועוברים ל-done.',
  _ => 'done: לא דולק כלום, והתוצאה היא ${r[2]}.',
};

const _steps3 = [('init', '001'), ('loop', '010'), ('done', '100')];
const _steps3Moves = [Move(0, 1, '0,1'), Move(1, 1, '1'), Move(1, 2, '0'), Move(2, 2, '0,1')];
const _steps3At = [(0.0, 0.0), (5.4, 0.0), (0.0, 3.4)];

List<int> _swap(List<int> r, Set<String> on) => on.contains('R') ? [r[1], r[0]] : r;

String _swapSays(List<int> r, Set<String> on) => on.contains('R')
    ? 'R=1: בעלייה הבאה A יקבל ${r[1]}, ו-B יקבל ${r[0]}.'
    : 'R=0: שניהם יישארו כמו שהם.';

/// The sum of 0 to 3 with go: seq, i, sum.
List<int> _go3(List<int> r, Set<String> on) {
  final go = on.contains('go');
  return switch (r) {
    [0, _, _] => [go ? 1 : 0, 0, 0],
    [1, final i, final sum] when i <= 3 => [1, i + 1, sum + i],
    [1, final i, final sum] => [2, i, sum],
    [_, final i, final sum] => [go ? 2 : 0, i, sum],
    _ => r,
  };
}

String _go3Says(List<int> r, Set<String> on) {
  final go = on.contains('go');
  return switch (r) {
    [0, _, _] =>
      'done=0. שלב T0: מאפסים את i ואת sum, ${go ? 'ועוברים ל-T1 כי go=1.' : 'ומחכים ל-go.'}',
    [1, final i, _] when i <= 3 => 'done=0. שלב T1: מוסיפים את i ומקדמים אותו.',
    [1, _, _] => 'done=1. i גדול מ-3, והתוצאה ${r[2]} מוכנה.',
    _ when go => 'done=1. שלב T2: מחכים ש-go ירד, והתוצאה ${r[2]} נשארת.',
    _ => 'done=0. go ירד, ולכן חוזרים ל-T0.',
  };
}

List<int> _div7(List<int> r, Set<String> on) => r[0] >= 7 ? [r[0] - 7, r[1] + 1] : r;

String _div7Says(List<int> r, Set<String> on) => r[0] >= 7
    ? 'k=7. ב-r יש ${r[0]}, ואפשר להוריד 7.'
    : 'k=7. ב-r נשאר ${r[0]}, פחות מ-7, ולכן עוצרים. המנה היא ${r[1]}.';

List<int> _log2(List<int> r, Set<String> on) => r[0] > 1 ? [r[0] ~/ 2, r[1] + 1] : r;

String _log2Says(List<int> r, Set<String> on) => r[0] > 1
    ? 'gtz=1, כי ${r[0]} גדול מ-1: דולקים sumShift ו-iInc.'
    : 'gtz=0, ולכן עוצרים. התוצאה היא ${r[1]}.';

/// Asks for three sums: seq and sumMux. The answer comes by hand.
List<int> _invoke(List<int> r, Set<String> on) => switch (r) {
  [0, _] => [1, 0],
  [2 || 5 || 8, _] when !on.contains('sumDone') => r,
  [9, _] => r,
  [3 || 6, final mux] => [r[0] + 1, mux + 1],
  _ => [r[0] + 1, r[1]],
};

String _invokeSays(List<int> r, Set<String> on) {
  final done = on.contains('sumDone'), n = const [10, 20, 30, 40][r[1]];
  return switch (r[0]) {
    0 => 'sumGo=0. מתחילים, ובוחרים את ה-n הראשון.',
    1 || 4 || 7 => 'sumGo=1, ו-n=$n. מבקשים מ-sum להתחיל.',
    2 || 5 || 8 when !done => 'sumGo=1, ו-n=$n. מחכים ל-sumDone.',
    2 || 5 || 8 => 'sumDone=1: התוצאה של n=$n מוכנה, וממשיכים.',
    9 => 'sumGo=0. שלושת הסכומים חושבו.',
    _ => 'sumGo=0. sum חוזר להתחלה, ועוברים ל-n הבא.',
  };
}

List<int> _fib6(List<int> r, Set<String> on) => r[2] < 6 ? [r[1], r[0] + r[1], r[2] + 1] : r;

String _fib6Says(List<int> r, Set<String> on) => r[2] < 6
    ? 'n=6. בעלייה הבאה b יקבל ${r[1]}, ו-c יקבל ${r[0]}+${r[1]}.'
    : 'n=6, ו-i הגיע ל-6. התוצאה היא b, כלומר ${r[0]}.';
