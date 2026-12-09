-- Ranking.lua — placar global de quem mais clicou (OrderedDataStore)
-- Mostra o top 10 no placar do Prado (tag "PlacarRanking") e manda para o painel 🏆 dos jogadores.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Dados = require(script.Parent.Dados)

local Ranking = {}
local TOP = 10
local nomes = {} -- cache UserId -> nome

local store, storeTorre
pcall(function() store = DataStoreService:GetOrderedDataStore("MonsterClick_RankCliques") end)
pcall(function() storeTorre = DataStoreService:GetOrderedDataStore("MonsterClick_RankTorre") end)

local function nomeDe(userId)
	if nomes[userId] then return nomes[userId] end
	local pl = Players:GetPlayerByUserId(userId)
	if pl then nomes[userId] = pl.DisplayName return nomes[userId] end
	local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	nomes[userId] = ok and n or "???"
	return nomes[userId]
end

local MEDALHAS = { "🥇", "🥈", "🥉" }
local CORES = { Color3.fromRGB(255, 205, 50), Color3.fromRGB(210, 220, 235), Color3.fromRGB(230, 140, 70) }

-- desenha as linhas no placar físico
local function desenharPlacar(lista)
	for _, placar in ipairs(CollectionService:GetTagged("PlacarRanking")) do
		local sg = placar:FindFirstChild("RankingGui")
		local corpo = sg and sg:FindFirstChild("Corpo")
		if corpo then
			for _, f in ipairs(corpo:GetChildren()) do
				if f:IsA("Frame") then f:Destroy() end
			end
			for i = 1, TOP do
				local e = lista[i]
				local f = Instance.new("Frame")
				f.Size = UDim2.new(1, 0, 1 / TOP, -6)
				f.BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(44, 32, 74) or Color3.fromRGB(64, 48, 104)
				f.BorderSizePixel = 0
				f.LayoutOrder = i
				f.Parent = corpo
				local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = f
				local function texto(t, x, w, cor, alinhar)
					local l = Instance.new("TextLabel")
					l.BackgroundTransparency = 1
					l.Size = UDim2.new(w, 0, 0.8, 0)
					l.Position = UDim2.new(x, 0, 0.1, 0)
					l.Font = Enum.Font.FredokaOne
					l.TextScaled = true
					l.TextColor3 = cor
					l.TextStrokeTransparency = 0.3
					l.TextXAlignment = alinhar or Enum.TextXAlignment.Left
					l.Text = t
					l.Parent = f
				end
				local cor = CORES[i] or Color3.new(1, 1, 1)
				texto(MEDALHAS[i] or ("#" .. i), 0.02, 0.12, cor, Enum.TextXAlignment.Center)
				texto(e and e.n or "—", 0.16, 0.5, cor)
				texto(e and ("👆 " .. Util.formatar(e.v)) or "", 0.62, 0.35, Color3.fromRGB(255, 205, 50), Enum.TextXAlignment.Right)
			end
		end
	end
end

-- grava o valor de quem está online e lê o top 10 de um placar
-- (sem DataStore, como no Studio sem API, usa só quem está online)
local function topDe(st, valorDe)
	if st then
		for _, pl in ipairs(Players:GetPlayers()) do
			local p = Dados.perfil(pl)
			local v = p and valorDe(p) or 0
			if v > 0 then pcall(st.SetAsync, st, tostring(pl.UserId), math.floor(v)) end
		end
	end
	local lista = {}
	local okLeitura = false
	if st then
		local ok, paginas = pcall(st.GetSortedAsync, st, false, TOP)
		if ok and paginas then
			okLeitura = true
			for _, item in ipairs(paginas:GetCurrentPage()) do
				local uid = tonumber(item.key)
				if uid then table.insert(lista, { n = nomeDe(uid), v = item.value }) end
			end
		end
	end
	if not okLeitura then
		for _, pl in ipairs(Players:GetPlayers()) do
			local p = Dados.perfil(pl)
			local v = p and valorDe(p) or 0
			if v > 0 then table.insert(lista, { n = pl.DisplayName, v = v }) end
		end
		table.sort(lista, function(a, b) return a.v > b.v end)
		while #lista > TOP do table.remove(lista) end
	end
	return lista
end

local function atualizar()
	local lista = topDe(store, function(p) return p.stats.cliques or 0 end)
	RS:SetAttribute("RankingCliques", HttpService:JSONEncode(lista))
	desenharPlacar(lista)
	-- Torre dos Desafios: andar mais alto
	local torre = topDe(storeTorre, function(p) return type(p.torre) == "table" and tonumber(p.torre.melhor) or 0 end)
	RS:SetAttribute("RankingTorre", HttpService:JSONEncode(torre))
end

function Ranking.iniciar()
	task.spawn(function()
		task.wait(15) -- espera o mapa e os perfis
		while true do
			local ok, err = pcall(atualizar)
			if not ok then warn("[Ranking] " .. tostring(err)) end
			task.wait(Config.RANKING_INTERVALO)
		end
	end)
	CollectionService:GetInstanceAddedSignal("PlacarRanking"):Connect(function()
		local ok, lista = pcall(HttpService.JSONDecode, HttpService, RS:GetAttribute("RankingCliques") or "[]")
		if ok then desenharPlacar(lista) end
	end)
end

return Ranking
