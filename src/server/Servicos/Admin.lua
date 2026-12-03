-- Admin.lua — comandos de admin pelo chat (só o dono do jogo e quem estiver em Config.ADMINS)
--
-- Digite no chat (a lista completa aparece com /cmds):
--   /dar <jogador> moedas <qtd>          /dar <jogador> gemas <qtd>
--   /dar <jogador> monstro <nome> [nível] [brilhante]
--   /dar <jogador> passe <nome|todos>    /dar <jogador> asa
--   /dar <jogador> boost <minutos>
--   /tirar <jogador> moedas|gemas <qtd>  /tirarpasse <jogador> <nome|todos>
--   /kick <jogador> [motivo]             /banir <jogador> [motivo]   /desbanir <nome ou UserId>
--   /tp <jogador>   /trazer <jogador>    /anuncio <texto>            /cmds
-- <jogador> aceita parte do nome, "eu" ou "todos".

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local TextChatService = game:GetService("TextChatService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Monstros = require(Shared.MonstrosAdapter)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)
local Equipe = require(script.Parent.Equipe)
local Passes = require(script.Parent.Passes)

local Admin = {}

---------------------------------------------------------------------
-- BANIMENTOS (salvos no DataStore, valem em todos os servidores)
---------------------------------------------------------------------
local storeBan
pcall(function() storeBan = DataStoreService:GetDataStore("MonsterClick_Banidos") end)
local banCache = {}

local function chaveBan(userId) return "b_" .. tostring(userId) end

local function lerBan(userId)
	if banCache[userId] ~= nil then return banCache[userId] end
	if not storeBan then return false end
	local ok, v = pcall(function() return storeBan:GetAsync(chaveBan(userId)) end)
	if ok then
		banCache[userId] = v or false
		return v or false
	end
	return false
end

local function salvarBan(userId, valor)
	banCache[userId] = valor or false
	if not storeBan then return false end
	local ok, err = pcall(function()
		if valor then storeBan:SetAsync(chaveBan(userId), valor) else storeBan:RemoveAsync(chaveBan(userId)) end
	end)
	if not ok then warn("[Admin] falha ao salvar banimento: " .. tostring(err)) end
	return ok
end

---------------------------------------------------------------------
-- AJUDANTES
---------------------------------------------------------------------
function Admin.ehAdmin(player)
	return Passes.ehDono(player) or table.find(Config.ADMINS, player.UserId) ~= nil
end

local function responder(admin, texto, tipo)
	Economia.aviso(admin, texto, tipo or "info")
end

local function acharJogadores(admin, nome)
	if not nome or nome == "" then return {} end
	nome = nome:lower()
	if nome == "eu" or nome == "me" then return { admin } end
	if nome == "todos" or nome == "all" then return Players:GetPlayers() end
	local exatos, parciais = {}, {}
	for _, pl in ipairs(Players:GetPlayers()) do
		local n, d = pl.Name:lower(), pl.DisplayName:lower()
		if n == nome or d == nome then
			table.insert(exatos, pl)
		elseif n:sub(1, #nome) == nome or d:sub(1, #nome) == nome then
			table.insert(parciais, pl)
		end
	end
	if #exatos > 0 then return exatos end
	return parciais
end

local function um(admin, nome)
	local lista = acharJogadores(admin, nome)
	if #lista == 0 then
		responder(admin, "Jogador não encontrado: " .. tostring(nome), "erro")
		return nil
	end
	if #lista > 1 and nome:lower() ~= "todos" and nome:lower() ~= "all" then
		responder(admin, "Mais de um jogador com esse nome, escreva mais letras.", "erro")
		return nil
	end
	return lista
end

local function numero(txt)
	local n = tonumber(txt)
	if not n or n ~= n or n <= 0 then return nil end
	return math.floor(math.min(n, 1e12))
end

local function semAcento(s)
	s = s:lower()
	local troca = { ["á"] = "a", ["à"] = "a", ["â"] = "a", ["ã"] = "a", ["é"] = "e", ["ê"] = "e", ["í"] = "i", ["ó"] = "o", ["ô"] = "o", ["õ"] = "o", ["ú"] = "u", ["ç"] = "c" }
	for k, v in pairs(troca) do s = s:gsub(k, v) end
	return (s:gsub("[%s%-_]", ""))
end

local function acharMonstro(texto)
	local alvo = semAcento(texto)
	local parcial
	for _, id in ipairs(Monstros.lista()) do
		local nome = Monstros.nome(id, 1) or id
		local a, b = semAcento(id), semAcento(nome)
		if a == alvo or b == alvo then return id end
		if not parcial and (a:find(alvo, 1, true) or b:find(alvo, 1, true)) then parcial = id end
	end
	return parcial
end

local function acharPasse(texto)
	local alvo = semAcento(texto)
	for _, passe in ipairs(Config.PASSES) do
		if semAcento(passe.chave) == alvo or semAcento(passe.nome) == alvo then return passe end
	end
	for _, passe in ipairs(Config.PASSES) do
		if semAcento(passe.chave):find(alvo, 1, true) or semAcento(passe.nome):find(alvo, 1, true) then return passe end
	end
	return nil
end

---------------------------------------------------------------------
-- COMANDOS
---------------------------------------------------------------------
local AJUDA = {
	"/dar <jogador> moedas <qtd>",
	"/dar <jogador> gemas <qtd>",
	"/dar <jogador> monstro <nome> [nível] [brilhante]",
	"/dar <jogador> passe <nome|todos>",
	"/dar <jogador> asa",
	"/dar <jogador> boost <minutos>",
	"/tirar <jogador> moedas|gemas <qtd>",
	"/tirarpasse <jogador> <nome|todos>",
	"/kick <jogador> [motivo]",
	"/banir <jogador> [motivo]",
	"/desbanir <nome ou UserId>",
	"/tp <jogador>  •  /trazer <jogador>",
	"/anuncio <texto>",
}

local comandos = {}

function comandos.cmds(admin)
	for i, linha in ipairs(AJUDA) do
		task.delay(i * 0.15, responder, admin, linha, "info")
	end
end
comandos.ajuda = comandos.cmds

function comandos.dar(admin, args)
	local alvos = um(admin, args[1])
	if not alvos then return end
	local tipo = (args[2] or ""):lower()
	local feitos = 0
	for _, pl in ipairs(alvos) do
		local p = Dados.perfil(pl)
		if p then
			if tipo == "moedas" or tipo == "moeda" or tipo == "gemas" or tipo == "gema" then
				local qtd = numero(args[3])
				if not qtd then return responder(admin, "Use: /dar <jogador> " .. tipo .. " <quantidade>", "erro") end
				local moeda = tipo:sub(1, 4) == "gema" and "Gemas" or "Moedas"
				Economia.dar(pl, moeda, qtd, true)
				responder(pl, ("🎁 Você ganhou %d %s de presente!"):format(qtd, moeda:lower()), "especial")
				feitos += 1
			elseif tipo == "monstro" or tipo == "pet" then
				if not args[3] then return responder(admin, "Use: /dar <jogador> monstro <nome> [nível] [brilhante]", "erro") end
				local nivel, brilhante = 1, false
				local partes = {}
				for i = 3, #args do
					local a = args[i]:lower()
					if a == "brilhante" or a == "shiny" then
						brilhante = true
					elseif tonumber(a) and i > 3 then
						nivel = tonumber(a)
					else
						table.insert(partes, args[i])
					end
				end
				local id = acharMonstro(table.concat(partes, " "))
				if not id then return responder(admin, "Monstro não encontrado: " .. table.concat(partes, " "), "erro") end
				local uid = Equipe.adicionar(pl, id, nivel, brilhante)
				if uid then
					responder(pl, ("🎁 Você ganhou %s%s (Nv. %d) de presente!"):format(Monstros.nome(id, 1) or id, brilhante and " ✨brilhante" or "", nivel), "especial")
					feitos += 1
				end
			elseif tipo == "passe" or tipo == "gamepass" then
				local nome = args[3] or ""
				local lista = {}
				if nome:lower() == "todos" then
					lista = Config.PASSES
				else
					local passe = acharPasse(nome)
					if not passe then return responder(admin, "Passe não encontrado. Nomes: VIP, Cliques2x, AutoClique, EquipeExtra, CapturaFacil, SorteDupla, AsaDelta, Apoiador, Velocidade", "erro") end
					lista = { passe }
				end
				for _, passe in ipairs(lista) do
					p.passesPresente[passe.chave] = true
					Passes.aplicarPasse(pl, passe.chave)
				end
				Dados.sujo(pl)
				responder(pl, "🎁 Você ganhou de presente: " .. (#lista == 1 and lista[1].nome or "todos os passes") .. "!", "especial")
				Net.get("Efeito"):FireAllClients("Confete", pl)
				feitos += 1
			elseif tipo == "asa" or tipo == "asadelta" then
				p.asaDelta = true
				Dados.sujo(pl)
				responder(pl, "🎁 Você ganhou a asa delta! Pule e aperte F no ar.", "especial")
				feitos += 1
			elseif tipo == "boost" then
				local min = numero(args[3]) or 30
				p.boosts.Moedas2x = math.max(p.boosts.Moedas2x or 0, os.time()) + min * 60
				Dados.sujo(pl)
				responder(pl, ("🎁 Você ganhou %d min de 2x moedas!"):format(min), "especial")
				feitos += 1
			else
				return responder(admin, "Tipos: moedas, gemas, monstro, passe, asa, boost", "erro")
			end
		end
	end
	if feitos > 0 then responder(admin, ("✅ Presente entregue para %d jogador(es)."):format(feitos), "sucesso") end
end

function comandos.tirar(admin, args)
	local alvos = um(admin, args[1])
	if not alvos then return end
	local tipo = (args[2] or ""):lower()
	local qtd = numero(args[3])
	if not qtd or (tipo:sub(1, 4) ~= "moed" and tipo:sub(1, 4) ~= "gema") then
		return responder(admin, "Use: /tirar <jogador> moedas|gemas <quantidade>", "erro")
	end
	for _, pl in ipairs(alvos) do
		local p = Dados.perfil(pl)
		if p then
			local campo = tipo:sub(1, 4) == "gema" and "gemas" or "moedas"
			p[campo] = math.max(0, p[campo] - qtd)
			Dados.sujo(pl)
		end
	end
	responder(admin, "✅ Feito.", "sucesso")
end

function comandos.tirarpasse(admin, args)
	local alvos = um(admin, args[1])
	if not alvos then return end
	local nome = args[2] or ""
	for _, pl in ipairs(alvos) do
		local p = Dados.perfil(pl)
		if p then
			for _, passe in ipairs(Config.PASSES) do
				if nome:lower() == "todos" or passe == acharPasse(nome) then
					if p.passesPresente[passe.chave] then
						p.passesPresente[passe.chave] = nil
						pl:SetAttribute("Passe_" .. passe.chave, nil)
					end
				end
			end
			Dados.sujo(pl)
		end
	end
	responder(admin, "✅ Passes de presente removidos (passes comprados continuam).", "sucesso")
end

function comandos.kick(admin, args)
	local alvos = um(admin, args[1])
	if not alvos then return end
	local motivo = table.concat(args, " ", 2)
	for _, pl in ipairs(alvos) do
		if pl ~= admin and not Passes.ehDono(pl) then
			pl:Kick("Você foi expulso do servidor." .. (motivo ~= "" and (" Motivo: " .. motivo) or ""))
		end
	end
	responder(admin, "✅ Expulso.", "sucesso")
end
comandos.expulsar = comandos.kick

function comandos.banir(admin, args)
	local nome = args[1]
	if not nome then return responder(admin, "Use: /banir <jogador> [motivo]", "erro") end
	local motivo = table.concat(args, " ", 2)
	local alvos = acharJogadores(admin, nome)
	local userId, nomeAlvo
	if #alvos == 1 then
		userId, nomeAlvo = alvos[1].UserId, alvos[1].Name
	elseif #alvos == 0 then
		-- jogador fora do servidor: procura pelo nome de usuário exato
		local ok, id = pcall(Players.GetUserIdFromNameAsync, Players, nome)
		if ok and id then userId, nomeAlvo = id, nome end
	end
	if not userId then return responder(admin, "Jogador não encontrado (ou nome ambíguo): " .. nome, "erro") end
	if userId == admin.UserId or userId == game.CreatorId or table.find(Config.ADMINS, userId) then
		return responder(admin, "Não dá para banir um admin.", "erro")
	end
	salvarBan(userId, { motivo = motivo, por = admin.UserId, quando = os.time() })
	local pl = Players:GetPlayerByUserId(userId)
	if pl then pl:Kick("Você foi banido do Monster CLICK." .. (motivo ~= "" and (" Motivo: " .. motivo) or "")) end
	responder(admin, "⛔ " .. nomeAlvo .. " foi banido.", "sucesso")
end
comandos.ban = comandos.banir

function comandos.desbanir(admin, args)
	local nome = args[1]
	if not nome then return responder(admin, "Use: /desbanir <nome ou UserId>", "erro") end
	local userId = tonumber(nome)
	if not userId then
		local ok, id = pcall(Players.GetUserIdFromNameAsync, Players, nome)
		if ok then userId = id end
	end
	if not userId then return responder(admin, "Usuário não encontrado: " .. nome, "erro") end
	salvarBan(userId, nil)
	responder(admin, "✅ " .. nome .. " foi desbanido.", "sucesso")
end
comandos.unban = comandos.desbanir

local function personagem(pl)
	local char = pl.Character
	return char and char:FindFirstChild("HumanoidRootPart") and char
end

function comandos.tp(admin, args)
	local alvos = um(admin, args[1])
	if not alvos then return end
	local meu, dele = personagem(admin), personagem(alvos[1])
	if meu and dele then meu:PivotTo(dele:GetPivot() * CFrame.new(0, 0, 4)) end
end

function comandos.trazer(admin, args)
	local alvos = um(admin, args[1])
	if not alvos then return end
	local meu = personagem(admin)
	if not meu then return end
	for i, pl in ipairs(alvos) do
		local dele = personagem(pl)
		if dele and pl ~= admin and not pl:GetAttribute("EmBatalha") then
			dele:PivotTo(meu:GetPivot() * CFrame.new((i % 5) * 3 - 6, 0, -5))
		end
	end
end

function comandos.anuncio(admin, args)
	local texto = table.concat(args, " ")
	if texto == "" then return end
	for _, pl in ipairs(Players:GetPlayers()) do
		Economia.aviso(pl, "📢 " .. texto, "especial")
	end
end

local function executar(admin, mensagem)
	if not Admin.ehAdmin(admin) then return false end
	local prefixo = mensagem:sub(1, 1)
	if prefixo ~= "/" and prefixo ~= ";" and prefixo ~= ":" then return false end
	local args = {}
	for palavra in mensagem:sub(2):gmatch("%S+") do table.insert(args, palavra) end
	local cmd = table.remove(args, 1)
	local f = cmd and comandos[cmd:lower()]
	if not f then return false end
	local ok, err = pcall(f, admin, args)
	if not ok then
		warn("[Admin] erro no comando " .. cmd .. ": " .. tostring(err))
		responder(admin, "Erro no comando: " .. tostring(err), "erro")
	end
	return true
end

function Admin.iniciar()
	-- banidos não entram
	local function entrou(pl)
		task.spawn(function()
			local ban = lerBan(pl.UserId)
			if ban and not Passes.ehDono(pl) then
				pl:Kick("Você está banido do Monster CLICK." .. ((type(ban) == "table" and ban.motivo and ban.motivo ~= "") and (" Motivo: " .. ban.motivo) or ""))
			end
		end)
		pl.Chatted:Connect(function(msg)
			-- chat antigo (e comandos com ; no chat novo). No chat novo os comandos com "/"
			-- chegam pelos TextChatCommand lá embaixo, então não roda duas vezes.
			if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService and msg:sub(1, 1) == "/" then return end
			executar(pl, msg)
		end)
		if Admin.ehAdmin(pl) then
			task.delay(8, responder, pl, "👑 Você é admin! Digite /cmds no chat para ver os comandos.", "especial")
		end
	end
	Players.PlayerAdded:Connect(entrou)
	for _, pl in ipairs(Players:GetPlayers()) do entrou(pl) end

	-- chat novo (TextChatService): cria os comandos com "/" para eles não aparecerem no chat
	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		local pasta = TextChatService:FindFirstChild("ComandosAdmin") or Instance.new("Folder")
		pasta.Name = "ComandosAdmin"
		pasta.Parent = TextChatService
		local vistos = {}
		for nome in pairs(comandos) do
			if not vistos[nome] then
				vistos[nome] = true
				local c = Instance.new("TextChatCommand")
				c.Name = "Admin_" .. nome
				c.PrimaryAlias = "/" .. nome
				c.Parent = pasta
				c.Triggered:Connect(function(origem, texto)
					local pl = origem and Players:GetPlayerByUserId(origem.UserId)
					if pl then executar(pl, texto) end
				end)
			end
		end
	end
end

return Admin
