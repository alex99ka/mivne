"""Draws the launcher icon: a corner of squared paper with one drawing on it.

An and gate, in the course's own accent from theme.dart.

    python tool/build_icon.py [out_dir]     default: android/app/src/main/res

Also writes the Windows icon, windows/runner/resources/app_icon.ico.
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(sys.argv[1] if len(sys.argv) > 1 else 'android/app/src/main/res')
PAPER, GRID, RULE, INK, PEN = '#FFFFFF', '#CFDDEC', '#E79AB0', '#1C181B', '#00729F'
S = 1728  # 108 dp adaptive canvas at 16x; art stays in the middle 66 dp
U = S / 108


def background():
    im = Image.new('RGBA', (S, S), PAPER)
    d = ImageDraw.Draw(im)
    for k in range(0, 13):
        p = k * 9 * U
        d.line([(p, 0), (p, S)], fill=GRID, width=round(0.7 * U))
        d.line([(0, p), (S, p)], fill=GRID, width=round(0.7 * U))
    d.line([(81 * U, 0), (81 * U, S)], fill=RULE, width=round(1.3 * U))
    return im


def gate(d, u, x, y, k, pen):
    """An and gate, 44 k wide around (x, y): two wires in, a D, one wire out."""
    a, b, h, w = x - 11 * k, x + 1 * k, 14 * k, round(pen * k * u)
    c = [v * u for v in (b - h, y - h, b + h, y + h)]

    def line(x0, y0, x1, y1):
        d.line([(x0 * u, y0 * u), (x1 * u, y1 * u)], fill=PEN, width=w)
        for px, py in ((x0, y0), (x1, y1)):
            r = pen * k / 2
            d.ellipse([(px - r) * u, (py - r) * u, (px + r) * u, (py + r) * u], fill=PEN)

    for dy in (-7 * k, 7 * k):
        line(x - 21 * k, y + dy, a, y + dy)
    line(b + h, y, x + 23 * k, y)
    d.pieslice(c, -90, 90, fill=PAPER)
    d.rectangle([a * u, c[1], b * u, c[3]], fill=PAPER)
    d.arc([c[0] - w / 2, c[1] - w / 2, c[2] + w / 2, c[3] + w / 2], -90, 90, fill=PEN, width=w)
    line(a, y - h, b, y - h)
    line(a, y + h, b, y + h)
    line(a, y - h, a, y + h)


def foreground():
    im = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    gate(ImageDraw.Draw(im), U, 53, 54, 1.0, 4.4)
    return im


def small():
    """For a title bar, where the squares would only blur: the art alone."""
    s = 1024
    im = Image.new('RGBA', (s, s), PAPER)
    gate(ImageDraw.Draw(im), s / 100, 49, 50, 1.75, 5.5)
    return im


def sheet(im, size):
    """Windows doesn't cut icons to shape, and white paper needs an edge."""
    s = 1024
    im = im.resize((s, s), Image.LANCZOS)
    line = round(max(s * 0.02, s / size))
    ImageDraw.Draw(im).rounded_rectangle([0, 0, s - 1, s - 1], s * 0.16, outline=PEN, width=line)
    mask = Image.new('L', (s, s), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, s - 1, s - 1], s * 0.16, fill=255)
    im.putalpha(mask)
    return im.resize((size, size), Image.LANCZOS)


def main():
    bg, fg = background(), foreground()
    whole = Image.alpha_composite(bg, fg)
    # The old square icon shows the middle 72 dp, the part a launcher keeps.
    c = round(18 * U)
    square = whole.crop((c, c, S - c, S - c))
    for name, k in dict(mdpi=1, hdpi=1.5, xhdpi=2, xxhdpi=3, xxxhdpi=4).items():
        folder = OUT / f'mipmap-{name}'
        folder.mkdir(parents=True, exist_ok=True)
        full = round(108 * k)
        bg.resize((full, full), Image.LANCZOS).save(folder / 'ic_launcher_background.png')
        fg.resize((full, full), Image.LANCZOS).save(folder / 'ic_launcher_foreground.png')
        square.resize((round(48 * k),) * 2, Image.LANCZOS).save(folder / 'ic_launcher.png')
    sizes = [256, 128, 64, 48, 40, 32, 24, 20, 16]
    icons = [sheet(square if n >= 48 else small(), n) for n in sizes]
    icons[0].save('windows/runner/resources/app_icon.ico',
                  sizes=[(n, n) for n in sizes], append_images=icons[1:],
                  bitmap_format='bmp')
    v26 = OUT / 'mipmap-anydpi-v26'
    v26.mkdir(exist_ok=True)
    (v26 / 'ic_launcher.xml').write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@mipmap/ic_launcher_background" />\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
        '</adaptive-icon>\n', encoding='utf-8', newline='\n')


main()
