// Renderiza as cenas do JSON (gerado por cena.py) com three.js num Chromium sem tela.
//   node tools/preview/render.js cenas.json pasta_saida [colunas] [largura] [altura]
// Gera uma imagem por cena e uma folha (folha-<grupo>.png) com todas juntas.
// Precisa: npm i three@0.160.0 playwright  (o caminho do three pode vir em THREE_JS)
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const [, , entrada, saida, colsArg, wArg, hArg] = process.argv;
const cenas = JSON.parse(fs.readFileSync(entrada, 'utf8'));
const W = +(wArg || 520), H = +(hArg || 560), COLS = +(colsArg || 4);
const threeJs = process.env.THREE_JS || require.resolve('three/build/three.min.js');
fs.mkdirSync(saida, { recursive: true });

const pagina = `<!doctype html><html><head><meta charset="utf-8">
<style>body{margin:0;background:#fff;font-family:Inter,sans-serif}</style>
<script src="file://${threeJs}"></script></head><body><script>
function renderizar(cena, W, H) {
  const r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true, alpha: true });
  r.setPixelRatio(2);
  r.setSize(W, H);
  r.shadowMap.enabled = true;
  r.shadowMap.type = THREE.PCFSoftShadowMap;
  r.outputColorSpace = THREE.SRGBColorSpace;
  r.toneMapping = THREE.ACESFilmicToneMapping;
  r.toneMappingExposure = 1.05;
  const s = new THREE.Scene();
  const box = new THREE.Box3();
  const grupo = new THREE.Group();
  const pontos = [];
  for (const p of cena.pecas) {
    const [x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22, sx, sy, sz, cr, cg, cb, tr, mat, forma, nome] = p;
    let geo;
    if (forma.includes('Cylinder')) {
      const rad = Math.min(sy, sz) / 2;
      geo = new THREE.CylinderGeometry(rad, rad, sx, 20); geo.rotateZ(Math.PI / 2);
    } else if (forma.includes('Ball')) {
      geo = new THREE.SphereGeometry(Math.min(sx, sy, sz) / 2, 20, 14);
    } else if (forma.includes('Wedge')) {
      const sh = new THREE.Shape(); sh.moveTo(-sz/2, -sy/2); sh.lineTo(sz/2, -sy/2); sh.lineTo(sz/2, sy/2); sh.lineTo(-sz/2, -sy/2);
      geo = new THREE.ExtrudeGeometry(sh, { depth: sx, bevelEnabled: false }); geo.translate(0, 0, -sx/2); geo.rotateY(-Math.PI/2);
    } else {
      geo = new THREE.BoxGeometry(sx, sy, sz);
    }
    const cor = new THREE.Color(cr, cg, cb).convertSRGBToLinear();
    const neon = mat.includes('Neon');
    const vidro = mat.includes('Glass') || mat.includes('ForceField');
    const opts = { color: cor, roughness: 0.75, metalness: 0, flatShading: true };
    if (mat.includes('Metal') || mat.includes('Foil')) { opts.metalness = 0.35; opts.roughness = 0.4; }
    if (mat.includes('Ice') || mat.includes('Glacier')) { opts.roughness = 0.2; }
    if (neon) { opts.emissive = cor; opts.emissiveIntensity = 1.6; }
    if (tr > 0 || vidro) { opts.transparent = true; opts.opacity = Math.max(0.12, 1 - Math.max(tr, vidro ? 0.4 : 0)); opts.depthWrite = tr < 0.5; }
    const m = new THREE.Mesh(geo, new THREE.MeshStandardMaterial(opts));
    const mx = new THREE.Matrix4().set(r00, r01, r02, x, r10, r11, r12, y, r20, r21, r22, z, 0, 0, 0, 1);
    m.applyMatrix4(mx);
    m.castShadow = !(tr > 0.5) && !neon;
    m.receiveShadow = true;
    grupo.add(m);
    if (!(tr > 0.3) && cena.contorno !== false && Math.max(sx, sy, sz) < 400) {
      const e = new THREE.LineSegments(new THREE.EdgesGeometry(geo), new THREE.LineBasicMaterial({ color: 0x000000, transparent: true, opacity: 0.18 }));
      e.applyMatrix4(mx);
      grupo.add(e);
    }
    m.updateMatrixWorld(true);
    if (!(tr > 0.6)) { const bb = new THREE.Box3().setFromObject(m); for (const x of [bb.min.x, bb.max.x]) for (const y of [bb.min.y, bb.max.y]) for (const z of [bb.min.z, bb.max.z]) pontos.push(new THREE.Vector3(x, cena.chao === 'agua' ? Math.max(y, 0) : y, z)); }
    if (!(tr > 0.6)) box.expandByObject(m);
  }
  s.add(grupo);
  const c = box.getCenter(new THREE.Vector3());
  const tam = box.getSize(new THREE.Vector3());
  const raio = Math.max(tam.x, tam.y, tam.z) * 0.5 * 1.15 + 0.5;
  const cam = cena.camera || {};
  const yaw = (cam.yaw ?? 32) * Math.PI / 180, alt = (cam.alt ?? 14) * Math.PI / 180;
  const fov = cam.fov ?? 30;
  const dist = cam.dist ?? (raio / Math.sin(fov * Math.PI / 360)) * (cam.zoom ?? 1);
  const camera = new THREE.PerspectiveCamera(fov, W / H, 0.5, dist * 6 + 4000);
  const alvo = cam.alvo ? new THREE.Vector3(cam.alvo[0], cam.alvo[1], cam.alvo[2]) : c.clone(); if (cam.alvoY !== undefined) alvo.y += cam.alvoY;
  camera.position.set(alvo.x + Math.sin(yaw) * Math.cos(alt) * dist, alvo.y + Math.sin(alt) * dist, alvo.z - Math.cos(yaw) * Math.cos(alt) * dist);
  camera.lookAt(alvo);
  if (cam.alvo) camera.position.copy(alvo).add(new THREE.Vector3(Math.sin(yaw) * Math.cos(alt), Math.sin(alt), -Math.cos(yaw) * Math.cos(alt)).multiplyScalar(dist)), camera.lookAt(alvo);
  // ajusta a distância para o modelo ocupar o quadro (projeta os 8 cantos da caixa)
  const dir = camera.position.clone().sub(alvo).normalize();
  let d = dist;
  for (let it = 0; it < (cam.alvo ? 0 : 4); it++) {
    camera.position.copy(alvo).addScaledVector(dir, d); camera.lookAt(alvo); camera.updateMatrixWorld(); camera.updateProjectionMatrix();
    let m = 0;
    for (const q of pontos) {
      const v = q.clone().project(camera); m = Math.max(m, Math.abs(v.x), Math.abs(v.y));
    }
    d *= (m / ((cam.margem ?? 0.86) / (cam.zoom ?? 1))) ** 0.9;
  }
  if (!cam.alvo) { camera.position.copy(alvo).addScaledVector(dir, d); camera.lookAt(alvo); }
  // céu
  const ceus = { dia: ['#bfe3ff', '#f4fbff'], tarde: ['#ffb27a', '#ffe6c4'], noite: ['#1b2050', '#4a3f7a'], doce: ['#ffc4e1', '#fff0f7'], pirata: ['#7cc7ff', '#e9f7ff'], branco: ['#eef3f9', '#ffffff'], vulcao: ['#5a2a24', '#ff9a5c'], gelo: ['#cfe9ff', '#ffffff'], cidade: ['#2a2f6a', '#7a6ab8'], abismo: ['#1a0f2e', '#5a3a8a'], pantano: ['#9fb48f', '#e2ecd6'], deserto: ['#ffc77a', '#fff1d6'] };
  const [c1, c2] = ceus[cena.ceu] || ceus.dia;
  const cv = document.createElement('canvas'); cv.width = 2; cv.height = 256;
  const g = cv.getContext('2d'); const grad = g.createLinearGradient(0, 0, 0, 256); grad.addColorStop(0, c1); grad.addColorStop(1, c2);
  g.fillStyle = grad; g.fillRect(0, 0, 2, 256);
  const tex = new THREE.CanvasTexture(cv); tex.colorSpace = THREE.SRGBColorSpace; s.background = tex;
  // luzes
  s.add(new THREE.HemisphereLight(0xeaf4ff, 0x8a7a66, cena.ceu === 'noite' ? 0.9 : 1.5));
  const sol = new THREE.DirectionalLight(0xfff3dd, cena.ceu === 'noite' ? 1.2 : 2.6);
  sol.position.set(c.x - raio * 0.9, c.y + raio * 3.2, c.z - raio * 1.3);
  sol.target.position.copy(c); s.add(sol.target);
  sol.castShadow = true; sol.shadow.mapSize.set(4096, 4096);
  const sc = sol.shadow.camera; sc.left = -raio * 2.5; sc.right = raio * 2.5; sc.top = raio * 2.5; sc.bottom = -raio * 2.5; sc.near = 0.1; sc.far = raio * 8;
  sol.shadow.bias = -0.0004; sol.shadow.normalBias = 0.02;
  s.add(sol);
  // chão
  if (cena.chao === 'agua') {
    const agua = new THREE.Mesh(new THREE.PlaneGeometry(raio * 30, raio * 30), new THREE.MeshStandardMaterial({ color: new THREE.Color(cena.agua || '#4fc3ee').convertSRGBToLinear(), roughness: 0.25, metalness: 0.1 }));
    agua.rotation.x = -Math.PI / 2; agua.position.set(c.x, -0.05, c.z); agua.receiveShadow = true; s.add(agua);
  } else if (cena.chao !== false) {
    const sombra = new THREE.Mesh(new THREE.PlaneGeometry(raio * 6, raio * 6), new THREE.ShadowMaterial({ opacity: 0.22 }));
    sombra.rotation.x = -Math.PI / 2; sombra.position.set(c.x, box.min.y - 0.01, c.z); sombra.receiveShadow = true; s.add(sombra);
    const disco = new THREE.Mesh(new THREE.CircleGeometry(raio * 0.75, 48), new THREE.MeshBasicMaterial({ color: 0x000000, transparent: true, opacity: 0.06 }));
    disco.rotation.x = -Math.PI / 2; disco.position.set(c.x, box.min.y - 0.005, c.z); s.add(disco);
  }
  r.render(s, camera);
  const url = r.domElement.toDataURL('image/png');
  r.dispose();
  return url;
}
</script></body></html>`;
const arq = path.resolve(saida, '_render.html');
fs.writeFileSync(arq, pagina);

(async () => {
  const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--allow-file-access-from-files'] });
  const page = await browser.newPage();
  page.on('console', m => { if (m.type() === 'error') console.log('console:', m.text()); });
  await page.goto('file://' + arq);
  const imgs = [];
  for (const c of cenas) {
    const w = c.camera?.largura || W, h = c.camera?.altura || H;
    const url = await page.evaluate(([cena, w, h]) => renderizar(cena, w, h), [c, w, h]);
    const buf = Buffer.from(url.split(',')[1], 'base64');
    fs.writeFileSync(path.join(saida, c.nome + '.png'), buf);
    imgs.push({ c, url, w, h });
    console.log('ok', c.nome);
  }
  // folhas por grupo
  const grupos = {};
  for (const i of imgs) (grupos[i.c.grupo || 'cenas'] ||= []).push(i);
  for (const [g, lista] of Object.entries(grupos)) {
    const cols = Math.min(COLS, lista.length);
    const html = `<!doctype html><html><head><meta charset="utf-8"><style>
      body{margin:0;padding:28px;background:#f3f5fa;font-family:Inter,sans-serif;width:${cols * (W + 20)}px}
      .g{display:grid;grid-template-columns:repeat(${cols},${W}px);gap:20px}
      .c{background:#fff;border-radius:18px;overflow:hidden;box-shadow:0 2px 10px rgba(20,30,60,.08)}
      .c img{width:${W}px;display:block}
      .t{padding:12px 16px 14px;font-weight:700;font-size:20px;color:#1d2340}
      .s{font-weight:500;font-size:14px;color:#6a7190;margin-top:3px}
    </style></head><body><div class="g">${lista.map(i => `<div class="c"><img src="${i.url}"><div class="t">${i.c.titulo}<div class="s">${i.c.sub || ''}</div></div></div>`).join('')}</div></body></html>`;
    const p2 = await browser.newPage({ deviceScaleFactor: 1 });
    await p2.setContent(html);
    await p2.screenshot({ path: path.join(saida, `folha-${g}.png`), fullPage: true });
    await p2.close();
    console.log('folha', g);
  }
  await browser.close();
})();
