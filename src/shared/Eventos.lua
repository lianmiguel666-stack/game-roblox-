-- Eventos.lua (ReplicatedStorage.Shared.Eventos) — EVENTOS AO VIVO que acontecem sozinhos
--
-- A cada Config.EVENTOS.PERIODO_MIN minutos começa um evento que dura Config.EVENTOS.DURACAO_MIN minutos
-- (2x moedas, 2x XP, chuva de brilhantes, chuva de gemas). Todos os servidores do mundo mostram o
-- MESMO evento ao mesmo tempo, porque a conta usa só o relógio (os.time). No fim de semana
-- (sábado e domingo) tem bônus de moedas o dia inteiro.
--
-- O admin pode ligar um evento na hora com /event coins 10 (ver Admin.lua): isso grava os atributos
-- "EventoForcado" e "EventoForcadoFim" no workspace, e todo mundo vê.
--
-- Servidor e cliente usam este módulo: o servidor para dar o bônus, o cliente para mostrar a faixa.

local Config = require(script.Parent.Config)

local Eventos = {}

local CFG = Config.EVENTOS or {}
Eventos.PERIODO = (CFG.PERIODO_MIN or 30) * 60
Eventos.DURACAO = (CFG.DURACAO_MIN or 8) * 60
Eventos.FIM_DE_SEMANA_MOEDAS = CFG.FIM_DE_SEMANA_MOEDAS or 1.5

-- id = chave (não traduzir) • nome/desc = o que o jogador lê (inglês)
Eventos.LISTA = {
	{ id = "Coins2x", nome = "2x COINS", icone = "🪙", cor = Color3.fromRGB(255, 200, 40),
		desc = "Every click, chest and battle gives DOUBLE coins!", moedas = 2 },
	{ id = "XP2x", nome = "2x XP", icone = "⭐", cor = Color3.fromRGB(120, 220, 255),
		desc = "Your monsters level up twice as fast!", xp = 2 },
	{ id = "ShinyRush", nome = "SHINY RUSH", icone = "✨", cor = Color3.fromRGB(255, 120, 230),
		desc = "Shiny monsters are 3x more common (wild and eggs)!", brilhante = 3 },
	{ id = "GemRain", nome = "GEM RAIN", icone = "💎", cor = Color3.fromRGB(110, 255, 170),
		desc = "Every gem you earn is DOUBLED!", gemas = 2 },
}
Eventos.porId = {}
for _, e in ipairs(Eventos.LISTA) do Eventos.porId[e.id] = e end

-- apelidos para o comando de admin (/event coins, /event shiny...)
Eventos.APELIDOS = {
	coins = "Coins2x", coin = "Coins2x", moedas = "Coins2x", ["2xcoins"] = "Coins2x", coins2x = "Coins2x",
	xp = "XP2x", ["2xxp"] = "XP2x", xp2x = "XP2x",
	shiny = "ShinyRush", shinyrush = "ShinyRush", brilhante = "ShinyRush", dourado = "ShinyRush",
	gems = "GemRain", gem = "GemRain", gemas = "GemRain", gemrain = "GemRain",
}

local function agoraPadrao()
	return os.time()
end

-- devolve: evento atual (ou nil), quando termina, quando começa o próximo, qual é o próximo
function Eventos.atual(agora)
	agora = agora or agoraPadrao()
	local forcado = workspace:GetAttribute("EventoForcado")
	local fimForcado = workspace:GetAttribute("EventoForcadoFim")
	if type(forcado) == "string" and type(fimForcado) == "number" and fimForcado > agora and Eventos.porId[forcado] then
		return Eventos.porId[forcado], fimForcado, nil, nil
	end
	local bloco = agora // Eventos.PERIODO
	local inicio = bloco * Eventos.PERIODO
	local proximo = Eventos.LISTA[(bloco + 1) % #Eventos.LISTA + 1]
	if agora - inicio < Eventos.DURACAO then
		return Eventos.LISTA[bloco % #Eventos.LISTA + 1], inicio + Eventos.DURACAO, (bloco + 1) * Eventos.PERIODO, proximo
	end
	return nil, nil, (bloco + 1) * Eventos.PERIODO, proximo
end

-- sábado ou domingo (horário UTC, igual para todos os servidores)
function Eventos.fimDeSemana(agora)
	local d = os.date("!*t", agora or agoraPadrao())
	return d.wday == 1 or d.wday == 7
end

-- multiplicador de um campo ("moedas", "xp", "gemas", "brilhante") agora
function Eventos.mult(campo, agora)
	agora = agora or agoraPadrao()
	local m = 1
	local ev = Eventos.atual(agora)
	if ev and type(ev[campo]) == "number" then m *= ev[campo] end
	if campo == "moedas" and Eventos.fimDeSemana(agora) then m *= Eventos.FIM_DE_SEMANA_MOEDAS end
	return m
end

return Eventos
