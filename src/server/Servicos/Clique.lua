-- Clique.lua — o coração do clicker: cada clique dá moedas e XP para a equipe
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)
local Equipe = require(script.Parent.Equipe)
local BonusEquipe = require(Shared.BonusEquipe)
local Monstros = require(Shared.MonstrosAdapter)

local Clique = {}
local janela = {} -- [player] = {inicio, contagem}
local combos = {} -- [player] = {n, ultimo}

local function nivelUp(p, chave)
	return p.upgrades[chave] or 0
end

-- aplica N cliques de uma vez (usado pelo jogador e pelo auto-clique)
function Clique.aplicar(player, n, mostrar, combo)
	local p = Dados.perfil(player)
	if not p or n <= 0 then return end
	if player:GetAttribute("EmBatalha") then return end
	local mult2x = Economia.temPasse(player, "Cliques2x") and 2 or 1
	-- bônus da equipe: cada monstro equipado (além do líder) e equipe do mesmo elemento
	local bonusEquipe = BonusEquipe.calcular(p, Monstros.info)
	local base = (Config.MOEDAS_BASE_CLIQUE + nivelUp(p, "Forca")) * Equipe.poderLider(player) * bonusEquipe
	local chanceCrit = Config.CRITICO_BASE + nivelUp(p, "Critico") * 0.01
	local totalMoedas, crit = 0, false
	for _ = 1, n do
		local v = base * mult2x
		if math.random() < chanceCrit then
			v *= Config.CRITICO_MULT
			crit = true
		end
		totalMoedas += v
	end
	if combo and combo > 1 then totalMoedas *= Config.multCombo(combo) end
	local ganho = Economia.dar(player, "Moedas", totalMoedas)
	local xp = (Config.XP_BASE_CLIQUE + nivelUp(p, "Treino")) * mult2x * n
	if p.lider then Equipe.darXP(player, p.lider, xp) end
	for _, uid in ipairs(p.equipe) do
		if uid ~= p.lider then Equipe.darXP(player, uid, math.max(1, math.floor(xp * Config.XP_EQUIPE_FRACAO))) end
	end
	p.stats.cliques += n
	if mostrar then
		Net.get("CliqueFx"):FireClient(player, ganho, crit, xp, combo or 0)
	end
	-- presente de boas-vindas depois dos primeiros cliques
	if not p.boasVindas and p.stats.cliques >= Config.BOAS_VINDAS_CLIQUES then
		p.boasVindas = true
		local bv = Config.BOAS_VINDAS
		local m = Economia.dar(player, "Moedas", bv.moedas, true)
		local g = Economia.dar(player, "Gemas", bv.gemas, true)
		Net.get("Efeito"):FireClient(player, "BoasVindas", m, g)
	end
end

function Clique.iniciar()
	Net.get("Clique").OnServerEvent:Connect(function(player)
		local agora = os.clock()
		local j = janela[player]
		if not j or agora - j.inicio >= 1 then
			j = { inicio = agora, contagem = 0 }
			janela[player] = j
		end
		j.contagem += 1
		if j.contagem > Config.CLIQUES_POR_SEGUNDO_MAX then return end
		local c = combos[player]
		if not c or agora - c.ultimo > Config.COMBO_JANELA then
			c = { n = 0, ultimo = agora }
			combos[player] = c
		end
		c.n += 1
		c.ultimo = agora
		Clique.aplicar(player, 1, true, c.n)
	end)

	Players.PlayerRemoving:Connect(function(pl) janela[pl] = nil; combos[pl] = nil end)

	-- auto-clique (upgrade + passe)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, pl in ipairs(Players:GetPlayers()) do
				local p = Dados.perfil(pl)
				if p then
					local n = (p.upgrades.Auto or 0) + (Economia.temPasse(pl, "AutoClique") and 4 or 0)
					if n > 0 then Clique.aplicar(pl, n, false) end
				end
			end
		end
	end)
end

return Clique
