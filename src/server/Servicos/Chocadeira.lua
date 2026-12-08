-- Chocadeira.lua — Zona dos Ovos do Prado: no MERCADO você só compra (o ovo vai para a sua bolsa)
-- e na CHOCADEIRA você coloca o ovo num ninho; depois de um tempinho nasce o monstro.
-- Ovos chocados no ninho têm mais sorte (raridade e brilhante) que os abertos na hora.
-- Perfil: p.ovosGuardados = { [ilhaId] = quantidade }, p.ninhos = { ["n1".."n3"] = { area, fim } }
-- (chaves de texto: o DataStore não aceita lista com buracos)

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Ilhas = require(Shared.Ilhas)
local Monstros = require(Shared.MonstrosAdapter)
local MD = require(Shared.Missoes)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)
local Equipe = require(script.Parent.Equipe)
local Loja = require(script.Parent.Loja)
local Interacoes = require(script.Parent.Interacoes)
local Missoes = require(script.Parent.Missoes)

local Chocadeira = {}

local rAbrirMercado = Missoes.remote("RemoteEvent", "AbrirMercadoOvos") -- servidor -> cliente
local rAbrirNinho = Missoes.remote("RemoteEvent", "AbrirNinho")         -- servidor -> cliente (slot vazio)
local rNasceu = Missoes.remote("RemoteEvent", "OvoNasceu")              -- servidor -> cliente (resultado)
local fComprar = Missoes.remote("RemoteFunction", "ComprarOvoGuardar")  -- cliente -> servidor (area, qtd)
local fColocar = Missoes.remote("RemoteFunction", "ColocarNoNinho")     -- cliente -> servidor (slot, area)

local function prepara(p)
	if type(p.ovosGuardados) ~= "table" then p.ovosGuardados = {} end
	if type(p.ninhos) ~= "table" then p.ninhos = {} end
end

local function totalGuardados(p)
	local n = 0
	for _, q in pairs(p.ovosGuardados) do n += q end
	return n
end

local function nascer(player, p, slot)
	local ninho = p.ninhos["n" .. slot]
	local area = ninho.area
	local sorte = (1 + (p.upgrades.Sorte or 0) * 0.05) * MD.CHOCAR_SORTE
	local dupla = Economia.temPasse(player, "SorteDupla") or Economia.boostAtivo(player, "Sorte2x")
	if dupla then sorte *= 2 end
	local id = Monstros.sortearSpawn(area, sorte)
	local brilhante = Monstros.brilhante((dupla and 2 or 1) * 3 * MD.CHOCAR_BRILHANTE)
	local nivel = math.max(1, Monstros.nivelSelvagem(area) - 1)
	local uid, novo = Equipe.adicionar(player, id, nivel, brilhante)
	if not uid then return nil end -- inventário cheio: o ovo continua no ninho
	p.ninhos["n" .. slot] = nil
	Missoes.contar(player, "chocados")
	Dados.sujo(player)
	local estagio = Monstros.estagioPorNivel(nivel)
	return { uid = uid, id = id, nome = Monstros.nome(id, estagio), estagio = estagio, brilhante = brilhante, novo = novo,
		raridade = Monstros.info(id).raridade, nivel = nivel, area = area }
end

function Chocadeira.iniciar()
	Interacoes.registrar("MercadoOvos", function(player)
		local p = Dados.perfil(player)
		if not p then return end
		prepara(p)
		rAbrirMercado:FireClient(player)
	end)

	Interacoes.registrar("Chocadeira", function(player, prompt)
		local p = Dados.perfil(player)
		local slot = prompt:GetAttribute("Slot")
		if not p or type(slot) ~= "number" or slot < 1 or slot > MD.NINHOS then return end
		prepara(p)
		local ninho = p.ninhos["n" .. slot]
		if not ninho then
			rAbrirNinho:FireClient(player, slot)
		elseif os.time() < (ninho.fim or 0) then
			Economia.aviso(player, ("🐣 Still hatching... %d seconds left."):format(ninho.fim - os.time()), "info")
		else
			local r = nascer(player, p, slot)
			if r then rNasceu:FireClient(player, r) end
		end
	end)

	fComprar.OnServerInvoke = function(player, area, qtd)
		local p = Dados.perfil(player)
		if not p or type(area) ~= "string" or not Ilhas.porId[area] then return false end
		prepara(p)
		if not p.ilhasVisitadas[area] then
			Economia.aviso(player, "Visit that island first to buy its egg!", "erro")
			return false
		end
		qtd = (qtd == 3) and 3 or 1
		if totalGuardados(p) + qtd > MD.OVOS_GUARDADOS_MAX then
			Economia.aviso(player, ("Your egg bag is full (max %d). Go hatch some!"):format(MD.OVOS_GUARDADOS_MAX), "erro")
			return false
		end
		if not Economia.gastar(player, "Moedas", Loja.custoOvo(area) * qtd) then
			Economia.aviso(player, "Not enough coins for the egg.", "erro")
			return false
		end
		p.ovosGuardados[area] = (p.ovosGuardados[area] or 0) + qtd
		p.stats.ovos += qtd
		Economia.aviso(player, ("🥚 Saved %d egg(s). Take them to the Incubator to hatch!"):format(qtd), "sucesso")
		Dados.sujo(player)
		return true
	end

	fColocar.OnServerInvoke = function(player, slot, area)
		local p = Dados.perfil(player)
		if not p or type(slot) ~= "number" or slot < 1 or slot > MD.NINHOS or type(area) ~= "string" then return false end
		prepara(p)
		slot = math.floor(slot)
		if p.ninhos["n" .. slot] then return false end
		if (p.ovosGuardados[area] or 0) < 1 then return false end
		p.ovosGuardados[area] -= 1
		if p.ovosGuardados[area] <= 0 then p.ovosGuardados[area] = nil end
		local tempo = MD.CHOCAR_SEGUNDOS
		if Economia.temPasse(player, "VIP") then tempo = math.floor(tempo / 2) end
		p.ninhos["n" .. slot] = { area = area, fim = os.time() + tempo }
		Economia.aviso(player, ("🐣 Egg in nest %d! Come back in %d seconds."):format(slot, tempo), "sucesso")
		Dados.sujo(player)
		return true
	end

	Dados.aoCarregar.Event:Connect(function(_, p) prepara(p) end)
	for _, pl in ipairs(Players:GetPlayers()) do
		local p = Dados.perfil(pl)
		if p then prepara(p) end
	end
end

return Chocadeira
