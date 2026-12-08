-- Batalha.lua — batalhas em tempo real entre monstros
-- Tipos: "Treinador" (NPC das ilhas), "Chefe" (arena de cada ilha) e "PvP" (contra outro jogador).
-- Os monstros atacam sozinhos conforme a velocidade; o jogador CLICA para dar golpes extras
-- e encher a barra de energia, e solta o ESPECIAL quando ela enche.

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ilhas = require(Shared.Ilhas)
local Net = require(Shared.Net)
local Monstros = require(Shared.MonstrosAdapter)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)
local Equipe = require(script.Parent.Equipe)
local Mapa = require(script.Parent.Mapa)
local Interacoes = require(script.Parent.Interacoes)

local B = Config.BATALHA
local Batalha = {}
local doJogador = {}      -- [player] = batalha
local cooldowns = {}      -- [userId .. chave] = os.clock()
local convites = {}       -- [alvo] = { de = player, ate = os.clock() }

local function emCooldown(player, chave, tempo)
	local k = player.UserId .. ":" .. chave
	local t = cooldowns[k]
	if t and os.clock() - t < tempo then return math.ceil(tempo - (os.clock() - t)) end
	return nil
end
local function marcarCooldown(player, chave)
	cooldowns[player.UserId .. ":" .. chave] = os.clock()
end

---------------------------------------------------------------------
-- MONTAGEM DOS LADOS
---------------------------------------------------------------------
local function monstroDeBatalha(id, nivel, estagio, brilhante, uid, extraAtk)
	local s = Monstros.stats(id, nivel, estagio, brilhante)
	local info = Monstros.info(id)
	local mult = 1
	return {
		golpes = Monstros.golpes(id, estagio),
		uid = uid, id = id, nome = Monstros.nome(id, estagio), elemento = info.elemento, raridade = info.raridade,
		estagio = estagio, nivel = nivel, brilhante = brilhante or false,
		vidaMax = math.floor(s.vida * mult), vida = math.floor(s.vida * mult),
		ataque = s.ataque * mult * (1 + (extraAtk or 0)), defesa = s.defesa * mult, vel = math.max(1, s.velocidade),
		timer = 1 + math.random() * 0.6,
	}
end

local function ladoJogador(player)
	local p = Dados.perfil(player)
	if not p then return nil end
	local lista = {}
	local ordem = {}
	if p.lider then table.insert(ordem, p.lider) end
	for _, uid in ipairs(p.equipe) do
		if uid ~= p.lider then table.insert(ordem, uid) end
	end
	local garra = (p.upgrades.Garra or 0) * 0.05
	for _, uid in ipairs(ordem) do
		local m = p.monstros[uid]
		if m then table.insert(lista, monstroDeBatalha(m.id, m.nivel, m.estagio, m.brilhante, uid, garra)) end
	end
	if #lista == 0 then return nil end
	return { jogador = player, nome = player.DisplayName, monstros = lista, ativo = 1, energia = 0, janela = { t = 0, n = 0 } }
end

local function ladoIA(nome, lista, cps)
	return { nome = nome, monstros = lista, ativo = 1, energia = 0, ia = { cps = cps, acc = 0 } }
end
-- usados pela Torre dos Desafios (Torre.lua)
Batalha.monstroDeBatalha = monstroDeBatalha
Batalha.ladoJogador = ladoJogador
Batalha.ladoIA = ladoIA

local function resumoLado(l)
	local ms = {}
	for _, m in ipairs(l.monstros) do
		table.insert(ms, { id = m.id, nome = m.nome, elemento = m.elemento, raridade = m.raridade, estagio = m.estagio, nivel = m.nivel,
			brilhante = m.brilhante, vida = m.vida, vidaMax = m.vidaMax, chefe = m.chefe, area = m.area })
	end
	return { nome = l.nome, monstros = ms, ativo = l.ativo, energia = l.energia, jogadorId = l.jogador and l.jogador.UserId or nil }
end

---------------------------------------------------------------------
-- COMUNICAÇÃO
---------------------------------------------------------------------
local function enviar(b, tipo, dados)
	for _, chave in ipairs({ "A", "B" }) do
		local pl = b[chave].jogador
		if pl and pl.Parent then
			Net.get("BatalhaEvento"):FireClient(pl, tipo, dados, chave)
		end
	end
end

local function congelar(player, cf)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	player:SetAttribute("EmBatalha", true)
	if hum.SeatPart then hum.Sit = false end
	hum:SetAttribute("VelAntes", hum.WalkSpeed)
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.UseJumpPower = true
	if cf then char:PivotTo(cf) end
end

local function descongelar(player)
	player:SetAttribute("EmBatalha", nil)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = 16
		hum.JumpPower = 50
	end
end

---------------------------------------------------------------------
-- MOTOR DA BATALHA
---------------------------------------------------------------------
local function ativoDe(l) return l.monstros[l.ativo] end

local function proximoVivo(l)
	for i, m in ipairs(l.monstros) do
		if m.vida > 0 then return i end
	end
	return nil
end

local function finalizar(b, vencedor, motivo)
	if b.fim then return end
	b.fim = true
	local recompensas = { A = {}, B = {} }
	local ladoV = vencedor and b[vencedor]
	if ladoV and ladoV.jogador and ladoV.jogador.Parent then
		local pl = ladoV.jogador
		local p = Dados.perfil(pl)
		local r = recompensas[vencedor]
		if p then
			p.stats.vitorias += 1
			if b.tipo == "Treinador" then
				local ilha = Ilhas.porId[b.area]
				r.moedas = Economia.dar(pl, "Moedas", 120 * 1.7 ^ (ilha.indice - 1))
				r.gemas = Economia.dar(pl, "Gemas", math.random(1, 3))
				r.xp = 30 * ilha.nivel
			elseif b.tipo == "Chefe" then
				local info = Monstros.chefe(b.area)
				local primeira = not p.chefesDerrotados[b.area]
				p.chefesDerrotados[b.area] = true
				r.moedas = Economia.dar(pl, "Moedas", info.recompensa.moedas * (primeira and 3 or 1))
				r.gemas = Economia.dar(pl, "Gemas", info.recompensa.gemas * (primeira and 3 or 1))
				r.xp = 120 * Ilhas.porId[b.area].nivel
				r.primeira = primeira
			elseif b.tipo == "PvP" then
				local outro = b[vencedor == "A" and "B" or "A"]
				local nivelMedio = 0
				for _, m in ipairs(outro.monstros) do nivelMedio += m.nivel end
				nivelMedio /= math.max(1, #outro.monstros)
				r.moedas = Economia.dar(pl, "Moedas", 150 * (1 + nivelMedio))
				r.gemas = Economia.dar(pl, "Gemas", 4)
				r.xp = 40 * nivelMedio
			elseif b.aoVencer then
				-- outros modos (Torre dos Desafios) calculam o próprio prêmio
				local ok, err = pcall(b.aoVencer, b, r)
				if not ok then warn("[Batalha] prêmio de " .. tostring(b.tipo) .. ": " .. tostring(err)) end
			end
			if r.xp then
				for _, m in ipairs(ladoV.monstros) do
					if m.uid then Equipe.darXP(pl, m.uid, math.floor(r.xp)) end
				end
			end
			Dados.sujo(pl)
		end
	end
	if b.aoTerminar then
		-- a Torre decide aqui se a corrida continua (b.continua = true) e põe o resumo em recompensas
		local ok, err = pcall(b.aoTerminar, b, vencedor, motivo, recompensas)
		if not ok then warn("[Batalha] fim de " .. tostring(b.tipo) .. ": " .. tostring(err)) end
	end
	enviar(b, "fim", { vencedor = vencedor, motivo = motivo, recompensas = recompensas, continua = b.continua })
	for _, chave in ipairs({ "A", "B" }) do
		local pl = b[chave].jogador
		if pl then
			doJogador[pl] = nil
			if not b.continua then
				task.delay(3, function()
					if pl.Parent and not doJogador[pl] then descongelar(pl) end
				end)
			end
		end
	end
end

local function dano(b, chaveAtk, tipoGolpe)
	local atk = b[chaveAtk]
	local chaveDef = chaveAtk == "A" and "B" or "A"
	local def = b[chaveDef]
	local ma, md = ativoDe(atk), ativoDe(def)
	if not ma or not md or ma.vida <= 0 or md.vida <= 0 then return end
	local vant = Monstros.vantagem(ma.elemento, md.elemento)
	local valor, crit = 0, false
	local golpe
	if tipoGolpe ~= "clique" and ma.golpes and #ma.golpes > 0 then
		if tipoGolpe == "especial" then
			golpe = ma.golpes[#ma.golpes]
		else
			golpe = ma.golpes[math.random(1, math.min(#ma.golpes, 2))]
		end
	end
	if tipoGolpe == "clique" then
		valor = ma.ataque * B.DANO_CLIQUE * vant
	else
		valor = (ma.ataque * ma.ataque / (ma.ataque + md.defesa)) * vant * (0.9 + math.random() * 0.2)
		if tipoGolpe == "especial" then
			valor *= B.DANO_ESPECIAL
		elseif math.random() < 0.1 then
			valor *= 1.6
			crit = true
		end
	end
	valor = math.max(1, math.floor(valor))
	md.vida = math.max(0, md.vida - valor)
	enviar(b, "golpe", {
		lado = chaveAtk, tipo = tipoGolpe, dano = valor, crit = crit, vantagem = vant,
		golpe = golpe and golpe.nome, animacao = golpe and golpe.animacao,
		vida = md.vida, vidaMax = md.vidaMax, elemento = ma.elemento,
		energiaA = b.A.energia, energiaB = b.B.energia,
	})
	if md.vida <= 0 then
		enviar(b, "desmaio", { lado = chaveDef, indice = def.ativo })
		local prox = proximoVivo(def)
		if prox then
			def.ativo = prox
			local novo = ativoDe(def)
			novo.timer = 1.2
			ma.timer = math.max(ma.timer, 1.2)
			task.delay(0.05, function()
				if not b.fim then enviar(b, "troca", { lado = chaveDef, indice = prox }) end
			end)
		else
			finalizar(b, chaveAtk, "nocaute")
		end
	end
end

local VEL_REF = Monstros.usandoReserva and 50 or 10
local function intervalo(m)
	return math.clamp(2.4 * math.sqrt(VEL_REF / m.vel), 0.9, 3)
end

local function clicar(b, chave)
	local l = b[chave]
	l.energia = math.min(100, l.energia + B.ENERGIA_POR_CLIQUE)
	dano(b, chave, "clique")
end

local function especial(b, chave)
	local l = b[chave]
	if l.energia < 100 then return end
	l.energia = 0
	dano(b, chave, "especial")
end

local function loop(b)
	local inicio = os.clock()
	local ultimoSync = 0
	task.wait(2.5) -- tempo da animação de entrada
	while not b.fim do
		local dt = task.wait(B.TICK)
		if b.fim then break end
		for _, chave in ipairs({ "A", "B" }) do
			if b.fim then break end
			local l = b[chave]
			local m = ativoDe(l)
			if l.jogador and not l.jogador.Parent then
				finalizar(b, chave == "A" and "B" or "A", "saiu")
				break
			end
			if m and m.vida > 0 then
				m.timer -= dt
				if m.timer <= 0 then
					m.timer = intervalo(m)
					dano(b, chave, "normal")
				end
				if l.ia and not b.fim then
					l.ia.acc += dt * l.ia.cps
					while l.ia.acc >= 1 and not b.fim do
						l.ia.acc -= 1
						clicar(b, chave)
					end
					if l.energia >= 100 and not b.fim then
						task.delay(0.4, function()
							if not b.fim then especial(b, chave) end
						end)
						l.energia = 99.9
					end
				end
			end
		end
		if os.clock() - ultimoSync > 0.25 and not b.fim then
			ultimoSync = os.clock()
			enviar(b, "energia", { A = b.A.energia, B = b.B.energia })
		end
		if os.clock() - inicio > B.DURACAO_MAX and not b.fim then
			-- tempo esgotado: vence quem tem mais vida em % total
			local function pct(l)
				local v, vm = 0, 0
				for _, m in ipairs(l.monstros) do v += m.vida; vm += m.vidaMax end
				return v / math.max(1, vm)
			end
			finalizar(b, pct(b.A) >= pct(b.B) and "A" or "B", "tempo")
		end
	end
end

function Batalha.ocupado(player)
	return doJogador[player] ~= nil or player:GetAttribute("EmBatalha")
end

function Batalha.comecar(tipo, ladoA, ladoB, origem, area, extra)
	local b = { id = HttpService:GenerateGUID(false), tipo = tipo, A = ladoA, B = ladoB, origem = origem, area = area }
	if extra then
		b.aoVencer, b.aoTerminar, b.info = extra.aoVencer, extra.aoTerminar, extra.info
	end
	for _, chave in ipairs({ "A", "B" }) do
		local pl = b[chave].jogador
		if pl then
			doJogador[pl] = b
			-- jogador fica atrás do próprio monstro
			local z = chave == "A" and 17 or -17
			local pos = (origem * CFrame.new(5, 3, z)).Position
			congelar(pl, CFrame.lookAt(pos, origem.Position + Vector3.new(0, 3, 0)))
		end
	end
	enviar(b, "inicio", { id = b.id, tipo = tipo, origem = origem, area = area, A = resumoLado(b.A), B = resumoLado(b.B), info = b.info })
	task.spawn(loop, b)
	return b
end

---------------------------------------------------------------------
-- INÍCIO DE CADA TIPO
---------------------------------------------------------------------
local function podeBatalhar(player)
	if Batalha.ocupado(player) then return false end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false end
	return true
end

Batalha.podeBatalhar = function(player) return podeBatalhar(player) end
Batalha.descongelar = descongelar

function Batalha.treinador(player, area, indice)
	if not podeBatalhar(player) then return end
	local d = Mapa.dados[area]
	local t = d and d.treinadores and d.treinadores[indice]
	local ilha = Ilhas.porId[area]
	if not t or not ilha then return end
	local cd = emCooldown(player, "T" .. area .. indice, B.COOLDOWN_TREINADOR)
	if cd then
		Economia.aviso(player, t.nome .. ": \"Let me rest! Come back in " .. cd .. "s.\"", "erro")
		return
	end
	local ladoA = ladoJogador(player)
	if not ladoA then return end
	marcarCooldown(player, "T" .. area .. indice)
	local lista = {}
	local qtd = math.min(3, 1 + math.floor(ilha.indice / 3) + (indice - 1))
	for _ = 1, qtd do
		local id = Monstros.sortearSpawn(area)
		local nivel = Monstros.nivelSelvagem(area) + (indice - 1) * 2
		table.insert(lista, monstroDeBatalha(id, nivel, Monstros.estagioPorNivel(nivel), false))
	end
	local ladoB = ladoIA(t.nome, lista, 2 + ilha.indice * 0.4)
	local origem = t.cf * CFrame.new(0, 0, -16) * CFrame.Angles(0, math.pi, 0)
	Batalha.comecar("Treinador", ladoA, ladoB, origem, area)
end

function Batalha.chefe(player, area)
	if not podeBatalhar(player) then return end
	local d = Mapa.dados[area]
	if not d or not d.arena then return end
	local cd = emCooldown(player, "C" .. area, B.COOLDOWN_CHEFE)
	if cd then
		Economia.aviso(player, "The boss is recovering. Come back in " .. cd .. "s.", "erro")
		return
	end
	local ladoA = ladoJogador(player)
	if not ladoA then return end
	marcarCooldown(player, "C" .. area)
	local info = Monstros.chefe(area)
	local s = info.stats
	local m = {
		id = info.id, nome = info.nome, elemento = info.elemento, raridade = "Lendario", estagio = 3, nivel = info.nivel, brilhante = false,
		vidaMax = s.vida, vida = s.vida, ataque = s.ataque, defesa = s.defesa, vel = math.max(1, s.velocidade), timer = 2,
		chefe = true, area = area,
		golpes = { { nome = "Boss Strike", animacao = "pulo_esmagador" }, { nome = "Roar", animacao = "grito" }, { nome = "Fury", animacao = "giro" } },
	}
	if not Monstros.usandoReserva then
		m.vida = math.floor(m.vida * B.MULT_VIDA_CHEFE)
		m.vidaMax = m.vida
		m.ataque *= B.MULT_ATAQUE_CHEFE
	end
	local ilha = Ilhas.porId[area]
	local ladoB = ladoIA(info.nome, { m }, 3 + ilha.indice * 0.6)
	-- arena: lado B (chefe) no fundo da arena, jogador na frente
	local origem = d.arena * CFrame.Angles(0, math.pi, 0)
	Batalha.comecar("Chefe", ladoA, ladoB, origem, area)
end

function Batalha.pvp(a, b)
	if not podeBatalhar(a) or not podeBatalhar(b) then return end
	local la, lb = ladoJogador(a), ladoJogador(b)
	if not la or not lb then return end
	local ca = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
	local cb = b.Character and b.Character:FindFirstChild("HumanoidRootPart")
	if not ca or not cb then return end
	local meio = (ca.Position + cb.Position) / 2
	local y = Mapa.chao(meio.X, meio.Z, meio.Y + 10) or (meio.Y - 3)
	local base = Vector3.new(meio.X, y, meio.Z)
	local dir = (cb.Position - ca.Position) * Vector3.new(1, 0, 1)
	if dir.Magnitude < 0.1 then dir = Vector3.new(0, 0, -1) end
	-- A fica em +Z da origem, então a origem olha de A para B
	local origem = CFrame.lookAt(base, base + dir.Unit)
	Batalha.comecar("PvP", la, lb, origem, nil)
end

---------------------------------------------------------------------
function Batalha.iniciar()
	Interacoes.registrar("Treinador", function(player, prompt)
		Batalha.treinador(player, prompt:GetAttribute("Ilha"), prompt:GetAttribute("Indice"))
	end)
	Interacoes.registrar("Chefe", function(player, prompt)
		Batalha.chefe(player, prompt:GetAttribute("Ilha"))
	end)
	Interacoes.registrar("PvP", function(player, prompt)
		local alvo = Players:GetPlayerByUserId(prompt:GetAttribute("Alvo") or 0)
		if not alvo or alvo == player then return end
		if Batalha.ocupado(alvo) or Batalha.ocupado(player) then
			Economia.aviso(player, "That player is busy right now.", "erro")
			return
		end
		local cd = emCooldown(player, "PvP", 10)
		if cd then
			Economia.aviso(player, "Wait " .. cd .. "s to challenge again.", "erro")
			return
		end
		marcarCooldown(player, "PvP")
		convites[alvo] = { de = player, ate = os.clock() + B.CONVITE_PVP_TEMPO }
		Net.get("PvPConvite"):FireClient(alvo, player)
		Economia.aviso(player, "Challenge sent to " .. alvo.DisplayName .. "!", "info")
	end)

	Net.get("PvPResposta").OnServerEvent:Connect(function(player, aceitou)
		local c = convites[player]
		convites[player] = nil
		if not c or os.clock() > c.ate or not c.de.Parent then return end
		if aceitou == true then
			Batalha.pvp(c.de, player)
		else
			Economia.aviso(c.de, player.DisplayName .. " declined the challenge.", "info")
		end
	end)

	Net.get("BatalhaClique").OnServerEvent:Connect(function(player)
		local b = doJogador[player]
		if not b or b.fim then return end
		local chave = b.A.jogador == player and "A" or "B"
		local l = b[chave]
		local agora = os.clock()
		if agora - l.janela.t >= 1 then l.janela.t = agora; l.janela.n = 0 end
		l.janela.n += 1
		if l.janela.n > B.CLIQUES_SEG_MAX then return end
		local m = ativoDe(l)
		if m and m.vida > 0 then clicar(b, chave) end
	end)

	Net.get("BatalhaEspecial").OnServerEvent:Connect(function(player)
		local b = doJogador[player]
		if not b or b.fim then return end
		especial(b, b.A.jogador == player and "A" or "B")
	end)

	Net.get("BatalhaFugir").OnServerEvent:Connect(function(player)
		local b = doJogador[player]
		if not b or b.fim then return end
		local chave = b.A.jogador == player and "A" or "B"
		finalizar(b, chave == "A" and "B" or "A", "fugiu")
	end)

	-- prompt de "Desafiar" em cada jogador
	local function prepararPersonagem(player, char)
		local hrp = char:WaitForChild("HumanoidRootPart", 10)
		if not hrp then return end
		local pp = Instance.new("ProximityPrompt")
		pp.Name = "DesafioPvP"
		pp.ActionText = "Challenge to a battle"
		pp.ObjectText = player.DisplayName
		pp.KeyboardKeyCode = Enum.KeyCode.G
		pp.HoldDuration = 0.4
		pp.MaxActivationDistance = 12
		pp.RequiresLineOfSight = false
		pp:SetAttribute("Acao", "PvP")
		pp:SetAttribute("Alvo", player.UserId)
		pp.Parent = hrp
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Died:Connect(function()
				local b = doJogador[player]
				if b and not b.fim then
					finalizar(b, b.A.jogador == player and "B" or "A", "saiu")
				end
			end)
		end
	end
	local function entrou(player)
		player.CharacterAdded:Connect(function(char) prepararPersonagem(player, char) end)
		if player.Character then task.spawn(prepararPersonagem, player, player.Character) end
	end
	Players.PlayerAdded:Connect(entrou)
	for _, pl in ipairs(Players:GetPlayers()) do entrou(pl) end
	Players.PlayerRemoving:Connect(function(pl)
		convites[pl] = nil
		local b = doJogador[pl]
		if b and not b.fim then
			finalizar(b, b.A.jogador == pl and "B" or "A", "saiu")
		end
	end)
end

return Batalha
