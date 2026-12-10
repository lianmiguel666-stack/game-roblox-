-- Inimigos.lua: bonecos de treino, monstros da Floresta Oca (Hollow Woods) e os 3 chefes.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Modelos = require(Shared.Modelos)
local Dados = require(script.Parent.Dados)
local Combate = require(script.Parent.Combate)
local Jogadores = require(script.Parent.Jogadores)

local Inimigos = {}
local pasta
local mobs = {} -- [model] = { def, hum, root, casa, raioCasa, proxAtaque, chefe = bool, contrib = {} }

local AMARELO = Color3.fromRGB(255, 220, 80)

local function vivo(m)
	local i = mobs[m]
	return i and i.hum.Health > 0 and m.Parent ~= nil
end

local function jogadorMaisPerto(pos, raio, centro, raioCentro)
	local melhor, md = nil, raio
	for _, pl in ipairs(Players:GetPlayers()) do
		local ch = pl.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart")
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if r and h and h.Health > 0 then
			local d = (r.Position - pos).Magnitude
			local dentro = not centro or Vector3.new(r.Position.X - centro.X, 0, r.Position.Z - centro.Z).Magnitude <= raioCentro
			if d < md and dentro then melhor, md = pl, d end
		end
	end
	return melhor, md
end

local function jogadoresEm(pos, raio)
	local lista = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		local ch = pl.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart")
		if r and Vector3.new(r.Position.X - pos.X, 0, r.Position.Z - pos.Z).Magnitude <= raio and math.abs(r.Position.Y - pos.Y) < 14 then
			table.insert(lista, pl)
		end
	end
	return lista
end

---------------------------------------------------------------------------
-- BONECOS
---------------------------------------------------------------------------
local avisoForte = {}
local function criarBonecos()
	local c = Config.BONECOS_CENTRO
	local i = 0
	for linha = 0, 1 do
		for col = 0, 3 do
			i += 1
			local forte = linha == 1 and col >= 2
			local cf = CFrame.new(c + Vector3.new(col * 11 - 16.5, 0, linha * 13 - 6.5)) * CFrame.Angles(0, math.rad(180), 0)
			local m = Modelos.boneco(cf, forte)
			m.Parent = pasta
			Combate.alvos[m] = {
				tipo = "boneco",
				aoDano = function(player, dano)
					if not player then return end
					local p = Dados.get(player)
					if not p then return end
					if forte and Formulas.poder(p.stats) < 1000 then
						if (avisoForte[player] or 0) < os.clock() then
							avisoForte[player] = os.clock() + 4
							Dados.aviso(player, "Iron Dummies give 3x coins but need 1,000 Power!", AMARELO)
						end
						return
					end
					Jogadores.darMoedas(player, math.max(1, dano * Config.MOEDAS_POR_DANO_BONECO * (forte and 3 or 1)))
				end,
			}
		end
	end
end

---------------------------------------------------------------------------
-- MONSTROS
---------------------------------------------------------------------------
local criarMob -- declarada abaixo

local function recompensaMob(info, atacante)
	if not atacante then return end
	local def = info.def
	local n = Jogadores.darMoedas(atacante, def.moedas)
	if def.gemas then Jogadores.darGemas(atacante, def.gemas) end
	local chance = def.id == "Knight" and 0.06 or (def.id == "Brute" and 0.015 or 0.004)
	if math.random() < chance then
		Jogadores.darFragmentos(atacante, 1)
		Dados.aviso(atacante, "A Spirit Shard dropped! 🔮", Color3.fromRGB(200, 140, 255))
	end
	Combate.fx("Moedas", { pos = info.root.Position, qtd = math.clamp(math.floor(n / 25), 3, 12), quem = atacante })
end

local function pontoNaFloresta()
	local f = Config.FLORESTA
	local a = math.random() * math.pi * 2
	local d = math.sqrt(math.random()) * (f.raio - 8)
	return f.centro + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
end

function criarMob(def, pos, semRespawn)
	local m = Modelos.inimigo(def.nome, def.cor, def.tamanho)
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum.MaxHealth = def.vida
	hum.Health = def.vida
	hum.WalkSpeed = def.vel
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	m:PivotTo(CFrame.new(pos + Vector3.new(0, 2 * def.tamanho + def.tamanho + 1, 0)) * CFrame.Angles(0, math.random() * 6.28, 0))
	m.Parent = pasta
	local root = m.PrimaryPart
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	local info = { def = def, hum = hum, root = root, casa = pos, raioCasa = 40, proxAtaque = 0, proxAndar = 0 }
	mobs[m] = info
	local morto = false
	local function morrer(atacante)
		if morto then return end
		morto = true
		Combate.alvos[m] = nil
		Combate.fx("Morte", { pos = root.Position, cor = def.cor })
		recompensaMob(info, atacante)
		task.delay(0.6, function()
			mobs[m] = nil
			m:Destroy()
		end)
		if not semRespawn then
			task.delay(Config.MOB_RESPAWN, function()
				criarMob(def, pontoNaFloresta())
			end)
		end
	end
	Combate.alvos[m] = { tipo = "mob", aoMorrer = morrer }
	hum.Died:Connect(function()
		task.delay(0.1, morrer, nil) -- espera o Combate dar a recompensa a quem matou
	end)
	return m
end

local function iaMob(m, info, now)
	local hum, root, def = info.hum, info.root, info.def
	if Combate.ehAtordoado(m) then
		hum:MoveTo(root.Position)
		return
	end
	hum.WalkSpeed = ((m:GetAttribute("LentoAte") or 0) > now) and def.vel * 0.5 or def.vel
	local f = Config.FLORESTA
	if info.ajudanteDe then f = { centro = info.ajudanteDe, raio = Config.CHEFE_RAIO_ARENA } end
	local alvo, d = jogadorMaisPerto(root.Position, 45, f.centro, f.raio + 15)
	if alvo then
		local r = alvo.Character.HumanoidRootPart
		local alc = 4 + 2 * def.tamanho
		if d > alc then
			hum:MoveTo(r.Position)
		else
			hum:MoveTo(root.Position)
			if os.clock() >= info.proxAtaque then
				info.proxAtaque = os.clock() + 1.4
				Combate.fx("GolpeInimigo", { model = m })
				task.delay(0.25, function()
					if vivo(m) and not Combate.ehAtordoado(m) and alvo.Character and alvo.Character:FindFirstChild("HumanoidRootPart")
						and (alvo.Character.HumanoidRootPart.Position - root.Position).Magnitude <= alc + 2 then
						Combate.danoEmJogador(alvo, def.dano, root.Position, { empurrao = 18 })
					end
				end)
			end
		end
	elseif os.clock() >= info.proxAndar then
		info.proxAndar = os.clock() + math.random(3, 7)
		local dist = Vector3.new(root.Position.X - f.centro.X, 0, root.Position.Z - f.centro.Z).Magnitude
		if dist > f.raio then
			hum:MoveTo(f.centro)
		else
			hum:MoveTo(root.Position + Vector3.new(math.random(-14, 14), 0, math.random(-14, 14)))
		end
	end
end

---------------------------------------------------------------------------
-- CHEFES
---------------------------------------------------------------------------
local criarChefe

local function recompensaChefe(def, info)
	local total = 0
	for _, v in pairs(info.contrib) do
		total += v
	end
	for pl, v in pairs(info.contrib) do
		if pl.Parent and v >= math.min(total * 0.03, def.vida * 0.03) then
			local p = Dados.get(pl)
			if p then
				p.chefes += 1
				local n = Jogadores.darMoedas(pl, def.moedas)
				Jogadores.darGemas(pl, def.gemas)
				local txt = def.nome .. " defeated! +" .. Formulas.curto(n) .. " 🪙 +" .. def.gemas .. " 💎"
				if math.random() < def.chanceFragmento then
					Jogadores.darFragmentos(pl, 1)
					txt ..= " +1 🔮"
				end
				if def.chanceSorte and math.random() < def.chanceSorte then
					Jogadores.darFragmentos(pl, 1, true)
					txt ..= " +1 🌟"
				end
				Dados.aviso(pl, txt, AMARELO)
			end
		end
	end
end

local function ataqueChefe(m, info)
	local def, root = info.def, info.root
	local arena = def.arena
	local alvo = jogadorMaisPerto(root.Position, 200, arena, Config.CHEFE_RAIO_ARENA + 6)
	if not alvo then return end
	local alvoPos = alvo.Character.HumanoidRootPart.Position
	local hp = info.hum.Health / info.hum.MaxHealth
	local escolha = math.random(1, 3)
	if hp < 0.5 and os.clock() > (info.proxInvocar or 0) then
		escolha = 4
	end
	if escolha == 1 then
		-- Pancada no chão onde o jogador está
		local p = Vector3.new(alvoPos.X, arena.Y, alvoPos.Z)
		Combate.fx("Aviso", { pos = p, raio = 11, duracao = 1.1, cor = Color3.fromRGB(255, 50, 50), perigo = true })
		Combate.fx("GolpeInimigo", { model = m, forte = true })
		task.delay(1.1, function()
			if not vivo(m) or Combate.ehAtordoado(m) then return end
			Combate.fx("Area", { pos = p, raio = 11, cor = def.cor, ticks = 1, inimigo = true })
			for _, pl in ipairs(jogadoresEm(p, 11)) do
				Combate.danoEmJogador(pl, def.dano, p, { empurrao = 55 })
			end
		end)
	elseif escolha == 2 then
		-- Onda em volta do chefe
		local p = Vector3.new(root.Position.X, arena.Y, root.Position.Z)
		Combate.fx("Aviso", { pos = p, raio = 22, duracao = 1.5, cor = Color3.fromRGB(255, 50, 50), perigo = true })
		task.delay(1.5, function()
			if not vivo(m) or Combate.ehAtordoado(m) then return end
			Combate.fx("Area", { pos = p, raio = 22, cor = def.corOlho, ticks = 1, inimigo = true })
			for _, pl in ipairs(jogadoresEm(p, 22)) do
				Combate.danoEmJogador(pl, def.dano * 0.8, p, { empurrao = 70 })
			end
		end)
	elseif escolha == 3 then
		-- Investida
		Combate.fx("GolpeInimigo", { model = m, forte = true })
		task.delay(0.6, function()
			if not vivo(m) or Combate.ehAtordoado(m) then return end
			info.investindo = os.clock() + 1
			info.hum.WalkSpeed = def.vel * 3.5
			info.hum:MoveTo(alvoPos)
			task.delay(0.9, function()
				if not vivo(m) then return end
				info.hum.WalkSpeed = def.vel
				for _, pl in ipairs(jogadoresEm(root.Position, 9 + def.tamanho)) do
					Combate.danoEmJogador(pl, def.dano * 0.7, root.Position, { empurrao = 60, efeito = "atordoar" })
				end
			end)
		end)
	else
		-- chama ajudantes
		info.proxInvocar = os.clock() + 25
		Combate.fx("Area", { pos = root.Position, raio = 14, cor = def.corOlho, ticks = 1, inimigo = true })
		local wisp = Config.MOBS[1]
		for k = 1, 3 do
			local a = k / 3 * math.pi * 2
			local mob = criarMob(wisp, root.Position + Vector3.new(math.cos(a) * 8, 0, math.sin(a) * 8), true)
			local mi = mobs[mob]
			mi.ajudanteDe = arena
		end
	end
end

local function iaChefe(m, info, now)
	local def, hum, root = info.def, info.hum, info.root
	if Combate.ehAtordoado(m) then
		hum:MoveTo(root.Position)
		return
	end
	if info.investindo and os.clock() < info.investindo then return end
	hum.WalkSpeed = ((m:GetAttribute("LentoAte") or 0) > now) and def.vel * 0.5 or def.vel
	local arena = def.arena
	local alvo, d = jogadorMaisPerto(root.Position, 200, arena, Config.CHEFE_RAIO_ARENA + 6)
	if not alvo then
		-- ninguém na arena: volta para o meio e se cura
		hum:MoveTo(arena)
		hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * 0.05)
		info.contrib = {}
		return
	end
	local r = alvo.Character.HumanoidRootPart
	if d > 6 + def.tamanho * 2 then
		hum:MoveTo(r.Position)
	else
		hum:MoveTo(root.Position)
	end
	if os.clock() >= info.proxAtaque then
		info.proxAtaque = os.clock() + 3.2
		ataqueChefe(m, info)
	end
end

function criarChefe(def)
	local m = Modelos.inimigo(def.nome, def.cor, def.tamanho, def.estilo, def.corOlho)
	m:SetAttribute("Chefe", true)
	m:SetAttribute("PoderRecomendado", def.poderRecomendado)
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum.MaxHealth = def.vida
	hum.Health = def.vida
	hum.WalkSpeed = def.vel
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	m:PivotTo(CFrame.new(def.arena + Vector3.new(0, 3 * def.tamanho + 1, 0)))
	m.Parent = pasta
	local root = m.PrimaryPart
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	local info = { def = def, hum = hum, root = root, proxAtaque = os.clock() + 3, chefe = true, contrib = {} }
	mobs[m] = info
	local morto = false
	local function morrer()
		if morto then return end
		morto = true
		Combate.alvos[m] = nil
		Combate.fx("Morte", { pos = root.Position, cor = def.corOlho, grande = true })
		recompensaChefe(def, info)
		task.delay(1, function()
			mobs[m] = nil
			m:Destroy()
		end)
		task.delay(def.respawn, function()
			criarChefe(def)
		end)
		local placa = Workspace:FindFirstChild("Mapa") and Workspace.Mapa:FindFirstChild("Placa_" .. def.id, true)
		if placa then placa:SetAttribute("VoltaEm", os.time() + def.respawn) end
	end
	Combate.alvos[m] = {
		tipo = "chefe",
		aoDano = function(player, dano)
			if player then info.contrib[player] = (info.contrib[player] or 0) + dano end
		end,
		aoMorrer = morrer,
	}
	hum.Died:Connect(function()
		task.delay(0.1, morrer)
	end)
end

function Inimigos.iniciar()
	pasta = Instance.new("Folder")
	pasta.Name = "Inimigos"
	pasta.Parent = Workspace

	criarBonecos()
	for _, def in ipairs(Config.MOBS) do
		for _ = 1, def.qtd do
			criarMob(def, pontoNaFloresta())
		end
	end
	for _, def in ipairs(Config.CHEFES) do
		criarChefe(def)
	end

	task.spawn(function()
		while true do
			local now = Workspace:GetServerTimeNow()
			for m, info in pairs(mobs) do
				if vivo(m) then
					local ok, err = pcall(info.chefe and iaChefe or iaMob, m, info, now)
					if not ok then warn("[Inimigos]", err) end
				end
			end
			task.wait(0.25)
		end
	end)
end

return Inimigos
