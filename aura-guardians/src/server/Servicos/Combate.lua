-- Combate.lua: guardião (chamar/guardar), socos, rajada, poderes, dano, efeitos (queimar/lento/atordoar),
-- PvP só dentro do ringue. Tudo é conferido aqui no servidor.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Guardioes = require(Shared.Guardioes)
local Modelos = require(Shared.Modelos)
local Net = require(Shared.Net)
local Dados = require(script.Parent.Dados)

local Combate = {}
Combate.alvos = {} -- [model] = { tipo = "mob"|"chefe"|"boneco", aoDano = fn(player, dano), aoMorrer = fn(player) }
Combate.aoAbaterJogador = nil -- fn(atacante, vitima)

Combate.estado = {}
local estado = Combate.estado -- [player] = { cd = {}, combo, ultimoSoco, energia, historico = {}, rajadaAte }
local OFFSET_GUARDIAO = CFrame.new(2.4, 1.3, 2.6)

local function agora()
	return os.clock()
end

local function fx(tipo, dados)
	Net.get("Fx"):FireAllClients(tipo, dados)
end
Combate.fx = fx

local function est(player)
	local e = estado[player]
	if not e then
		e = { cd = {}, combo = 0, ultimoSoco = 0, energia = 0, historico = {}, rajadaAte = 0 }
		estado[player] = e
	end
	return e
end

local function rootDe(model)
	return model and (model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart)
end

local function humDe(model)
	return model and model:FindFirstChildOfClass("Humanoid")
end

local function plano(v)
	local p = Vector3.new(v.X, 0, v.Z)
	if p.Magnitude < 0.01 then return Vector3.new(0, 0, -1) end
	return p.Unit
end

function Combate.emPvP(model)
	local r = rootDe(model)
	if not r then return false end
	local c = Config.PVP.centro
	local d = Vector3.new(r.Position.X - c.X, 0, r.Position.Z - c.Z).Magnitude
	return d <= Config.PVP.raio and r.Position.Y < c.Y + Config.PVP.altura + 20
end

-- alvos vivos perto de um ponto (inimigos e, no ringue, outros jogadores)
function Combate.alvosEm(pos, raio, atacante)
	local lista = {}
	for model, info in pairs(Combate.alvos) do
		local r, h = rootDe(model), humDe(model)
		if r and h and h.Health > 0 and model.Parent then
			local alc = raio + math.max(r.Size.X, r.Size.Z) * 0.5
			if (r.Position - pos).Magnitude <= alc then
				table.insert(lista, { model = model, root = r, hum = h, info = info })
			end
		end
	end
	local charAt = atacante and atacante.Character
	if charAt and Combate.emPvP(charAt) then
		for _, pl in ipairs(Players:GetPlayers()) do
			local ch = pl.Character
			if pl ~= atacante and ch and Combate.emPvP(ch) then
				local r, h = rootDe(ch), humDe(ch)
				if r and h and h.Health > 0 and (r.Position - pos).Magnitude <= raio + 1.5 then
					table.insert(lista, { model = ch, root = r, hum = h, jogador = pl })
				end
			end
		end
	end
	return lista
end

---------------------------------------------------------------------------
-- EFEITOS (atributos no modelo; o laço de baixo aplica nos jogadores, a IA lê nos inimigos)
---------------------------------------------------------------------------
local function atordoar(model, seg)
	local t = Workspace:GetServerTimeNow() + seg
	if (model:GetAttribute("AtordoadoAte") or 0) < t then model:SetAttribute("AtordoadoAte", t) end
end
Combate.atordoar = atordoar

local function ehAtordoado(model)
	return (model:GetAttribute("AtordoadoAte") or 0) > Workspace:GetServerTimeNow()
end
Combate.ehAtordoado = ehAtordoado

local function empurrar(alvo, origem, forca)
	local r = alvo.root
	local dir = plano(r.Position - origem)
	local vel = dir * forca + Vector3.new(0, math.min(forca * 0.4, 35), 0)
	if alvo.jogador then
		Net.get("Empurrao"):FireClient(alvo.jogador, vel)
	elseif not r.Anchored then
		local massaMult = (alvo.info and alvo.info.tipo == "chefe") and 0.25 or 1
		r.AssemblyLinearVelocity = vel * massaMult
	end
end

local danificar -- declarada abaixo

local function aplicarEfeito(atacante, alvo, efeito, dano, origem)
	if efeito == "atordoar" then
		atordoar(alvo.model, alvo.info and alvo.info.tipo == "chefe" and 0.4 or 1.1)
	elseif efeito == "lento" then
		alvo.model:SetAttribute("LentoAte", Workspace:GetServerTimeNow() + 3)
	elseif efeito == "queimar" then
		task.spawn(function()
			for _ = 1, 3 do
				task.wait(0.6)
				if alvo.hum.Health <= 0 or not alvo.model.Parent then return end
				danificar(atacante, alvo, dano * 0.15, { semEnergia = true, cor = Color3.fromRGB(255, 140, 40), origem = origem })
			end
		end)
	end
end

-- dano de um jogador (ou nil) num alvo
function danificar(atacante, alvo, dano, op)
	op = op or {}
	local model, hum = alvo.model, alvo.hum
	if hum.Health <= 0 then return end
	local now = Workspace:GetServerTimeNow()
	if (model:GetAttribute("EscudoAte") or 0) > now then
		dano *= 1 - (model:GetAttribute("EscudoRed") or 0)
	end
	dano = math.max(1, math.floor(dano))
	local vivo = hum.Health > 0
	if alvo.info and alvo.info.tipo == "boneco" then
		hum.Health = hum.MaxHealth
	else
		hum:TakeDamage(dano)
	end
	if alvo.jogador and atacante then
		hum:SetAttribute("UltimoAtacante", atacante.UserId)
	end
	fx("Acerto", { pos = alvo.root.Position, valor = dano, quem = atacante, cor = op.cor })
	if op.empurrao and op.empurrao > 0 then
		empurrar(alvo, op.origem or alvo.root.Position, op.empurrao)
	end
	if op.efeito then
		aplicarEfeito(atacante, alvo, op.efeito, dano, op.origem)
	end
	if atacante and not op.semEnergia then
		local e = est(atacante)
		local p = Dados.get(atacante)
		local ganho = Config.ENERGIA_POR_ACERTO * (op.energiaMult or 1) * (p and Formulas.energiaMult(p.stats) or 1)
		e.energia = math.min(100, e.energia + ganho)
		atacante:SetAttribute("Energia", math.floor(e.energia))
	end
	if alvo.info and alvo.info.aoDano then
		alvo.info.aoDano(atacante, dano)
	end
	if vivo and hum.Health <= 0 then
		if alvo.info and alvo.info.aoMorrer then
			alvo.info.aoMorrer(atacante)
		elseif alvo.jogador and atacante and Combate.aoAbaterJogador then
			Combate.aoAbaterJogador(atacante, alvo.jogador)
		end
	end
end
Combate.danificar = danificar

-- dano de inimigo em jogador
function Combate.danoEmJogador(player, dano, origem, op)
	local ch = player.Character
	local r, h = rootDe(ch), humDe(ch)
	if not (r and h) or h.Health <= 0 then return end
	op = op or {}
	danificar(nil, { model = ch, root = r, hum = h, jogador = player }, dano, { origem = origem, empurrao = op.empurrao, efeito = op.efeito, cor = Color3.fromRGB(255, 60, 60) })
end

---------------------------------------------------------------------------
-- GUARDIÃO
---------------------------------------------------------------------------
local function guardiaoDe(player)
	local p = Dados.get(player)
	if not p or not p.guardiao then return nil end
	return Guardioes.get(p.guardiao.id), p.guardiao.radiante, p
end

function Combate.guardar(player)
	local ch = player.Character
	local m = ch and ch:FindFirstChild("Guardiao")
	if m then m:Destroy() end
	player:SetAttribute("Invocado", false)
end

function Combate.invocar(player)
	local def, radiante = guardiaoDe(player)
	local ch = player.Character
	local hrp = rootDe(ch)
	if not def or not hrp then return false end
	Combate.guardar(player)
	local m = Modelos.guardiao(def, radiante)
	m:PivotTo(hrp.CFrame * OFFSET_GUARDIAO)
	local ancora = Instance.new("Weld")
	ancora.Name = "Ancora"
	ancora.Part0 = hrp
	ancora.Part1 = m.PrimaryPart
	ancora.C0 = OFFSET_GUARDIAO
	ancora.Parent = m.PrimaryPart
	m.Parent = ch
	player:SetAttribute("Invocado", true)
	fx("Invocar", { char = ch, cor = radiante and Color3.fromRGB(255, 215, 70) or def.corAura })
	return true
end

local function garantirInvocado(player)
	if player:GetAttribute("Invocado") and player.Character and player.Character:FindFirstChild("Guardiao") then
		return true
	end
	return Combate.invocar(player)
end

---------------------------------------------------------------------------
-- PODERES
---------------------------------------------------------------------------
local function emFrente(hrpCF, dir, alcance, largura, atacante)
	local lista = {}
	local centro = hrpCF.Position + dir * (alcance / 2)
	for _, a in ipairs(Combate.alvosEm(centro, alcance / 2 + largura, atacante)) do
		local rel = a.root.Position - hrpCF.Position
		local frente = rel:Dot(dir)
		local lado = (rel - dir * frente)
		lado = Vector3.new(lado.X, 0, lado.Z).Magnitude
		if frente > -1.5 and frente <= alcance + 1.5 and lado <= largura + a.root.Size.X * 0.5 and math.abs(rel.Y) < 10 then
			table.insert(lista, a)
		end
	end
	return lista
end

-- distância de um ponto até um segmento
local function distSegmento(p, a, b)
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / math.max(ab:Dot(ab), 0.001), 0, 1)
	return (a + ab * t - p).Magnitude
end

local function destinoLivre(origem, dir, dist, char)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, Workspace:FindFirstChild("Inimigos") }
	local res = Workspace:Raycast(origem, dir * dist, params)
	if res then
		return origem + dir * math.max(0, res.Distance - 3)
	end
	return origem + dir * dist
end

local EXECUTAR = {}

function EXECUTAR.projetil(ctx, h)
	local qtd = h.qtd or 1
	for i = 1, qtd do
		local ang = 0
		if qtd > 1 then ang = math.rad(-h.espalhar / 2 + (i - 1) * h.espalhar / (qtd - 1)) end
		local dir = (CFrame.Angles(0, ang, 0) * CFrame.new(Vector3.zero, ctx.dir)).LookVector
		local origem = ctx.hrp.Position + Vector3.new(0, 1.5, 0) + dir * 2
		fx("Projetil", { origem = origem, dir = dir, vel = h.vel, alcance = h.alcance, raio = h.raio, cor = ctx.cor, estilo = ctx.def.estilo })
		task.spawn(function()
			local t0 = agora()
			local atingidos = {}
			while true do
				local dt = agora() - t0
				local dist = math.min(dt * h.vel, h.alcance)
				local pos = origem + dir * dist
				for _, a in ipairs(Combate.alvosEm(pos, h.raio + 1.5, ctx.player)) do
					if not atingidos[a.model] then
						atingidos[a.model] = true
						danificar(ctx.player, a, h.dano * ctx.mult, { efeito = h.efeito, origem = pos, empurrao = 15 })
						return
					end
				end
				if dist >= h.alcance then return end
				task.wait()
			end
		end)
	end
	return true
end

function EXECUTAR.area(ctx, h)
	local centro = ctx.hrp.Position + ctx.dir * (h.frente or 0)
	local ticks = h.ticks or 1
	fx("Area", { pos = centro, raio = h.raio, cor = ctx.cor, ticks = ticks, estilo = ctx.def.estilo })
	task.spawn(function()
		for t = 1, ticks do
			for _, a in ipairs(Combate.alvosEm(centro, h.raio, ctx.player)) do
				danificar(ctx.player, a, h.dano * ctx.mult, { efeito = h.efeito, origem = centro, empurrao = (t == ticks) and h.empurrao or nil })
			end
			if t < ticks then task.wait(0.35) end
		end
	end)
	return true
end

function EXECUTAR.investida(ctx, h)
	local de = ctx.hrp.Position
	local para = destinoLivre(de, ctx.dir, h.dist, ctx.char)
	ctx.hrp.CFrame = CFrame.lookAt(para, para + ctx.dir)
	fx("Investida", { de = de, para = para, cor = ctx.cor })
	for _, a in ipairs(Combate.alvosEm((de + para) / 2, (para - de).Magnitude / 2 + h.raio, ctx.player)) do
		if distSegmento(a.root.Position, de, para) <= h.raio + 2 then
			danificar(ctx.player, a, h.dano * ctx.mult, { efeito = h.efeito, origem = de, empurrao = 25 })
		end
	end
	return true
end

function EXECUTAR.feixe(ctx, h)
	local origem = ctx.hrp.Position + Vector3.new(0, 1.5, 0)
	local fim = origem + ctx.dir * h.alcance
	local ticks = h.ticks or 1
	fx("Feixe", { origem = origem, dir = ctx.dir, alcance = h.alcance, largura = h.largura, cor = ctx.cor, ticks = ticks })
	task.spawn(function()
		for t = 1, ticks do
			for _, a in ipairs(Combate.alvosEm((origem + fim) / 2, h.alcance / 2 + h.largura, ctx.player)) do
				if distSegmento(a.root.Position, origem, fim) <= h.largura / 2 + 2 then
					danificar(ctx.player, a, h.dano * ctx.mult, { efeito = h.efeito, origem = origem, empurrao = h.empurrao })
				end
			end
			if t < ticks then task.wait(0.3) end
		end
	end)
	return true
end

function EXECUTAR.teleporte(ctx, h)
	local melhor, md = nil, math.huge
	for _, a in ipairs(Combate.alvosEm(ctx.hrp.Position, h.alcance, ctx.player)) do
		local d = (a.root.Position - ctx.hrp.Position).Magnitude
		if d < md then melhor, md = a, d end
	end
	if not melhor then
		Dados.aviso(ctx.player, "No enemy close enough!", Color3.fromRGB(255, 120, 120))
		return false
	end
	local de = ctx.hrp.Position
	local tcf = melhor.root.CFrame
	local para = tcf.Position + plano(tcf.LookVector) * -(melhor.root.Size.Z * 0.5 + 3.5)
	para = Vector3.new(para.X, math.max(para.Y, de.Y), para.Z)
	ctx.hrp.CFrame = CFrame.lookAt(para, Vector3.new(tcf.Position.X, para.Y, tcf.Position.Z))
	fx("Teleporte", { de = de, para = para, cor = ctx.cor })
	danificar(ctx.player, melhor, h.dano * ctx.mult, { efeito = "atordoar", origem = para, empurrao = 10 })
	return true
end

function EXECUTAR.escudo(ctx, h)
	ctx.char:SetAttribute("EscudoAte", Workspace:GetServerTimeNow() + h.duracao)
	ctx.char:SetAttribute("EscudoRed", h.reducao)
	fx("Escudo", { char = ctx.char, duracao = h.duracao, cor = ctx.cor })
	return true
end

function EXECUTAR.cura(ctx, h)
	local pos = ctx.hrp.Position
	fx("Cura", { pos = pos, raio = h.raio, cor = ctx.cor })
	for _, pl in ipairs(Players:GetPlayers()) do
		local ch = pl.Character
		local r, hm = rootDe(ch), humDe(ch)
		if r and hm and hm.Health > 0 and (r.Position - pos).Magnitude <= h.raio then
			hm.Health = math.min(hm.MaxHealth, hm.Health + hm.MaxHealth * h.cura)
			if h.escudo then
				ch:SetAttribute("EscudoAte", Workspace:GetServerTimeNow() + (h.duracao or 4))
				ch:SetAttribute("EscudoRed", h.escudo)
				fx("Escudo", { char = ch, duracao = h.duracao or 4, cor = ctx.cor })
			end
		end
	end
	return true
end

function EXECUTAR.voltar(ctx, _h)
	local e = est(ctx.player)
	local alvoT = agora() - 3
	local amostra
	for _, a in ipairs(e.historico) do
		if a.t <= alvoT then amostra = a end
	end
	amostra = amostra or e.historico[1]
	if not amostra then return false end
	local de = ctx.hrp.Position
	ctx.hrp.CFrame = amostra.cf
	ctx.hum.Health = math.max(ctx.hum.Health, math.min(ctx.hum.MaxHealth, amostra.vida))
	fx("Voltar", { de = de, para = amostra.cf.Position, cor = ctx.cor, char = ctx.char })
	return true
end

function EXECUTAR.parar(ctx, h)
	local pos = ctx.hrp.Position
	local ate = Workspace:GetServerTimeNow() + h.duracao
	fx("Parar", { pos = pos, raio = h.raio, duracao = h.duracao, char = ctx.char, cor = ctx.cor })
	for _, a in ipairs(Combate.alvosEm(pos, h.raio, ctx.player)) do
		atordoar(a.model, h.duracao)
		a.model:SetAttribute("TempoParadoAte", ate)
		if a.root and not a.root.Anchored and not a.jogador then
			a.root.AssemblyLinearVelocity = Vector3.zero
		end
	end
	return true
end

function EXECUTAR.puxar(ctx, h)
	local frente = h.frente or ((h.raio > 20) and 0 or 16)
	local centro = ctx.hrp.Position + ctx.dir * frente
	fx("Puxar", { pos = centro, raio = h.raio, duracao = h.duracao, cor = ctx.cor })
	task.spawn(function()
		local t0 = agora()
		while agora() - t0 < h.duracao do
			for _, a in ipairs(Combate.alvosEm(centro, h.raio, ctx.player)) do
				local para = centro - a.root.Position
				local d = Vector3.new(para.X, 0, para.Z)
				if d.Magnitude > 2 then
					local vel = d.Unit * math.min(40, d.Magnitude * 3) + Vector3.new(0, 6, 0)
					if a.jogador then
						Net.get("Empurrao"):FireClient(a.jogador, vel)
					elseif not a.root.Anchored then
						a.root.AssemblyLinearVelocity = vel * ((a.info and a.info.tipo == "chefe") and 0.3 or 1)
					end
				end
				danificar(ctx.player, a, h.dano * ctx.mult, { origem = centro, energiaMult = 0.4 })
			end
			task.wait(0.5)
		end
	end)
	return true
end

function EXECUTAR.chuva(ctx, h)
	local centro = ctx.hrp.Position + ctx.dir * 22
	fx("Aviso", { pos = centro, raio = h.raio, duracao = h.duracao, cor = ctx.cor })
	task.spawn(function()
		local passo = h.duracao / h.qtd
		for _ = 1, h.qtd do
			local a = math.random() * math.pi * 2
			local d = math.sqrt(math.random()) * h.raio
			local p = centro + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
			fx("Meteoro", { pos = p, cor = ctx.cor, estilo = ctx.def.estilo })
			task.delay(0.45, function()
				for _, alvo in ipairs(Combate.alvosEm(p, 8, ctx.player)) do
					danificar(ctx.player, alvo, h.dano * ctx.mult, { efeito = h.efeito, origem = p, empurrao = 12, energiaMult = 0.3 })
				end
			end)
			task.wait(passo)
		end
	end)
	return true
end

function EXECUTAR.veloz(ctx, h)
	ctx.char:SetAttribute("VelozAte", Workspace:GetServerTimeNow() + h.duracao)
	ctx.char:SetAttribute("VelozMult", h.mult)
	ctx.char:SetAttribute("EscudoAte", Workspace:GetServerTimeNow() + h.duracao)
	ctx.char:SetAttribute("EscudoRed", 0.25)
	fx("Escudo", { char = ctx.char, duracao = h.duracao, cor = ctx.cor, veloz = true })
	return true
end

local function contexto(player, dirCliente)
	local def, radiante, p = guardiaoDe(player)
	local ch = player.Character
	local hrp, hum = rootDe(ch), humDe(ch)
	if not (def and hrp and hum) or hum.Health <= 0 then return nil end
	if ehAtordoado(ch) then return nil end
	local dir = (typeof(dirCliente) == "Vector3" and dirCliente.Magnitude > 0.01) and plano(dirCliente) or plano(hrp.CFrame.LookVector)
	return {
		player = player, char = ch, hrp = hrp, hum = hum, def = def, perfil = p, dir = dir,
		mult = Formulas.danoMult(p.stats, def, radiante),
		cor = radiante and Color3.fromRGB(255, 215, 70) or def.corAura,
	}
end

local function soco(player, dirCliente)
	local e = est(player)
	local t = agora()
	if t - e.ultimoSoco < Guardioes.SOCO.intervalo * 0.8 then return end
	if t < e.rajadaAte then return end
	local ctx = contexto(player, dirCliente)
	if not ctx or not garantirInvocado(player) then return end
	if t - e.ultimoSoco > 1.2 then e.combo = 0 end
	e.ultimoSoco = t
	e.combo = e.combo % Guardioes.SOCO.combo + 1
	local forte = e.combo == Guardioes.SOCO.combo
	fx("Soco", { char = ctx.char, lado = e.combo % 2, forte = forte, cor = ctx.cor })
	local dano = ctx.def.golpe * ctx.mult * (forte and Guardioes.SOCO.multForte or 1)
	for _, a in ipairs(emFrente(ctx.hrp.CFrame, ctx.dir, Guardioes.SOCO.alcance, 3.5, player)) do
		danificar(player, a, dano, { origem = ctx.hrp.Position, empurrao = forte and 35 or 4 })
	end
end

local function rajada(player, ctx)
	local R = Guardioes.RAJADA
	local e = est(player)
	e.rajadaAte = agora() + R.duracao
	fx("Rajada", { char = ctx.char, duracao = R.duracao, cor = ctx.cor })
	task.spawn(function()
		local fim = agora() + R.duracao
		while agora() < fim do
			local ch = player.Character
			local hrp = rootDe(ch)
			if not hrp or ch ~= ctx.char or ehAtordoado(ch) then break end
			local dir = plano(hrp.CFrame.LookVector)
			for _, a in ipairs(emFrente(hrp.CFrame, dir, R.alcance, 4, player)) do
				danificar(player, a, ctx.def.golpe * ctx.mult * R.mult, { origem = hrp.Position, empurrao = 2, energiaMult = 0.35 })
			end
			task.wait(R.intervalo)
		end
		e.rajadaAte = 0
	end)
	return true
end

local function habilidade(player, slot, dirCliente)
	if slot ~= "Z" and slot ~= "E" and slot ~= "R" and slot ~= "F" then return end
	local e = est(player)
	local t = agora()
	if (e.cd[slot] or 0) > t then return end
	local ctx = contexto(player, dirCliente)
	if not ctx or not garantirInvocado(player) then return end
	local h, cd
	if slot == "Z" then
		h = Guardioes.RAJADA
		cd = h.cd
	else
		h = ctx.def[slot]
		if not h then return end
		cd = h.cd
	end
	if slot == "F" then
		if e.energia < 100 then
			Dados.aviso(player, "ULTIMATE not ready! Hit enemies to charge it.", Color3.fromRGB(255, 200, 80))
			return
		end
		cd = 1
	end
	cd = cd * Formulas.recarga(ctx.perfil.stats)
	local ok
	if slot == "Z" then
		ok = rajada(player, ctx)
	else
		fx("Poder", { char = ctx.char, nome = h.nome, cor = ctx.cor, ult = slot == "F" })
		ok = EXECUTAR[h.tipo](ctx, h)
	end
	if ok then
		e.cd[slot] = t + cd
		Net.get("Recarga"):FireClient(player, slot, cd)
		if slot == "F" then
			e.energia = 0
			player:SetAttribute("Energia", 0)
		end
	end
end

---------------------------------------------------------------------------
-- LAÇO DOS JOGADORES (velocidade, vida máxima, histórico para o "Rewind")
---------------------------------------------------------------------------
local function atualizarJogador(player)
	local p = Dados.get(player)
	local ch = player.Character
	local hum, hrp = humDe(ch), rootDe(ch)
	if not (p and hum and hrp) then return end
	local now = Workspace:GetServerTimeNow()
	local vida = Formulas.vidaMax(p.stats)
	if hum.MaxHealth ~= vida and hum.Health > 0 then
		local frac = hum.Health / hum.MaxHealth
		hum.MaxHealth = vida
		hum.Health = math.clamp(frac * vida, 1, vida)
	end
	local vel = Formulas.velocidade(p.stats)
	if (ch:GetAttribute("LentoAte") or 0) > now then vel *= 0.5 end
	if (ch:GetAttribute("VelozAte") or 0) > now then vel *= ch:GetAttribute("VelozMult") or 1 end
	if ehAtordoado(ch) then
		hum.WalkSpeed = 0
		hum.JumpHeight = 0
		hum.JumpPower = 0
	else
		hum.WalkSpeed = vel
		hum.JumpHeight = 7.2 + math.min(p.stats.Agilidade * 0.002, 4)
		hum.JumpPower = 50 + math.min(p.stats.Agilidade * 0.01, 20)
	end
	local e = est(player)
	table.insert(e.historico, { t = agora(), cf = hrp.CFrame, vida = hum.Health })
	while #e.historico > 20 do
		table.remove(e.historico, 1)
	end
end

function Combate.iniciar()
	Net.get("Invocar").OnServerEvent:Connect(function(player)
		if player:GetAttribute("Invocado") then
			Combate.guardar(player)
		else
			if not Combate.invocar(player) then
				Dados.aviso(player, "You have no guardian yet! Use a Spirit Shard.", Color3.fromRGB(255, 200, 80))
			end
		end
	end)
	Net.get("Soco").OnServerEvent:Connect(soco)
	Net.get("Habilidade").OnServerEvent:Connect(habilidade)

	local function aoPersonagem(player)
		player.CharacterAdded:Connect(function(ch)
			player:SetAttribute("Invocado", false)
			local e = est(player)
			e.historico = {}
			local hum = ch:WaitForChild("Humanoid", 10)
			local p = Dados.get(player)
			if hum and p then
				hum.MaxHealth = Formulas.vidaMax(p.stats)
				hum.Health = hum.MaxHealth
			end
			if hum then
				hum.Died:Connect(function()
					Combate.guardar(player)
				end)
			end
			-- chama o guardião sozinho quando nasce
			task.delay(1, function()
				if player.Character == ch and Dados.get(player) and Dados.get(player).guardiao then
					Combate.invocar(player)
				end
			end)
		end)
	end
	Players.PlayerAdded:Connect(aoPersonagem)
	for _, pl in ipairs(Players:GetPlayers()) do
		aoPersonagem(pl)
	end
	Players.PlayerRemoving:Connect(function(pl)
		estado[pl] = nil
	end)

	task.spawn(function()
		while true do
			for _, pl in ipairs(Players:GetPlayers()) do
				local ok, err = pcall(atualizarJogador, pl)
				if not ok then warn("[Combate]", err) end
			end
			task.wait(0.2)
		end
	end)
end

return Combate
