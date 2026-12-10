-- Dados.lua: carrega/salva o perfil de cada jogador (DataStore) e manda para o cliente.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)

local Dados = {}
Dados.perfis = {} -- [player] = perfil
Dados.aoCarregar = {} -- funções chamadas quando um perfil fica pronto

local loja
do
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore(Config.VERSAO_DADOS)
	end)
	if ok then loja = ds else warn("[Dados] DataStore indisponível, o progresso não vai salvar:", ds) end
end

local function novoPerfil()
	return {
		moedas = Config.INICIO.moedas,
		gemas = Config.INICIO.gemas,
		stats = { Forca = 0, Defesa = 0, Agilidade = 0, Espirito = 0 },
		statSel = "Forca",
		renasc = 0,
		guardiao = nil, -- { id = "EmberKnight", radiante = false }
		armazem = {},
		indice = {},
		fragmentos = Config.INICIO.fragmentos,
		fragmentosSorte = 0,
		pocaoAte = 0,
		codigos = {},
		abates = 0,
		chefes = 0,
		sorteios = 0,
	}
end

-- completa campos novos em perfis antigos
local function completar(p)
	local n = novoPerfil()
	for k, v in pairs(n) do
		if p[k] == nil then p[k] = v end
	end
	for k, v in pairs(n.stats) do
		if p.stats[k] == nil then p.stats[k] = v end
	end
	return p
end

function Dados.get(player)
	return Dados.perfis[player]
end

local pendente = {}
-- manda o perfil para o cliente (junta vários pedidos num só)
function Dados.marcar(player)
	if pendente[player] then return end
	pendente[player] = true
	task.delay(0.15, function()
		pendente[player] = nil
		local p = Dados.perfis[player]
		if p and player.Parent then
			Net.get("Dados"):FireClient(player, p, player:GetAttribute("Passes"))
			local ls = player:FindFirstChild("leaderstats")
			if ls then
				ls.Power.Value = Formulas.poder(p.stats)
				ls.Rebirths.Value = p.renasc
				ls.Kills.Value = p.abates
			end
		end
	end)
end

function Dados.aviso(player, texto, cor)
	Net.get("Aviso"):FireClient(player, texto, cor)
end

local function salvar(player)
	local p = Dados.perfis[player]
	if not p or not loja or p._naoSalvar then return end
	local copia = table.clone(p)
	copia._naoSalvar = nil
	local ok, err = pcall(function()
		loja:SetAsync("u" .. player.UserId, copia)
	end)
	if not ok then warn("[Dados] erro ao salvar", player.Name, err) end
end
Dados.salvar = salvar

local function carregar(player)
	local perfil
	if loja then
		for tentativa = 1, 3 do
			local ok, res = pcall(function()
				return loja:GetAsync("u" .. player.UserId)
			end)
			if ok then
				perfil = res and completar(res) or novoPerfil()
				break
			end
			warn("[Dados] erro ao carregar (tentativa " .. tentativa .. ")", res)
			task.wait(1.5)
		end
	end
	if not perfil then
		perfil = novoPerfil()
		-- se o DataStore falhou de verdade (não é Studio sem API), não salvar por cima
		if loja and not RunService:IsStudio() then perfil._naoSalvar = true end
	end
	if not player.Parent then return end

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, n in ipairs({ "Power", "Rebirths", "Kills" }) do
		local v = Instance.new("IntValue")
		v.Name = n
		v.Parent = ls
	end
	ls.Parent = player

	Dados.perfis[player] = perfil
	for _, f in ipairs(Dados.aoCarregar) do
		task.spawn(f, player, perfil)
	end
	Dados.marcar(player)
end

function Dados.iniciar()
	Players.PlayerAdded:Connect(carregar)
	for _, pl in ipairs(Players:GetPlayers()) do
		task.spawn(carregar, pl)
	end
	Players.PlayerRemoving:Connect(function(player)
		salvar(player)
		Dados.perfis[player] = nil
	end)
	game:BindToClose(function()
		for _, pl in ipairs(Players:GetPlayers()) do
			task.spawn(salvar, pl)
		end
		task.wait(3)
	end)
	task.spawn(function()
		while true do
			task.wait(120)
			for pl in pairs(Dados.perfis) do
				task.spawn(salvar, pl)
			end
		end
	end)
end

return Dados
