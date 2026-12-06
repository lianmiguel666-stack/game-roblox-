# Prévia da interface compacta (celular e computador).
# Usa as MESMAS contas de Hud.aplicarLayout para posicionar tudo.
import sys, os
out = sys.argv[1]
CSS = r"""
@import url('https://fonts.googleapis.com/css2?family=Fredoka:wght@600;700&display=swap');
*{box-sizing:border-box;margin:0;padding:0}
body{overflow:hidden;font-family:'Fredoka','Noto Color Emoji',sans-serif;font-weight:700;color:#fff;position:relative}
.bg{position:absolute;inset:0;background:url(bg.png) center/cover}
.t{white-space:nowrap;-webkit-text-stroke:1px #0f0a19;paint-order:stroke fill;text-shadow:0 1px 0 #0f0a19}
.abs{position:absolute}
.pill{position:absolute;border-radius:999px;background:linear-gradient(#2c204a,#1c1430);display:flex;align-items:center;justify-content:space-between;padding-left:3px;padding-right:10px}
.bola{border-radius:50%;display:flex;align-items:center;justify-content:center}
.grid{position:absolute;display:grid;grid-template-columns:64px 64px;gap:8px;transform-origin:0 50%}
.colr{position:absolute;display:grid;grid-template-columns:64px;gap:8px;transform-origin:100% 50%}
.mb{width:64px;height:64px;border-radius:14px;border:3px solid #0f0a19;display:flex;flex-direction:column;align-items:center;justify-content:center;position:relative;font-size:12px;background-image:linear-gradient(rgba(255,255,255,.0),rgba(0,0,0,.18))}
.mb .i{font-size:30px;line-height:32px;margin-top:2px}
.dot{position:absolute;top:-7px;right:-9px;width:18px;height:18px;border-radius:9px;background:#f04650;border:2px solid #fff;font-size:11px;display:flex;align-items:center;justify-content:center}
.shine{overflow:hidden}.shine::after{content:"";position:absolute;top:-40%;left:30%;width:28%;height:180%;transform:rotate(20deg);background:linear-gradient(90deg,transparent,rgba(255,255,255,.55),transparent)}
.base{position:absolute;width:340px;height:104px;transform-origin:50% 100%}
.card{position:absolute;left:0;bottom:14px;width:262px;height:76px;border-radius:16px;border:2.5px solid #9aa0b4;background:linear-gradient(#2c204a,#1c1430);opacity:.97}
.btn{position:absolute;right:0;bottom:0;width:104px;height:104px;border-radius:52px;border:4px solid #fff;background:linear-gradient(#ff8cc8,#dc2878);box-shadow:0 4px 10px rgba(0,0,0,.35)}
.vidro{position:absolute;left:15%;top:8%;width:70%;height:32%;border-radius:999px;background:rgba(255,255,255,.18)}
.rbx{position:absolute;background:#fff;border-radius:999px;display:flex;align-items:center;gap:18px;padding:0 14px;color:#222;font-family:sans-serif;font-size:22px}
.lab{position:absolute;left:10px;bottom:8px;background:rgba(0,0,0,.6);font-family:sans-serif;font-weight:600;font-size:12px;padding:3px 9px;border-radius:7px}
"""
def roblox_topo(vpx, barra_x, mobile):
    h = f'<div class=rbx style="left:12px;top:8px;height:42px;width:{barra_x-22}px"><b style="background:#222;color:#fff;border-radius:6px;padding:0 6px;font-size:18px">▣</b>☰ <span>💬</span>{"" if mobile else " 🎙️"}</div>'
    return h

def hud(vpx, vpy, barra_x, mobile, combo=None, dica=False, nome="Torradinho", info="🔥 Fogo · Comum · Nv. 5 · ★", xp=(11,39), evo=15, borda="#9aa0b4"):
    insetTopo, altFaixa = 58, 58
    s = min(vpy/760, vpx/1200)
    em = min(max(s, .62), 1); e = min(max(s, .7), 1)
    hp = int(min(max(altFaixa-14, 28), 42)); wp = int(hp*3.3); total = wp*2+8
    esq = max(vpx/2-total/2, barra_x+8); cy = altFaixa/2
    areaTopo = max(insetTopo, cy+hp/2)+8; areaBaixo = vpy; centroY = areaTopo+(areaBaixo-areaTopo)*.45
    h = '<div class=bg></div>' + roblox_topo(vpx, barra_x, mobile)
    for i,(ic,val,cor) in enumerate([("🪙","48.920","#ffcd32"),("💎","212","#5adcff")]):
        x = esq + i*(wp+8)
        h += f'<div class=pill style="left:{x}px;top:{cy-hp/2}px;width:{wp}px;height:{hp}px;border:2.5px solid {cor}"><div class=bola style="width:{hp-6}px;height:{hp-6}px;background:{cor}40;font-size:{hp*.55}px">{ic}</div><span class=t style="color:{cor};font-size:{hp*.55}px">{val}</span></div>'
    h += f'<div class="grid t" style="left:10px;top:{centroY}px;transform:translateY(-50%) scale({em})">'
    for ic,tx,c,ex in [("🐾","Monstros","#ff5096",""),("🛒","Loja","#46aaff",""),("👑","Passes","#ffcd32","shine"),("🗺️","Mapa","#46d26e",""),("🎁","Diário","#965aff","d"),("📖","Coleção","#ff8c28","")]:
        dot = '<div class=dot></div>' if ex=="d" else ""
        h += f'<div class="mb {ex if ex=="shine" else ""}" style="background-color:{c}">{dot}<div class=i>{ic}</div>{tx}</div>'
    h += '</div>'
    h += f'<div class="colr t" style="right:10px;top:{centroY}px;transform:translateY(-50%) scale({em})">'
    for ic,tx,c,d in [("🎁","PEGAR!","#46d26e","!"),("🎟️","Códigos","#ff5096",""),("🏆","Ranking","#ffcd32","")]:
        dot = f'<div class=dot>{d}</div>' if d else ""
        h += f'<div class=mb style="background-color:{c}">{dot}<div class=i>{ic}</div>{tx}</div>'
    h += '</div>'
    frac = xp[0]/xp[1]*100
    h += f'''<div class=base style="left:{vpx/2-170}px;top:{areaBaixo-10-104}px;transform:scale({e})">
<div class=card style="border-color:{borda}">
 <div class=t style="position:absolute;left:12px;top:5px;font-size:20px">{nome}</div>
 <div style="position:absolute;left:12px;top:29px;font-size:12.5px;color:#dcd2ff">{info}</div>
 <div style="position:absolute;left:12px;top:50px;width:204px;height:18px;border-radius:9px;background:#0f0a19">
  <div style="width:{frac}%;height:100%;border-radius:9px;background:linear-gradient(#8cff8c,#28b450)"></div>
  <div class=t style="position:absolute;left:8px;top:0;line-height:18px;font-size:12px">XP {xp[0]}/{xp[1]}</div>
  <div class=t style="position:absolute;right:8px;top:0;line-height:18px;font-size:11.5px;color:#ffcd32">⚡ evolui Nv. {evo}</div>
 </div></div>
<div class="btn t"><div class=vidro></div><div style="position:absolute;left:0;right:0;top:12px;text-align:center;font-size:36px;-webkit-text-stroke:0">👆</div><div style="position:absolute;left:0;right:0;top:60px;text-align:center;font-size:18px">TREINAR</div></div>'''
    if combo:
        n,b,cor = combo
        h += f'''<div style="position:absolute;left:41px;top:-50px;width:180px;text-align:center"><div class=t style="font-size:30px;color:{cor}">COMBO x{n}</div><div class=t style="font-size:15px">+{b}% 🪙</div>
<div style="margin:2px auto 0;width:80%;height:6px;border-radius:3px;background:#0f0a19"><div style="width:65%;height:100%;border-radius:3px;background:{cor}"></div></div></div>
<div class=t style="position:absolute;left:230px;top:-60px;font-size:24px;color:#ffcd32;transform:rotate(-8deg)">+38 🪙</div>'''
    if dica:
        h += '''<div style="position:absolute;left:188px;top:-84px;width:200px;height:72px;border-radius:16px;background:#1c1430;border:3px solid #ffcd32;text-align:center;padding-top:5px"><div class=t style="font-size:27px;color:#ffcd32">CLIQUE AQUI! 👇</div><div class=t style="font-size:15px">3/20 cliques = 🎁 presente!</div></div>'''
    h += '</div>'
    if mobile:  # botão de pulo do Roblox
        h += f'<div style="position:absolute;left:{vpx-95}px;top:{vpy-90}px;width:70px;height:70px;border-radius:35px;background:rgba(40,40,40,.45);border:3px solid rgba(255,255,255,.6);display:flex;align-items:center;justify-content:center;font-size:30px">⤒</div>'
    return h

def page(nome, w, h, corpo, label):
    open(os.path.join(out, nome + ".html"), "w").write(f'<html><head><meta charset=utf-8><style>{CSS}body{{width:{w}px;height:{h}px}}</style></head><body>{corpo}<div class=lab>{label}</div></body></html>')

os.makedirs(out, exist_ok=True)
page("celular", 873, 393, hud(873, 393, 180, True), "Celular (deitado) — prévia desenhada")
page("celular-combo", 873, 393, hud(873, 393, 180, True, combo=(27, 12, "#ff8c28")), "Celular clicando: combo em cima do cartão")
page("computador", 1600, 900, hud(1600, 900, 210, False, combo=(27, 12, "#ff8c28")), "Computador — prévia desenhada")
page("computador-dica", 1600, 900, hud(1600, 900, 210, False, dica=True), "Computador — jogador novo (dica CLIQUE AQUI)")
