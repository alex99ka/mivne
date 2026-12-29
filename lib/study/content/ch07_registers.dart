import '../model.dart';

const ch07 = Chapter('ז', 'אוגרים', [
  Lesson(
    38,
    'אוגר עם load',
    Weight.must,
    'הרצאה 11',
    goal: 'להחזיק ערך כמה מחזורים שרוצים, ולהחליף אותו רק כשאומרים.',
    cover: Regs(['in', 'out'], [5, 0], _loads, lines: ['load'], on: {'load'}, say: _loadSays),
    cards: [
      LessonCard('משתנה בחומרה', [
        P(
          'flip-flop מחליף ערך בכל עליית שעון. משתנה בתוכנית מתנהג אחרת: הוא נשאר עד שכותבים אליו.',
        ),
        P(
          '**אוגר** (register) הוא משתנה בחומרה. קו בקרה בשם `load` קובע מה יקרה בעליית השעון הבאה:',
        ),
        Grid([
          ['load', 'out אחרי העלייה'],
          ['0', 'נשאר כמו שהיה'],
          ['1', 'מקבל את in'],
        ]),
        P('זה משתנה מהיר: הערך שלו מופיע ביציאה כל הזמן, בלי לבקש.'),
      ], mark: Mark.definition),
      LessonCard('לטעון ולשמור', [
        P('בכניסה `in` מופיע בכל מחזור מספר אחר. נוגעים ב-load כדי להחליף אותו, ולוחצים על השעון:'),
        Regs(['in', 'out'], [5, 0], _loads, lines: ['load'], on: {'load'}, say: _loadSays),
        P('out מתחלף רק בעליות שבהן load הוא 1. מה שעבר ב-in כש-load היה 0 לא נשמר בשום מקום.'),
      ], mark: Mark.example),
      LessonCard('מה יש בפנים', [
        P('מרבב לפני flip-flop. כש-load הוא 0, המרבב מחזיר ל-D את הערך ששמור כבר, והוא נשמר שוב:'),
        Circuit(
          [
            Gate('d', Kind.mux, ['q', 'in', 'load'], 3.6, 2.2),
            Gate('q', Kind.dff, ['d'], 6.4, 2.2),
          ],
          inputs: [('in', 1.2, 2.7), ('load', 1.2, 4)],
          on: {'in'},
          outputs: ['q'],
          say: _reg1Says,
        ),
        Code.verilog('''
module reg1bit(output out, input in,
    input load, input clk);
  wire d, q;
  dffi dff(q,,d,1'b0,1'b0,clk);
  assign out = q;
  wire [1:0] options;
  assign options[0] = q;
  assign options[1] = in;
  mux #(1) m(d,options,load);
endmodule'''),
        P('לא עוצרים את השעון. ה-flip-flop מתעדכן בכל עלייה, ולפעמים באותו ערך.'),
      ], mark: Mark.notebook),
      LessonCard('אוגר של n ביטים', [
        P('n אוגרים של ביט אחד, זה לצד זה, עם אותו load ואותו שעון:'),
        Code.verilog('''
module regNbit #(parameter WIDTH=1)(
    output [WIDTH-1:0] out,
    input [WIDTH-1:0] in,
    input load, input clk);
  for (genvar i=0; i<WIDTH; i++)
    reg1bit r(out[i],in[i],load,clk);
endmodule'''),
        P(
          'out ו-in מקבלים אינדקס, ו-load לא: קו אחד מגיע לכולם, ולכן כל הביטים נטענים יחד. '
          'בשקף יש גם קו reset, והוא מופיע בשיעור הבא.',
        ),
      ], mark: Mark.notebook),
      LessonCard('לעקוב אחרי אוגר', [
        P('ממלאים שורה ל-out, עלייה אחרי עלייה. כאן האוגר מתחיל מ-0:'),
        Grid([
          ['עלייה', '1', '2', '3', '4', '5'],
          ['load', '1', '0', '0', '1', '0'],
          ['in', '6', '3', '8', '2', '7'],
          ['out', '6', '6', '6', '2', '2'],
        ], ltr: true),
        P('בעלייה 1 ובעלייה 4 מעתיקים את in. בכל השאר מעתיקים את מה שהיה ב-out.'),
        P(
          'קובע רק מה שיש ב-load וב-in **ברגע העלייה**. load שנדלק ונכבה באמצע המחזור לא עושה כלום.',
        ),
      ], mark: Mark.example),
    ],
    questions: [
      Question(
        'reg-wave',
        'אוגר מתחיל מ-0. אלה הערכים בארבע עליות שעון. מה out אחרי כל אחת מהן?',
        given: [
          Grid([
            ['עלייה', '1', '2', '3', '4'],
            ['load', '0', '1', '0', '1'],
            ['in', '4', '7', '3', '9'],
          ], ltr: true),
        ],
        options: ['`0, 7, 7, 9`', '`4, 7, 3, 9`', '`0, 7, 0, 9`', '`0, 0, 7, 7`'],
        answer: 0,
        why: 'in נכנס רק בעליות 2 ו-4. בשאר האוגר נשאר עם מה שהיה בו.',
        traps: {1: 'כך flip-flop רגיל, בלי load.', 2: 'load=0 שומר, לא מאפס.'},
      ),
      Question(
        'reg-swap',
        'בטעות חיברו את הכניסות של המרבב הפוך. איך האוגר מתנהג?',
        given: [
          Code.verilog('''
assign options[0] = in;
assign options[1] = q;
mux #(1) m(d,options,load);'''),
        ],
        options: [
          'טוען כש-load=0 ושומר כש-load=1',
          'טוען בכל עלייה',
          'שומר תמיד ולא נטען אף פעם',
          'טוען את ההפוך של in',
        ],
        answer: 0,
        why: 'הכניסה 0 של המרבב נבחרת כש-load הוא 0, ועכשיו מחובר אליה in.',
      ),
      Question(
        'reg-always',
        'ב-reg1bit מחברים את load ל-1 קבוע. למה המעגל שקול?',
        options: ['ל-flip-flop רגיל', 'ל-latch', 'לחוט: out שווה ל-in מיד', 'לקבוע 1'],
        answer: 0,
        why: 'בכל עלייה נכנס in, וזה בדיוק flip-flop.',
        traps: {2: 'השינוי עדיין מחכה לעליית השעון.'},
      ),
      Question(
        'reg-count',
        'כמה flip-flops וכמה קווי load יש באוגר של 32 ביטים?',
        options: ['32 וקו אחד', '32 ו-32 קווים', '5 וקו אחד', '1 ו-32 קווים'],
        answer: 0,
        why: 'flip-flop לכל ביט, ואותו load מגיע לכולם.',
        traps: {2: '5 ביטים מספיקים כדי לבחור אחד מ-32, לא כדי לשמור 32 ביטים.'},
      ),
      Question(
        'reg-line',
        'מה צריך לבוא במקום סימן השאלה, כדי לקבל אוגר של WIDTH ביטים?',
        given: [Code.verilog('for (genvar i=0; i<WIDTH; i++)\n  reg1bit r(?,load,clk);')],
        options: ['`out[i],in[i]`', '`in[i],out[i]`', '`out[i],in[0]`', '`out[0],in[i]`'],
        answer: 0,
        why: 'לכל i רכיב אחד, מהביט i של in לביט i של out. היציאה כתובה ראשונה.',
        traps: {1: 'במודולים של הקורס היציאות באות ראשונות.', 2: 'כל הביטים יקבלו את in[0].'},
      ),
      Question(
        'reg-late',
        'load עולה ל-1 אחרי עליית שעון, ויורד ל-0 לפני העלייה הבאה. מה קורה לאוגר?',
        options: ['כלום, הערך נשאר', 'הוא נטען מיד', 'הוא נטען בעלייה הבאה', 'הוא מתאפס'],
        answer: 0,
        why: 'האוגר מסתכל על load רק ברגע העלייה, ושם הוא 0.',
        traps: {2: 'load לא נזכר. בעלייה הבאה הוא כבר 0.'},
      ),
    ],
    summary: 'אוגר הוא משתנה בחומרה: load=1 טוען את in בעליית השעון, ו-load=0 שומר.',
  ),
  Lesson(
    39,
    'אוגר עם reset, up ו-down',
    Weight.must,
    'הרצאה 11',
    goal: 'לאפס אוגר, ולהפוך אותו למונה שעולה ויורד.',
    cover: Regs(['A'], [9], _upDown, lines: ['up', 'down'], on: {'up'}, bits: 4),
    cards: [
      LessonCard('reset', [
        P('כשהמעגל נדלק אין באוגר ערך ידוע. קו שני, `reset`, מאפס אותו בעליית השעון:'),
        Grid([
          ['reset', 'load', 'out אחרי העלייה'],
          ['0', '0', 'נשאר'],
          ['0', '1', 'in'],
          ['1', '0', '0'],
          ['1', '1', 'לא מדליקים'],
        ]),
        P('המרבב גדל לארבע כניסות, ו-reset הוא ביט הבחירה הגבוה:'),
        Code.verilog('''
assign options[0] = q;
assign options[1] = in;
assign options[2] = 1'b0;
assign options[3] = 1'b0;
mux #(2) m(d,options,{reset,load});'''),
        P(
          'במימוש הזה, כששניהם דולקים reset מנצח. במימוש אחר יכול לצאת משהו אחר, '
          'ולכן לא מדליקים את שניהם.',
        ),
      ], mark: Mark.definition),
      LessonCard('up ו-down', [
        P('עוד שני קווים: `up` מוסיף 1 ו-`down` מוריד 1. מדליקים קו **אחד** ולוחצים על השעון:'),
        Regs(
          ['in', 'A'],
          [9, 14],
          _upDownIn,
          lines: ['load', 'reset', 'up', 'down'],
          on: {'up'},
          bits: 4,
          say: _upDownSays,
        ),
        P('האוגר ברוחב 4 ביטים, ולכן אחרי 15 בא 0, ולפני 0 בא 15.'),
      ], mark: Mark.notebook),
      LessonCard('איך בונים את זה', [
        P('בתוך `register` יושב `regNbit`, ומרבב רחב בוחר מה ייכנס אליו:'),
        Code.verilog('''
regNbit #(WIDTH) r(d,value,realLoad,
  reset,clk);
assign out = d;
or3Gate o(realLoad,load,up,down);
muxMulti #(3,WIDTH) m(value,
  options,{load,up,down});'''),
        Grid([
          ['load up down', 'value', 'realLoad'],
          ['`000`', 'out', '0'],
          ['`001`', 'out-1', '1'],
          ['`010`', 'out+1', '1'],
          ['`100`', 'in', '1'],
        ], ltr: true),
        P(
          'realLoad דולק גם ב-up וב-down: גם out+1 הוא ערך חדש, וצריך לטעון אותו. '
          'קל לשכוח את זה, ואז המונה לא זז.',
        ),
      ], mark: Mark.notebook),
      LessonCard('להוריד 1 בלי מחסר', [
        P(
          r'שני מחברים מחשבים כל הזמן את out+1 ואת out-1. במקום לחסר 1 מחברים $-1$, '
          'שבמשלים ל-2 הוא מספר שכולו אחדות:',
        ),
        Code.verilog('''
binaryAdder #(WIDTH) a(,,oneMore,d,
  {{WIDTH-1{1'b0}},1'b1},1'b0);
binaryAdder #(WIDTH) s(,,oneLess,d,
  {WIDTH{1'b1}},1'b0);'''),
        P('למשל 10 פחות 1 ב-4 ביטים. הנשא האחרון נזרק:'),
        LongAdd('1010', '1111', fixed: true),
      ], mark: Mark.notebook),
      LessonCard('מונה מ-0 עד 9', [
        P(
          'הסדר של הכניסות בגרסה הזאת הוא in, down, up, load, reset, clk. בונים ממנה מונה שחוזר מ-9 ל-0:',
        ),
        Steps([
          Step('בכל עלייה מוסיפים 1, ולכן up דולק.'),
          Step('משווים את היציאה ל-9. כשהיא שווה, הערך הבא צריך להיות 0, ולכן מדליקים reset.'),
          Step('גם init מאפס. כש-reset דולק מכבים את up, כדי שרק קו אחד ידלק.'),
        ]),
        P('זה הקוד:'),
        Code.verilog('''
comparator #(4) c(,nine,,q,4'd9);
orGate  o(zero,init,nine);
notGate n(more,zero);
register #(4) r(q,4'd0,1'b0,more,
  1'b0,zero,clk);'''),
        P('משווים ל-9 ולא ל-10. האיפוס קורה בעלייה שאחרי, ועד אז 9 מוצג מחזור שלם.'),
      ], mark: Mark.example),
    ],
    questions: [
      Question(
        'ud-walk',
        'אוגר של 4 ביטים מחזיק 14. בארבע עליות שעון דולקים הקווים האלה. מה יש בו בסוף?',
        given: [Code('up, up, up, down')],
        options: ['0', '1', '16', '15'],
        answer: 0,
        why: '14, 15, אחר כך גלישה ל-0, 1, ובסוף down מחזיר ל-0.',
        traps: {1: 'חסר ה-down האחרון.', 2: 'ב-4 ביטים המספר הגדול ביותר הוא 15.'},
      ),
      Question(
        'ud-less',
        'איזה מספר מחברים לאוגר של 8 ביטים כדי להוריד ממנו 1?',
        options: ['`11111111`', '`00000001`', '`10000000`', '`11111110`'],
        answer: 0,
        why: r'$-1$ במשלים ל-2 הוא כל הביטים 1.',
        traps: {3: r'זה $-2$.', 1: 'כך מוסיפים 1.'},
      ),
      Question(
        'ud-both',
        'במימוש של ההרצאה דולקים בטעות גם load וגם reset, ו-in=7. מה יהיה באוגר?',
        given: [
          Code.verilog('''
assign options[0] = q;
assign options[1] = in;
assign options[2] = 1'b0;
assign options[3] = 1'b0;
mux #(2) m(d,options,{reset,load});'''),
        ],
        options: ['0', '7', 'הערך הקודם', 'אי אפשר לדעת מהקוד'],
        answer: 0,
        why: 'הבחירה היא 11, כלומר options[3], ושם מחובר 0.',
        traps: {3: 'אסור להדליק את שניהם, אבל הקוד הזה כן אומר מה יקרה.'},
      ),
      Question(
        'ud-real',
        'בקוד של register כתבו `assign realLoad = load;`. מה יקרה כש-up דולק?',
        options: ['האוגר לא ישתנה', 'האוגר יעלה ב-1', 'האוגר יקבל את in', 'האוגר יתאפס'],
        answer: 0,
        why: 'המרבב בוחר את out+1, אבל regNbit לא טוען אותו כי ה-load שלו הוא 0.',
        traps: {2: 'המרבב בוחר את in רק כש-load דולק.'},
      ),
      Question(
        'ud-wrap',
        'אוגר של 3 ביטים מתחיל מ-0, ו-up דולק תמיד. מה יש בו אחרי 10 עליות שעון?',
        options: ['2', '10', '1', '3'],
        answer: 0,
        why: r'הוא סופר מ-0 עד 7 וחוזר, ולכן נשארת השארית: $10\bmod 8=2$.',
        traps: {1: '10 לא נכנס ל-3 ביטים.'},
      ),
      Question(
        'ud-mod',
        'במונה שמתאפס דרך משווה כתוב `4\'d12` במקום `4\'d9`. מה הוא סופר?',
        options: [
          '0 עד 12, 13 ערכים',
          '0 עד 11, 12 ערכים',
          '1 עד 12, 12 ערכים',
          '0 עד 13, 14 ערכים',
        ],
        answer: 0,
        why: 'הוא מגיע ל-12, מציג אותו מחזור שלם, ורק בעלייה הבאה חוזר ל-0.',
        traps: {1: '12 עצמו גם מופיע.'},
      ),
    ],
    summary: 'reset מאפס, up מוסיף 1, down מוריד 1, load טוען. מדליקים קו אחד בכל פעם, והחישוב הוא ברוחב האוגר.',
  ),
  Lesson(
    40,
    'מונה עם קפיצה',
    Weight.must,
    'הרצאה 10, מטלה 4',
    goal: 'לבנות מונה שקופץ בכל גודל, לשני הכיוונים, ולמצוא טעות בקוד כזה.',
    exams: ['2026 ב, שאלה 5'],
    cover: Regs(['out'], [9], _steps, lines: ['Count', 'UD', 'Step'], on: {'Count', 'Step'}),
    cards: [
      LessonCard('מונה בלי טבלאות', [
        P(
          'את המונה 1 עד 5 בנינו בפרק ו מטבלת מצבים. אפשר גם לומר ישירות מה הערך הבא: '
          'out+1, ואם הגענו ל-5 אז 1:',
        ),
        Code.verilog('''
wire [2:0] e[2];
assign e[1] = 3'b001;
binaryAdder #(3) ba(,,e[0],q,
  3'b001,1'b0);
comparator #(3) com(,eq,,q,3'b101);
muxMulti #(1,3) mm(d,e,eq);'''),
        P(
          'כאן q הם שלושה flip-flops שמתחילים מ-001, ו-d הוא מה שנכנס אליהם. '
          'המחבר מחשב תמיד, והמשווה בוחר אם להשתמש בו.',
        ),
      ], mark: Mark.notebook),
      LessonCard('שלושה חלקים בכל מונה', [
        P('**1. מה הערך הבא.** מחבר, עם מספר קבוע או עם מספר שמרבב בוחר.'),
        P('**2. מתי משהו אחר.** משווה שמזהה את הסוף, או קו בקרה.'),
        P('**3. מי מנצח.** מרבב לפני האוגר, שבוחר בין האפשרויות.'),
        P(
          'כדי לשנות את המונה משנים מספר אחד: מה מחברים, למה משווים, או מה טוענים. '
          'בקוד נתון מחפשים קודם את שלושת המספרים האלה.',
        ),
      ], mark: Mark.tip),
      LessonCard('לקפוץ ב-1 או ב-5', [
        P('אוגר עם שלושה קווים חדשים, במקום up ו-down:'),
        Grid(
          [
            ['קו', '0', '1'],
            ['Count', 'לא זז', 'סופר'],
            ['UD', 'למטה', 'למעלה'],
            ['Step', 'קפיצה של 1', 'קפיצה של 5'],
          ],
          flex: [2, 3, 3],
        ),
        P('מתחילים מ-9. עם הקווים הדולקים כאן הוא יורד ל-4:'),
        Regs(
          ['out'],
          [9],
          _steps,
          lines: ['Count', 'UD', 'Step'],
          on: {'Count', 'Step'},
          bits: 4,
          say: _stepsSay,
        ),
        P('load ו-reset נשארים כמו קודם. מותר להשתמש במחבר ובמרבב רחב.'),
      ], mark: Mark.exercise),
      LessonCard('הרעיון: מחבר אחד', [
        Steps([
          Step('מרבב בוחר את גודל הקפיצה: 1 או 5, לפי Step.'),
          Step(
            'כדי לרדת מחברים את המספר הנגדי: הופכים כל ביט ומוסיפים 1. ההיפוך הוא xor עם קו שדולק '
            'כש-UD הוא 0, והתוספת היא אותו קו בנשא הנכנס.',
          ),
          Step('מרבב שני בוחר בין התוצאה לבין in, לפי load.'),
          Step('האוגר הפנימי נטען אם load או Count דולקים.'),
        ]),
        P('ב-4 ביטים אלה ארבעת המספרים שמתחברים ל-out:'),
        Grid([
          ['UD', 'Step', 'מחברים', 'כלומר'],
          ['1', '0', '`0001`', '1'],
          ['1', '1', '`0101`', '5'],
          ['0', '0', '`1111`', r'$-1$'],
          ['0', '1', '`1011`', r'$-5$'],
        ], ltr: true),
      ], mark: Mark.exercise),
      LessonCard('הקוד', [
        Code.verilog('''
wire [WIDTH-1:0] by[2], opt[2];
wire [WIDTH-1:0] s, y, value;
wire down, go;
assign by[0] = 1;
assign by[1] = 5;
muxMulti #(1,WIDTH) m1(s,by,Step);
notGate n(down,UD);
for (genvar i=0; i<WIDTH; i++)
  xorGate x(y[i],s[i],down);
binaryAdder #(WIDTH) a(,,opt[0],
  out,y,down);
assign opt[1] = in;
muxMulti #(1,WIDTH) m2(value,opt,
  load);
orGate o(go,load,Count);
regNbit #(WIDTH) r(out,value,go,
  reset,clk);'''),
        P(
          'בבחינה 2026 ב הופיעה שאלה מהסוג הזה: קוד של אוגר שקופץ, ומה לא נכון בו. '
          'היא מחכה לניסיון עם שעון, ולכן כאן התרגול הוא על הקוד של המטלה.',
        ),
      ], mark: Mark.exercise),
      LessonCard('איך בודקים קוד של מונה', [
        P('**מציבים מספר אחד לכל כיוון.** למשל 9 ו-5: למעלה 14, למטה 4.'),
        P('**בודקים את הסדר במרבב.** מה מחובר למקום 0, ומה הקו הבורר אומר כשהוא 0.'),
        P('**בודקים את הטעינה.** האם האוגר נטען גם כשסופרים, ולא רק ב-load.'),
        P('**בודקים את הרוחב.** כל החוטים שמחזיקים את המספר צריכים להיות ברוחב האוגר.'),
      ], mark: Mark.tip),
    ],
    questions: [
      Question(
        'st-wrap',
        'אוגר של 4 ביטים מחזיק 14, עם Count=1, UD=1, Step=1. מה יהיה בו אחרי עלייה אחת?',
        options: ['3', '19', '9', '4'],
        answer: 0,
        why: r'$14+5=19$, וב-4 ביטים נשאר $19-16=3$.',
        traps: {1: '19 לא נכנס ל-4 ביטים.', 2: 'כך כש-UD=0.'},
      ),
      Question(
        'st-minus',
        'איזה מספר של 4 ביטים מחברים כדי לרדת ב-5?',
        options: ['`1011`', '`1010`', '`0101`', '`1101`'],
        answer: 0,
        why: 'הופכים את 0101 ומקבלים 1010, ומוסיפים 1.',
        traps: {1: r'חסרה התוספת של 1. זה $-6$.', 3: r'זה $-3$.'},
      ),
      Question(
        'st-cin',
        'בקוד של המטלה כתבו במחבר `1\'b0` בנשא הנכנס, במקום `down`. מה קורה כש-UD=0 ו-Step=0?',
        options: ['יורדים ב-2', 'יורדים ב-1', 'עולים ב-1', 'לא זזים'],
        answer: 0,
        why: r'ההיפוך של 1 הוא `1110`, כלומר $-2$. ה-1 שהיה צריך להתווסף חסר.',
        traps: {1: 'כך בקוד הנכון.'},
      ),
      Question(
        'st-go',
        'מה צריך לבוא במקום סימן השאלה, כדי שהאוגר גם יספור וגם ייטען?',
        given: [
          Code.verilog('orGate o(go,load,?);\nregNbit #(WIDTH) r(out,value,go,\n  reset,clk);'),
        ],
        options: ['`Count`', '`UD`', '`Step`', '`down`'],
        answer: 0,
        why: 'האוגר משתנה כשטוענים או כשסופרים. הכיוון והגודל קובעים מה ייכנס, לא מתי.',
        traps: {1: 'אז הוא יזוז תמיד כש-UD=1, ולא ירד אף פעם.'},
      ),
      Question(
        'st-range',
        'המונה מתחיל מ-010. מה הוא סופר?',
        given: [
          Code.verilog('''
wire [2:0] e[2];
assign e[1] = 3'b010;
binaryAdder #(3) ba(,,e[0],q,
  3'b001,1'b0);
comparator #(3) com(,eq,,q,3'b110);
muxMulti #(1,3) mm(d,e,eq);'''),
        ],
        options: ['`2, 3, 4, 5, 6`', '`1, 2, 3, 4, 5, 6`', '`2, 3, 4, 5`', '`2, 4, 6`'],
        answer: 0,
        why: 'מוסיפים 1 בכל עלייה, וכש-q הוא 6 טוענים 2.',
        traps: {2: 'גם 6 מוצג: ההשוואה היא לערך הנוכחי.', 3: 'הקפיצה היא 1. ה-2 הוא הערך שנטען.'},
      ),
      Question(
        'st-seq',
        'אוגר של 4 ביטים מתחיל מ-0 וסופר בכל עלייה. אלה הקווים. מה יש ב-out אחרי כל עלייה?',
        given: [
          Grid([
            ['עלייה', '1', '2', '3', '4'],
            ['UD', '1', '1', '0', '0'],
            ['Step', '1', '1', '0', '1'],
          ], ltr: true),
        ],
        options: ['`5, 10, 9, 4`', '`5, 10, 11, 6`', '`1, 2, 7, 12`', '`5, 10, 5, 4`'],
        answer: 0,
        why: 'פעמיים למעלה ב-5, אחר כך למטה ב-1 ולמטה ב-5.',
        traps: {1: 'UD=0 יורד.', 3: 'בעלייה השלישית Step=0, ולכן הקפיצה היא 1.'},
      ),
    ],
    summary: 'מונה הוא אוגר, מחבר ומרבב. לרדת זה לחבר את המספר הנגדי, והאוגר נטען כשסופרים או כש-load דולק.',
  ),
  Lesson(
    41,
    'אוגר הזזה',
    Weight.must,
    'הרצאה 11',
    goal: 'להזיז ביטים שמאלה וימינה, ולקרוא שורה של register בלי להתבלבל בסדר הכניסות.',
    exams: ['2026 א, שאלה 1'],
    cover: Regs(['A'], [6], _shift, lines: ['shiftIn', 'left', 'right'], on: {'left'}, bits: 4),
    cards: [
      LessonCard('left ו-right', [
        P(
          'ב**אוגר הזזה** כל ביט עובר מקום אחד הצידה. ביט אחד נופל בקצה, ובקצה השני נכנס `shiftIn`:',
        ),
        Grid(
          [
            ['קו', 'out אחרי העלייה', 'מ-`0110` עם shiftIn=1'],
            ['left', 'ביט נכנס מימין', '`1101`'],
            ['right', 'ביט נכנס משמאל', '`1011`'],
          ],
          flex: [2, 4, 4],
        ),
        P('כמספרים בלי סימן, ברוחב n:'),
        M(r'left:\ \ 2\cdot out+shiftIn'),
        M(r'right:\ \ \left\lfloor\frac{out}{2}\right\rfloor+shiftIn\cdot 2^{n-1}'),
        P('עם shiftIn=0 שמאלה זה כפול 2, וימינה זה חלקי 2 בלי השארית.'),
      ], mark: Mark.definition),
      LessonCard('לנסות', [
        P('מדליקים left או right, לא את שניהם. shiftIn הוא הביט שנכנס:'),
        Regs(
          ['A'],
          [6],
          _shift,
          lines: ['shiftIn', 'left', 'right'],
          on: {'left'},
          bits: 4,
          say: _shiftSays,
        ),
        P('אחרי ארבע הזזות לא נשאר דבר מהערך המקורי: כל הביטים הגיעו מ-shiftIn.'),
      ], mark: Mark.example),
      LessonCard('הזזה היא רק חוטים', [
        P('אין כאן שום שער. כל ביט מחובר לשכן שלו:'),
        Code.verilog('''
assign shiftLeft[0] = shiftIn;
for (genvar i=0; i<WIDTH-1; i++)
  assign shiftLeft[i+1] = d[i];
assign shiftRight[WIDTH-1] = shiftIn;
for (genvar i=0; i<WIDTH-1; i++)
  assign shiftRight[i] = d[i+1];'''),
        P(
          'שתי התוצאות נכנסות לאותו מרבב רחב, ועכשיו יש לו חמישה ביטי בחירה: load, up, down, left, right. '
          'גם realLoad גדל, ל-or של חמישתם.',
        ),
      ], mark: Mark.notebook),
      LessonCard('הסדר של register', [
        P('זה האוגר המלא של הספרייה. בבחינה הוא מופיע בשורה אחת, והכול תלוי בסדר:'),
        Code.verilog('''
register #(N) r(out, in, shiftIn,
  right, left, down, up,
  load, reset, clk);'''),
        P(
          'קודם היציאה והכניסה של המספר. אחר כך ההזזות, אחריהן הספירה, ובסוף load, reset ו-clk. '
          'שימו לב: right לפני left, ו-down לפני up.',
        ),
        P(
          'רוב הקווים הם `1\'b0`. מוצאים את מה שאינו אפס, וסופרים מקומות מהסוף: clk, reset, load, up, down.',
        ),
      ], mark: Mark.notebook),
      LessonCard('שתי השורות מהבחינה', [
        P('מתוך שאלה 1 של 2026 א. מה כל אוגר יודע לעשות?'),
        Code.verilog('''
register #(W) sum(sumOut,N,1'b0,
  sumShift,1'b0,1'b0,1'b0,
  sumStart,1'b0,clk);
register #(W) i(iOut,W'(0),1'b0,
  1'b0,1'b0,1'b0,iInc,
  iClear,1'b0,clk);'''),
        Steps([
          Step(
            '`sum`: במקום של right יושב sumShift, ובמקום של load יושב sumStart. '
            'לכן sumStart טוען את N, ו-sumShift מזיז ימינה עם 0, כלומר מחלק ב-2.',
          ),
          Step(
            '`i`: במקום של up יושב iInc, ולכן הוא מוסיף 1. iClear יושב ב-load, וה-in הוא 0, '
            'ולכן הוא מאפס.',
          ),
        ]),
        P('אפשר לאפס גם דרך load, כשטוענים 0. זה לא באג. השאלה כולה בשיעור 48.'),
      ], mark: Mark.exam),
    ],
    questions: [
      Question(
        'sh-left',
        'אוגר של 4 ביטים מחזיק `1011`. מה יש בו אחרי left אחד עם shiftIn=0?',
        options: ['`0110`', '`0101`', '`0111`', '`10110`'],
        answer: 0,
        why: 'כל ביט זז שמאלה, ה-1 השמאלי נופל, ומימין נכנס 0.',
        traps: {1: 'זו הזזה ימינה.', 3: 'האוגר נשאר ברוחב 4.'},
      ),
      Question(
        'sh-serial',
        'אוגר של 4 ביטים מתחיל מ-`0000`, ו-left דולק. בארבע עליות shiftIn הוא `1, 0, 1, 1`. מה יש בו בסוף?',
        options: ['`1011`', '`1101`', '`1111`', '`0011`'],
        answer: 0,
        why: 'הביט הראשון שנכנס נדחף הכי שמאלה, ולכן הסדר נשמר.',
        traps: {1: 'כך אם right היה דולק.'},
      ),
      Question(
        'sh-div',
        'באוגר של 8 ביטים יש 45. מזיזים ימינה פעמיים עם shiftIn=0. מה יש בו?',
        options: ['11', '22', '180', '12'],
        answer: 0,
        why: r'$45/2$ בלי שארית הוא 22, ו-$22/2$ הוא 11.',
        traps: {1: 'זו רק הזזה אחת.', 3: 'חלוקה בהזזה לא מעגלת למעלה.'},
      ),
      Question(
        'sh-line',
        'מה עושה האוגר הזה כש-go דולק?',
        given: [
          Code.verilog('''
register #(8) r(out,in,1'b1,
  1'b0,go,1'b0,1'b0,
  init,1'b0,clk);'''),
        ],
        options: ['מזיז שמאלה ומכניס 1', 'מזיז ימינה ומכניס 1', 'יורד ב-1', 'טוען את in'],
        answer: 0,
        why: 'אחרי shiftIn, שהוא 1, באים right ואז left. go יושב במקום של left.',
        traps: {1: 'right הוא הראשון מבין השניים.', 3: 'זה מה ש-init עושה.'},
      ),
      Question(
        'sh-which',
        'צריך אוגר ש-a מאפס אותו ו-b מוריד ממנו 1. איזו שורה מתאימה?',
        given: [
          Code.verilog('''
// 1
register #(4) r(q,4'd0,1'b0,1'b0,1'b0,
  b,1'b0,1'b0,a,clk);
// 2
register #(4) r(q,4'd0,1'b0,1'b0,1'b0,
  1'b0,b,1'b0,a,clk);
// 3
register #(4) r(q,4'd1,1'b0,1'b0,1'b0,
  b,1'b0,a,1'b0,clk);
// 4
register #(4) r(q,4'd0,1'b0,b,1'b0,
  1'b0,1'b0,1'b0,a,clk);'''),
        ],
        options: ['שורה 1', 'שורה 2', 'שורה 3', 'שורה 4'],
        answer: 0,
        why: 'סופרים מהסוף: clk, reset, load, up, down. a צריך להיות שני מהסוף, ו-b חמישי.',
        traps: {1: 'שם b יושב ב-up.', 2: 'a טוען 1, לא 0.', 3: 'שם b יושב ב-right.'},
      ),
      Question(
        'sh-sign',
        'האוגר מחזיק מספר במשלים ל-2, ורוצים שהזזה ימינה תחלק אותו ב-2 גם כשהוא שלילי. מה מחברים ל-shiftIn?',
        options: ['`out[W-1]`', "`1'b0`", "`1'b1`", '`out[0]`'],
        answer: 0,
        why: 'ביט הסימן צריך להישאר כמו שהיה, ולכן מכניסים שוב אותו עצמו.',
        traps: {
          1: 'מספר שלילי יהפוך לחיובי.',
          2: 'מספר חיובי יהפוך לשלילי.',
          3: 'כך מקבלים סיבוב.',
        },
      ),
    ],
    summary: 'left הוא כפול 2 ו-right הוא חלקי 2, ו-shiftIn נכנס בקצה. הסדר ב-register: shiftIn, right, left, down, up, load, reset, clk.',
  ),
]);

const _ins = [5, 9, 2, 12];

/// Another number comes in every cycle.
List<int> _loads(List<int> r, Set<String> on) => [
  _ins[(_ins.indexOf(r[0]) + 1) % _ins.length],
  on.contains('load') ? r[0] : r[1],
];

String _loadSays(List<int> r, Set<String> on) => on.contains('load')
    ? 'load=1, ולכן בעלייה הבאה out יקבל ${r[0]}.'
    : 'load=0, ולכן בעלייה הבאה out יישאר ${r[1]}.';

String _reg1Says(Map<String, bool> v) => v['load']!
    ? 'load=1: המרבב מעביר את in, והוא יישמר בעלייה הבאה.'
    : 'load=0: המרבב מחזיר את q, ולכן הוא יישאר ${v['q']! ? 1 : 0}.';

/// The library's register, 4 bits wide. The first line that is on wins.
int register4(int v, Set<String> on, {int put = 0}) =>
    (on.contains('reset')
        ? 0
        : on.contains('load')
        ? put
        : on.contains('up')
        ? v + 1
        : on.contains('down')
        ? v - 1
        : on.contains('left')
        ? 2 * v + (on.contains('shiftIn') ? 1 : 0)
        : on.contains('right')
        ? v ~/ 2 + (on.contains('shiftIn') ? 8 : 0)
        : v) %
    16;

List<int> _upDown(List<int> r, Set<String> on) => [register4(r[0], on)];
List<int> _upDownIn(List<int> r, Set<String> on) => [r[0], register4(r[1], on, put: r[0])];

String _upDownSays(List<int> r, Set<String> on) => switch (on.length) {
  0 => 'אף קו לא דולק, ולכן A יישאר ${r[1]}.',
  1 => 'רק ${on.single} דולק, ולכן בעלייה הבאה A יהיה ${_upDownIn(r, on)[1]}.',
  _ => 'דולקים כמה קווים יחד. כך לא עושים: התוצאה תלויה במימוש.',
};

List<int> _steps(List<int> r, Set<String> on) => [
  !on.contains('Count')
      ? r[0]
      : (r[0] + (on.contains('Step') ? 5 : 1) * (on.contains('UD') ? 1 : -1)) % 16,
];

String _stepsSay(List<int> r, Set<String> on) => !on.contains('Count')
    ? 'Count=0, ולכן out יישאר ${r[0]}.'
    : '${on.contains('UD') ? 'למעלה' : 'למטה'} ב-${on.contains('Step') ? 5 : 1}: '
          'בעלייה הבאה out יהיה ${_steps(r, on)[0]}.';

List<int> _shift(List<int> r, Set<String> on) => [register4(r[0], on)];

String _shiftSays(List<int> r, Set<String> on) {
  final left = on.contains('left'), right = on.contains('right');
  final bit = on.contains('shiftIn') ? 1 : 0;
  return left && right
      ? 'left ו-right דולקים יחד. כך לא עושים: התוצאה תלויה במימוש.'
      : left
      ? 'left=1: הכול זז שמאלה, ומימין ייכנס $bit.'
      : right
      ? 'right=1: הכול זז ימינה, ומשמאל ייכנס $bit.'
      : 'שני הקווים כבויים, ולכן A יישאר ${r[0]}.';
}
