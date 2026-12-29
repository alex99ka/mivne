<div dir="rtl">

# מבנה המחשב

אפליקציית לימוד למבחן ב"מבנה המחשב". אני לומד באקדמית תל אביב-יפו, ובניתי אותה לקראת המבחן. היא חינמית, בעברית, ועובדת בלי אינטרנט ובלי הרשמה.

## התקנה

| | קובץ | איך מתקינים |
|---|---|---|
| **אנדרואיד** | [mivne-1.0.0.apk](https://github.com/alex99ka/mivne/releases/download/1.0.0/mivne-1.0.0.apk) | פותחים את הקובץ, מאשרים התקנה ממקור לא מוכר ומתקינים |
| **Windows** | [mivne-setup-1.0.0.exe](https://github.com/alex99ka/mivne/releases/download/1.0.0/mivne-setup-1.0.0.exe) | מפעילים את הקובץ. הוא לא חתום, ולכן Windows מזהיר: "מידע נוסף" ואז "הפעל בכל זאת" |

גרסאות חדשות מופיעות ב[דף הגרסאות](https://github.com/alex99ka/mivne/releases). מתקינים אותן מעל הקיימת, וההתקדמות נשמרת.

אין גרסה לאייפון.

## מה יש באפליקציה

<p>
<img src="docs/images/home.webp" width="170" alt="מסך הבית: הקצב מול תאריך המבחן ומפת השיעורים">
<img src="docs/images/circuit.webp" width="170" alt="עמוד בשיעור: מעגל שנוגעים בו ורואים מה יוצא">
<img src="docs/images/machine.webp" width="170" alt="מכונת מצבים שרצה לפי שעון, ליד הקוד שלה">
<img src="docs/images/exams.webp" width="170" alt="מבחני העבר ומה נשאל בהם">
</p>

- **90 שיעורים של עשר דקות** על כל חומר הקורס, עם צילומים מהשקפים. במעגלים, במכונות המצבים ובמטמון נוגעים ורואים מה קורה.
- **מבחני עבר:** 2026 מועד א׳ ומועד ב׳, כשאלות אמריקאיות עם שעון, ציון ופתרון מלא לכל שאלה.
- **חזרה מרווחת:** כל שאלה חוזרת אחרי 1, 3, 7 ו-14 ימים. טעות חוזרת מחר.
- **קצב:** מסך הבית אומר אם עומדים בזמן, ביתרון או בפיגור מול תאריך המבחן.
- **מושגים:** לחיצה על מושג בתוך שיעור פותחת הסבר קצר, ומשם את ההגדרה המלאה.
- **"שאל את Claude":** שולח שאלה שלמה, עם ההקשר והתמונות, לאפליקציית Claude.

## טלפון ומחשב

ההתקדמות נשמרת רק במכשיר. כדי להמשיך במכשיר אחר: הגדרות, "שמירת ההתקדמות לקובץ", שולחים את הקובץ למכשיר השני, ושם הגדרות, "פתיחת קובץ התקדמות". מה שנלמד בשני המכשירים מתחבר.

## קרדיט

השיעורים נכתבו לפי הקורס של ד״ר כרמי מרימוביץ. צילומי השקפים ושאלות המבחנים הם של צוות הקורס, ושני איורים בשיעורי הזיכרון הם מהשקפים של הספר Computer Organization and Design. כל הזכויות על החומר שמורות לבעליהן.

זה פרויקט של סטודנט, ולא פרסום רשמי של המרצה או של המכללה. ההסברים והפתרונות נכתבו כאן, והאחריות לטעויות בהם היא שלי. מצאתם טעות? אפשר לפתוח [Issue](https://github.com/alex99ka/mivne/issues).

</div>

## Work on it

Flutter, made with the `course-app` skill from the engine of [`tadar`](https://github.com/alex99ka/tadar).

```sh
flutter pub get
flutter analyze
flutter test          # also draws every screen into build/shots/
flutter build apk --release --target-platform android-arm64,android-x64
bash tool/build_windows.sh   # the Windows installer, into dist/
```

- `lib/study/content/`: the course. `about.dart` first, then one file per chapter.
- `lib/study/model.dart`: everything a lesson can hold.
- `lib/study/ask_claude.dart`: the text a question is sent to Claude with. No API.
- `lib/study/transfer.dart`: moving the progress between devices by a file.
- `lib/ui/study/notebook.dart`: the squared page and everything drawn on it.

A release build needs `android/key.properties` (gitignored) with a signing key.
