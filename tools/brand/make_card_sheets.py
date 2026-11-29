#!/usr/bin/env python3
"""CMYK for the A4 card sheets from make_card_sheets.js, merged into one 2-page PDF (page 1 fronts, page 2 backs).

    node tools/brand/make_vector_card.js && node tools/brand/make_card_sheets.js && python3 tools/brand/make_card_sheets.py

Output: site/brand/print/vector/brandhoop-visiting-card-A4-sheet-10-up-CMYK-vector.pdf
"""
import importlib.util, pathlib
from pypdf import PdfWriter, PdfReader
from pypdf.generic import NameObject, RectangleObject

HERE = pathlib.Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location('mc', HERE / 'make_vector_cmyk.py'); mc = importlib.util.module_from_spec(spec); spec.loader.exec_module(mc)
SRC = HERE / 'build' / 'vector'; OUT = mc.OUT; OUT.mkdir(parents=True, exist_ok=True)
A4 = (210 * 72 / 25.4, 297 * 72 / 25.4)
w = PdfWriter()
for side in ('front', 'back'):
    r = PdfReader(str(SRC / f'sheet-{side}-rgb.pdf')); st = dict(colours=0, shadings=0, images=0, masks=0)
    for page in r.pages:
        cs, n = mc.convert_stream(page, r, page.get_contents()); st['colours'] += n; page.replace_contents(cs)
        mc.convert_resources(page['/Resources'], r, set(), st)
        H = float(page.mediabox.height); box = RectangleObject([0, round(H - A4[1], 3), round(A4[0], 3), round(H, 3)])
        for b in ('/MediaBox', '/CropBox', '/BleedBox', '/TrimBox', '/ArtBox'): page[NameObject(b)] = box
        w.add_page(page)
    print(side, st)
w.add_metadata({'/Title': 'Brandhoop visiting cards, A4 sheet, 10 per sheet, front (page 1) and back (page 2), CMYK vector', '/Author': 'Brandhoop Mobile Point'})
for p in w.pages: p.compress_content_streams(level=9)
name = OUT / 'brandhoop-visiting-card-A4-sheet-10-up-CMYK-vector.pdf'
with open(name, 'wb') as f: w.write(f)
print('wrote', name, name.stat().st_size // 1024, 'KB')
