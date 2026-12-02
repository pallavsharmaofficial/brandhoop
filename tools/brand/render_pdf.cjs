// node render_pdf.cjs in.html out.pdf width_mm height_mm : prints one page of the given size, backgrounds on
const { chromium } = require('playwright'); const path = require('path');
const [inp, out, w, h] = process.argv.slice(2);
(async () => {
  const b = await chromium.launch({ args: ['--no-sandbox', '--allow-file-access-from-files'] });
  const p = await b.newPage(); await p.goto('file://' + path.resolve(inp)); await p.waitForTimeout(500); await p.evaluate(() => document.fonts.ready);
  await p.pdf({ path: out, width: w + 'mm', height: h + 'mm', printBackground: true, pageRanges: '1' }); await b.close();
})();
