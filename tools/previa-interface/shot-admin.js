const { chromium } = require('playwright');
const path = require('path');
const fs = require('fs');
(async () => {
  const dir = process.argv[2], out = process.argv[3];
  fs.mkdirSync(out, { recursive: true });
  const b = await chromium.launch();
  for (const f of fs.readdirSync(dir).filter(n => n.endsWith('.html'))) {
    const cel = f.includes('celular');
    const [w, h, d] = cel ? [873, 393, 2.75] : [1600, 900, 1.5];
    const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: d });
    await p.goto('file://' + path.join(dir, f)); await p.waitForTimeout(1200);
    await p.screenshot({ path: path.join(out, f.replace('.html', '.png')) }); await p.close();
  }
  await b.close();
})();
