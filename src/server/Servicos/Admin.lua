-- Admin.lua — comandos de admin pelo chat (só o dono do jogo e quem estiver em Config.ADMINS)
--
-- Digite /cmds no chat: abre uma janela com todos os comandos e exemplos.
-- Os comandos aceitam espaço OU tudo grudado, e o nome do jogador pode ser só o começo:
--   /dar Dora666linda 100000 moedas      /darDora666linda100000moedas      /dar dora 100k moedas
--   /dar eu 50 gemas      /moedas dora 1000      /dar dora monstro dragão 10 brilhante
--   /dar dora passe vip   /dar dora asa          /dar dora boost 30
--   /itens  (você ganha os itens de admin)        /dar dora tapa  (dá o Tapa Kick para alguém)
--   /tapa dora   (mão gigante dá um tapa e expulsa)  /congelar dora   /voar dora
--   /tirar dora 500 moedas  /tirarpasse dora vip  /tiraritens dora
--   /kick dora [motivo]  /banir dora [motivo]  /desbanir nome  /tp dora  /trazer dora  /anuncio texto
-- <jogador> aceita parte do nome, "eu" ou "todos". Números aceitam 100k, 2m, 100.000.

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
local ItensAdmin = require(script.Parent.ItensAdmin)

-- o dono do jogo já nasce com os itens de admin na mochila
local ITENS_AO_NASCER = true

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
		responder(admin, "Player not found: " .. tostring(nome), "erro")
		return nil
	end
	if #lista > 1 and nome:lower() ~= "todos" and nome:lower() ~= "all" then
		responder(admin, "More than one player has that name, type more letters.", "erro")
		return nil
	end
	return lista
end

-- "1000", "100k", "2m", "1.5k", "100.000" (ponto de milhar), "1kk"
local function numero(txt)
	if type(txt) ~= "string" then txt = txt and tostring(txt) or nil end
	if not txt then return nil end
	txt = txt:lower()
	local mult = 1
	local letras = txt:match("([kmb]+)$")
	if letras then
		for c in letras:gmatch(".") do mult *= (c == "k" and 1e3 or c == "m" and 1e6 or 1e9) end
		txt = txt:sub(1, #txt - #letras)
	end
	if txt:match("^%d+[%.,]%d%d%d[%.,%d]*$") and not txt:match("[%.,]%d%d?$") and not txt:match("[%.,]%d%d%d%d") then
		txt = txt:gsub("[%.,]", "") -- 100.000 = cem mil
	else
		txt = txt:gsub(",", ".")
	end
	local n = tonumber(txt)
	if not n or n ~= n or n <= 0 then return nil end
	return math.floor(math.min(n * mult, 1e12))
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
-- ENTENDER O QUE O ADMIN ESCREVEU (com espaço, grudado, em qualquer ordem)
---------------------------------------------------------------------
-- palavra -> tipo do /dar
local TIPOS = {
	moedas = "moedas", moeda = "moedas", coins = "moedas", coin = "moedas", dinheiro = "moedas", grana = "moedas",
	gemas = "gemas", gema = "gemas", gems = "gemas", gem = "gemas", diamantes = "gemas", diamante = "gemas",
	monstro = "monstro", monstros = "monstro", pet = "monstro", pets = "monstro", monster = "monstro", monsters = "monstro",
	passe = "passe", passes = "passe", gamepass = "passe", pass = "passe",
	asa = "asa", asadelta = "asa", glider = "asa", hangglider = "asa",
	boost = "boost", boosts = "boost",
	item = "item", itens = "itens", items = "itens",
}
for apelido in pairs({ tapa = 1, tapakick = 1, voador = 1, tapavoador = 1, gelo = 1, varinha = 1, congelar = 1, luva = 1,
	slap = 1, slapkick = 1, flyer = 1, flyingslap = 1, ice = 1, icewand = 1, wand = 1, freeze = 1 }) do
	TIPOS[apelido] = "item"
end
Admin._TIPOS = TIPOS

local function ehNumero(t) return numero(t) ~= nil and t:lower():match("^[%d%.,]+[kmb]*$") ~= nil end

-- maior nome de jogador (Name ou DisplayName) que é o começo de "texto"
local function nomeNoComeco(texto)
	local t = texto:lower()
	local melhor
	for _, pl in ipairs(Players:GetPlayers()) do
		for _, n in ipairs({ pl.Name:lower(), pl.DisplayName:lower() }) do
			if #n > 0 and t:sub(1, #n) == n and (not melhor or #n > #melhor) then melhor = n end
		end
	end
	return melhor and texto:sub(1, #melhor) or nil
end

-- palavra de tipo no fim (ou no começo) de um pedaço grudado: "100000moedas" -> "100000", "moedas"
local function separarTipo(tok)
	local low = tok:lower()
	local melhor
	for palavra in pairs(TIPOS) do
		if #palavra < #low and low:sub(-#palavra) == palavra and (not melhor or #palavra > #melhor) then melhor = palavra end
	end
	if melhor then
		local antes = tok:sub(1, #tok - #melhor)
		-- só separa se antes do tipo tem um número grudado ("100000moedas"), assim
		-- um nome como "Bitcoin" não vira "Bit" + "coin"
		if antes:match("%d[kKmMbB]*$") then return antes, tok:sub(#tok - #melhor + 1) end
	end
	return nil
end

-- quebra um pedaço grudado tipo "Dora666linda100000moedas" em { "Dora666linda", "100000", "moedas" }
local function quebrarGrudado(tok)
	local low = tok:lower()
	if TIPOS[low] or ehNumero(tok) or low == "eu" or low == "todos" or low == "me" or low == "all" then return { tok } end
	local partes = {}
	-- 1) começa com o nome de alguém do servidor?
	local nome = nomeNoComeco(tok)
	if nome and #nome == #tok then return { tok } end
	local resto = tok
	if nome then
		table.insert(partes, nome)
		resto = tok:sub(#nome + 1)
	end
	-- 2) tira o tipo do fim ("moedas", "gemas"...)
	local fim = {}
	local antes, tipo = separarTipo(resto)
	if tipo then
		table.insert(fim, 1, tipo)
		resto = antes
	end
	-- 3) tira o número do fim ("100000", "100k")
	local semNum, num = resto:match("^(.-)(%d[%d%.,]*[kKmMbB]*)$")
	if num and (nome or tipo or semNum == "" or semNum:match("%a$")) and numero(num) then
		table.insert(fim, 1, num)
		resto = semNum
	end
	-- 4) o que sobrou é o nome (ou parte do nome)
	if resto ~= "" then table.insert(partes, resto) end
	for _, f in ipairs(fim) do table.insert(partes, f) end
	-- nada mudou: devolve como veio
	if #partes == 0 then return { tok } end
	return partes
end
Admin._quebrarGrudado = quebrarGrudado

-- organiza os argumentos do /dar e /tirar como { jogador, tipo, resto... }
-- Aceita: "/dar Dora 100 moedas", "/dar Dora moedas 100", "/dar 100 moedas Dora", "/dar 100 moedas" (= eu)
local function organizar(args)
	local toks = {}
	local parar = false -- depois de "monstro"/"passe" o resto é nome de monstro/passe: não quebra
	for _, a in ipairs(args) do
		local partes = parar and { a } or quebrarGrudado(a)
		for _, parte in ipairs(partes) do
			table.insert(toks, parte)
			local t = TIPOS[parte:lower()]
			if t == "monstro" or t == "passe" then parar = true end
		end
	end
	-- acha o tipo
	local iTipo
	for i, t in ipairs(toks) do
		if TIPOS[t:lower()] then iTipo = i break end
	end
	if not iTipo then return toks end
	local tipo = TIPOS[toks[iTipo]:lower()]
	local palavraTipo = toks[iTipo]:lower()
	if tipo == "moedas" or tipo == "gemas" or tipo == "boost" then
		local jogador, qtd
		for i, t in ipairs(toks) do
			if i ~= iTipo then
				if not qtd and ehNumero(t) then qtd = t
				elseif not jogador then jogador = t end
			end
		end
		return { jogador or "eu", tipo, qtd }
	elseif tipo == "item" or tipo == "itens" then
		local jogador
		for i, t in ipairs(toks) do
			if i ~= iTipo and not jogador then jogador = t end
		end
		-- "/dar dora tapa": a própria palavra já diz o item
		local item = tipo == "itens" and "todos" or (palavraTipo ~= "item" and palavraTipo) or toks[iTipo + 1]
		if palavraTipo == "item" and jogador == toks[iTipo + 1] then
			jogador = nil
			for i, t in ipairs(toks) do
				if i < iTipo then jogador = t break end
			end
		end
		return { jogador or "eu", "item", item }
	else
		-- monstro / passe / asa: jogador vem antes da palavra, o resto depois
		local jogador = iTipo > 1 and toks[1] or "eu"
		local saida = { jogador, tipo }
		for i = iTipo + 1, #toks do table.insert(saida, toks[i]) end
		return saida
	end
end
Admin._organizar = organizar

---------------------------------------------------------------------
-- COMANDOS
---------------------------------------------------------------------
-- o que aparece na janela de ajuda (/cmds). { título } começa uma seção.
local AJUDA = {
	{ "🪙 Give stuff" },
	{ "/give Player 1000 coins", "gives coins (also: /givePlayer1000coins)" },
	{ "/give Player 50 gems", "gives gems" },
	{ "/give me 100k coins", "me = yourself • all = everyone • 100k, 2m, 100,000" },
	{ "/coins Player 1000", "shortcut (also /gems)" },
	{ "/give Player monster dragon 10 shiny", "gives a monster (level and shiny are optional)" },
	{ "/give Player pass vip", "gives a game pass (or: pass all)" },
	{ "/give Player glider", "gives the hang glider" },
	{ "/give Player boost 30", "30 minutes of 2x coins" },
	{ "👑 Admin items" },
	{ "/items", "you get 👋 Slap Kick, 💨 Flying Slap and ❄️ Ice Wand" },
	{ "/give Player slap", "gives someone an item (slap, flyer, ice or items)" },
	{ "/slap Player", "a GIANT HAND slaps them out of the server" },
	{ "/fly Player", "sends them flying far away • /freeze Player = freezes for 6 s" },
	{ "/takeitems Player", "takes someone's admin items" },
	{ "🧹 Take and punish" },
	{ "/take Player 500 coins", "takes coins or gems" },
	{ "/takepass Player vip", "takes a gifted pass (or: all)" },
	{ "/kick Player reason", "kicks them from the server" },
	{ "/ban Player reason", "bans forever • /unban Player" },
	{ "🧭 Other" },
	{ "/tp Player", "go to that player • /bring Player = brings them to you" },
	{ "/announce text", "message for everyone" },
	{ "/event coins 10", "starts a live event for 10 min (coins, xp, shiny, gems) • /event off" },
	{ "/cmds", "opens this window" },
	{ "🇧🇷 Os comandos em português também funcionam (/dar, /tirar, /moedas, /banir...)" },
}
Admin.AJUDA = AJUDA

local comandos = {}

function comandos.cmds(admin)
	-- abre a janela de ajuda no jogador (UI/AdminAjuda.lua)
	local ok = pcall(function() Net.get("AdminAjuda"):FireClient(admin, AJUDA) end)
	if not ok then
		for i, linha in ipairs(AJUDA) do
			if linha[2] then task.delay(i * 0.15, responder, admin, linha[1], "info") end
		end
	end
end
comandos.ajuda = comandos.cmds
comandos.help = comandos.cmds
comandos.commands = comandos.cmds
comandos.comandos = comandos.cmds
comandos.admin = comandos.cmds

function comandos.dar(admin, args)
	args = organizar(args)
	if #args == 0 then return responder(admin, "Example: /give Player 1000 coins  (type /cmds to see everything)", "erro") end
	local alvos = um(admin, args[1])
	if not alvos then return end
	local tipo = (args[2] or ""):lower()
	tipo = TIPOS[tipo] or tipo
	local feitos = 0
	for _, pl in ipairs(alvos) do
		local p = Dados.perfil(pl)
		if p then
			if tipo == "moedas" or tipo == "moeda" or tipo == "gemas" or tipo == "gema" then
				local qtd = numero(args[3])
				if not qtd then return responder(admin, "Use: /give <player> " .. (tipo:sub(1, 4) == "gema" and "gems" or "coins") .. " <amount>", "erro") end
				local moeda = tipo:sub(1, 4) == "gema" and "Gemas" or "Moedas"
				Economia.dar(pl, moeda, qtd, true)
				responder(pl, ("🎁 You got %d %s as a gift!"):format(qtd, moeda == "Gemas" and "gems" or "coins"), "especial")
				feitos += 1
			elseif tipo == "monstro" or tipo == "pet" then
				if not args[3] then return responder(admin, "Use: /give <player> monster <name> [level] [shiny]", "erro") end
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
				if not id then return responder(admin, "Monster not found: " .. table.concat(partes, " "), "erro") end
				local uid = Equipe.adicionar(pl, id, nivel, brilhante)
				if uid then
					responder(pl, ("🎁 You got %s%s (Lv. %d) as a gift!"):format(Monstros.nome(id, 1) or id, brilhante and " ✨shiny" or "", nivel), "especial")
					feitos += 1
				end
			elseif tipo == "passe" or tipo == "gamepass" then
				local nome = args[3] or ""
				local lista = {}
				if nome:lower() == "todos" or nome:lower() == "all" then
					lista = Config.PASSES
				else
					local passe = acharPasse(nome)
					if not passe then return responder(admin, "Pass not found. Names: VIP, Cliques2x, AutoClique, EquipeExtra, CapturaFacil, SorteDupla, AsaDelta, Apoiador, Velocidade", "erro") end
					lista = { passe }
				end
				for _, passe in ipairs(lista) do
					p.passesPresente[passe.chave] = true
					Passes.aplicarPasse(pl, passe.chave)
				end
				Dados.sujo(pl)
				responder(pl, "🎁 You got a gift: " .. (#lista == 1 and lista[1].nome or "all the passes") .. "!", "especial")
				Net.get("Efeito"):FireAllClients("Confete", pl)
				feitos += 1
			elseif tipo == "asa" or tipo == "asadelta" then
				p.asaDelta = true
				Dados.sujo(pl)
				responder(pl, "🎁 You got the hang glider! Jump and press F in the air.", "especial")
				feitos += 1
			elseif tipo == "item" or tipo == "itens" then
				local qual = (args[3] or "todos"):lower()
				local lista = {}
				if qual == "todos" or qual == "itens" or qual == "all" or qual == "items" then
					lista = ItensAdmin.ORDEM
				else
					local chave = ItensAdmin.acharItem(qual)
					if not chave then return responder(admin, "Items: slap, flyer, ice (or items = all)", "erro") end
					lista = { chave }
				end
				local nomes = {}
				for _, chave in ipairs(lista) do
					if ItensAdmin.dar(pl, chave) then table.insert(nomes, ItensAdmin.ITENS[chave].icone .. " " .. ItensAdmin.ITENS[chave].nome) end
				end
				if pl ~= admin then responder(pl, "🎁 An admin gave you: " .. table.concat(nomes, ", "), "especial") end
				feitos += 1
			elseif tipo == "boost" then
				local min = numero(args[3]) or 30
				p.boosts.Moedas2x = math.max(p.boosts.Moedas2x or 0, os.time()) + min * 60
				Dados.sujo(pl)
				responder(pl, ("🎁 You got %d min of 2x coins!"):format(min), "especial")
				feitos += 1
			else
				return responder(admin, "Types: coins, gems, monster, pass, glider, boost, slap, flyer, ice, items", "erro")
			end
		end
	end
	if feitos > 0 then responder(admin, ("✅ Gift delivered to %d player(s)."):format(feitos), "sucesso") end
end

function comandos.tirar(admin, args)
	args = organizar(args)
	local alvos = um(admin, args[1])
	if not alvos then return end
	local tipo = (args[2] or ""):lower()
	local qtd = numero(args[3])
	if not qtd or (tipo:sub(1, 4) ~= "moed" and tipo:sub(1, 4) ~= "gema") then
		return responder(admin, "Use: /take <player> coins|gems <amount>", "erro")
	end
	for _, pl in ipairs(alvos) do
		local p = Dados.perfil(pl)
		if p then
			local campo = tipo:sub(1, 4) == "gema" and "gemas" or "moedas"
			p[campo] = math.max(0, p[campo] - qtd)
			Dados.sujo(pl)
		end
	end
	responder(admin, "✅ Done.", "sucesso")
end

function comandos.tirarpasse(admin, args)
	local alvos = um(admin, args[1])
	if not alvos then return end
	local nome = args[2] or ""
	for _, pl in ipairs(alvos) do
		local p = Dados.perfil(pl)
		if p then
			for _, passe in ipairs(Config.PASSES) do
				if nome:lower() == "todos" or nome:lower() == "all" or passe == acharPasse(nome) then
					if p.passesPresente[passe.chave] then
						p.passesPresente[passe.chave] = nil
						pl:SetAttribute("Passe_" .. passe.chave, nil)
					end
				end
			end
			Dados.sujo(pl)
		end
	end
	responder(admin, "✅ Gifted passes removed (bought passes stay).", "sucesso")
end

function comandos.kick(admin, args)
	local alvos = um(admin, args[1])
	if not alvos then return end
	local motivo = table.concat(args, " ", 2)
	for _, pl in ipairs(alvos) do
		if pl ~= admin and not Passes.ehDono(pl) then
			pl:Kick("You were kicked from the server." .. (motivo ~= "" and (" Reason: " .. motivo) or ""))
		end
	end
	responder(admin, "✅ Kicked.", "sucesso")
end
comandos.expulsar = comandos.kick

function comandos.banir(admin, args)
	local nome = args[1]
	if not nome then return responder(admin, "Use: /ban <player> [reason]", "erro") end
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
	if not userId then return responder(admin, "Player not found (or name is ambiguous): " .. nome, "erro") end
	if userId == admin.UserId or userId == game.CreatorId or table.find(Config.ADMINS, userId) then
		return responder(admin, "You can't ban an admin.", "erro")
	end
	salvarBan(userId, { motivo = motivo, por = admin.UserId, quando = os.time() })
	local pl = Players:GetPlayerByUserId(userId)
	if pl then pl:Kick("You were banned from Monster CLICK." .. (motivo ~= "" and (" Reason: " .. motivo) or "")) end
	responder(admin, "⛔ " .. nomeAlvo .. " was banned.", "sucesso")
end
comandos.ban = comandos.banir

function comandos.desbanir(admin, args)
	local nome = args[1]
	if not nome then return responder(admin, "Use: /unban <name or UserId>", "erro") end
	local userId = tonumber(nome)
	if not userId then
		local ok, id = pcall(Players.GetUserIdFromNameAsync, Players, nome)
		if ok then userId = id end
	end
	if not userId then return responder(admin, "User not found: " .. nome, "erro") end
	salvarBan(userId, nil)
	responder(admin, "✅ " .. nome .. " was unbanned.", "sucesso")
end
comandos.unban = comandos.desbanir

-- atalhos: /moedas Fulano 1000  •  /gemas Fulano 50
function comandos.moedas(admin, args)
	table.insert(args, "moedas")
	comandos.dar(admin, args)
end
comandos.moeda = comandos.moedas
function comandos.gemas(admin, args)
	table.insert(args, "gemas")
	comandos.dar(admin, args)
end
comandos.gema = comandos.gemas
comandos.coins = comandos.moedas
comandos.coin = comandos.moedas
comandos.gems = comandos.gemas
comandos.gem = comandos.gemas

-- /itens: você ganha todos os itens de admin
function comandos.itens(admin, args)
	comandos.dar(admin, { args[1] or "eu", "itens" })
end

comandos.items = comandos.itens

function comandos.tiraritens(admin, args)
	local alvos = um(admin, args[1] or "eu")
	if not alvos then return end
	for _, pl in ipairs(alvos) do ItensAdmin.tirarTodos(pl) end
	responder(admin, "✅ Admin items removed.", "sucesso")
end

-- /tapa Fulano: mão gigante + expulsa. /voar e /congelar fazem o efeito à distância.
function comandos.tapa(admin, args)
	local alvos = um(admin, args[1])
	if not alvos then return end
	for _, pl in ipairs(alvos) do
		if pl ~= admin then ItensAdmin.tapaGigante(admin, pl) end
	end
end
comandos.tapakick = comandos.tapa
comandos.slap = comandos.tapa

function comandos.voar(admin, args)
	local alvos = um(admin, args[1])
	if not alvos then return end
	for _, pl in ipairs(alvos) do
		if pl ~= admin then ItensAdmin.aplicar("voador", admin, pl) end
	end
end
comandos.fling = comandos.voar
comandos.fly = comandos.voar

function comandos.congelar(admin, args)
	local alvos = um(admin, args[1])
	if not alvos then return end
	for _, pl in ipairs(alvos) do
		if pl ~= admin then ItensAdmin.aplicar("gelo", admin, pl) end
	end
end
comandos.gelo = comandos.congelar
comandos.freeze = comandos.congelar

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

-- /event coins 10  → liga um evento ao vivo por 10 minutos (todo mundo no servidor vê)
-- /event off       → desliga o evento ligado pelo admin (os automáticos continuam)
function comandos.event(admin, args)
	local Eventos = require(Shared.Eventos)
	local nome = string.lower(args[1] or "")
	if nome == "off" or nome == "stop" or nome == "desligar" then
		workspace:SetAttribute("EventoForcado", nil)
		workspace:SetAttribute("EventoForcadoFim", nil)
		responder(admin, "Live event turned off.", "info")
		return
	end
	local id = Eventos.APELIDOS[nome] or (Eventos.porId[args[1] or ""] and args[1])
	if not id then
		responder(admin, "Use: /event coins|xp|shiny|gems [minutes]  or  /event off", "erro")
		return
	end
	local minutos = math.clamp(tonumber(args[2]) or 10, 1, 180)
	workspace:SetAttribute("EventoForcado", id)
	workspace:SetAttribute("EventoForcadoFim", os.time() + minutos * 60)
	local ev = Eventos.porId[id]
	for _, pl in ipairs(Players:GetPlayers()) do
		Economia.aviso(pl, ("%s LIVE EVENT: %s for %d minutes! %s"):format(ev.icone, ev.nome, minutos, ev.desc), "especial")
	end
end
comandos.evento = comandos.event

-- nomes em inglês (os em português continuam funcionando)
comandos.give = comandos.dar
comandos.take = comandos.tirar
comandos.takepass = comandos.tirarpasse
comandos.takeitems = comandos.tiraritens
comandos.bring = comandos.trazer
comandos.announce = comandos.anuncio

-- nomes de comando do maior para o menor (para achar "/darDora..." = "dar" + "Dora...")
local nomesComandos
local function listaNomes()
	if not nomesComandos then
		nomesComandos = {}
		for nome in pairs(comandos) do table.insert(nomesComandos, nome) end
		table.sort(nomesComandos, function(x, y) return #x > #y end)
	end
	return nomesComandos
end

-- separa "/darDora666linda100000moedas" em "dar" e { "Dora666linda100000moedas" }
function Admin.entender(mensagem)
	local prefixo = mensagem:sub(1, 1)
	if prefixo ~= "/" and prefixo ~= ";" and prefixo ~= ":" then return nil end
	local args = {}
	for palavra in mensagem:sub(2):gmatch("%S+") do table.insert(args, palavra) end
	local primeiro = table.remove(args, 1)
	if not primeiro then return nil end
	local low = primeiro:lower()
	if comandos[low] then return low, args end
	for _, nome in ipairs(listaNomes()) do
		if #low > #nome and low:sub(1, #nome) == nome then
			table.insert(args, 1, primeiro:sub(#nome + 1))
			return nome, args
		end
	end
	return nil
end

-- o mesmo comando pode chegar duas vezes (TextChatCommand + Chatted): roda uma vez só
local ultimaMsg = setmetatable({}, { __mode = "k" })
local function executar(admin, mensagem)
	if not Admin.ehAdmin(admin) then return false end
	local cmd, args = Admin.entender(mensagem)
	local f = cmd and comandos[cmd]
	if not f then return false end
	local agora = os.clock()
	local u = ultimaMsg[admin]
	if u and u.texto == mensagem and agora - u.quando < 1.5 then return true end
	ultimaMsg[admin] = { texto = mensagem, quando = agora }
	local ok, err = pcall(f, admin, args)
	if not ok then
		warn("[Admin] erro no comando " .. cmd .. ": " .. tostring(err))
		responder(admin, "Command error: " .. tostring(err), "erro")
	end
	return true
end
Admin._executar = executar

function Admin.iniciar()
	-- banidos não entram
	local function entrou(pl)
		task.spawn(function()
			local ban = lerBan(pl.UserId)
			if ban and not Passes.ehDono(pl) then
				pl:Kick("You are banned from Monster CLICK." .. ((type(ban) == "table" and ban.motivo and ban.motivo ~= "") and (" Reason: " .. ban.motivo) or ""))
			end
		end)
		pl.Chatted:Connect(function(msg)
			-- chat antigo, comandos com ; e os grudados ("/darFulano100moedas") no chat novo.
			-- Se o TextChatCommand também mandar, executar() ignora a repetição.
			executar(pl, msg)
		end)
		if Admin.ehAdmin(pl) then
			task.delay(8, responder, pl, "👑 You're an admin! Type /cmds in chat to see the commands.", "especial")
			-- o dono nasce com os itens de admin
			if ITENS_AO_NASCER and Passes.ehDono(pl) then
				local function darItens()
					task.wait(1)
					for _, chave in ipairs(ItensAdmin.ORDEM) do ItensAdmin.dar(pl, chave) end
				end
				pl.CharacterAdded:Connect(function() task.spawn(darItens) end)
				if pl.Character then task.spawn(darItens) end
			end
		end
	end
	-- itens de admin: ninguém leva tapa se for dono/admin; avisos pela notificação normal
	ItensAdmin.protegido = function(pl) return Admin.ehAdmin(pl) end
	ItensAdmin.avisar = responder
	ItensAdmin.iniciar()

	Players.PlayerAdded:Connect(entrou)
	for _, pl in ipairs(Players:GetPlayers()) do entrou(pl) end

	-- comandos mandados pela janela de admin (/cmds). executar() confere se é admin.
	Net.get("AdminComando").OnServerEvent:Connect(function(pl, texto)
		if type(texto) ~= "string" or #texto > 200 then return end
		if not executar(pl, texto) and Admin.ehAdmin(pl) then
			responder(pl, "Command not understood. Check the examples in the window.", "erro")
		end
	end)

	-- comando de admin não aparece no chat dos outros jogadores
	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		task.spawn(function()
			local canais = TextChatService:WaitForChild("TextChannels", 20)
			local geral = canais and canais:WaitForChild("RBXGeneral", 20)
			if not geral then return end
			geral.ShouldDeliverCallback = function(mensagem, _destino)
				local origem = mensagem.TextSource
				local pl = origem and Players:GetPlayerByUserId(origem.UserId)
				if pl and Admin.ehAdmin(pl) and Admin.entender(mensagem.Text or "") then return false end
				return true
			end
		end)
	end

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
