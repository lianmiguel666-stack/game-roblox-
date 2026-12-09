-- Dados.lua — perfil de cada jogador (DataStore com salvamento automático)
-- Salva: ao sair, a cada 60 s, ao fechar o servidor, logo depois de compras com Robux e trocas.
-- Tudo que estiver dentro do perfil (tabela PADRAO abaixo) é salvo. Coisa nova do jogador → coloque aqui.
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
	torre = { melhor = 0, corridas = 0 }, -- Torre dos Desafios: andar mais alto vencido
	roda = { gratis = 0, giros = 0 },     -- Roda da Sorte: os.time() do último giro grátis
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

-- TRAVA DE SESSÃO: o perfil guarda qual servidor está usando ele (_sessao).
-- Se o jogador troca de servidor rápido, o servidor novo espera o antigo terminar de salvar,
-- assim ninguém perde os últimos minutos de progresso (nem duplica monstro).
local TRAVA_SEG = 150 -- trava mais velha que isso é de um servidor que caiu: pode pegar
local salvando = {}    -- [player] = true enquanto um UpdateAsync está rodando

local function pegarPerfil(player, forcar)
	local resultado, ocupado
	store:UpdateAsync(chave(player), function(velho)
		if type(velho) ~= "table" then velho = {} end
		local s = velho._sessao
		if not forcar and type(s) == "table" and s.job ~= game.JobId and os.time() - (tonumber(s.t) or 0) < TRAVA_SEG then
			ocupado = true
			return nil -- não escreve nada: outro servidor ainda está com o perfil
		end
		velho._sessao = { job = game.JobId, t = os.time() }
		resultado = velho
		return velho
	end)
	return resultado, ocupado
end

local function carregar(player)
	local dados
	if store then
		local tentativa, esperas = 0, 0
		while tentativa < 4 and player.Parent do
			-- depois de ~20 s esperando o outro servidor, pega o perfil assim mesmo
			local ok, r, ocupado = pcall(pegarPerfil, player, esperas >= 7)
			if ok and not ocupado then
				dados = r
				carregado[player] = true
				break
			elseif ok and ocupado then
				esperas += 1
				task.wait(3)
			else
				tentativa += 1
				warn(("[Dados] tentativa %d falhou para %s: %s"):format(tentativa, player.Name, tostring(r)))
				if RunService:IsStudio() then break end -- no Studio sem API não adianta insistir
				task.wait(1.5 * tentativa)
			end
		end
	end
	if not carregado[player] then
		carregado[player] = false
		if RunService:IsStudio() or not store then
			warn("[Dados] Sem acesso ao DataStore: progresso NÃO será salvo (no Studio: Arquivo > Configurações do jogo > Segurança > ative 'Enable Studio Access to API Services').")
		elseif player.Parent then
			-- no jogo de verdade: melhor pedir para entrar de novo do que jogar sem salvar
			player:Kick("We couldn't load your progress right now. Rejoin in a few seconds! 🙏")
			return nil
		end
	end
	if type(dados) ~= "table" then dados = {} end
	dados._sessao = nil
	Util.completar(dados, PADRAO)
	-- chaves de monstros voltam como string do DataStore: normaliza
	local monstros = {}
	for uid, m in pairs(dados.monstros) do monstros[tostring(uid)] = m end
	dados.monstros = monstros
	return dados
end

-- salva o perfil. soltar = true libera a trava (jogador saiu / servidor fechando).
-- Devolve true se salvou.
local function salvar(player, soltar, perfil)
	local p = perfil or perfis[player]
	if not p or not store or not carregado[player] then return false end
	-- espera um salvamento que já está rodando (evita duas escritas ao mesmo tempo)
	local t = 0
	while salvando[player] and t < 15 do t += task.wait(0.2) end
	salvando[player] = true
	local copia = Util.copiar(p)
	local ok, err
	for tentativa = 1, 3 do
		ok, err = pcall(function()
			store:UpdateAsync(chave(player), function(velho)
				local s = type(velho) == "table" and velho._sessao
				-- outro servidor pegou o perfil (trava forçada): não sobrescreve o progresso dele
				if type(s) == "table" and s.job ~= game.JobId and os.time() - (tonumber(s.t) or 0) < TRAVA_SEG then
					return nil
				end
				copia._sessao = (not soltar) and { job = game.JobId, t = os.time() } or nil
				return copia
			end)
		end)
		if ok then break end
		task.wait(1 + tentativa)
	end
	salvando[player] = nil
	if not ok then warn("[Dados] falha ao salvar " .. player.Name .. ": " .. tostring(err)) end
	return ok
end

-- salva na hora (usado depois de uma troca, para ninguém perder nem duplicar monstro)
function Dados.salvarAgora(player)
	return salvar(player)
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
	-- nomes em inglês: é o que aparece na lista de jogadores (Tab)
	ls.Coins.Value = Util.formatar(p.moedas)
	ls.Gems.Value = Util.formatar(p.gemas)
	ls.Rebirths.Value = p.renascimentos
	ls.Tower.Value = type(p.torre) == "table" and tonumber(p.torre.melhor) or 0
	player:SetAttribute("Moedas", p.moedas)
	player:SetAttribute("Gemas", p.gemas)
end

-- DESEMPENHO (internet): o perfil inteiro (com TODOS os monstros) era mandado até 5x por segundo
-- enquanto o jogador clicava. Agora, se só o XP dos monstros mudou, mandamos o perfil sem a lista
-- de monstros/coleção e só o XP da equipe (o cliente junta com o que já tinha). A lista inteira
-- vai quando algum monstro muda de verdade (nível, forma, novo, solto, trocado, apelido...).
local assinaturas = {} -- [player] = texto que resume os monstros (sem o XP)
local visuais = {}     -- [player] = último EquipeVisual mandado

local function assinatura(p)
	local partes, n = {}, 0
	for uid, m in pairs(p.monstros) do
		n += 1
		local campos = { uid }
		for k, v in pairs(m) do
			if k ~= "xp" then table.insert(campos, tostring(k) .. "=" .. tostring(v)) end
		end
		table.sort(campos)
		partes[n] = table.concat(campos, ",")
	end
	table.sort(partes)
	local col = 0
	for _ in pairs(p.colecao) do col += 1 end
	return n .. "|" .. col .. "|" .. table.concat(partes, ";")
end

local function enviar(player, completo)
	local p = perfis[player]
	if not p then return end
	local sig = assinatura(p)
	local snap = {}
	if completo or assinaturas[player] ~= sig then
		assinaturas[player] = sig
		snap = Util.copiar(p)
	else
		for k, v in pairs(p) do
			if k ~= "monstros" and k ~= "colecao" then snap[k] = Util.copiar(v) end
		end
		local xp = {}
		for uid, m in pairs(p.monstros) do
			if table.find(p.equipe, uid) or uid == p.lider then xp[uid] = m.xp end
		end
		snap._parcial = xp
	end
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
	local json = HttpService:JSONEncode(vis)
	if visuais[player] ~= json then
		visuais[player] = json
		player:SetAttribute("EquipeVisual", json)
	end
end

function Dados.enviarAgora(player)
	sujos[player] = nil
	enviar(player, true)
end

function Dados.iniciar()
	Net.get("PedirDados").OnServerInvoke = function(player)
		local p = Dados.esperar(player, 20)
		if p then
			task.defer(enviar, player, true)
		end
		return p ~= nil
	end

	local function entrou(player)
		local ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		local function val(classe, nome)
			local v = Instance.new(classe); v.Name = nome; v.Parent = ls; return v
		end
		val("StringValue", "Coins")
		val("StringValue", "Gems")
		val("IntValue", "Rebirths")
		val("IntValue", "Tower") -- andar mais alto da Torre dos Desafios
		ls.Parent = player

		local dados = carregar(player)
		if not dados then return end
		if not player.Parent then
			-- saiu enquanto carregava: devolve a trava sem mudar nada
			if carregado[player] then task.spawn(salvar, player, true, dados) end
			carregado[player] = nil
			return
		end
		perfis[player] = dados
		Dados.aoCarregar:Fire(player, dados)
		enviar(player, true)
	end

	Players.PlayerAdded:Connect(entrou)
	for _, pl in ipairs(Players:GetPlayers()) do task.spawn(entrou, pl) end

	local saindo = {} -- salvamentos de saída ainda rodando (o BindToClose espera por eles)
	Players.PlayerRemoving:Connect(function(player)
		Dados.aoSair:Fire(player)
		saindo[player] = true
		salvar(player, true)
		saindo[player] = nil
		perfis[player] = nil
		carregado[player] = nil
		sujos[player] = nil
		assinaturas[player] = nil
		visuais[player] = nil
	end)

	game:BindToClose(function()
		local pend = 0
		for _, pl in ipairs(Players:GetPlayers()) do
			if perfis[pl] and not saindo[pl] then
				pend += 1
				task.spawn(function()
					salvar(pl, true)
					pend -= 1
				end)
			end
		end
		local t = 0
		while (pend > 0 or next(saindo)) and t < 25 do t += task.wait(0.2) end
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
