-- Recompensas.lua — códigos de recompensa e presentes grátis por tempo jogado
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)

local Recompensas = {}
local sessao = {} -- [player] = { inicio = os.time(), pegos = { [i] = true } }

-- entrega uma recompensa { moedas, gemas, boost, boostMin } e devolve o que foi dado
local function entregar(player, r)
	local p = Dados.perfil(player)
	local dado = {}
	if r.moedas then dado.moedas = Economia.dar(player, "Moedas", r.moedas) end
	if r.gemas then dado.gemas = Economia.dar(player, "Gemas", r.gemas, true) end
	if r.boost and p then
		local agora = os.time()
		local fim = math.max(p.boosts[r.boost] or 0, agora) + (r.boostMin or 10) * 60
		p.boosts[r.boost] = fim
		dado.boost = r.boost
		dado.boostMin = r.boostMin or 10
	end
	Dados.sujo(player)
	return dado
end

local function publicarPegos(player)
	local s = sessao[player]
	if not s then return end
	local lista = {}
	for i in pairs(s.pegos) do table.insert(lista, i) end
	player:SetAttribute("PresentesPegos", HttpService:JSONEncode(lista))
end

local function limpar(texto)
	return (tostring(texto):gsub("%s", "")):upper()
end

local function expirou(c)
	if not c.ate then return false end
	local fim = os.time({ year = c.ate[1], month = c.ate[2], day = c.ate[3], hour = 23, min = 59, sec = 59 })
	return os.time() > fim
end

function Recompensas.iniciar()
	local function entrou(player)
		sessao[player] = { inicio = os.time(), pegos = {} }
		player:SetAttribute("SessaoInicio", sessao[player].inicio)
		publicarPegos(player)
	end
	Players.PlayerAdded:Connect(entrou)
	for _, pl in ipairs(Players:GetPlayers()) do entrou(pl) end
	Players.PlayerRemoving:Connect(function(pl) sessao[pl] = nil end)

	-- PRESENTES GRÁTIS
	Net.get("PegarPresente").OnServerInvoke = function(player, i)
		local s = sessao[player]
		local r = type(i) == "number" and Config.PRESENTES[i]
		if not s or not r or not Dados.perfil(player) then return nil end
		if s.pegos[i] then return { ok = false, motivo = "Você já pegou esse presente!" } end
		local falta = s.inicio + r.minutos * 60 - os.time()
		if falta > 0 then return { ok = false, falta = falta } end
		s.pegos[i] = true
		publicarPegos(player)
		local dado = entregar(player, r)
		dado.ok = true
		return dado
	end

	-- CÓDIGOS
	local tentativas = {}
	Net.get("UsarCodigo").OnServerInvoke = function(player, texto)
		local p = Dados.perfil(player)
		if not p or type(texto) ~= "string" or #texto > 40 then return { ok = false, motivo = "Código inválido." } end
		-- evita ficar chutando códigos sem parar
		local agora = os.clock()
		if tentativas[player] and agora - tentativas[player] < 1.5 then
			return { ok = false, motivo = "Calma! Espere um pouquinho." }
		end
		tentativas[player] = agora
		local codigo = limpar(texto)
		local c = Config.CODIGOS[codigo]
		if not c then return { ok = false, motivo = "Esse código não existe. 😕" } end
		if expirou(c) then return { ok = false, motivo = "Esse código já expirou. ⏰" } end
		if p.codigos[codigo] then return { ok = false, motivo = "Você já usou esse código!" } end
		p.codigos[codigo] = true
		local dado = entregar(player, c)
		dado.ok = true
		dado.codigo = codigo
		Net.get("Efeito"):FireAllClients("Confete", player)
		return dado
	end
	Players.PlayerRemoving:Connect(function(pl) tentativas[pl] = nil end)
end

return Recompensas
