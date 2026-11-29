#!/usr/bin/env python3
"""Chromium rounds a PDF page up to whole CSS pixels, which leaves a hairline of white on the bottom/right edge.
Crops each PDF to its exact size (mm), anchored top-left, and sets Media/Crop/Trim/Bleed boxes.
usage: fix_pdf_boxes.py file.pdf width_mm height_mm [bleed_mm]"""
import re, sys
from pypdf import PdfReader, PdfWriter
from pypdf.generic import RectangleObject
MM = 72 / 25.4
def fix(path, w_mm, h_mm, bleed_mm=0):
    r = PdfReader(path); pg = r.pages[0]; top = float(pg.mediabox.top)
    w, h, b = w_mm * MM, h_mm * MM, bleed_mm * MM
    # Chromium draws everything inside a clip rectangle that is the true page; use it when it can be read
    c = pg.get_contents().get_data().decode('latin1')
    m1 = re.match(r'\s*([\d.\-]+) 0 0 ([\d.\-]+) ([\d.\-]+) ([\d.\-]+) cm', c); m2 = re.search(r'([\d.\-]+) ([\d.\-]+) ([\d.\-]+) ([\d.\-]+) re\s+W\*? n', c)
    box = RectangleObject([0, top - h, w, top])
    if m1 and m2:
        sx, sy, ex, ey = (float(m1.group(i)) for i in (1, 2, 3, 4)); x, y, cw, ch = (float(m2.group(i)) for i in (1, 2, 3, 4))
        x0, x1 = ex + sx * x, ex + sx * (x + cw); y0, y1 = ey + sy * y, ey + sy * (y + ch)
        if abs((x1 - x0) - w) < 1.5 and abs(abs(y1 - y0) - h) < 1.5:
            box = RectangleObject([min(x0, x1), min(y0, y1), min(x0, x1) + w, min(y0, y1) + h])
        else: print('clip does not match requested size, using top anchor', x1 - x0, y1 - y0, w, h)
    pg.mediabox = pg.cropbox = pg.bleedbox = box
    l, bt = float(box.left), float(box.bottom)
    pg.trimbox = RectangleObject([l + b, bt + b, l + w - b, bt + h - b])
    wr = PdfWriter(); wr.add_page(pg); wr.write(path)
if __name__ == '__main__':
    fix(sys.argv[1], float(sys.argv[2]), float(sys.argv[3]), float(sys.argv[4]) if len(sys.argv) > 4 else 0)
