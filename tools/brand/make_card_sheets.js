// A4 sheets of visiting cards at actual size, front and back, for cutting at the shop or the printer:
//   node tools/brand/make_vector_card.js      (writes build/vector/*.inner.svg)
//   node tools/brand/make_card_sheets.js      then   python3 tools/brand/make_card_sheets.py
// 10 cards per sheet (2 columns x 5 rows). Every card is drawn with its 3 mm bleed and the cards touch, so after
// cutting along the short white tick marks (they sit in the bleed, which is cut away) no card has a white edge.
// Print page 1 (fronts) then page 2 (backs) double-sided, flipping on the LONG edge.
const { chromium } = require('playwright'); const fs = require('fs'); const path = require('path');
const dir = path.join(__dirname, 'build/vector'); const MM = 25.4 / 300, B = 3.0 / MM, W = 1050, H = 600;
const TRIM_W = 88.9, TRIM_H = 50.8, BL = 3, CW = TRIM_W + 2 * BL, CH = TRIM_H + 2 * BL;
const COLS = 2, ROWS = 5, X0 = (210 - COLS * CW) / 2, Y0 = (297 - ROWS * CH) / 2;
const FONT_CSS = fs.readFileSync(path.join(__dirname, 'make_vector_card.js'), 'utf8').match(/const FONT_CSS = `([\s\S]*?)`;/)[1];
const build = (side) => {
  const inner = fs.readFileSync(path.join(dir, `${side}.inner.svg`), 'utf8'); let cells = '', marks = '';
  for (let r = 0; r < ROWS; r++) for (let c = 0; c < COLS; c++) {
    const x = X0 + c * CW, y = Y0 + r * CH;
    cells += `<svg x="${x}" y="${y}" width="${CW}" height="${CH}" viewBox="${-B} ${-B} ${W + 2 * B} ${H + 2 * B}" overflow="hidden"><g>${inner}</g></svg>`;
    const tx = [x + BL, x + BL + TRIM_W], ty = [y + BL, y + BL + TRIM_H], L = 2.4;
    for (const X of tx) for (const Y of ty) {
      const sx = X === tx[0] ? -1 : 1, sy = Y === ty[0] ? -1 : 1;
      marks += `<path d="M${X} ${Y} h${sx * L} M${X} ${Y} v${sy * L}"/>`;
    }
  }
  return `<!doctype html><meta charset="utf-8"><base href="http://localhost:8793/"><style>${FONT_CSS}@page{size:210mm 297mm;margin:0}html,body{margin:0;background:#fff}svg{display:block}</style>
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="210mm" height="297mm" viewBox="0 0 210 297">${cells}<g fill="none" stroke="#fff" stroke-width="0.18">${marks}</g></svg>`;
};
const http = require('http'); const root = path.resolve(__dirname, '../../site'); const fonts = path.join(__dirname, 'fonts');
const srv = http.createServer((q, r) => { const u = decodeURIComponent(q.url.split('?')[0]); const f = u.startsWith('/__fonts/') ? path.join(fonts, u.slice(9)) : path.join(root, u);
  fs.readFile(f, (e, d) => { if (e) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': 'font/woff', 'access-control-allow-origin': '*' }); r.end(d); }); });
(async () => {
  await new Promise((ok) => srv.listen(8793, ok));
  const b = await chromium.launch({ args: ['--no-sandbox'] });
  for (const side of ['front', 'back']) {
    const p = await b.newPage(); await p.setContent(build(side), { waitUntil: 'networkidle' }); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(600);
    await p.pdf({ path: path.join(dir, `sheet-${side}-rgb.pdf`), width: '210mm', height: '297mm', printBackground: true, margin: { top: 0, right: 0, bottom: 0, left: 0 }, pageRanges: '1' });
    await p.close();
  }
  console.log(`sheet: ${COLS * ROWS} cards, margins ${X0.toFixed(1)} mm left/right, ${Y0.toFixed(1)} mm top/bottom`);
  await b.close(); srv.close();
})();
