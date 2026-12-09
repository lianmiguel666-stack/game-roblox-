// Monta a interface do Roblox (UDim2, AnchorPoint, UIListLayout, UIGridLayout, TextScaled...) com divs.
const ESCONDER = { HudSonda: 1, ExtrasFx: 1, Efeitos: 1, FaixaIlha: 1, Captura: 1 };
function rgb(c, a) { if (!c) return 'transparent'; return `rgba(${Math.round(c[0]*255)},${Math.round(c[1]*255)},${Math.round(c[2]*255)},${a === undefined ? 1 : a})`; }
function filho(n, cls) { return (n.k || []).find(k => k.c === cls); }
function v2(v) { if (!v) return null; if (Array.isArray(v)) return { x: v[0], y: v[1] }; return { x: v.X ?? v.x ?? 0, y: v.Y ?? v.y ?? 0 }; }
function ehGui(n) { return n.sz !== undefined || n.v !== undefined; }
function tamanho(n, pw, ph) {
  const s = n.sz || [0, 0, 0, 0];
  let w = s[0] * pw + s[1], h = s[2] * ph + s[3];
  const sc = filho(n, 'UISizeConstraint');
  if (sc) { const mx = v2(sc.maxs), mn = v2(sc.mins); if (mx) { w = Math.min(w, mx.x); h = Math.min(h, mx.y); } if (mn) { w = Math.max(w, mn.x); h = Math.max(h, mn.y); } }
  const ar = filho(n, 'UIAspectRatioConstraint');
  if (ar && ar.ar) { if (w / h > ar.ar) w = h * ar.ar; else h = w / ar.ar; }
  return [Math.max(0, w), Math.max(0, h)];
}
function caixaTexto(el, n, w, h) {
  const t = document.createElement('div'); t.className = 't';
  const txt = (n.tx === undefined || n.tx === '') && n.ph ? n.ph : (n.tx || '');
  t.textContent = txt;
  t.style.width = w + 'px'; t.style.height = h + 'px';
  const ja = { Left: 'flex-start', Right: 'flex-end', Center: 'center' };
  t.style.justifyContent = ja[n.xa] || 'center';
  t.style.alignItems = ({ Top: 'flex-start', Bottom: 'flex-end', Center: 'center' })[n.ya] || 'center';
  t.style.textAlign = ({ Left: 'left', Right: 'right' })[n.xa] || 'center';
  if (n.f && /Gotham|Source|Arial/.test(n.f)) { t.style.fontFamily = "'Nunito','Noto Color Emoji',sans-serif"; t.style.fontWeight = 800; }
  const ph = (n.tx === undefined || n.tx === '') && n.ph;
  t.style.color = ph ? 'rgba(140,120,170,1)' : rgb(n.tc || [0, 0, 0], 1 - (n.tt || 0));
  const st = n.st === undefined ? 1 : n.st;
  if (st < 1) { const c = rgb(n.stc || [0, 0, 0], 1 - st); t.style.textShadow = `-1.5px -1.5px 0 ${c},1.5px -1.5px 0 ${c},-1.5px 1.5px 0 ${c},1.5px 1.5px 0 ${c},0 2px 0 ${c}`; }
  el.appendChild(t);
  const lim = filho(n, 'UITextSizeConstraint');
  if (n.sc) {
    let fs = Math.min(lim && lim.mx ? lim.mx : 100, Math.max(6, h));
    t.style.whiteSpace = 'pre-wrap'; t.style.wordBreak = 'normal';
    t.style.fontSize = fs + 'px';
    while (fs > 6 && (t.scrollHeight > h + 1 || t.scrollWidth > w + 1)) { fs -= 1; t.style.fontSize = fs + 'px'; }
  } else {
    t.style.fontSize = (n.ts || 14) + 'px';
    t.style.whiteSpace = n.wr ? 'pre-wrap' : 'pre';
    t.style.overflow = 'hidden';
  }
}
function desenharNo(n, pai, x, y, w, h, z) {
  if (n.v === false) return;
  const el = document.createElement('div'); el.className = 'g';
  el.style.left = x + 'px'; el.style.top = y + 'px'; el.style.width = w + 'px'; el.style.height = h + 'px';
  el.style.zIndex = n.z || 1;
  if (n.gr) { el.style.transform = `rotate(${n.gr}deg)`; el.style.transformOrigin = 'center center'; }
  const cnt = filho(n, 'UICorner');
  if (cnt) { const r = cnt.rad || [0, 8]; el.style.borderRadius = Math.min(r[0] * Math.min(w, h) + r[1], Math.min(w, h) / 2) + 'px'; }
  const bgt = n.bgt === undefined ? 0 : n.bgt;
  if (bgt < 1 && n.bg && n.c !== 'ScreenGui') {
    el.style.backgroundColor = rgb(n.bg, 1 - bgt);
    const gr = filho(n, 'UIGradient');
    if (gr && gr.cs && gr.cs[0] && gr.on !== false) {
      el.style.backgroundImage = `linear-gradient(${(gr.rot || 0) + 90}deg, ${rgb(gr.cs[0])}, ${rgb(gr.cs[1] || gr.cs[0])})`;
      el.style.backgroundBlendMode = 'multiply';
    }
  }
  const sk = filho(n, 'UIStroke');
  if (sk && (sk.tr || 0) < 1 && (sk.mode !== 'Contextual' || !/Text/.test(n.c))) {
    el.style.boxShadow = `0 0 0 ${sk.th || 1}px ${rgb(sk.cor || [0, 0, 0], 1 - (sk.tr || 0))}`;
  }
  if (n.c === 'ScrollingFrame' || n.c === 'ViewportFrame') el.style.overflow = 'hidden';
  if (n.c === 'ViewportFrame' && bgt >= 1) { el.style.background = 'radial-gradient(circle, rgba(255,255,255,.18), transparent 70%)'; }
  pai.appendChild(el);
  if (/Text/.test(n.c)) caixaTexto(el, n, w, h);
  desenharFilhos(n, el, w, h);
}
function desenharFilhos(n, el, w, h) {
  const pad = filho(n, 'UIPadding');
  let ox = 0, oy = 0, cw = w, ch = h;
  if (pad) { const l = pad.l ? pad.l[0] * w + pad.l[1] : 0, r = pad.r ? pad.r[0] * w + pad.r[1] : 0, t = pad.t ? pad.t[0] * h + pad.t[1] : 0, b = pad.b ? pad.b[0] * h + pad.b[1] : 0; ox = l; oy = t; cw = w - l - r; ch = h - t - b; }
  const kids = (n.k || []).filter(k => ehGui(k) && k.v !== false);
  const lista = filho(n, 'UIListLayout'), grade = filho(n, 'UIGridLayout');
  if (lista || grade) {
    const lay = lista || grade;
    if (lay.sort === 'LayoutOrder' || grade) kids.sort((a, b) => (a.lo || 0) - (b.lo || 0));
  }
  if (lista) {
    const hor = lista.dir === 'Horizontal';
    const p = lista.pad ? lista.pad[0] * (hor ? cw : ch) + lista.pad[1] : 0;
    const tams = kids.map(k => tamanho(k, cw, ch));
    const total = tams.reduce((s, t) => s + (hor ? t[0] : t[1]), 0) + p * Math.max(0, kids.length - 1);
    let cur = 0;
    const al = hor ? lista.ha : lista.va;
    if (al === 'Center') cur = ((hor ? cw : ch) - total) / 2; else if (al === 'Right' || al === 'Bottom') cur = (hor ? cw : ch) - total;
    kids.forEach((k, i) => {
      const [kw, kh] = tams[i];
      let x, y;
      if (hor) { x = cur; const va = lista.va; y = va === 'Center' ? (ch - kh) / 2 : va === 'Bottom' ? ch - kh : 0; cur += kw + p; }
      else { y = cur; const ha = lista.ha; x = ha === 'Center' ? (cw - kw) / 2 : ha === 'Right' ? cw - kw : 0; cur += kh + p; }
      desenharNo(k, el, ox + x, oy + y, kw, kh);
    });
    return;
  }
  if (grade) {
    const c = grade.cell || [0, 100, 0, 100], cp = grade.cpad || [0, 5, 0, 5];
    const gw = c[0] * cw + c[1], gh = c[2] * ch + c[3], px = cp[0] * cw + cp[1], py = cp[2] * ch + cp[3];
    let porLinha = Math.max(1, Math.floor((cw + px) / (gw + px)));
    if (grade.max && grade.max > 0) porLinha = Math.min(porLinha, grade.max);
    const usado = porLinha * gw + (porLinha - 1) * px;
    const x0 = grade.ha === 'Center' ? (cw - usado) / 2 : grade.ha === 'Right' ? cw - usado : 0;
    kids.forEach((k, i) => { const col = i % porLinha, lin = Math.floor(i / porLinha); desenharNo(k, el, ox + x0 + col * (gw + px), oy + lin * (gh + py), gw, gh); });
    return;
  }
  for (const k of kids) {
    const [kw, kh] = tamanho(k, cw, ch);
    const p = k.pos || [0, 0, 0, 0], ap = v2(k.ap) || { x: 0, y: 0 };
    desenharNo(k, el, ox + p[0] * cw + p[1] - ap.x * kw, oy + p[2] * ch + p[3] - ap.y * kh, kw, kh);
  }
}
function desenhar() {
  const raiz = document.getElementById('raiz');
  const guis = DADOS.filter(g => g.on !== false && !ESCONDER[g.n]).sort((a, b) => (a.ord || 0) - (b.ord || 0));
  guis.forEach((g, i) => {
    const camada = document.createElement('div'); camada.className = 'g';
    const topo = g.ign ? 0 : 36;
    camada.style.left = '0px'; camada.style.top = topo + 'px'; camada.style.width = W + 'px'; camada.style.height = (H - topo) + 'px';
    camada.style.zIndex = 10 + i;
    raiz.appendChild(camada);
    desenharFilhos(g, camada, W, H - topo);
  });
}
