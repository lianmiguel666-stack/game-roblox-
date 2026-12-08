-- Prévia da Torre dos Desafios, Roda da Sorte, ranking da Torre e bônus da equipe.
-- Rode DEPOIS do cenas_ui.lua, com CENAS_PAINEIS = {} e pre_bindable.lua (veja LEIAME.md).
local tela, abrir, passar = PREVIA.tela, PREVIA.abrir, PREVIA.passar
local T = require(SRC.client.UI.Tema)
local Dados = require(SRC.server.Servicos.Dados)
local Equipe = require(SRC.server.Servicos.Equipe)
local Estado = require(SRC.client.Estado)
local RS = game:GetService("ReplicatedStorage")
local rem = RS.Remotes
T.fecharTudo()
for _, g in ipairs(LOCAL.PlayerGui:GetChildren()) do
	if g.Name == "AdminAjuda" then g.Enabled = false end
end
-- tween que termina na hora (a roda precisa do Completed)
local TS = game:GetService("TweenService")
rawget(TS, "_props").Create = function(_, o, info, p)
	local done = SINAL()
	return { Play = function() for k, v in pairs(p or {}) do o[k] = v end task.defer(function() done:Fire() end) end, Cancel = function() end, Pause = function() end, Completed = done }
end
local p = Dados.perfil(LOCAL)
p.moedas, p.gemas = 184500, 260
p.roda.gratis = 0
p.torre.melhor = 12
-- equipe de 3 monstros de fogo (bônus da equipe + time do mesmo elemento)
local Monstros = require(SRC.shared.MonstrosAdapter)
local fogo = {}
for _, id in ipairs(Monstros.lista()) do
	local ok, info = pcall(Monstros.info, id)
	if ok and info and info.elemento == "Fogo" and #fogo < 3 then table.insert(fogo, { id = id, rar = info.raridade }) end
end
p.equipe = {}
for i, f in ipairs(fogo) do
	local uid = Equipe.adicionar(LOCAL, f.id, 14 + i * 3, i == 3)
	if uid then
		local k = table.find(p.equipe, uid)
		if not k then table.insert(p.equipe, uid) end
		if i == 1 then p.lider = uid end
	end
end
while #p.equipe > 3 do table.remove(p.equipe) end
Dados.enviarAgora(LOCAL)
passar(10)
Estado.mudou.Event:Fire(Estado.perfil)
passar(30)
tela("t1-hud-botao-roda")
-- Roda da Sorte
abrir("Roda")
Estado.mudou.Event:Fire(Estado.perfil)
tela("t2-roda-da-sorte")
-- gira (grátis) apertando o botão de verdade
local botao = PREVIA.botaoComTexto(LOCAL.PlayerGui, "FREE SPIN")
if botao then botao.Activated:Fire() end
passar(40)
Dados.enviarAgora(LOCAL)
passar(10)
Estado.mudou.Event:Fire(Estado.perfil)
tela("t3-roda-depois-do-giro")
-- ranking da Torre
RS:SetAttribute("RankingTorre", game:GetService("HttpService"):JSONEncode({
	{ n = "Lian", v = 42 }, { n = "MegaClicker", v = 35 }, { n = "DoraLinda", v = 28 }, { n = "ToastKing", v = 21 }, { n = "NoobMaster", v = 15 },
	{ n = "SkyRunner", v = 12 }, { n = "PixelPro", v = 10 }, { n = "Banana77", v = 7 }, { n = "ZapZap", v = 5 }, { n = "Cookie", v = 3 },
}))
abrir("Ranking")
local bTorre = PREVIA.botaoComTexto(LOCAL.PlayerGui, "Trial Tower")
if bTorre then bTorre.Activated:Fire() end
passar(10)
tela("t4-ranking-torre")
-- inventário com bônus da equipe
abrir("Inventario")
Estado.mudou.Event:Fire(Estado.perfil)
T.paineis.Inventario.aoAbrir.Event:Fire()
tela("t5-bonus-da-equipe")
T.fecharTudo()
passar(10)
-- batalha da Torre
local Torre = require(SRC.server.Servicos.Torre)
LOCAL:SetAttribute("EmBatalha", nil)
Torre.entrar(LOCAL)
passar(3)
tela("t6-torre-andar-1")
local c = Torre._corrida(LOCAL)
if c then
	for _, m in ipairs(c.lado.monstros) do m.ataque = 1e7 end
	local voltas = 0
	while Torre._corrida(LOCAL) and Torre._corrida(LOCAL).andar < 5 and voltas < 20000 do voltas += 1 TICK(1) end
	passar(3)
	tela("t7-torre-guardiao-andar-5")
end
