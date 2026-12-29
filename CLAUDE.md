# mivne: context

Study app for Alex's exam in "מבנה המחשב" (ד״ר כרמי מרימוביץ). Hebrew RTL. Made with the `course-app`
skill: its references hold how to write lessons, check them and release. Stages
and what waits on Alex: TASKS.md.

- **Design: an invested squared notebook**, not app cards. The page is squares of
  28 px: a line of text is one square high (`noteText`), `Snap` puts everything back on
  the lines, the margin holds numbers and answer letters. No boxes with rounded
  corners, no shadows except under things stuck on the page. Printed type only.
- **Colours are fixed in every lesson**: magenta is an input, orange is a part of the
  circuit, and whatever carries 1 is in the pen's petrol blue (`Pens.accent`).
  Only `lib/ui/theme.dart` writes colours (a test checks).
- **Everything about this course** is in `lib/study/content/`, starting at
  `about.dart`. The rest is the engine: a fix there may belong in the skill too.
- **The course's notation wins** over the textbooks'. The list is `About.notation`.
- **Before writing a lesson, open `docs/material.md`**: it maps every page, exercise and
  exam question to lessons and lists every mistake in the sources with the right
  version. `test/coverage_test.dart` keeps the map whole.
- **Every answer is checked** in `test/answers_test.dart`: right by an independent
  computation, every other option wrong, and every printed equation evaluated
  (`test/tex_value.dart`). A question without an entry there fails the test. In
  content the right answer is always option 0; the player shuffles.
- **Inline formulas in Hebrew lines**: Flutter orders them backwards. `Rich` fixes it
  (`test/rich_test.dart`). Always write text with `$...$` through `Rich`.
- **Digital drawings** are blocks in `model.dart`, drawn in `lib/ui/study/logic.dart`:
  `Circuit` (works when touched), `Machine` (a state diagram with a clock), `Waves`.
  `lib/study/logic.dart` computes them.
- **Verilog on a card is run**, from its own text, by `test/verilog.dart`. Drawings are
  checked against that run.
- 2026 א is solved inside the lessons. 2026 ב is only named there, never solved, so one
  paper stays unseen for a real try against the clock.
- The names of the scanned exams hold an ID number: `tool/build_shots.py` finds them by a
  pattern. Never write the name out.
- A concept in `terms.dart` links itself wherever it appears. Its `example` is required.
- Never call a line "light" or "dark" in the text: dark mode swaps them.
- Mistakes in the sources are taught right and marked `Mark.fix`.
- **Progress leaves the device only in a file the user saves**: no sign-in, no sync, no
  internet permission, `allowBackup=false`.
- Releases are built and tested here and uploaded with `gh release create X.Y.Z`; there is
  no release workflow. The repo is public: nothing private in files, commits or notes.
- Don't start `mivne.exe` or the installer from Claude's own shell: it runs inside
  Claude's package, so the app gets a private registry, private data and Claude's
  notification identity. Use a Terminal tab.
