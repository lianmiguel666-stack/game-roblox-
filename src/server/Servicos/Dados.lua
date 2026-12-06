-- Dados.lua — perfil de cada jogador (DataStore com salvamento automático)
-- Outros serviços usam: Dados.perfil(player) -> tabela; Dados.sujo(player) para enviar ao cliente.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")

local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Net = require(Shared.Net)

local Dados = {}
Dados.aoCarregar = Instance.new("BindableEvent")
Dados.aoSair = Instance.new("BindableEvent")

local PADRAO = {
	moedas = 0,
	gemas = 10,
	renascimentos = 0,
	upgrades = {},
	monstros = {},       -- [uid] = { id, nivel, xp, estagio, brilhante, apelido }
	equipe = {},         -- lista de uids
	lider = nil,
	proximoUid = 1,
	colecao = {},        -- [idEspecie] = true (já teve)
	ilhasVisitadas = { Prado = true },
	chefesDerrotados = {},
	diario = { ultimo = 0, sequencia = 0 },
	boosts = {},         -- [nome] = os.time() de fim
	recibos = {},        -- ids de compras já processadas
	stats = { cliques = 0, capturas = 0, vitorias = 0, ovos = 0, tempo = 0 },
	tutorial = false,
	asaDelta = false,
	passesPresente = {}, -- passes dados de presente pelo admin: [chave] = true
	codigos = {},        -- códigos já usados: [CODIGO] = true
	boasVindas = false,  -- já ganhou o presente de boas-vindas
}

local store
local okStore = pcall(function()
	store = DataStoreService:GetDataStore(Config.VERSAO_DADOS)
end)
if not okStore then store = nil end

local perfis = {}
local carregado = {}
local sujos = {}

local function chave(p) return "u_" .. p.UserId end

local function carregar(player)
	local dados
	if store then
		for tentativa = 1, 4 do
			local ok, r = pcall(function() return store:GetAsync(chave(player)) end)
			if ok then
				dados = r
				carregado[player] = true
				break
			end
			warn(("[Dados] tentativa %d falhou para %s: %s"):format(tentativa, player.Name, tostring(r)))
			if RunService:IsStudio() then break end -- no Studio sem API não adianta insistir
			task.wait(1.5 * tentativa)
		end
	end
	if not store or (RunService:IsStudio() and not carregado[player]) then
		-- No Studio sem "Enable Studio Access to API Services" os dados não salvam
		carregado[player] = carregado[player] or false
		if RunService:IsStudio() then
			warn("[Dados] Sem acesso ao DataStore: progresso NÃO será salvo (ative API Services no Studio).")
		end
	end
	if type(dados) ~= "table" then dados = {} end
	Util.completar(dados, PADRAO)
	-- chaves de monstros voltam como string do DataStore: normaliza
	local monstros = {}
	for uid, m in pairs(dados.monstros) do monstros[tostring(uid)] = m end
	dados.monstros = monstros
	return dados
end

local function salvar(player)
	local p = perfis[player]
	if not p or not store or not carregado[player] then return end
	local ok, err = pcall(function()
		store:UpdateAsync(chave(player), function()
			return p
		end)
	end)
	if not ok then warn("[Dados] falha ao salvar " .. player.Name .. ": " .. tostring(err)) end
end

-- salva na hora (usado depois de uma troca, para ninguém perder nem duplicar monstro)
function Dados.salvarAgora(player)
	salvar(player)
end

function Dados.perfil(player)
	return perfis[player]
end

function Dados.esperar(player, timeout)
	local t = 0
	while not perfis[player] and player.Parent and t < (timeout or 30) do
		t += task.wait(0.1)
	end
	return perfis[player]
end

function Dados.sujo(player)
	sujos[player] = true
end

function Dados.novoUid(player)
	local p = perfis[player]
	local uid = tostring(p.proximoUid)
	p.proximoUid += 1
	return uid
end

local function atualizarLeaderstats(player)
	local p = perfis[player]
	local ls = player:FindFirstChild("leaderstats")
	if not p or not ls then return end
	ls.Moedas.Value = Util.formatar(p.moedas)
	ls.Gemas.Value = Util.formatar(p.gemas)
	ls.Renascer.Value = p.renascimentos
	player:SetAttribute("Moedas", p.moedas)
	player:SetAttribute("Gemas", p.gemas)
end

local function enviar(player)
	local p = perfis[player]
	if not p then return end
	local snap = Util.copiar(p)
	snap.recibos = nil
	snap.agora = os.time()
	Net.get("Dados"):FireClient(player, snap)
	atualizarLeaderstats(player)
	-- equipe visual (os clientes desenham os monstros que seguem cada jogador)
	local vis = {}
	for _, uid in ipairs(p.equipe) do
		local m = p.monstros[uid]
		if m then table.insert(vis, { id = m.id, e = m.estagio, b = m.brilhante and 1 or 0, l = (uid == p.lider) and 1 or 0 }) end
	end
	player:SetAttribute("EquipeVisual", HttpService:JSONEncode(vis))
end

function Dados.enviarAgora(player)
	sujos[player] = nil
	enviar(player)
end

function Dados.iniciar()
	Net.get("PedirDados").OnServerInvoke = function(player)
		local p = Dados.esperar(player, 20)
		if p then
			task.defer(enviar, player)
		end
		return p ~= nil
	end

	local function entrou(player)
		local ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		local function val(classe, nome)
			local v = Instance.new(classe); v.Name = nome; v.Parent = ls; return v
		end
		val("StringValue", "Moedas")
		val("StringValue", "Gemas")
		val("IntValue", "Renascer")
		ls.Parent = player

		local dados = carregar(player)
		if not player.Parent then return end
		perfis[player] = dados
		Dados.aoCarregar:Fire(player, dados)
		enviar(player)
	end

	Players.PlayerAdded:Connect(entrou)
	for _, pl in ipairs(Players:GetPlayers()) do task.spawn(entrou, pl) end

	Players.PlayerRemoving:Connect(function(player)
		Dados.aoSair:Fire(player)
		salvar(player)
		perfis[player] = nil
		carregado[player] = nil
		sujos[player] = nil
	end)

	game:BindToClose(function()
		local pend = 0
		for _, pl in ipairs(Players:GetPlayers()) do
			pend += 1
			task.spawn(function()
				salvar(pl)
				pend -= 1
			end)
		end
		local t = 0
		while pend > 0 and t < 25 do t += task.wait(0.2) end
	end)

	-- envia mudanças ao cliente no máximo 5x por segundo
	task.spawn(function()
		while true do
			task.wait(0.2)
			for pl in pairs(sujos) do
				sujos[pl] = nil
				if pl.Parent then enviar(pl) end
			end
		end
	end)

	-- salvamento automático + contador de tempo jogado
	task.spawn(function()
		while true do
			task.wait(60)
			for _, pl in ipairs(Players:GetPlayers()) do
				local p = perfis[pl]
				if p then p.stats.tempo += 60 end
				task.spawn(salvar, pl)
			end
		end
	end)
end

return Dados
