-- Equipe.lua — inventário de monstros, equipe, XP e evolução
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Monstros = require(Shared.MonstrosAdapter)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)
local Eventos = require(Shared.Eventos)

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
		Economia.aviso(player, "Inventory full! Release some monsters.", "erro")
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

-- dá XP a um monstro; cuida de subir nível e evoluir (semBonus = sem o 2x do evento)
function Equipe.darXP(player, uid, qtd, semBonus)
	local p = Dados.perfil(player)
	local m = p and p.monstros[uid]
	if not m or m.nivel >= Config.NIVEL_MAX then return end
	if not semBonus then qtd = math.floor(qtd * Eventos.mult("xp") + 0.5) end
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
	-- estrelas de fusão: cada ★ dá mais moedas por clique
	local estrelas = math.clamp(tonumber(m.estrelas) or 0, 0, (Config.FUSAO and Config.FUSAO.ESTRELAS_MAX) or 5)
	local bonus = 1 + estrelas * ((Config.FUSAO and Config.FUSAO.BONUS_ESTRELA) or 0.15)
	return (1 + (s.ataque or 10) / 20) * bonus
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
						Economia.aviso(player, "You got your first monster: " .. Monstros.nome(id, 1) .. "!", "sucesso")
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
				Economia.aviso(player, "Team full! (" .. Equipe.tamanhoMax(player) .. " monsters)", "erro")
				return false
			end
			table.insert(p.equipe, uid)
		elseif not equipar and idx then
			if #p.equipe <= 1 then
				Economia.aviso(player, "You need at least 1 monster on your team.", "erro")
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
			Economia.aviso(player, "You can't release your last monster!", "erro")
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
		Economia.aviso(player, ("You released %s and got %d coins."):format(Monstros.nome(m.id, m.estagio), valor), "info")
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
	---------------------------------------------------------------------
	-- FUSÃO: o monstro escolhido + 2 cópias da mesma espécie viram 1 só, mais forte.
	-- Ganha níveis (pode evoluir), 1 estrela ★ (+moedas por clique quando é líder)
	-- e uma chance de ficar brilhante. As cópias usadas são as de nível mais baixo,
	-- nunca da equipe, nunca brilhantes.
	---------------------------------------------------------------------
	local function copiasPara(p, uid)
		local alvo = p.monstros[uid]
		local lista = {}
		for u, m in pairs(p.monstros) do
			if u ~= uid and m.id == alvo.id and not m.brilhante and not table.find(p.equipe, u) and u ~= p.lider then
				table.insert(lista, u)
			end
		end
		table.sort(lista, function(a, b)
			local ma, mb = p.monstros[a], p.monstros[b]
			if ma.nivel ~= mb.nivel then return ma.nivel < mb.nivel end
			return (tonumber(a) or 0) < (tonumber(b) or 0)
		end)
		return lista
	end
	Equipe.copiasParaFusao = copiasPara

	function Equipe.precoFusao(m)
		local F = Config.FUSAO
		return math.floor(m.nivel * F.PRECO_POR_NIVEL * ((tonumber(m.estrelas) or 0) + 1))
	end

	local ultimaFusao = {}
	Net.get("Fundir").OnServerInvoke = function(player, uid)
		local F = Config.FUSAO
		local p = Dados.perfil(player)
		if not p or type(uid) ~= "string" or not p.monstros[uid] then return { ok = false } end
		if os.clock() - (ultimaFusao[player] or 0) < 1 then return { ok = false } end
		ultimaFusao[player] = os.clock()
		local okT, Troca = pcall(require, script.Parent.Troca)
		if (okT and Troca.emTroca and Troca.emTroca(player)) or player:GetAttribute("EmBatalha") then
			Economia.aviso(player, "Finish your trade or battle first!", "erro")
			return { ok = false }
		end
		local m = p.monstros[uid]
		local estrelas = tonumber(m.estrelas) or 0
		if estrelas >= F.ESTRELAS_MAX then
			Economia.aviso(player, "This monster already has the max stars!", "erro")
			return { ok = false }
		end
		local copias = copiasPara(p, uid)
		if #copias < F.COPIAS then
			Economia.aviso(player, ("You need %d more %s (not on your team, not shiny) to fuse."):format(F.COPIAS - #copias, Monstros.nome(m.id, 1)), "erro")
			return { ok = false }
		end
		local preco = Equipe.precoFusao(m)
		if not Economia.gastar(player, "Moedas", preco) then
			Economia.aviso(player, "Not enough coins! Fusion costs " .. preco .. " 🪙", "erro")
			return { ok = false }
		end
		-- usa as cópias
		local somaNiveis = 0
		for i = 1, F.COPIAS do
			local u = copias[i]
			somaNiveis += p.monstros[u].nivel
			p.monstros[u] = nil
		end
		limparEquipe(p)
		m.estrelas = estrelas + 1
		-- níveis ganhos → XP certinho para subir (darXP cuida da evolução e dos avisos)
		local niveis = F.NIVEIS_BASE + math.floor(somaNiveis * F.NIVEIS_POR_COPIA)
		local xp, nv = 0, m.nivel
		for _ = 1, niveis do
			if nv >= Config.NIVEL_MAX then break end
			xp += Config.xpParaNivel(nv)
			nv += 1
		end
		local nivelAntes = m.nivel
		xp = math.max(0, xp - (m.xp or 0))
		if xp > 0 then Equipe.darXP(player, uid, xp, true) end
		local virouBrilhante = false
		if not m.brilhante and math.random() < F.CHANCE_BRILHANTE then
			m.brilhante = true
			virouBrilhante = true
		end
		p.stats.fusoes = (p.stats.fusoes or 0) + 1
		Dados.sujo(player)
		return { ok = true, nivelAntes = nivelAntes, nivel = m.nivel, estrelas = m.estrelas, brilhante = virouBrilhante, preco = preco }
	end
	game:GetService("Players").PlayerRemoving:Connect(function(pl) ultimaFusao[pl] = nil end)
end

return Equipe
