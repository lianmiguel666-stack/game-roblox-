-- Roda.lua — RODA DA SORTE: 1 giro grátis a cada Config.RODA.HORAS_GRATIS horas,
-- e giros extras pagando gemas. O servidor sorteia o prêmio; o cliente só mostra a roda girando.
-- Prêmios em moedas valem "minutos de cliques" do jogador, então continuam bons no fim do jogo.

local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)
local Equipe = require(script.Parent.Equipe)
local Missoes = require(script.Parent.Missoes)

local CFG = Config.RODA
local Roda = {}
local ocupado = {} -- [player] = true enquanto um giro está sendo processado

local function dadosRoda(p)
	if type(p.roda) ~= "table" then p.roda = { gratis = 0, giros = 0 } end
	p.roda.gratis = tonumber(p.roda.gratis) or 0
	p.roda.giros = tonumber(p.roda.giros) or 0
	return p.roda
end

-- quanto falta (segundos) para o giro grátis (0 = já pode)
function Roda.faltaGratis(p)
	local r = dadosRoda(p)
	return math.max(0, r.gratis + CFG.HORAS_GRATIS * 3600 - os.time())
end

-- moedas por minuto de cliques (8 cliques/s), usado nos prêmios de moedas
function Roda.moedasPorMinuto(player)
	local p = Dados.perfil(player)
	if not p then return 100 end
	local base = (Config.MOEDAS_BASE_CLIQUE + (p.upgrades.Forca or 0)) * Equipe.poderLider(player)
	return math.max(100, math.floor(base * 8 * 60))
end

function Roda.sortear(rng)
	local total = 0
	for _, pr in ipairs(CFG.PREMIOS) do total += pr.peso end
	local x = (rng and rng:NextNumber() or math.random()) * total
	for i, pr in ipairs(CFG.PREMIOS) do
		x -= pr.peso
		if x <= 0 then return i end
	end
	return #CFG.PREMIOS
end

local function entregar(player, p, pr)
	local dado = { nome = pr.nome, icone = pr.icone }
	if pr.moedasMin then
		dado.moedas = Economia.dar(player, "Moedas", Roda.moedasPorMinuto(player) * pr.moedasMin, true)
	end
	if pr.gemas then dado.gemas = Economia.dar(player, "Gemas", pr.gemas, true) end
	if pr.boost then
		p.boosts[pr.boost] = math.max(p.boosts[pr.boost] or 0, os.time()) + pr.minutos * 60
		dado.boost = pr.boost
		dado.minutos = pr.minutos
	end
	return dado
end

function Roda.girar(player, pago)
	local p = Dados.perfil(player)
	if not p or ocupado[player] then return { ok = false } end
	ocupado[player] = true
	local r = dadosRoda(p)
	local resultado
	if pago then
		if not Economia.gastar(player, "Gemas", CFG.PRECO_GEMAS) then
			resultado = { ok = false, motivo = "You need " .. CFG.PRECO_GEMAS .. " 💎 for an extra spin." }
		end
	else
		local falta = Roda.faltaGratis(p)
		if falta > 0 then resultado = { ok = false, falta = falta } end
		if not resultado then r.gratis = os.time() end
	end
	if not resultado then
		local i = Roda.sortear()
		r.giros += 1
		Missoes.contar(player, "giros")
		resultado = { ok = true, indice = i, premio = entregar(player, p, CFG.PREMIOS[i]), gratisEm = Roda.faltaGratis(p) }
		if CFG.PREMIOS[i].nome == "JACKPOT" then
			Net.get("Aviso"):FireAllClients("🎰 " .. player.DisplayName .. " hit the JACKPOT on the Lucky Wheel!", "sucesso")
		end
		Dados.sujo(player)
	end
	ocupado[player] = nil
	return resultado
end

function Roda.iniciar()
	Net.get("GirarRoda").OnServerInvoke = function(player, pago)
		return Roda.girar(player, pago == true)
	end
	game:GetService("Players").PlayerRemoving:Connect(function(pl) ocupado[pl] = nil end)
end

return Roda
