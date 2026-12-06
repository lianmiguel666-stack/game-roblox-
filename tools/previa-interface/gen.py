import sys, os
out = sys.argv[1]
CSS = r"""
@import url('https://fonts.googleapis.com/css2?family=Fredoka:wght@600;700&display=swap');
*{box-sizing:border-box;margin:0;padding:0}
body{width:1280px;height:760px;overflow:hidden;font-family:'Fredoka','Noto Color Emoji',sans-serif;font-weight:700;color:#fff;position:relative}
.bg{position:absolute;inset:-20px;background:url(bg.png) center/cover;filter:blur(7px) brightness(.85)}
.t{white-space:nowrap; -webkit-text-stroke:1.2px #0f0a19; paint-order:stroke fill; text-shadow:0 2px 0 #0f0a19}
.box{position:absolute;background:#1c1430;border-radius:25px}
.money{position:absolute;top:10px;height:50px;width:200px;border-radius:25px;background:#1c1430;display:flex;align-items:center;font-size:30px;padding-left:10px;gap:8px}
.mbtn{width:78px;height:70px;border-radius:12px;border:3px solid #0f0a19;display:flex;flex-direction:column;align-items:center;justify-content:center;font-size:15px;position:relative;overflow:hidden}
.mbtn .i{font-size:32px;line-height:38px}
.shine::after{content:"";position:absolute;top:-40%;left:30%;width:28%;height:180%;transform:rotate(20deg);background:linear-gradient(90deg,transparent,rgba(255,255,255,.6),transparent)}
.dot{position:absolute;top:-8px;right:-10px;width:24px;height:24px;border-radius:12px;background:#f04650;border:2px solid #fff;font-size:14px;display:flex;align-items:center;justify-content:center;z-index:3}
.col{position:absolute;display:flex;flex-direction:column;gap:10px}
.panel{position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);background:linear-gradient(#2c204a,#1c1430);border-radius:18px;overflow:hidden}
.ptit{height:52px;display:flex;align-items:center;padding-left:18px;font-size:30px;position:relative}
.x{position:absolute;right:8px;top:6px;width:40px;height:40px;border-radius:12px;background:#f04650;border:3px solid #0f0a19;display:flex;align-items:center;justify-content:center;font-size:24px}
.btn{border-radius:12px;border:3px solid #0f0a19;display:flex;align-items:center;justify-content:center;position:relative;overflow:hidden}
.big{position:absolute;left:0;right:0;text-align:center}
.note{position:absolute;right:16px;width:360px;height:56px;border-radius:12px;background:#f2f2f5;display:flex;align-items:center;gap:10px;padding:0 10px;color:#fff}
.label{position:absolute;left:12px;bottom:10px;background:rgba(0,0,0,.55);font-family:sans-serif;font-weight:600;font-size:13px;padding:4px 10px;border-radius:8px}
"""
def hud(extra_right=True, passes_shine=True, combo=None, dica=None):
    h = """<div class=bg></div>
<div class="money t" style="left:430px;border:3px solid #ffcd32;color:#ffcd32">🪙 <span>48.920</span></div>
<div class="money t" style="left:642px;border:3px solid #5adcff;color:#5adcff">💎 <span>212</span></div>
<div class=col style="left:12px;top:140px">"""
    for ic,tx,c,extra in [("🐾","Monstros","#ff5096",""),("🛒","Loja","#46aaff",""),("👑","Passes","#ffcd32","shine" if passes_shine else ""),("🗺️","Mapa","#46d26e",""),("🎁","Diário","#965aff",""),("📖","Coleção","#ff8c28","")]:
        h += f'<div class="mbtn t {extra}" style="background:{c}"><div class=i>{ic}</div>{tx}</div>'
    h += "</div>"
    if extra_right:
        h += """<div class=col style="right:12px;top:190px">
<div class="mbtn t" style="background:#46d26e;overflow:visible"><div class=dot>2</div><div class=i style="transform:rotate(-12deg)">🎁</div>PEGAR!</div>
<div class="mbtn t" style="background:#ff5096"><div class=i>🎟️</div>Códigos</div>
<div class="mbtn t" style="background:#ffcd32"><div class=i>🏆</div>Ranking</div></div>"""
    h += """<div class=box style="left:380px;bottom:14px;width:330px;height:110px;border-radius:16px;border:3px solid #5adc6e;background:linear-gradient(#2c204a,#1c1430);padding:6px 12px">
<div class=t style="font-size:24px">Brigadeirinho</div><div style="font-size:15px;color:#dcd2ff">🪨 Terra · Comum · Nv. 14 · ★</div>
<div style="margin-top:4px;height:22px;border-radius:11px;background:#0f0a19;position:relative"><div style="width:82%;height:100%;border-radius:11px;background:linear-gradient(#8cff8c,#28b450)"></div><div class=t style="position:absolute;inset:0;text-align:center;font-size:15px;line-height:22px">XP 101 / 123</div></div>
<div style="font-size:15px;color:#ffcd32;margin-top:4px">⚡ Evolui no nível 15  (treine clicando!)</div></div>
<div style="position:absolute;left:750px;bottom:14px;width:150px;height:150px;border-radius:75px;border:5px solid #fff;background:linear-gradient(#ff8cc8,#dc2878);display:flex;flex-direction:column;align-items:center;justify-content:center" class=t><div style="font-size:54px">👆</div><div style="font-size:28px">TREINAR</div></div>"""
    if combo:
        n,b,cor = combo
        h += f"""<div style="position:absolute;left:445px;bottom:142px;width:200px;text-align:center">
<div class=t style="font-size:36px;color:{cor}">COMBO x{n}</div><div class=t style="font-size:19px">+{b}% 🪙</div>
<div style="margin:3px auto 0;width:80%;height:6px;border-radius:3px;background:#0f0a19"><div style="width:70%;height:100%;border-radius:3px;background:{cor}"></div></div></div>"""
    if dica:
        h += f"""<div style="position:absolute;left:710px;bottom:274px;width:230px;height:86px;border-radius:16px;background:#1c1430;border:3px solid #ffcd32;text-align:center;padding-top:6px">
<div class=t style="font-size:34px;color:#ffcd32">CLIQUE AQUI! 👇</div><div class=t style="font-size:19px">{dica}/20 cliques = 🎁 presente!</div></div>"""
    return h

def coins():
    s=""
    for (x,y,sz,r) in [(800,520,34,-30),(760,420,30,20),(690,300,28,-50),(600,170,24,30),(520,80,22,0),(870,470,32,60)]:
        s+=f'<div style="position:absolute;left:{x}px;top:{y}px;font-size:{sz}px;transform:rotate({r}deg)">🪙</div>'
    return s
def flut(txt,x,y,cor,sz,r=-8):
    return f'<div class=t style="position:absolute;left:{x}px;top:{y}px;font-size:{sz}px;color:{cor};transform:rotate({r}deg)">{txt}</div>'
def titulo(a,b,cor,top=170):
    return f'<div class="big t" style="top:{top}px;font-size:84px;color:{cor};-webkit-text-stroke:3px #0f0a19">{a}</div>' + (f'<div class="big t" style="top:{top+98}px;font-size:32px">{b}</div>' if b else "")

def panel(w,h,titulo_,cor,body):
    return f"""<div style="position:absolute;inset:0;background:rgba(0,0,0,.15)"></div><div class=panel style="width:{w}px;height:{h}px;border:4px solid {cor}">
<div class="ptit t" style="background:{cor}">{titulo_}<div class="x t">X</div></div><div style="position:absolute;left:12px;right:12px;top:60px;bottom:12px">{body}</div></div>"""

cenas = {}
# 1 combo
cenas["1-combo-de-cliques"] = hud(combo=(50,50,"#ff5096")) + coins() + flut("CRÍTICO! +2.450",700,420,"#ff8c28",44) + flut("+490 🪙",920,500,"#ffcd32",30,10) + titulo("COMBO 50!","+50% de moedas","#ff5096")
# 2 presentes
cards=""
pres=[("🎁","🪙 150","✅ Pego","#403068","#403068"),("💎","💎 5","✅ Pego","#403068","#403068"),("🎁","🪙 600","PEGAR!","#46d26e","#ffcd32"),("💎","💎 10","PEGAR!","#46d26e","#ffcd32"),("🎁","🪙 2.000","⏳ 3:41","#403068","#46d26e"),("💎","💎 20","⏳ 8:41","#403068","#46d26e"),("⚡","⚡ 2x Moedas 10min","⏳ 14:41","#403068","#46d26e"),("🎁","💎 40  🪙 5.000","⏳ 21:41","#403068","#46d26e")]
for ic,pr,bt,bc,brd in pres:
    cards+=f'''<div style="width:150px;height:160px;border-radius:14px;border:3px solid {brd};background:linear-gradient(#285a3c,#2c204a);position:relative;text-align:center">
<div style="font-size:44px;margin-top:6px">{ic}</div><div class=t style="font-size:18px;color:#ffcd32;height:40px;padding:0 4px">{pr}</div>
<div class="btn t" style="position:absolute;left:10px;right:10px;bottom:8px;height:42px;background:{bc};font-size:20px">{bt}</div></div>'''
body=f'<div class=t style="text-align:center;font-size:18px;color:#d2ffdc;margin-bottom:8px">Fique no jogo para abrir todos! Eles voltam toda vez que você entra.</div><div style="display:grid;grid-template-columns:repeat(4,150px);gap:12px;justify-content:center">{cards}</div>'
cenas["2-presentes-gratis"] = hud() + panel(720,470,"🎁 Presentes Grátis","#46d26e",body)
# 3 codigos
body='''<div class=t style="text-align:center;font-size:21px;line-height:26px">Digite um código para ganhar prêmios!<br>Ache códigos novos na descrição do jogo.</div>
<div style="margin:14px 10px;height:60px;border-radius:12px;background:#0f0a19;border:3px solid #ff5096;display:flex;align-items:center;justify-content:center;font-size:34px" class=t>LANCAMENTO</div>
<div class="btn t shine" style="margin:22px auto 0;width:240px;height:58px;background:#46d26e;font-size:28px">RESGATAR</div>'''
cenas["3-codigos"] = hud() + panel(560,330,"🎟️ Códigos","#ff5096",body) + titulo("🎟️ LANCAMENTO!","🪙 1.000  💎 25","#ff5096",40)
# 4 ranking
rows=""
data=[("🥇","SuperClicker_BR","1.284.330","#ffcd32"),("🥈","Lian","982.114","#d2dceb"),("🥉","MonstroMestre","770.502","#e68c46"),("#4","pedrinho2014","611.900","#fff"),("#5","Bia_Gamer","540.221","#fff"),("#6","xXDragaoXx","498.007","#fff"),("#7","LucasGamer","455.120","#fff"),("#8","clickzin","401.889","#fff"),("#9","Rafa_Roblox","377.450","#fff"),("#10","ManuMonstros","350.010","#fff")]
for i,(m,n,v,c) in enumerate(data):
    bgc="#403068" if i%2==0 else "#2c204a"
    rows+=f'<div style="height:37px;border-radius:10px;background:{bgc};display:flex;align-items:center;padding:0 12px;margin-bottom:5px;font-size:22px" class=t><span style="width:60px;color:{c};text-align:center">{m}</span><span style="flex:1;color:{c};padding-left:10px">{n}</span><span style="color:#ffcd32">👆 {v}</span></div>'
rows+='<div class=t style="height:44px;border-radius:12px;background:#403068;border:2px solid #ff5096;display:flex;align-items:center;justify-content:center;font-size:19px;margin-top:6px">Você: 👆 12.408 cliques — clique mais para entrar no top!</div>'
cenas["4-ranking"] = hud() + panel(620,560,"🏆 Top Clicadores do Mundo","#ffcd32",rows)
# 5 boas-vindas + oferta
oferta='''<div style="position:absolute;left:12px;bottom:20px;width:330px;height:100px;border-radius:16px;border:4px solid #ffcd32;background:linear-gradient(90deg,#6e5014,#1c1430);z-index:5">
<div style="position:absolute;left:12px;top:14px;font-size:54px">👑</div><div class=t style="position:absolute;left:84px;top:10px;font-size:30px;color:#ffcd32">Vire VIP!</div>
<div class=t style="position:absolute;left:84px;top:50px;width:140px;font-size:15px;white-space:normal">+50% moedas, +25% gemas e tag VIP</div>
<div class="btn t shine" style="position:absolute;right:10px;top:22px;width:90px;height:50px;background:#46d26e;font-size:24px">VER</div>
<div class="btn t" style="position:absolute;right:-14px;top:-12px;width:28px;height:28px;background:#f04650;font-size:15px">X</div></div>'''
cenas["5-dica-inicio-e-oferta-vip"] = hud(dica=7) + flut("+1 🪙",860,520,"#ffcd32",30) + oferta
cenas["6-presente-boas-vindas"] = hud() + coins() + titulo("🎉 PRESENTE DE BOAS-VINDAS!","+300 🪙   +15 💎","#ffcd32") .replace("font-size:84px","font-size:64px")

os.makedirs(out, exist_ok=True)
for nome, h in cenas.items():
    open(os.path.join(out, nome + ".html"), "w").write(f"<!doctype html><html><head><meta charset=utf-8><style>{CSS}</style></head><body>{h}</body></html>")
print("ok", len(cenas))
