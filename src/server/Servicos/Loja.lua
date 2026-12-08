-- Loja.lua — upgrades, ovos, renascer e recompensa diária
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Ilhas = require(Shared.Ilhas)
local Monstros = require(Shared.MonstrosAdapter)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)
local Equipe = require(script.Parent.Equipe)

local Loja = {}

function Loja.custoOvo(area)
	local ilha = Ilhas.porId[area]
	local i = ilha and ilha.indice or 1
	return math.floor(Config.OVO_CUSTO_BASE * Config.OVO_CUSTO_MULT ^ (i - 1))
end

function Loja.iniciar()
	Net.get("ComprarUpgrade").OnServerInvoke = function(player, chave)
		local p = Dados.perfil(player)
		local u = type(chave) == "string" and Config.upgrade(chave)
		if not p or not u then return false end
		local nivel = p.upgrades[chave] or 0
		if nivel >= u.max then
			Economia.aviso(player, "That upgrade is already maxed out!", "erro")
			return false
		end
		local custo = Config.custoUpgrade(u, nivel)
		if not Economia.gastar(player, u.moeda, custo) then
			Economia.aviso(player, "You don't have enough " .. (u.moeda == "Moedas" and "coins" or "gems") .. ".", "erro")
			return false
		end
		p.upgrades[chave] = nivel + 1
		Dados.sujo(player)
		return true
	end

	Net.get("ComprarOvo").OnServerInvoke = function(player, area, quantidade)
		local p = Dados.perfil(player)
		if not p or type(area) ~= "string" or not Ilhas.porId[area] then return nil end
		if not p.ilhasVisitadas[area] then
			Economia.aviso(player, "Visit that island first to buy its egg!", "erro")
			return nil
		end
		quantidade = (quantidade == 3) and 3 or 1
		local custo = Loja.custoOvo(area) * quantidade
		if not Economia.gastar(player, "Moedas", custo) then
			Economia.aviso(player, "Not enough coins for the egg.", "erro")
			return nil
		end
		local sorte = 1 + (p.upgrades.Sorte or 0) * 0.05
		local dupla = Economia.temPasse(player, "SorteDupla") or Economia.boostAtivo(player, "Sorte2x")
		if dupla then sorte *= 2 end
		local ilha = Ilhas.porId[area]
		local resultados = {}
		for _ = 1, quantidade do
			local id = Monstros.sortearSpawn(area, sorte)
			local brilhante = Monstros.brilhante((dupla and 2 or 1) * 3) -- ovos têm 3x mais chance de brilhante
			local nivel = math.max(1, Monstros.nivelSelvagem(area) - 2)
			local uid, novo = Equipe.adicionar(player, id, nivel, brilhante)
			if uid then
				table.insert(resultados, { uid = uid, id = id, nome = Monstros.nome(id, Monstros.estagioPorNivel(nivel)),
					estagio = Monstros.estagioPorNivel(nivel), brilhante = brilhante, novo = novo,
					raridade = Monstros.info(id).raridade, nivel = nivel })
			else
				Economia.dar(player, "Moedas", Loja.custoOvo(area), true) -- devolve
			end
		end
		p.stats.ovos += #resultados
		Dados.sujo(player)
		return resultados
	end

	Net.get("Renascer").OnServerInvoke = function(player)
		local p = Dados.perfil(player)
		if not p then return false end
		local custo = Config.custoRenascer(p.renascimentos)
		if p.moedas < custo then
			Economia.aviso(player, "You need more coins to rebirth.", "erro")
			return false
		end
		p.moedas = 0
		for _, u in ipairs(Config.UPGRADES) do
			if u.moeda == "Moedas" then p.upgrades[u.chave] = 0 end
		end
		local gemas = Config.gemasRenascer(p.renascimentos)
		p.renascimentos += 1
		Economia.dar(player, "Gemas", gemas, true)
		Economia.aviso(player, ("REBORN! Your coins now earn +%d%% and you got %d gems."):format(
			math.floor(p.renascimentos * Config.RENASCER_BONUS * 100), gemas), "sucesso")
		Net.get("Efeito"):FireAllClients("Renascer", player)
		Dados.sujo(player)
		return true
	end

	Net.get("PegarDiario").OnServerInvoke = function(player)
		local p = Dados.perfil(player)
		if not p then return nil end
		local agora = os.time()
		local dia = agora // 86400
		local ultimoDia = p.diario.ultimo // 86400
		if p.diario.ultimo > 0 and dia == ultimoDia then
			return { ok = false, falta = (dia + 1) * 86400 - agora }
		end
		if dia == ultimoDia + 1 then
			p.diario.sequencia += 1
		else
			p.diario.sequencia = 1
		end
		p.diario.ultimo = agora
		local r = Config.DIARIO[math.min(p.diario.sequencia, #Config.DIARIO)]
		local m = Economia.dar(player, "Moedas", r.moedas)
		local g = Economia.dar(player, "Gemas", r.gemas)
		Dados.sujo(player)
		return { ok = true, moedas = m, gemas = g, sequencia = p.diario.sequencia }
	end
end

return Loja
