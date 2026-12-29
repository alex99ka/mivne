"""Cuts the crops the lessons show out of the course's own PDFs.

    python tool/build_shots.py "<folder of the course material>"

SOURCES: short name -> a pattern for the PDF inside that folder. A pattern, because
the names of the scanned exams hold an ID number, which never goes in here.
SHOTS: name -> (source, page, x0, y0, x1, y1), as fractions of the page.
ERASE: name -> boxes (fractions of the crop) where a neighbouring note runs
into the crop; each is painted with the paper's own colour.
Look at every crop after cutting. Needs PyMuPDF and Pillow. Writes
assets/notebook/*.webp and removes crops that are no longer listed.
"""
import io
import sys
from pathlib import Path

import pymupdf
from PIL import Image, ImageDraw

SOURCES = {
    "26a": "מבחני עבר/*2026A1*.pdf",
    "26b": "מבחני עבר/*2026A2*.pdf",
    "l02": "הרצאות/02 שערים שקפים.pdf",
    "l18": "הרצאות/18 זכרון כרמי.pdf",
    "l06": "הרצאות/06 מעגלים צירופיים שקפים.pdf",
    "l08": "הרצאות/08 רכיבים סטנדרטיים שקפים.pdf",
    "l09": "הרצאות/09 דלגלגים שקפים.pdf",
    "l12": "הרצאות/12 RTL שקפים.pdf",
    "l13": "הרצאות/13 שפת סף ושפת מכונה.pdf",
    "l14": "הרצאות/14 שפת סף ושפת מכונה.pdf",
    "l19": "הרצאות/18 זכרון פרק 5 מהספר pdf.pdf",
    "r14": "תרגולים/תרגול 13 - חזרה למבחן.pdf",
}
SHOTS = {
    "26a_q3s": ("26a", 7, 0.06, 0.092, 0.94, 0.412),
    "26a_q10t": ("26a", 17, 0.18, 0.258, 0.83, 0.459),
    "26b_q1": ("26b", 3, 0.09, 0.345, 0.945, 0.532),
    "26b_q2": ("26b", 5, 0.09, 0.102, 0.945, 0.735),
    "26b_q3": ("26b", 7, 0.075, 0.102, 0.945, 0.656),
    "26b_q4": ("26b", 9, 0.09, 0.102, 0.945, 0.379),
    "26b_q5": ("26b", 9, 0.075, 0.56, 0.945, 0.672),
    "26b_q5c": ("26b", 11, 0.09, 0.083, 0.685, 0.588),
    "26b_q8": ("26b", 15, 0.09, 0.102, 0.945, 0.7),
    "26b_q9": ("26b", 17, 0.08, 0.102, 0.945, 0.757),
    "26a_q1": ("26a", 3, 0.06, 0.098, 0.94, 0.245),
    "26a_q1c": ("26a", 3, 0.205, 0.255, 0.8, 0.445),
    "26a_q1o": ("26a", 3, 0.27, 0.567, 0.94, 0.712),
    "l12_chain": ("l12", 4, 0.1, 0.19, 0.76, 0.635),
    "l12_states": ("l12", 12, 0.2, 0.18, 0.62, 0.71),
    "l12_dp": ("l12", 20, 0.15, 0.18, 0.7, 0.805),
    "l12_mealy": ("l12", 24, 0.028, 0.23, 0.4, 0.69),
    "l12_ctl": ("l12", 27, 0.028, 0.18, 0.832, 0.775),
    "l12_join": ("l12", 31, 0.17, 0.18, 0.68, 0.44),
    "l12_dp2": ("l12", 38, 0.1, 0.18, 0.75, 0.835),
    "l12_five": ("l12", 59, 0.42, 0.33, 0.72, 0.6),
    "l12_go": ("l12", 70, 0.028, 0.23, 0.4, 0.672),
    "26a_q2": ("26a", 5, 0.06, 0.088, 0.94, 0.203),
    "26a_q2t": ("26a", 5, 0.215, 0.212, 0.81, 0.427),
    "26a_q2o": ("26a", 5, 0.55, 0.479, 0.94, 0.597),
    "26a_q3": ("26a", 7, 0.06, 0.092, 0.94, 0.555),
    "26a_q4": ("26a", 9, 0.06, 0.092, 0.94, 0.196),
    "26a_q4t": ("26a", 9, 0.17, 0.198, 0.84, 0.457),
    "26a_q4o": ("26a", 9, 0.55, 0.534, 0.94, 0.658),
    "l08_dec": ("l08", 6, 0.2, 0.19, 0.65, 0.965),
    "l08_enc": ("l08", 16, 0.035, 0.185, 0.812, 0.735),
    "l08_mux": ("l08", 23, 0.08, 0.185, 0.76, 0.85),
    "l08_wide": ("l08", 35, 0.03, 0.18, 0.832, 0.83),
    "l08_demux": ("l08", 44, 0.17, 0.18, 0.7, 0.835),
    "l13_alu": ("l13", 28, 0.028, 0.175, 0.812, 0.68),
    "l13_cpu": ("l13", 4, 0.2, 0.245, 0.7, 0.47),
    "l13_add": ("l13", 15, 0.028, 0.175, 0.812, 0.645),
    "l13_imm": ("l13", 40, 0.028, 0.175, 0.825, 0.74),
    "l13_lui": ("l13", 46, 0.028, 0.175, 0.84, 0.81),
    "l14_pc4": ("l14", 5, 0.16, 0.18, 0.7, 0.52),
    "l14_br": ("l14", 25, 0.028, 0.18, 0.812, 0.835),
    "l14_pc": ("l14", 44, 0.028, 0.18, 0.66, 0.83),
    "l19_disk": ("l19", 7, 0.48, 0.255, 0.82, 0.425),
    "r14_mod4": ("r14", 4, 0.13, 0.058, 0.87, 0.385),
    "l09_seq": ("l09", 2, 0.028, 0.46, 0.812, 0.865),
    "l09_latch": ("l09", 10, 0.028, 0.17, 0.812, 0.4),
    "l09_slave": ("l09", 11, 0.028, 0.17, 0.812, 0.42),
    "r14_mux": ("r14", 2, 0.11, 0.045, 0.93, 0.545),
    "26a_q5": ("26a", 11, 0.06, 0.087, 0.94, 0.22),
    "26a_q5t": ("26a", 11, 0.185, 0.223, 0.835, 0.715),
    "l18_cache": ("l18", 18, 0.23, 0.17, 0.6, 0.85),
    "l18_dram": ("l18", 9, 0.32, 0.235, 0.54, 0.455),
    "l18_sram": ("l18", 7, 0.06, 0.24, 0.41, 0.6),
    "26a_q6": ("26a", 13, 0.06, 0.086, 0.94, 0.278),
    "26a_q7": ("26a", 13, 0.06, 0.281, 0.94, 0.5285),
    "26a_q8": ("26a", 13, 0.06, 0.526, 0.94, 0.636),
    "26a_q8t": ("26a", 13, 0.18, 0.642, 0.815, 0.844),
    "26a_q9": ("26a", 15, 0.06, 0.085, 0.94, 0.255),
    "26a_q9t": ("26a", 15, 0.14, 0.26, 0.87, 0.482),
    "26a_q9o": ("26a", 15, 0.4, 0.496, 0.94, 0.622),
    "26a_q10": ("26a", 17, 0.33, 0.471, 0.98, 0.597),
    "l02_not": ("l02", 8, 0.16, 0.165, 0.69, 0.69),
    "l02_types": ("l02", 5, 0.036, 0.247, 0.56, 0.712),
    "l06_adder": ("l06", 20, 0.27, 0.178, 0.6, 0.508),
    "l19_hit": ("l19", 13, 0.3, 0.597, 0.69, 0.868),
    "l02_and": ("l02", 16, 0.1, 0.165, 0.525, 0.67),
    "l02_and_wave": ("l02", 12, 0.03, 0.72, 0.47, 0.905),
}
ERASE = {  # half a word, "aluOut", which goes on over the side of the slide
    "l13_imm": [(0.975, 0.415, 1, 0.47)],
    "l13_lui": [(0.958, 0.365, 1, 0.42)],
}
TURN = {"l18_cache"}  # printed on its side


def main(src, out=Path("assets/notebook")):
    out.mkdir(parents=True, exist_ok=True)
    for name, (source, page, x0, y0, x1, y1) in SHOTS.items():
        pg = pymupdf.open(next(src.glob(SOURCES[source])))[page - 1]
        r = pg.rect
        clip = pymupdf.Rect(r.width * x0, r.height * y0, r.width * x1, r.height * y1)
        im = Image.open(io.BytesIO(pg.get_pixmap(dpi=220, clip=clip).tobytes("png"))).convert("RGB")
        for a, b, c, d in ERASE.get(name, []):
            box = [im.width * a, im.height * b, im.width * c, im.height * d]
            ImageDraw.Draw(im).rectangle(box, fill=im.getpixel((3, 3)))
        if name in TURN:
            im = im.rotate(-90, expand=True)
        im.save(out / f"{name}.webp", quality=82, method=6)
        print(name, im.size, (out / f"{name}.webp").stat().st_size // 1024, "KB")
    for old in out.glob("*.webp"):
        if old.stem not in SHOTS:
            old.unlink()


if __name__ == "__main__":
    main(Path(sys.argv[1]))
