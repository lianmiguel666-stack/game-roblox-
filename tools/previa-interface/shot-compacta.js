const { chromium } = require('playwright');
const path = require('path');
(async () => {
  const dir = process.argv[2], out = process.argv[3];
  const b = await chromium.launch();
  const telas = { 'celular': [873, 393, 2.75], 'celular-combo': [873, 393, 2.75], 'computador': [1600, 900, 1.5], 'computador-dica': [1600, 900, 1.5] };
  for (const [f, [w, h, d]] of Object.entries(telas)) {
    const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: d });
    await p.goto('file://' + path.join(dir, f + '.html')); await p.waitForTimeout(1200);
    await p.screenshot({ path: path.join(out, f + '.png') }); await p.close();
  }
  await b.close();
})();
