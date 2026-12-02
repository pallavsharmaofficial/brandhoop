#!/usr/bin/env python3
"""Auto-rickshaw posters as true vector, CMYK print PDFs at 3 x 2 ft (914.4 x 609.6 mm).

    python3 tools/brand/make_rickshaw_vector.py

Output in site/brand/print/vector/:
  rickshaw-poster-N-...-914x610mm-CMYK-vector.pdf         finished size, no bleed
  rickshaw-poster-N-...-with-10mm-bleed-CMYK-vector.pdf    10 mm extra on every side, TrimBox = finished size
The 900 x 600 mm layout of make_assets.rickshaw_posters is scaled 1.016 (same 3:2 shape). The line-art is the traced
vector SVG (the PNG would be a picture), and the logo's blur filters are dropped (a blur is a picture in a PDF).
"""
import pathlib, re, subprocess, sys
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import make_assets as M
import make_vector_cmyk as V
from pypdf import PdfWriter
from pypdf.generic import NameObject, RectangleObject

W, H, K = 914.4, 609.6, 914.4 / 900
BUILD = HERE / 'build' / 'rickshaw'; BUILD.mkdir(parents=True, exist_ok=True)
OUT = HERE.parents[1] / 'site' / 'brand' / 'print' / 'vector'; OUT.mkdir(parents=True, exist_ok=True)
LINEART = (HERE / 'assets' / 'lineart-vector.svg').resolve().as_uri()

def plain(svg):  # no blur filters (they would become pictures)
    return re.sub(r'\s(filter|mask)="url\(#[^)]*\)"', '', re.sub(r'<filter[\s\S]*?</filter>', '', svg))

SETS = [
    ('rickshaw-poster-1-new-phone', '<span>नया फ़ोन</span><span class="o">लेना है?</span>', 80, '290mm', 'vivo · OPPO · सारे नए 5G फ़ोन<br>सही दाम · EMI · रिपेयर', M.SITE_URL + 'app/', 'QR स्कैन करो<br>सारे फ़ोन और रेट'),
    ('rickshaw-poster-2-slow-phone', '<span>फ़ोन धीमा है?</span><span class="o">बैटरी जल्दी ख़त्म?</span>', 58, '262mm', 'मुफ़्त जाँच · रिपेयर · स्किन कटिंग<br>ग्लास · कवर · चार्जर', M.SITE_URL + 'care/', 'QR स्कैन करो<br>फ़ोन की मुफ़्त जाँच'),
]
CSS = """.in{position:absolute;width:900mm;height:600mm;transform-origin:0 0}
.lg{position:absolute;left:36mm;top:26mm}.q{position:absolute;right:36mm;bottom:70mm;background:#fff;border-radius:16mm;padding:14mm 14mm 7mm;border:5mm solid var(--orange)}
.q .c{margin-top:4mm;text-align:center;font-weight:800;color:var(--navy);font-size:15mm;line-height:1.12}.q svg{display:block;width:190mm;height:190mm}
h1{position:absolute;left:36mm;top:124mm;margin:0;font-weight:800;line-height:1.08;width:580mm}h1 span{display:block}h1 .o{color:var(--orange2)}
.sub{position:absolute;left:38mm;top:%s;font-size:27mm;font-weight:700;color:#E3E7F6;width:580mm;line-height:1.22}
.ph{position:absolute;left:36mm;bottom:52mm;font-size:56mm;font-weight:800;line-height:1.04;letter-spacing:.01em}.ph span{display:block}.ph .t{font-size:21mm;color:var(--orange2);font-weight:700;margin-bottom:2mm}
.ad{position:absolute;left:38mm;bottom:19mm;font-size:20mm;font-weight:700;color:#C5CCE4}
.art{position:absolute;inset:0}.art svg{position:absolute;left:0;top:0}
.art img{position:absolute;left:0;top:0;width:100%%;height:100%%;object-fit:cover;opacity:.05}
.bar{position:absolute;left:0;right:0;bottom:0;background:var(--orange)}
body{background:linear-gradient(165deg,#1F2744 0%%,#141A33 55%%,#0B0F1C 100%%);color:#fff}"""

def build(name, h1, fs, subtop, sub, url, cap, bleed):
    w, h = W + 2 * bleed, H + 2 * bleed
    grid = ''.join(f'M{x:.2f} 0V{h}' for x in [i * 8 * K + 0.125 for i in range(int(w / (8 * K)) + 2)]) + ''.join(f'M0 {y:.2f}H{w}' for y in [i * 8 * K + 0.125 for i in range(int(h / (8 * K)) + 2)])
    gsvg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}mm" height="{h}mm" viewBox="0 0 {w} {h}"><path d="{grid}" stroke="#fff" stroke-opacity=".055" stroke-width="{.25 * K}" fill="none"/></svg>'
    body = (f'<div class="art">{gsvg}<img src="{LINEART}"></div><div class="in" style="left:{bleed}mm;top:{bleed}mm;transform:scale({K})">'
            f'<div class="lg">{plain(M.hlogo("205mm", "dark"))}</div><h1 class="hi" style="font-size:{fs}mm">{h1}</h1><div class="sub hi">{sub}</div>'
            f'<div class="ph"><span class="t hi">कॉल / WhatsApp</span><span>{M.C["phone"]}</span><span>{M.C["phone2"]}</span></div>'
            f'<div class="ad hi">{M.C["addr_hi"].replace(", राजस्थान 332713", "")}</div><div class="q">{M.qr(url, M.P["navy"], "190mm")}<div class="c hi">{cap}</div></div></div>'
            f'<div class="bar" style="height:{12 * K + bleed}mm"></div>')
    doc = (f'<!doctype html><meta charset="utf-8"><style>{M.BASE_CSS}@page{{size:{w}mm {h}mm;margin:0}}'
           f'body{{width:{w}mm;height:{h}mm;overflow:hidden;position:relative}}{CSS % (subtop, )}</style><body>{body}</body>')
    html = BUILD / f'{name}-{bleed}.html'; html.write_text(doc, encoding='utf-8')
    rgb = BUILD / f'{name}-{bleed}-rgb.pdf'
    subprocess.run(['node', str(HERE / 'render_pdf.cjs'), str(html), str(rgb), str(w), str(h)], check=True, cwd=HERE)
    return rgb, w, h

for name, h1, fs, subtop, sub, url, cap in SETS:
    for bleed, tag in ((0, '914x610mm-CMYK-vector'), (10, 'with-10mm-bleed-CMYK-vector')):
        rgb, w, h = build(name, h1, fs, subtop, sub, url, cap, bleed)
        wr = PdfWriter(); st = V.to_cmyk(rgb, wr, (w, h)); V.trimbox(wr, bleed)
        if bleed == 0:
            for pg in wr.pages:
                for b in ('/MediaBox', '/CropBox', '/BleedBox'): pg[NameObject(b)] = pg['/TrimBox']
        wr.add_metadata({'/Title': f'Brandhoop auto-rickshaw poster {name}, 3 x 2 ft, CMYK vector', '/Author': 'Brandhoop Mobile Point'})
        out = OUT / f'{name}-{tag}.pdf'
        with open(out, 'wb') as f: wr.write(f)
        print('wrote', out.name, st)
