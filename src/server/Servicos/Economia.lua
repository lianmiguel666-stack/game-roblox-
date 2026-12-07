-- Economia.lua — moedas, gemas, multiplicadores (passes, boosts, renascer)
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Dados = require(script.Parent.Dados)
local Eventos = require(Shared.Eventos)

local Economia = {}

function Economia.temPasse(player, chave)
	return player:GetAttribute("Passe_" .. chave) == true
end

function Economia.boostAtivo(player, nome)
	local p = Dados.perfil(player)
	return p and (p.boosts[nome] or 0) > os.time()
end

function Economia.multMoedas(player)
	local p = Dados.perfil(player)
	if not p then return 1 end
	local m = 1 + p.renascimentos * Config.RENASCER_BONUS
	if Economia.temPasse(player, "VIP") then m *= 1.5 end
	if Economia.temPasse(player, "Apoiador") then m *= 1.2 end
	if Economia.boostAtivo(player, "Moedas2x") then m *= 2 end
	m *= Eventos.mult("moedas") -- evento ao vivo (2x moedas) e bônus de fim de semana
	return m
end

function Economia.multGemas(player)
	local m = 1
	if Economia.temPasse(player, "VIP") then m += 0.25 end
	if Economia.temPasse(player, "Apoiador") then m += 0.1 end
	m *= Eventos.mult("gemas") -- evento ao vivo (chuva de gemas)
	return m
end

-- dá moedas/gemas já aplicando bônus (use semBonus = true para valores exatos)
function Economia.dar(player, moeda, qtd, semBonus)
	local p = Dados.perfil(player)
	if not p or type(qtd) ~= "number" or qtd <= 0 or qtd ~= qtd then return 0 end
	if not semBonus then
		if moeda == "Moedas" then qtd *= Economia.multMoedas(player) end
		if moeda == "Gemas" then qtd *= Economia.multGemas(player) end
	end
	qtd = math.floor(qtd + 0.5)
	if moeda == "Moedas" then p.moedas += qtd else p.gemas += qtd end
	Dados.sujo(player)
	return qtd
end

function Economia.gastar(player, moeda, qtd)
	local p = Dados.perfil(player)
	if not p or type(qtd) ~= "number" or qtd < 0 then return false end
	local campo = (moeda == "Moedas") and "moedas" or "gemas"
	if p[campo] < qtd then return false end
	p[campo] -= qtd
	Dados.sujo(player)
	return true
end

function Economia.aviso(player, texto, tipo)
	Net.get("Aviso"):FireClient(player, texto, tipo or "info")
end

return Economia
