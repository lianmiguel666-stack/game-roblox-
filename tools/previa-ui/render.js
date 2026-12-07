// Desenha as telas despejadas pelo cenas_ui.lua num Chromium e tira foto de cada uma.
//   node tools/previa-ui/render.js saida_do_lr.txt pasta_saida [fundo.png] [largura] [altura]
const fs = require('fs'), path = require('path');
const { chromium } = require('playwright');
const [,, entrada, saida, fundo, LW, LH] = process.argv;
const W = +(LW || 1280), H = +(LH || 720);
fs.mkdirSync(saida, { recursive: true });
const linhas = fs.readFileSync(entrada, 'utf8').split('\n');
const telas = [];
for (let i = 0; i < linhas.length; i++) {
  if (linhas[i].startsWith('@@TELA ')) telas.push({ nome: linhas[i].slice(7).trim(), json: linhas[i + 1].slice(7) });
}
const fundoUrl = fundo ? 'data:image/png;base64,' + fs.readFileSync(fundo).toString('base64') : '';
const motor = fs.readFileSync(path.join(__dirname, 'motor.js'), 'utf8');
(async () => {
  const browser = await chromium.launch();
  for (const t of telas) {
    const page = await browser.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: 2 });
    page.on('pageerror', e => console.log('erro na pagina', t.nome, e.message));
    const html = `<!DOCTYPE html><html><head><meta charset="utf-8"><style>
@import url('https://fonts.googleapis.com/css2?family=Fredoka:wght@600;700&family=Nunito:wght@800&display=swap');
html,body{margin:0;width:${W}px;height:${H}px;overflow:hidden;background:#3a7bd5}
#fundo{position:absolute;inset:-20px;background:url('${fundoUrl}') center/cover;filter:blur(3px) brightness(.9)}
.g{position:absolute;box-sizing:border-box}
.t{display:flex;white-space:pre-wrap;overflow:visible;line-height:1.05;font-family:'Fredoka','Noto Color Emoji',sans-serif;font-weight:700}
</style></head><body><div id="fundo"></div><div id="raiz"></div>
<script>const W=${W},H=${H};const DADOS=${t.json};${motor}</script></body></html>`;
    await page.setContent(html, { waitUntil: 'networkidle' });
    await page.evaluate(() => document.fonts.ready);
    await page.evaluate(() => desenhar());
    await page.waitForTimeout(150);
    await page.screenshot({ path: path.join(saida, t.nome + '.png') });
    console.log('foto', t.nome);
    await page.close();
  }
  await browser.close();
})();
