# Prévia: botão TREINAR some com menu aberto + janela de comandos de admin (/cmds).
# Usa o mesmo desenho do compacta.py.
#   python3 tools/previa-interface/admin.py /tmp/prevadm   (precisa de bg.png dentro da pasta)
#   node tools/previa-interface/shot-admin.js /tmp/prevadm /tmp/saida
import sys, os
AQUI = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(AQUI, "compacta.py"), encoding="utf-8").read().split("os.makedirs(out")[0]
exec(src)
out = sys.argv[1]

CSS2 = r"""
.painel{position:absolute;border-radius:18px;border:4px solid;background:linear-gradient(#2c204a,#1c1430);overflow:hidden;box-shadow:0 10px 30px rgba(0,0,0,.45)}
.barra{height:52px;display:flex;align-items:center;padding-left:18px;font-size:26px;background-image:linear-gradient(rgba(255,255,255,.25),rgba(0,0,0,.15))}
.x{position:absolute;right:8px;top:6px;width:40px;height:40px;border-radius:12px;background:#f04650;border:3px solid #0f0a19;display:flex;align-items:center;justify-content:center;font-size:22px}
.item{border-radius:12px;background:#2a1f45;border:2px solid #0f0a19;padding:8px 12px;margin-bottom:6px}
.sec{color:#ffcd32;font-size:22px;margin:8px 0 4px}
.cmd{font-size:19px}.ex{font-family:sans-serif;font-weight:600;font-size:13px;color:#d7cdfa}
.chat{position:absolute;left:12px;top:64px;width:360px;border-radius:10px;background:rgba(20,20,30,.55);padding:8px 10px;font-family:sans-serif;font-weight:600;font-size:15px}
.chat input{width:100%;margin-top:6px;border-radius:6px;border:0;padding:6px 8px;font-size:15px;background:rgba(255,255,255,.9)}
.notif{position:absolute;right:16px;width:360px;height:56px;border-radius:12px;background:linear-gradient(#fff,#d7d7e1);border:3px solid;display:flex;align-items:center;gap:10px;padding-left:8px;color:#1a1a2a;font-size:17px}
.selo{width:40px;height:40px;border-radius:10px;display:flex;align-items:center;justify-content:center;font-size:22px;border:2px solid #0f0a19}
"""

def sem_botao(h, vpx, mobile):
    a = h.index('<div class=base')
    b = h.index(f'<div style="position:absolute;left:{vpx-95}px') if mobile else len(h)
    return h[:a] + h[b:]

def painel_loja(vpx, vpy, titulo, cor):
    w = min(max(vpx * .66, 300), 900); hh = min(max(vpy * .74, 260), 640)
    x, y = vpx / 2 - w / 2, vpy / 2 - hh / 2
    itens = [("👆", "Clique Forte", "+1 moeda por clique", "250"), ("⚡", "Clique Crítico", "+5% de chance", "900"), ("🤖", "Auto Clique", "clica sozinho", "2.500"), ("🍀", "Sorte", "mais monstros raros", "4.000")]
    if "Passes" in titulo:
        itens = [("⭐", "VIP", "2x moedas e tag VIP", "R$ 5"), ("👆", "2x Cliques", "cada clique vale 2", "R$ 49"), ("🤖", "Auto Clique Pro", "clica rápido sozinho", "R$ 99"), ("🪂", "Asa Delta", "plana pelo mapa", "R$ 25")]
    cards = "".join(f'<div class=item style="display:flex;align-items:center;gap:12px"><div style="font-size:30px">{i}</div><div style="flex:1"><div class=t style="font-size:20px">{n}</div><div class=ex>{d}</div></div><div class=t style="background:#46d26e;border:3px solid #0f0a19;border-radius:10px;padding:4px 12px;font-size:18px">{p}</div></div>' for i, n, d, p in itens)
    return f'<div class="painel t" style="left:{x}px;top:{y}px;width:{w}px;height:{hh}px;border-color:{cor}"><div class=barra style="background-color:{cor}">{titulo}</div><div class=x>X</div><div style="padding:12px">{cards}</div></div>'

AJUDA = [
    ("🪙 Dar coisas",),
    ("/dar Fulano 1000 moedas", "dá moedas (também: /darFulano1000moedas)"),
    ("/dar Fulano 50 gemas", "dá gemas"),
    ("/dar eu 100k moedas", "eu = você mesmo • todos = todo mundo • 100k, 2m, 100.000"),
    ("/dar Fulano monstro dragão 10 brilhante", "dá um monstro (nível e brilhante são opcionais)"),
    ("👑 Itens de admin",),
    ("/itens", "você ganha 👋 Tapa Kick, 💨 Tapa Voador e ❄️ Varinha de Gelo"),
    ("/dar Fulano tapa", "dá um item para alguém (tapa, voador, gelo ou itens)"),
    ("/tapa Fulano", "uma MÃO GIGANTE dá um tapa e expulsa do servidor"),
    ("/voar Fulano", "manda voando longe • /congelar Fulano = congela 6 s"),
    ("🧹 Tirar e punir",),
    ("/kick Fulano motivo", "expulsa do servidor"),
]

def janela_admin(vpx, vpy):
    w = min(vpx * .7, 900); hh = min(vpy * .82, 640)
    x, y = vpx / 2 - w / 2, vpy / 2 - hh / 2
    linhas = ""
    for l in AJUDA:
        if len(l) == 1:
            linhas += f'<div class="sec t">{l[0]}</div>'
        else:
            linhas += f'<div class=item><div class="cmd t">{l[0]}</div><div class=ex>{l[1]}</div></div>'
    caixa = '<div style="display:flex;gap:10px;margin-bottom:10px"><div style="flex:1;height:44px;border-radius:10px;background:#0f0a19;border:2px solid #ffcd32;display:flex;align-items:center;padding-left:10px;font-size:20px;color:#fff">/dar Dora666linda 100000 moedas<span style="opacity:.7">|</span></div><div class=t style="width:100px;height:44px;border-radius:12px;background:#46d26e;border:3px solid #0f0a19;display:flex;align-items:center;justify-content:center;font-size:20px">ENVIAR</div></div>'
    return f'<div class="painel t" style="left:{x}px;top:{y}px;width:{w}px;height:{hh}px;border-color:#ffcd32"><div class=barra style="background-color:#ffcd32">👑 Comandos de Admin</div><div class=x>X</div><div style="padding:12px">{caixa}{linhas}</div></div>'

def notifs(vpy, lista):
    h = ""
    for i, (ic, cor, txt) in enumerate(lista):
        h += f'<div class=notif style="top:{vpy - 150 - (len(lista) - i) * 64}px;border-color:{cor}"><div class=selo style="background:{cor}">{ic}</div>{txt}</div>'
    return h

def page2(nome, w, h, corpo, label):
    open(os.path.join(out, nome + ".html"), "w").write(f'<html><head><meta charset=utf-8><style>{CSS}{CSS2}body{{width:{w}px;height:{h}px}}</style></head><body>{corpo}<div class=lab>{label}</div></body></html>')

os.makedirs(out, exist_ok=True)
# celular: antes (menu fechado) e com a loja aberta
page2("1-celular-menu-fechado", 873, 393, hud(873, 393, 180, True), "Menu fechado: botão TREINAR sempre na tela")
page2("2-celular-loja-aberta", 873, 393, sem_botao(hud(873, 393, 180, True), 873, True).replace('<div class="colr t"', '<div class="colr t" style="display:none"') + painel_loja(873, 393, "🛒 Loja do Seu Clique", "#46aaff"), "Loja aberta: o botão desce e some (volta quando fecha)")
page2("3-computador-passes-aberto", 1600, 900, sem_botao(hud(1600, 900, 210, False), 1600, False).replace('<div class="colr t"', '<div class="colr t" style="display:none"') + painel_loja(1600, 900, "👑 Game Passes", "#ffcd32"), "Game Passes aberto: nada atrapalhando a tela")
chat = '<div class=chat><div><b style="color:#ffcd32">[Lian]</b> oi gente!</div><div><b style="color:#7fd">[Dora666linda]</b> me da moedas kkk</div><input value="/darDora666linda100000moedas"></div>'
page2("4-comando-grudado", 1600, 900, hud(1600, 900, 210, False) + chat + notifs(900, [("✅", "#46d26e", "✅ Presente entregue para 1 jogador(es)."), ("✨", "#965aff", "🎁 Dora666linda ganhou 100.000 moedas!")]), "Comando grudado funciona (e não aparece no chat dos outros)")
page2("5-janela-admin", 1600, 900, sem_botao(hud(1600, 900, 210, False), 1600, False).replace('<div class="colr t"', '<div class="colr t" style="display:none"') + janela_admin(1600, 900), "/cmds abre a janela de comandos (só para admin)")
