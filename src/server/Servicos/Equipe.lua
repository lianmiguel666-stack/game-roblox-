-- Equipe.lua — inventário de monstros, equipe, XP e evolução
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Monstros = require(Shared.MonstrosAdapter)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)

local Equipe = {}

function Equipe.tamanhoMax(player)
	return Economia.temPasse(player, "EquipeExtra") and Config.EQUIPE_MAX_PASSE or Config.EQUIPE_MAX
end

function Equipe.contar(p)
	local n = 0
	for _ in pairs(p.monstros) do n += 1 end
	return n
end

-- adiciona um monstro ao inventário. Retorna uid (ou nil se cheio)
function Equipe.adicionar(player, id, nivel, brilhante)
	local p = Dados.perfil(player)
	if not p then return nil end
	if Equipe.contar(p) >= Config.INVENTARIO_MAX then
		Economia.aviso(player, "Inventário cheio! Solte alguns monstros.", "erro")
		return nil
	end
	nivel = math.clamp(math.floor(nivel or 1), 1, Config.NIVEL_MAX)
	local uid = Dados.novoUid(player)
	p.monstros[uid] = {
		id = id,
		nivel = nivel,
		xp = 0,
		estagio = Monstros.estagioPorNivel(nivel),
		brilhante = brilhante or false,
	}
	local novo = not p.colecao[id]
	p.colecao[id] = true
	if #p.equipe < Equipe.tamanhoMax(player) then
		table.insert(p.equipe, uid)
	end
	if not p.lider or not p.monstros[p.lider] then
		p.lider = uid
	end
	Dados.sujo(player)
	return uid, novo
end

function Equipe.lider(player)
	local p = Dados.perfil(player)
	if not p or not p.lider then return nil end
	return p.monstros[p.lider], p.lider
end

-- dá XP a um monstro; cuida de subir nível e evoluir
function Equipe.darXP(player, uid, qtd)
	local p = Dados.perfil(player)
	local m = p and p.monstros[uid]
	if not m or m.nivel >= Config.NIVEL_MAX then return end
	m.xp += qtd
	local subiu = false
	while m.nivel < Config.NIVEL_MAX and m.xp >= Config.xpParaNivel(m.nivel) do
		m.xp -= Config.xpParaNivel(m.nivel)
		m.nivel += 1
		subiu = true
		if m.nivel % 5 == 0 then
			Economia.dar(player, "Gemas", 1)
		end
		local est = Monstros.estagioPorNivel(m.nivel)
		if est > (m.estagio or 1) then
			local antigo = m.estagio
			m.estagio = est
			Economia.dar(player, "Gemas", 5 * est, true)
			Net.get("Evoluiu"):FireClient(player, {
				uid = uid, id = m.id, de = antigo, para = est, brilhante = m.brilhante,
				nome = Monstros.nome(m.id, est), nomeAntigo = Monstros.nome(m.id, antigo),
			})
		end
	end
	if m.nivel >= Config.NIVEL_MAX then m.xp = 0 end
	if subiu then
		Net.get("SubiuNivel"):FireClient(player, uid, m.nivel)
	end
	Dados.sujo(player)
end

function Equipe.poderLider(player)
	local m = Equipe.lider(player)
	if not m then return 1 end
	local s = Monstros.stats(m.id, m.nivel, m.estagio)
	return 1 + (s.ataque or 10) / 20
end

local function limparEquipe(p)
	local nova = {}
	local visto = {}
	for _, uid in ipairs(p.equipe) do
		if p.monstros[uid] and not visto[uid] then
			table.insert(nova, uid)
			visto[uid] = true
		end
	end
	p.equipe = nova
	if not p.lider or not p.monstros[p.lider] then p.lider = nova[1] end
end

Equipe.limpar = limparEquipe

function Equipe.iniciar()
	Dados.aoCarregar.Event:Connect(function(player, p)
		limparEquipe(p)
		while #p.equipe > Equipe.tamanhoMax(player) do table.remove(p.equipe) end
		if Equipe.contar(p) == 0 then
			-- monstro inicial
			local id = Monstros.sortearSpawn("Prado")
			local uid = Equipe.adicionar(player, id, 1, false)
			if uid then
				task.delay(4, function()
					if player.Parent then
						Economia.aviso(player, "Você ganhou seu primeiro monstro: " .. Monstros.nome(id, 1) .. "!", "sucesso")
					end
				end)
			end
		end
	end)

	Net.get("Equipar").OnServerInvoke = function(player, uid, equipar)
		local p = Dados.perfil(player)
		if not p or type(uid) ~= "string" or not p.monstros[uid] then return false end
		limparEquipe(p)
		local idx = table.find(p.equipe, uid)
		if equipar and not idx then
			if #p.equipe >= Equipe.tamanhoMax(player) then
				Economia.aviso(player, "Equipe cheia! (" .. Equipe.tamanhoMax(player) .. " monstros)", "erro")
				return false
			end
			table.insert(p.equipe, uid)
		elseif not equipar and idx then
			if #p.equipe <= 1 then
				Economia.aviso(player, "Você precisa de pelo menos 1 monstro na equipe.", "erro")
				return false
			end
			table.remove(p.equipe, idx)
			if p.lider == uid then p.lider = p.equipe[1] end
		end
		Dados.sujo(player)
		return true
	end

	Net.get("DefinirLider").OnServerInvoke = function(player, uid)
		local p = Dados.perfil(player)
		if not p or type(uid) ~= "string" or not p.monstros[uid] then return false end
		if not table.find(p.equipe, uid) then
			if #p.equipe >= Equipe.tamanhoMax(player) then
				table.remove(p.equipe)
			end
			table.insert(p.equipe, 1, uid)
		end
		p.lider = uid
		Dados.sujo(player)
		return true
	end

	Net.get("Soltar").OnServerInvoke = function(player, uid)
		local p = Dados.perfil(player)
		if not p or type(uid) ~= "string" or not p.monstros[uid] then return false end
		if Equipe.contar(p) <= 1 then
			Economia.aviso(player, "Não dá para soltar seu último monstro!", "erro")
			return false
		end
		local m = p.monstros[uid]
		local info = Monstros.info(m.id)
		local ordem = Config.RARIDADES[info.raridade].ordem
		local valor = math.floor(20 * ordem * ordem * (1 + m.nivel / 5) * (m.brilhante and 5 or 1))
		p.monstros[uid] = nil
		limparEquipe(p)
		if #p.equipe == 0 then
			for u in pairs(p.monstros) do
				table.insert(p.equipe, u); p.lider = u; break
			end
		end
		Economia.dar(player, "Moedas", valor, true)
		Economia.aviso(player, ("Você soltou %s e ganhou %d moedas."):format(Monstros.nome(m.id, m.estagio), valor), "info")
		Dados.sujo(player)
		return true
	end

	Net.get("Apelidar").OnServerInvoke = function(player, uid, apelido)
		local p = Dados.perfil(player)
		if not p or type(uid) ~= "string" or not p.monstros[uid] or type(apelido) ~= "string" then return false end
		apelido = apelido:sub(1, 20)
		local ok, filtrado = pcall(function()
			local TextService = game:GetService("TextService")
			local r = TextService:FilterStringAsync(apelido, player.UserId)
			return r:GetNonChatStringForBroadcastAsync()
		end)
		if not ok then return false end
		p.monstros[uid].apelido = (filtrado ~= "" and filtrado) or nil
		Dados.sujo(player)
		return true
	end
end

return Equipe
