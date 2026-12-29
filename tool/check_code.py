"""Runs the Python the lessons show and compares what it prints.

    python tool/check_code.py

Every `Code('''...''', out: ...)` in lib/study/content is run, file by file, one
namespace a file. For another language compile and run it here instead: what a
lesson prints under a program must come from running it.
"""
import contextlib
import io
import re
import sys
from pathlib import Path

ROOT = Path(__file__).parent.parent / "lib/study/content"
BLOCK = re.compile(r"\bCode\(\s*r?'''\n(.*?)'''(?:,\s*out:\s*(?:r?'''\n(.*?)'''|'(.*?)'))?,?\s*\)", re.S)
bad = count = 0
for file in sorted(ROOT.glob("*.dart")):
    source, space = file.read_text(encoding="utf8"), {}
    blocks = list(BLOCK.finditer(source))
    assert len(blocks) == len(re.findall(r"\bCode\(", source)), f"a block was missed in {file.name}"
    for m in blocks:
        count += 1
        want = m[2] if m[2] is not None else (m[3] or "").replace("\\n", "\n")
        got = io.StringIO()
        with contextlib.redirect_stdout(got):
            exec(m[1], space)
        if got.getvalue().strip() != want.strip():
            bad += 1
            print(f"--- {file.name}\n{m[1]}\nwant:\n{want}\ngot:\n{got.getvalue()}")
print(count, "blocks,", bad, "wrong")
sys.exit(bad > 0)
