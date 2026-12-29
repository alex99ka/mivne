import '../model.dart';

/// 2026, second sitting. No lesson solves these, so that one paper is left to
/// try. The right option is not where the scanned version has it: there it is
/// always the first.
const paper26b = Paper('26b', '2026, מועד ב', [
  Problem(
    1,
    scans: [Shot('26b_q1', 'מבחן 2026 מועד ב, שאלה 1')],
    given: [
      P('נתון מימוש של רכיב שמייצר סדרה כלשהי של מספרים:'),
      Code.verilog('''
module Comp(output x2, x1, x0,
  input init, in1, in2, clk);
dffi dff3(q3,q3n,d3,1'b0,init,clk);
dffi dff2(q2,q2n,d2,1'b0,init,clk);
dffi dff1(q1,q1n,d1,1'b0,init,clk);
dffi dff0(q0,q0n,d0,init,1'b0,clk);
xorGate x(inXor, in1, in2);
assign d3 = q2;
mux21 m2(d2, inXor, q1, q0);
mux21 m1(d1, inXor, q0, q3);
mux21 m0(d0, inXor, q3, q1);
orGate cx2(x2, q2, q3);
orGate cx1(x1, q0, q1);
orGate cx0(x0, q1, q3);
endmodule'''),
      P('חותמות בשימוש:'),
      Code.verilog('''
dffi(output q, output qn, input d,
  input set, input reset, input clk);
mux21(output d, input Sel,
  input a, input b);'''),
      P('ב-mux21 התוצאה היא b אם `Sel=1`, והיא a אם `Sel=0`.'),
    ],
    lessons: [34],
    parts: [
      Part(
        'א',
        10,
        'איזו מהטענות הבאות היא הנכונה ביותר?',
        options: [
          r'הרכיב מייצר את הסדרה $(2,3,4,5)$ אם תוצאת ה-xor היא 1, ואת הסדרה $(2,4,5,3)$ אחרת.',
          r'הרכיב מייצר את הסדרה $(2,4,5,3)$ אם תוצאת ה-xor היא 1, ואת הסדרה $(2,3,4,5)$ אחרת.',
          r'הרכיב מייצר את הסדרה $(2,4,3,5)$ אם תוצאת ה-xor היא 1, ואת הסדרה $(2,5,3,4)$ אחרת.',
          r'הרכיב מייצר את הסדרה $(2,5,3,4)$ אם תוצאת ה-xor היא 1, ואת הסדרה $(2,4,3,5)$ אחרת.',
          'התשובות האחרות שגויות.',
        ],
        answer: 1,
        [
          P('בכל רגע רק אחד מ-q0 עד q3 הוא 1. קודם כותבים איזה מספר יוצא מכל מצב:'),
          Grid([
            ['דולק', 'x2 x1 x0', 'המספר'],
            ['q0', r'$0\ 1\ 0$', '2'],
            ['q1', r'$0\ 1\ 1$', '3'],
            ['q2', r'$1\ 0\ 0$', '4'],
            ['q3', r'$1\ 0\ 1$', '5'],
          ]),
          Steps([
            Step('מאיפה מתחילים: init נכנס ל-set רק ב-dff0, ולכן q0 נדלק והמספר הראשון הוא 2.'),
            Step(
              'xor הוא 1: בכל mux21 נבחר b, האחרון בסוגריים. '
                  r'למשל d2 מקבל את q0, כלומר $q_0\to q_2$. '
                  r'השורה של d3 היא בלי mux21, ותמיד $q_2\to q_3$.',
              r'q_0\to q_2\to q_3\to q_1\to q_0',
            ),
            Step('המספרים שיוצאים:', '(2,4,5,3)'),
            Step('xor הוא 0: נבחר a, השלישי בסוגריים.', r'q_0\to q_1\to q_2\to q_3\to q_0'),
            Step('המספרים שיוצאים:', '(2,3,4,5)'),
          ]),
          P(
            'שתי התשובות הראשונות כוללות את אותן סדרות בסדר הפוך. '
            'מי שמחליף בין a ל-b ב-mux21 מגיע לתשובה השגויה.',
          ),
        ],
      ),
    ],
  ),
  Problem(
    2,
    scans: [Shot('26b_q2', 'מבחן 2026 מועד ב, שאלה 2')],
    given: [
      P(
        'רוצים לממש רכיב שמקבל מספר חיובי `in[2:0]`, ומחזיר את הריבוע שלו (חזקת 2) ב-`out[5:0]`. '
        'ארבעה מימושים של הרכיב שחתימתו:',
      ),
      Code.verilog('''
module squarer(output [5:0] out,
  input [2:0] in);'''),
      P('**(a)**'),
      Code.verilog(_squareA),
      P('**(b)**'),
      Code.verilog(_squareB),
      P('**(c)**'),
      Code.verilog(_squareC),
      P('**(d)**'),
      Code.verilog(_squareD),
      P('חותמת בשימוש:'),
      Code.verilog(_adder),
    ],
    lessons: [14],
    parts: [
      Part(
        'א',
        10,
        'איזו מהטענות הבאות היא הנכונה ביותר?',
        options: [
          'מימושים (b) ו-(c) נכונים בלבד.',
          'מימוש (a) בלבד נכון.',
          'מימוש (d) בלבד נכון.',
          'מימוש (b) בלבד נכון.',
          'התשובות האחרות שגויות.',
        ],
        answer: 3,
        [
          P(
            'כופלים את in בעצמו כמו בכפל ארוך. כל ביט של in מחליט אם להוסיף עותק של in, '
            'מוזז שמאלה לפי המקום של הביט:',
          ),
          M(r'in^2=in_0\cdot in+in_1\cdot 2in+in_2\cdot 4in'),
          Steps([
            Step(
              'a הוא in בלי הזזה, ולכן הוא תלוי ב-`in[0]`. '
              'b הוא in מוזז באחד, ותלוי ב-`in[1]`. c הוא in מוזז בשניים, ותלוי ב-`in[2]`.',
            ),
            Step('ה-and בכל ביט משאיר את העותק או מאפס אותו, ושני מחברים מסכמים את שלושתם.'),
            Step('זה בדיוק (b). למשל עבור 5, שהוא 101, נשארים a ו-c:', r'000101+010100\to 011001'),
            Step('ואכן 011001 הוא 25.'),
          ]),
          P('לכל מימוש אחר יש קלט אחד שמפיל אותו:'),
          Grid(
            [
              ['', 'מה שונה', 'למשל'],
              ['a', '`in[0]` ו-`in[2]` התחלפו', '001: יוצא 4 ולא 1'],
              ['b', 'כלום', 'נכון בכל 8 הקלטים'],
              ['c', 'c מוזז רק באחד', '100: יוצא 8 ולא 16'],
              ['d', 'b1 לא נכנס לסכום', '010: יוצא 0 ולא 4'],
            ],
            flex: [1, 5, 5],
          ),
          P(
            'ב-(d) ההבדל נמצא רק בשורה האחרונה: המחבר השני מקבל את a1 במקום את sum1. '
            'לכן עוברים על כל שורה עד הסוף.',
          ),
        ],
      ),
    ],
  ),
  Problem(
    3,
    scans: [Shot('26b_q3', 'מבחן 2026 מועד ב, שאלה 3')],
    fix:
        'כתוב שבכל עיגול יש "פלט/שם המצב". בשרטוטים הסדר הפוך: '
        'קודם שם המצב, למשל A, ואחריו הפלט, למשל 00.',
    given: [
      P(
        'יש לבנות מכונת מצבים שמקבלת כקלט בכל פעם ביט בודד x, ומוציאה כפלט זוג ביטים `y[1:0]`. '
        'הביט x מתווסף למספר שנבנה עד כה **מימין**, ומהווה מספר בינארי. '
        'המכונה מחזירה ב-y את **שארית החלוקה ב-4** של המספר שנבנה עד כה.',
      ),
      P(
        'לדוגמה, אם הקלט עד עכשיו היה 10011 והקלט החדש הוא 0, נוצר המספר 100110. '
        'הפלט יהיה 10, כי שארית החלוקה של 100110 ב-4 היא 10.',
      ),
      P('השרטוטים מתארים מכונה מסוג Moore. המצב ההתחלתי הוא A.'),
      P('**(a)**'),
      Machine(
        _four,
        [
          Move(0, 0, '0'), Move(0, 1, '1'), Move(1, 2, '0'), Move(1, 3, '1'), //
          Move(2, 2, '0'), Move(2, 1, '1'), Move(3, 0, '0'), Move(3, 3, '1'),
        ],
        input: 'x',
        at: _square,
        play: false,
      ),
      P('**(b)**'),
      Machine(_four, _mod4, input: 'x', at: _square, play: false),
      P('**(c)**'),
      Machine(
        _four,
        [
          Move(0, 1, '0'), Move(0, 0, '1'), Move(1, 3, '0'), Move(1, 2, '1'), //
          Move(2, 1, '0'), Move(2, 0, '1'), Move(3, 3, '0'), Move(3, 2, '1'),
        ],
        input: 'x',
        at: _square,
        play: false,
      ),
      P('**(d)**'),
      Machine(
        _four,
        [
          Move(0, 1, '0'), Move(0, 0, '1'), Move(1, 3, '0'), Move(1, 2, '1'), //
          Move(2, 1, '0'), Move(2, 2, '1'), Move(3, 3, '0'), Move(3, 0, '1'),
        ],
        input: 'x',
        at: _square,
        play: false,
      ),
    ],
    lessons: [35],
    parts: [
      Part(
        'א',
        10,
        'איזה מהשרטוטים מתאר בצורה הנכונה ביותר את המערכת המבוקשת?',
        options: [
          'שרטוט (b) הוא הנכון.',
          'שרטוט (d) הוא הנכון.',
          'שרטוט (a) הוא הנכון.',
          'שרטוט (c) הוא הנכון.',
          'התשובות האחרות שגויות.',
        ],
        answer: 0,
        [
          P(
            'שארית בחלוקה ב-4 היא פשוט שני הביטים האחרונים של המספר. '
            'לכן המצב זוכר אותם: A הוא 00, ‏B הוא 01, ‏C הוא 10 ו-D הוא 11.',
          ),
          P('כשנכנס ביט חדש מימין, הביט השמאלי מבין השניים נשכח:'),
          M(r'(b_1,b_0)\to(b_0,x)'),
          Steps([
            Step(
              'מ-A, שהוא 00: עם 0 נשארים ב-00, ועם 1 עוברים ל-01. ב-(c) וב-(d) זה הפוך, והם נפסלים.',
            ),
            Step('מ-B, שהוא 01: עם 0 עוברים ל-10, ועם 1 ל-11. כך גם ב-(a) וגם ב-(b).'),
            Step('מ-C, שהוא 10: עם 0 עוברים ל-00. ב-(a) נשארים ב-C, והוא נפסל.'),
            Step('נשאר (b). מ-C עם 1 ל-01, ומ-D, שהוא 11, ל-10 או ל-11. הכול מתאים.'),
          ]),
          P('כך (b) עובד. אפשר להכניס את 100110 מהדוגמה, ולקבל 2:'),
          Machine(_four, _mod4, input: 'x', at: _square, shown: _decimal),
        ],
      ),
    ],
  ),
  Problem(
    4,
    scans: [Shot('26b_q4', 'מבחן 2026 מועד ב, שאלה 4')],
    given: [
      P(
        'נתון המימוש הבא לרכיב encoder, המקבל `d[7:0]` ומוציא `sel[2:0]`. '
        'המספרים בצד הם מספרי השורות בשאלון:',
      ),
      Code.verilog('''
module encoder(output [2:0] sel, // 1
  input [7:0] d);
for (genvar b = 0; b < 3; b++)   // 2
begin
  wire [7:0] consider;           // 3
  for (genvar i = 0; i < 8; i++) // 4
  begin
    if ((i & (2**b)) == 0)       // 5
      assign consider[i] = 1'b0; // 6
    else                         // 7
      assign consider[i] = d[i]; // 8
  end                            // 9
  orMulti #(8) o(sel[b],         // 10
    consider);
end                              // 11
endmodule                        // 12'''),
    ],
    lessons: [24],
    parts: [
      Part(
        'א',
        10,
        'איזו מהטענות הבאות היא הנכונה ביותר?',
        options: [
          'מימוש הרכיב נכון במלואו מלבד שורה 8.',
          'מימוש הרכיב נכון מלבד שורה 10.',
          'מימוש הרכיב נכון במלואו.',
          'מימוש הרכיב נכון מלבד שורות 5 ו-8.',
          'התשובות האחרות שגויות.',
        ],
        answer: 2,
        [
          P(
            'encoder עושה את ההפך מ-decoder: בדיוק אחד מהקווים של d הוא 1, '
            'והיציאה sel היא **המספר** של הקו הזה בבינארי.',
          ),
          P('לכן ביט b של sel צריך להיות 1 כשהקו שדולק הוא מספר שביט b שלו הוא 1:'),
          Grid(
            [
              ['ביט', 'or על הקווים'],
              ['`sel[0]`', '`d[1], d[3], d[5], d[7]`'],
              ['`sel[1]`', '`d[2], d[3], d[6], d[7]`'],
              ['`sel[2]`', '`d[4], d[5], d[6], d[7]`'],
            ],
            flex: [2, 5],
          ),
          Steps([
            Step('שורה 2: סיבוב אחד לכל ביט של sel. נכון.'),
            Step(
              'שורה 5: `2**b` הוא מספר שרק ביט b שלו דולק. ה-and עם i בודק אם ביט b של i הוא 0. נכון.',
            ),
            Step('שורות 6 ו-8: קו שלא שייך לביט הזה מוחלף ב-0, וקו ששייך נכנס כמו שהוא. נכון.'),
            Step('שורה 10: or על שמונת הקווים שנשארו. נכון.'),
            Step(
              'בדיקה עם קו 6 דולק. 6 הוא 110, ולכן הוא נכנס ל-or של ביט 1 ושל ביט 2 ולא של ביט 0:',
              'sel=110',
            ),
          ]),
          P(
            'הקוד יוצר שלושה חוטי consider שונים, אחד בכל סיבוב, ולכן אין התנגשות ביניהם. '
            'כל השורות נכונות.',
          ),
        ],
      ),
    ],
  ),
  Problem(
    5,
    scans: [
      Shot('26b_q5', 'מבחן 2026 מועד ב, שאלה 5'),
      Shot('26b_q5c', 'מבחן 2026 מועד ב, שאלה 5: הקוד'),
    ],
    given: [
      P('נתון המימוש הבא לרגיסטר שמקבל את קווי הבקרה Count, ‏UD ו-Step ומתנהג כך:'),
      P('אם `Count = 0` המונה לא משתנה, ואם `Count = 1` המונה משתנה.'),
      P('אם `UD = 0` המונה מונה כלפי מטה, ואם `UD = 1` כלפי מעלה.'),
      P('אם `Step = 0` המונה מונה בקפיצות של 1, ואם `Step = 1` בקפיצות של 6.'),
      P(
        'למשל, הפעלה של רגיסטר שכבר מכיל את הערך 9 עם `Step=1, UD=0, Count=1` תוריד 6 מהערך השמור, '
        'והערך החדש יהיה 3. שאר האפשרויות, כמו load ו-reset, מתנהגות כמו ברגיסטר רגיל.',
      ),
      Code.verilog(
        '''
module registerStep6
  #(parameter WIDTH=1)(
  output [WIDTH-1:0] out,
  input [WIDTH-1:0] in, input Count,
  input UD, input Step, input load,
  input reset, input clk);
wire realLoad;
wire [WIDTH-1:0] d, value;
regNbit #(WIDTH) rN(d, value,
  realLoad, reset, clk);
assign out = d;
orGate o(realLoad, load, Count);

wire [3:0] sel;
wire [WIDTH-1:0] options [15:0];
muxMulti #(4,WIDTH) m1(value,
  options, sel);
assign sel[3] = load;
assign sel[2] = Count;
assign sel[1] = UD;
assign sel[0] = Step;

wire [WIDTH-1:0] oneMore, sixMore;
wire [WIDTH-1:0] oneLess, sixLess;
for (genvar i = 8; i < 16; i++)
  assign options[i] = in;
assign options[7] = sixMore;
assign options[6] = oneMore;
assign options[5] = sixLess;
assign options[4] = oneLess;
for (genvar i = 0; i < 4; i++)
  assign options[i] = d;

// (A) update oneMore
binaryAdder #(WIDTH) ba2(,, sixMore,
  d, {{WIDTH-3{1'b0}},3'b110}, 1'b0);
binaryAdder #(WIDTH) ba3(,, oneLess,
  d, {{WIDTH{1'b1}}}, 1'b0);
// (B) update sixLess
endmodule''',
        marked: {34, 39},
      ),
      P('חותמות בשימוש:'),
      Code.verilog('''
$_adder

module muxMulti
  #(parameter SEL=1, WIDTH=1)(
  output [WIDTH-1:0] out,
  input [WIDTH-1:0] in [2**SEL-1:0],
  input [SEL-1:0] sel);

module regNbit
  #(parameter WIDTH=1)(
  output [WIDTH-1:0] out,
  input [WIDTH-1:0] in, input load,
  input reset, input clk);'''),
    ],
    lessons: [40, 21],
    parts: [
      Part(
        'א',
        10,
        'במה מחליפים את (A) ואת (B)? איזו מהטענות הבאות היא הנכונה ביותר?',
        options: [
          '''את (A) ואת (B), לפי הסדר, בשורות:
binaryAdder #(WIDTH) ba1(,, oneMore,
  d, {{WIDTH-1{1'b0}},1'b1}, 1'b0);
binaryAdder #(WIDTH) ba4(,, sixLess,
  d, {{WIDTH-3{1'b1}},3'b110}, 1'b0);''',
          '''את (A) ואת (B), לפי הסדר, בשורות:
binaryAdder #(WIDTH) ba1(,, oneMore,
  d, {{WIDTH{1'b0}},1'b1}, 1'b0);
binaryAdder #(WIDTH) ba4(,, sixLess,
  d, {{WIDTH-3{1'b1}},3'b110}, 1'b0);''',
          '''את (A) ואת (B), לפי הסדר, בשורות:
binaryAdder #(WIDTH) ba1(,, oneMore,
  d, {{WIDTH{1'b0}},1'b1}, 1'b0);
binaryAdder #(WIDTH) ba4(,, sixLess,
  d, {{WIDTH-3{1'b1}},3'b010}, 1'b0);''',
          '''את (A) ואת (B), לפי הסדר, בשורות:
binaryAdder #(WIDTH) ba1(,, oneMore,
  d, {{WIDTH-1{1'b0}},1'b1}, 1'b0);
binaryAdder #(WIDTH) ba4(,, sixLess,
  d, {{WIDTH-3{1'b1}},3'b010}, 1'b0);''',
          'התשובות האחרות שגויות.',
        ],
        answer: 3,
        [
          P(
            'שתי השורות מחברות מספר קבוע ל-d, ולקבוע צריכים להיות בדיוק WIDTH ביטים. '
            r'ב-(A) הקבוע הוא 1, וב-(B) הוא $-6$ במשלים ל-2.',
          ),
          Steps([
            Step(
              'הקבוע 1: ביט אחד של 1, ומשמאלו אפסים. סך הכול WIDTH ביטים, ולכן יש WIDTH-1 אפסים: '
              "`{{WIDTH-1{1'b0}},1'b1}`.",
            ),
            Step(
              r'הקבוע $-6$: כותבים 6, הופכים ומוסיפים 1. למשל בחמישה ביטים:',
              r'00110\to 11001\to 11010',
            ),
            Step(
              'שלושת הביטים הימניים הם 010, וכל מה שמשמאלם 1, בכל רוחב: '
              "`{{WIDTH-3{1'b1}},3'b010}`.",
            ),
            Step(
              'בדיקה עם הדוגמה שבשאלה, 9 פחות 6 בארבעה ביטים. הנשא האחרון נזרק:',
              r'1001+1010\to 1\,0011',
            ),
            Step('נשאר 0011, שהוא 3, כמו שכתוב בשאלה.'),
          ]),
          P(
            "**הטעות של `3'b110`.** זה הסוף של 6 עצמו. עם אחדות משמאל יוצא 11110, "
            r'שהוא $-2$ ולא $-6$.',
          ),
          P(
            "**הטעות של `WIDTH{1'b0}`.** יחד עם ה-1 יוצאים WIDTH+1 ביטים, אחד יותר מהרוחב של המחבר. "
            'הכלי יחתוך את הביט העודף ויזהיר, אבל זה לא הקוד הנכון ביותר.',
          ),
        ],
      ),
    ],
  ),
  Problem(
    6,
    scans: [],
    given: [
      P(
        'נתון רוחב כתובת מעבד בגודל 32 ביטים ורוחב מילת מעבד בגודל 32 ביטים. '
        'כמו כן נתון זיכרון מטמון בשיטת המיפוי הישיר עם 16 מילות מחשב, ורוחב פס הנתונים הוא 32 ביטים.',
      ),
    ],
    lessons: [78],
    parts: [
      Part(
        'א',
        10,
        'כמה ביטים יש בזיכרון המממש את המטמון?',
        options: ['896 ביטים.', '944 ביטים.', '880 ביטים.', '928 ביטים.', 'התשובות האחרות שגויות.'],
        answer: 1,
        [
          Steps([
            Step('רוחב הפס הוא גודל הבלוק. בבתים, ומכאן ה-offset:', r'\frac{32}{8}=4=2^2'),
            Step('בלוק הוא מילה אחת. לכן יש 16 בלוקים, ומכאן ה-index:', '16=2^4'),
            Step('ה-tag הוא מה שנשאר מהכתובת:', r'32-4-2=26'),
            Step('בכל שורה: הנתונים, ה-tag וביט valid אחד:', r'32+26+1=59'),
            Step('ובכל המטמון:', r'16\cdot59=944'),
          ]),
          P('מאיפה באו המספרים האחרים:'),
          Grid(
            [
              ['תשובה', 'חישוב', 'הטעות'],
              ['928', r'$16\cdot(32+26)$', 'שכחו valid'],
              ['896', r'$16\cdot(32+23+1)$', 'offset של 5 ביטים'],
              ['880', r'$16\cdot(32+23)$', 'שתיהן יחד'],
            ],
            flex: [3, 6, 4],
          ),
          P(
            'ה-offset בוחר **בית** בתוך הבלוק, ולכן הוא 2 ולא 5. '
            'מי שסופר 32 ביטים מקבל tag של 23.',
          ),
        ],
      ),
    ],
  ),
  Problem(
    7,
    scans: [],
    given: [
      P(
        'תוכנית קוראת מילים מהזיכרון לפי רשימת הכתובות הבאה, משמאל לימין. '
        'רוחב כתובת מעבד 64 ביטים ורוחב מילת מעבד 64 ביטים.',
      ),
      Code('0x204, 0x220, 0x201, 0x244,\n0x226, 0x260, 0x205, 0x240'),
      P(
        'נתון זיכרון מטמון אסוציאטיבי מלא, שבו גודל בלוק הוא מילה ויש סך הכול 4 בלוקים. '
        'המטמון משתמש ב-LRU.',
      ),
    ],
    lessons: [79],
    parts: [
      Part(
        'א',
        10,
        'עבור רשימת הכתובות למעלה, כמה hits וכמה misses היו?',
        options: [
          '`4 hits, 4 misses`',
          '`5 hits, 3 misses`',
          '`2 hits, 6 misses`',
          '`6 hits, 2 misses`',
          'התשובות האחרות שגויות.',
        ],
        answer: 0,
        [
          Steps([
            Step('מילה היא 8 בתים, וזה גודל הבלוק. לכן ה-offset הוא 3 ביטים:', '8=2^3'),
            Step(
              'במטמון אסוציאטיבי מלא אין index. מוחקים את ה-offset, '
              'ומקבלים את הכתובת שבה הבלוק מתחיל. למשל `0x226` נמצאת בבלוק של `0x220`.',
            ),
            Step('הבלוקים לפי הסדר, שתי הספרות הימניות בלבד:', r'00,20,00,40,20,60,00,40'),
            Step('יש רק ארבעה בלוקים שונים, וארבעה מקומות. שום בלוק לא יוצא.'),
            Step('לכן כל בלוק הוא פספוס בפעם הראשונה, ופגיעה אחריה:', r'8-4=4'),
          ]),
          CacheRun.full(
            [0x204, 0x220, 0x201, 0x244, 0x226, 0x260, 0x205, 0x240],
            blocks: 4,
            bytes: 8,
          ),
          P('LRU לא נכנס כאן לפעולה בכלל. כדאי לבדוק את זה לפני שמתחילים לעקוב אחרי הסדר.'),
        ],
      ),
    ],
  ),
  Problem(
    8,
    scans: [Shot('26b_q8', 'מבחן 2026 מועד ב, שאלה 8')],
    given: [
      P('נתון המבנה הבא בשפת C, ומטריצה ריבועית של מבנים כאלה:'),
      Code.c('''
struct data {
  short s1;
  short s2;
  short s3;
  char c1;
  char c2;
};
struct data mat[n][n];'''),
      P('mat נמצא ב-`a0`, ‏n ב-`a1`, ‏i ב-`t0` ו-j ב-`t1`. יש להציב לאוגר `s0` את `mat[i][j].c2`.'),
      P('**(a)**'),
      Code.asm('''
mul  t6, t1, a1
add  t6, t6, t0
addi t5, x0, 8
mul  t6, t6, t5
add  t6, t6, a0
lb   s0, 7(t6)'''),
      P('**(b)**'),
      Code.asm('''
mul  t6, t0, a1
add  t6, t6, t1
addi t5, x0, 8
mul  t6, t6, t5
add  t6, t6, a0
lb   s0, 7(t6)'''),
      P('**(c)**'),
      Code.asm('''
mul  t6, t0, a1
add  t6, t6, t1
addi t5, x0, 8
mul  t6, t6, t5
add  t6, t6, a0
lb   s0, 0(t6)'''),
      P('**(d)**'),
      Code.asm('''
mul  t6, t0, a1
add  t6, t6, t1
addi t5, x0, 7
mul  t6, t6, t5
add  t6, t6, a0
lb   s0, 8(t6)'''),
    ],
    lessons: [62],
    parts: [
      Part(
        'א',
        10,
        'מהי הטענה הנכונה ביותר?',
        options: [
          'רק קטע קוד (a) מבצע זאת.',
          'רק קטע קוד (c) מבצע זאת.',
          'רק קטע קוד (b) מבצע זאת.',
          'רק קטע קוד (d) מבצע זאת.',
          'ישנם שני קטעי קוד בדיוק המבצעים זאת.',
          'התשובות האחרות שגויות.',
        ],
        answer: 2,
        [
          P('קודם פורשים את ה-struct בזיכרון. short הוא 2 בתים ו-char הוא בית אחד:'),
          Grid([
            ['שדה', 'גודל', 'היסט'],
            ['s1', '2', '0'],
            ['s2', '2', '2'],
            ['s3', '2', '4'],
            ['c1', '1', '6'],
            ['c2', '1', '7'],
          ]),
          Steps([
            Step(
              'סך הכול 8 בתים, וזה מתחלק ב-2, הגודל של short. לכן אין ריפוד, וגודל האיבר הוא 8.',
            ),
            Step('ההיסט של c2 בתוך האיבר הוא 7. הכתובת שלו:', r'mat+8\cdot(i\cdot n+j)+7'),
            Step(
              'i נמצא ב-`t0`, ולכן הכפל הראשון הוא `mul t6, t0, a1`. ב-(a) הכפילו את j, והוא נפסל.',
            ),
            Step('הכפל בגודל האיבר הוא ב-8. ב-(d) כפלו ב-7, והוא נפסל.'),
            Step('ההיסט ב-`lb` הוא 7. ב-(c) ההיסט 0 טוען את הבית הראשון של s1, והוא נפסל.'),
            Step('רק (b) מתאים. ו-`lb` היא הפקודה הנכונה, כי char הוא בית אחד.'),
          ]),
          P('(d) מחליף בין שני המספרים של השאלה: 8 הוא גודל האיבר, ו-7 הוא המקום של c2 בתוכו.'),
        ],
      ),
    ],
  ),
  Problem(
    9,
    scans: [Shot('26b_q9', 'מבחן 2026 מועד ב, שאלה 9')],
    given: [
      P('קטע קוד של הפונקציה sum_array בשפת C:'),
      Code.c('''
long long sum_array(
    long long* arr, long long n) {
  if (n == 0)
    return 0;
  return sum_array(arr, n - 1)
    + arr[n - 1];
}'''),
      P('וקוד האסמבלי שנוצר ממנו, כשחסרות שתי השורות שמסומנות ב-(1) וב-(2):'),
      Code.asm('''
sum_array:
      bne  a1, zero, else
      addi a0, zero, 0
      jalr zero, 0(ra)
else:
      addi sp, sp, -24
      sd   ra, 0(sp)
      sd   a0, 8(sp)
      sd   a1, 16(sp)

      addi a1, a1, -1
      jal  ra, sum_array
      addi t0, a0, 0

      ld   a1, 16(sp)
      addi t1, a1, -1
(1)   ????

      ld   a0, 8(sp)
      add  t2, t2, a0
      ld   t2, 0(t2)

(2)   ????
      ld   ra, 0(sp)
      addi sp, sp, 24
      jalr zero, 0(ra)'''),
    ],
    lessons: [64],
    parts: [
      Part(
        'א',
        10,
        'איזו מבין הטענות הבאות היא הנכונה ביותר?',
        options: [
          '''מחליפים את (1) ואת (2) בפקודות הבאות:
(1) slli t2, t1, 8
(2) add  a0, a0, t2''',
          '''מחליפים את (1) ואת (2) בפקודות הבאות:
(1) slli t2, t1, 2
(2) add  a0, t0, t1''',
          '''מחליפים את (1) ואת (2) בפקודות הבאות:
(1) slli t2, t1, 4
(2) add  a0, t0, a1''',
          '''מחליפים את (1) ואת (2) בפקודות הבאות:
(1) slli t2, t1, 3
(2) add  a0, t0, t2''',
          'התשובות האחרות שגויות.',
        ],
        answer: 3,
        [
          P('רושמים מה יש בכל אוגר אחרי הקריאה הרקורסיבית:'),
          Grid(
            [
              ['אוגר', 'מה יש בו'],
              ['`t0`', 'הסכום של n-1 האיברים הראשונים'],
              ['`a1`', 'n, שנטען מהמחסנית'],
              ['`t1`', 'n-1'],
            ],
            flex: [1, 4],
          ),
          Steps([
            Step(
              'אחרי (1) מחברים את `t2` לכתובת של המערך וטוענים משם. '
              'לכן `t2` צריך להיות המרחק בבתים עד `arr[n-1]`.',
            ),
            Step('long long הוא 8 בתים, והזזה ב-3 היא כפל ב-8: `slli t2, t1, 3`.', r'2^3=8'),
            Step('הטעינה כותבת ל-`t2` את הערך של `arr[n-1]`.'),
            Step('ב-(2) מחברים את הסכום ואת האיבר, והתוצאה חוזרת ב-`a0`: `add a0, t0, t2`.'),
          ]),
          P('מה לא בסדר באחרות:'),
          Grid(
            [
              ['ההזזה', 'החיבור'],
              ['ב-8: כפל ב-256', '`a0` הוא כתובת המערך, ולא סכום'],
              ['ב-2: כפל ב-4', '`t1` הוא n-1, ולא האיבר'],
              ['ב-4: כפל ב-16', '`a1` הוא n'],
            ],
            flex: [2, 3],
          ),
          P('מספר ההזזות הוא ה-log של גודל האיבר, ולא הגודל עצמו. לכן 3 ולא 8.'),
        ],
      ),
    ],
  ),
  Problem(
    10,
    scans: [],
    given: [P('נתון ייצוג של פקודת אסמבלי בשפת מכונה, בבסיס 16:'), Code('0x0142C4B3')],
    lessons: [68],
    parts: [
      Part(
        'א',
        10,
        'מהי פקודת האסמבלי המתאימה לייצוג הזה?',
        options: [
          '`xor x20, x9, x5`',
          '`xor x9, x5, x20`',
          '`xor x5, x9, x20`',
          '`xor x20, x5, x9`',
          'התשובות האחרות שגויות.',
        ],
        answer: 1,
        [
          Steps([
            Step(
              'כותבים כל ספרה הקסדצימלית בארבעה ביטים:',
              r'\begin{array}{l}0000\ 0001\ 0100\ 0010\\1100\ 0100\ 1011\ 0011\end{array}',
            ),
            Step('שבעת הביטים הימניים הם ה-opcode. זה סוג R, של פקודות בין אוגרים:', '0110011'),
            Step(
              'חותכים לפי סוג R, מימין לשמאל: 7, ‏5, ‏3, ‏5, ‏5 ו-7 ביטים.',
              r'0000000\,|\,10100\,|\,00101\,|\,100\,|\,01001\,|\,0110011',
            ),
            Step('rd הוא 01001, כלומר x9. ‏rs1 הוא 00101, כלומר x5. ‏rs2 הוא 10100, כלומר x20.'),
            Step('funct3 הוא 100 ו-funct7 הוא 0. זה xor.'),
          ]),
          Word('xor x9, x5, x20'),
          P(
            'בפקודה כתובה היעד ראשון: rd, ‏rs1, ‏rs2. במספר הסדר הפוך, ו-rs2 הוא השמאלי. '
            'זו הטעות שמובילה ל-`xor x20, x5, x9`.',
          ),
        ],
      ),
    ],
  ),
]);

String _decimal(String bits) => '${int.parse(bits, radix: 2)}';

const _four = [('A', '00'), ('B', '01'), ('C', '10'), ('D', '11')];
const _square = [(0.0, 0.0), (4.8, 0.0), (0.0, 4.2), (4.8, 4.2)];
const _mod4 = [
  Move(0, 0, '0'), Move(0, 1, '1'), Move(1, 2, '0'), Move(1, 3, '1'), //
  Move(2, 0, '0'), Move(2, 1, '1'), Move(3, 2, '0'), Move(3, 3, '1'),
];

const _adder = '''
module binaryAdder
  #(parameter WIDTH=1)(
  output cOut, output v,
  output [WIDTH-1:0] sum,
  input [WIDTH-1:0] x,
  input [WIDTH-1:0] y, input cIn);''';

const _squareA = '''
wire [5:0] a, a1, b, b1, c, c1;
wire [5:0] sum1;
assign a = {3'b000, in};
for (genvar i = 0; i < 6; i = i + 1)
  andGate and0(a1[i], a[i], in[2]);
assign b = {2'b00, in, 1'b0};
for (genvar i = 0; i < 6; i = i + 1)
  andGate and1(b1[i], b[i], in[1]);
assign c = {1'b0, in, 2'b00};
for (genvar i = 0; i < 6; i = i + 1)
  andGate and2(c1[i], c[i], in[0]);
binaryAdder #(6) ba0(,,sum1,
  a1, b1, 1'b0);
binaryAdder #(6) ba1(,,out,
  sum1, c1, 1'b0);''';
const _squareB = '''
wire [5:0] a, a1, b, b1, c, c1;
wire [5:0] sum1;
assign a = {3'b000, in};
for (genvar i = 0; i < 6; i = i + 1)
  andGate and0(a1[i], a[i], in[0]);
assign b = {2'b00, in, 1'b0};
for (genvar i = 0; i < 6; i = i + 1)
  andGate and1(b1[i], b[i], in[1]);
assign c = {1'b0, in, 2'b00};
for (genvar i = 0; i < 6; i = i + 1)
  andGate and2(c1[i], c[i], in[2]);
binaryAdder #(6) ba0(,,sum1,
  a1, b1, 1'b0);
binaryAdder #(6) ba1(,,out,
  sum1, c1, 1'b0);''';
const _squareC = '''
wire [5:0] a, a1, b, b1, c, c1;
wire [5:0] sum1;
assign a = {3'b000, in};
for (genvar i = 0; i < 6; i = i + 1)
  andGate and0(a1[i], a[i], in[0]);
assign b = {2'b00, in, 1'b0};
for (genvar i = 0; i < 6; i = i + 1)
  andGate and1(b1[i], b[i], in[1]);
assign c = {2'b00, in, 1'b0};
for (genvar i = 0; i < 6; i = i + 1)
  andGate and2(c1[i], c[i], in[2]);
binaryAdder #(6) ba0(,,sum1,
  a1, b1, 1'b0);
binaryAdder #(6) ba1(,,out,
  sum1, c1, 1'b0);''';
const _squareD = '''
wire [5:0] a, a1, b, b1, c, c1;
wire [5:0] sum1;
assign a = {3'b000, in};
for (genvar i = 0; i < 6; i = i + 1)
  andGate and0(a1[i], a[i], in[0]);
assign b = {2'b00, in, 1'b0};
for (genvar i = 0; i < 6; i = i + 1)
  andGate and1(b1[i], b[i], in[1]);
assign c = {1'b0, in, 2'b00};
for (genvar i = 0; i < 6; i = i + 1)
  andGate and2(c1[i], c[i], in[2]);
binaryAdder #(6) ba0(,,sum1,
  a1, b1, 1'b0);
binaryAdder #(6) ba1(,,out,
  a1, c1, 1'b0);''';
