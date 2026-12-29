"""Recomputes every number the lessons take from the course material.

Each check names its source (lecture and page, sheet and question, paper and
part), so a lesson can trust the value and a wrong one points at the page.
Compute it another way than the source did. Run: python tool/check_material.py
"""
import sys

bad = done = 0


def ok(name, got, want, tol=5e-3):
    global bad, done
    done += 1
    same = got == want if isinstance(want, (str, bool)) else abs(got - want) <= tol
    if not same:
        bad += 1
        print("WRONG", name, "\n   got ", got, "\n   want", want)


ok("sample, lecture 1 page 1", 2 + 3, 5)

print(done, "checks,", bad, "wrong")
sys.exit(bad > 0)
