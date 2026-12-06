-- MonsterAnimator.lua
-- Animações procedurais dos monstros e chefes (sem precisar de assets de animação).
--
-- Funciona com os modelos da thread Monstros:
--   PrimaryPart "Raiz" (ancorada) + Motor6D: Corpo (Raiz->Corpo), Cabeca, BracoE, BracoD,
--   PernaE, PernaD e opcionais Cauda, AsaE, AsaD, Extra1..N.
--   Atributos: "Locomocao" = "anda" | "voa" | "nada" | "pula", "Tamanho" (número),
--   "Elemento" (Fogo, Agua, ...), "Fase" (chefes: 1..3), "AnimState" (opcional).
-- Também aceita nomes em inglês (Body, Head, LeftArm, ...) e modelos antigos
-- só com WeldConstraint (aí anima o modelo inteiro pela Raiz ancorada).
--
-- Rode no CLIENTE (src/client/Animations/MonsterAnimations.client.lua já liga tudo).
-- O servidor dispara animações com AnimationNet.monster(modelo, "Metodo", ...).
--
-- API:
--   local anim = MonsterAnimator.new(model)      -- ou MonsterAnimator.get(model)
--   anim:SetState("Idle" | "Walk" | "Run" | "Battle" | nil)   -- nil = automático pelo movimento
--   anim:SetBattle(true/false)                    -- parado vira pose de luta
--   anim:Attack(tipo, alvo, opts)                 -- tipo: soco, investida, sopro, giro,
--                                                 --       pulo_esmagador, grito, rajada, cura, danca
--                                                 -- alvo: Model | BasePart | Vector3 | nil
--                                                 -- opts: onImpact(), onComplete(), autoHit (padrão true)
--   anim:Hit(origem, {strong = bool})             -- tomar dano (origem = Vector3 / Model)
--   anim:Faint()  /  anim:Revive()                -- desmaiar / levantar
--   anim:Celebrate()                              -- vitória
--   anim:Evolve(novoModelo?, {onSwap = fn})       -- brilho, giro, flash; troca em EVOLVE_SWAP_TIME
--   anim:PopIn()                                  -- aparecer crescendo (spawn / depois de evoluir)
--   anim:ClickReact(qualidade, posicaoMundo?)     -- clique de captura: "perfeito" | "bom" | "errou"
--   anim:CaptureSequence(sucesso, {orbPosition, wobbles, color, onDone(sucesso)})
--   anim:PhaseChange(fase)                        -- chefe muda de fase (aura + rugido)
--   anim:Destroy()
--   MonsterAnimator.Timings[tipo] = {impact = s, total = s}  -- para o servidor sincronizar dano

local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Effects = require(script.Parent.Effects)
local WaterDetector = require(script.Parent.WaterDetector)

local MonsterAnimator = {}
MonsterAnimator.__index = MonsterAnimator

local TAU = Util.TAU
local P, EO, EI, EIO = Util.phase, Util.easeOut, Util.easeIn, Util.easeInOut
local ang = CFrame.Angles
local ID = CFrame.identity
local rng = Random.new()

local JOINTS = {
	Body = { "Corpo", "Body", "Torso" },
	Head = { "Cabeca", "Cabeça", "Head", "Neck" },
	ArmL = { "BracoE", "LeftArm", "LeftShoulder" },
	ArmR = { "BracoD", "RightArm", "RightShoulder" },
	LegL = { "PernaE", "LeftLeg", "LeftHip" },
	LegR = { "PernaD", "RightLeg", "RightHip" },
	Tail = { "Cauda", "Tail" },
	WingL = { "AsaE", "LeftWing" },
	WingR = { "AsaD", "RightWing" },
	-- articulações (MonsterBuilder corta pernas, braços, asas e cauda em 2 partes)
	KneeL = { "JoelhoE" },
	KneeR = { "JoelhoD" },
	ElbowL = { "CotoveloE" },
	ElbowR = { "CotoveloD" },
	WingTipL = { "DobraE" },
	WingTipR = { "DobraD" },
	Tail2 = { "CaudaJunta2" },
	Tail3 = { "CaudaJunta3" },
}

MonsterAnimator.Timings = {
	soco = { impact = 0.42, total = 0.95 },
	investida = { impact = 0.62, total = 1.25 },
	sopro = { impact = 0.85, total = 1.6 },
	giro = { impact = 0.7, total = 1.3 },
	pulo_esmagador = { impact = 0.8, total = 1.5 },
	grito = { impact = 0.55, total = 1.4 },
	rajada = { impact = 0.5, total = 1.7 },
	cura = { impact = 0.8, total = 1.4 },
	danca = { impact = 1.0, total = 1.6 },
}
MonsterAnimator.EVOLVE_SWAP_TIME = 2.2
MonsterAnimator.EVOLVE_TOTAL = 3.0
MonsterAnimator.CAPTURE_SUCK_TIME = 0.6

local ALIASES = {
	Punch = "soco",
	Bash = "investida",
	Charge = "investida",
	Breath = "sopro",
	Beam = "sopro",
	Spin = "giro",
	Slam = "pulo_esmagador",
	Roar = "grito",
	Barrage = "rajada",
	Heal = "cura",
	Dance = "danca",
}
MonsterAnimator.Aliases = ALIASES

local registry = {}
local loopConn

--------------------------------------------------------------------------
-- Criação
--------------------------------------------------------------------------
function MonsterAnimator.get(model)
	return registry[model]
end

function MonsterAnimator.new(model)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return nil
	end
	if registry[model] then
		return registry[model]
	end
	local root = model.PrimaryPart or model:FindFirstChild("Raiz") or model:FindFirstChildWhichIsA("BasePart", true)
	if not root then
		return nil
	end

	local self = setmetatable({}, MonsterAnimator)
	self.model = model
	self.root = root
	self.joints = {}
	for key, aliases in pairs(JOINTS) do
		local m = Util.findMotor(model, aliases)
		if m then
			self.joints[key] = { motor = m, c0 = m.C0 }
		end
	end
	self.extras = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") and string.sub(d.Name, 1, 5) == "Extra" then
			table.insert(self.extras, { motor = d, c0 = d.C0, seed = rng:NextNumber(0, 50) })
		end
	end

	-- olhos para piscar (OlhoE/OlhoD/PupilaE/PupilaD soldados)
	self.eyes = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and (string.sub(d.Name, 1, 4) == "Olho" or string.sub(d.Name, 1, 6) == "Pupila") then
			table.insert(self.eyes, { part = d, size = d.Size })
		end
	end
	self.nextBlink = rng:NextNumber(1, 4)
	self.sec = {} -- estado das juntas secundárias (joelho, cotovelo, cauda)
	self.fidgetTimer = rng:NextNumber(3, 8)
	self.quadrupede = model:GetAttribute("Forma") == "quadrupede"

	if self.joints.Body then
		self.bodyMode = "motor"
	elseif root.Anchored then
		self.bodyMode = "root"
	else
		self.bodyMode = "none"
	end

	self.scale = Util.modelScale(model)
	self.locomotion = model:GetAttribute("Locomocao") or "anda"
	self.color = Util.mainColor(model, Config.ElementColors)
	self.t = rng:NextNumber(0, 10)
	self.seed = rng:NextNumber(0, 100)
	self.walkPhase = 0
	self.speed = 0
	self.lastPos = root.Position
	self.phase = model:GetAttribute("Fase") or 1
	self.emberAcc = 0
	self.waterTimer = rng:NextNumber(0, 0.3)
	self.conns = {}

	local ok, cf, size = pcall(function()
		return model:GetBoundingBox()
	end)
	if ok and cf then
		self.feetDrop = math.max(0, root.Position.Y - (cf.Position.Y - size.Y / 2))
	else
		self.feetDrop = 0
	end

	table.insert(
		self.conns,
		model.AttributeChanged:Connect(function(attr)
			if attr == "Locomocao" then
				self.locomotion = model:GetAttribute("Locomocao") or "anda"
			elseif attr == "Fase" then
				local f = model:GetAttribute("Fase")
				if typeof(f) == "number" and f ~= self.phase then
					self:PhaseChange(f)
				end
			elseif attr == "Tamanho" then
				self.scale = Util.modelScale(model)
			elseif attr == "Elemento" or attr == "CorPrincipal" then
				self.color = Util.mainColor(model, Config.ElementColors)
			end
		end)
	)
	table.insert(
		self.conns,
		model.AncestryChanged:Connect(function(_, parent)
			if not parent then
				self:Destroy()
			end
		end)
	)

	registry[model] = self
	if self.phase >= 2 then
		self:_setAura(self.phase)
	end
	MonsterAnimator._ensureLoop()
	return self
end

--------------------------------------------------------------------------
-- Ajudantes de posição
--------------------------------------------------------------------------
function MonsterAnimator:_baseCF()
	if self.bodyMode == "root" and self.baseCF then
		return self.baseCF
	end
	return self.root.CFrame
end

function MonsterAnimator:_feetWorld()
	return self:_baseCF().Position - Vector3.new(0, self.feetDrop, 0)
end

function MonsterAnimator:_bodyWorld()
	local b = self.joints.Body
	if b and b.motor.Part1 then
		return b.motor.Part1.Position
	end
	return (self:_baseCF() * CFrame.new(0, 2.5 * self.scale, 0)).Position
end

function MonsterAnimator:_mouthWorld()
	local h = self.joints.Head
	local cf = self:_baseCF()
	if h and h.motor.Part1 then
		local head = h.motor.Part1
		return head.Position + cf.LookVector * (head.Size.Z * 0.5 + 0.3)
	end
	return (cf * CFrame.new(0, 4 * self.scale, -2 * self.scale)).Position
end

function MonsterAnimator:_partWorld(key)
	local j = self.joints[key]
	if j and j.motor.Part1 then
		return j.motor.Part1.Position
	end
	return self:_bodyWorld()
end

function MonsterAnimator:_near(maxDist)
	if not RunService:IsClient() then
		return true
	end
	return Effects.distanceToCamera(self.root.Position) < (maxDist or 180)
end

function MonsterAnimator:_footDust(k)
	if self:_near(140) then
		Effects.dust(self:_feetWorld(), (k or 1) * math.sqrt(self.scale))
	end
end

local function targetPosition(target)
	if typeof(target) == "Vector3" then
		return target, nil
	elseif typeof(target) == "Instance" then
		if target:IsA("Model") then
			local pp = target.PrimaryPart
			return pp and pp.Position or target:GetPivot().Position, target
		elseif target:IsA("BasePart") then
			return target.Position, nil
		end
	end
	return nil, nil
end

function MonsterAnimator:_targetInfo(target)
	local s = self.scale
	local rootCF = self:_baseCF()
	local pos, model = targetPosition(target)
	if not pos then
		pos = (rootCF * CFrame.new(0, 0, -9 * s)).Position
	end
	local lp = rootCF:PointToObjectSpace(pos)
	local flat = Vector3.new(lp.X, 0, lp.Z)
	local dist = flat.Magnitude
	local dir = dist > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
	local ts = model and Util.modelScale(model) or 1
	return {
		dir = dir,
		dist = dist,
		yaw = math.atan2(-dir.X, -dir.Z),
		reach = math.max(0, dist - 2.6 * ts - 2.2 * s),
		worldPos = pos,
		hitPos = pos + Vector3.new(0, 2.5 * ts, 0),
		targetModel = model,
		worldDir = rootCF:VectorToWorldSpace(dir),
	}
end

--------------------------------------------------------------------------
-- Escala (PopIn, captura)
--------------------------------------------------------------------------
function MonsterAnimator:_setScaleFactor(f)
	local model = self.model
	if not self.baseScale then
		local ok, sc = pcall(function()
			return model:GetScale()
		end)
		if not ok then
			return
		end
		self.baseScale = sc
		self.baseScaleUnit = self.scale
		self.baseFeetDrop = self.feetDrop
	end
	local target = self.baseScale * math.max(f, 0.03)
	if math.abs(model:GetScale() - target) < 1e-4 then
		return
	end
	-- volta os C0 originais para a escala não "congelar" a pose atual
	for _, j in pairs(self.joints) do
		j.motor.C0 = j.c0
	end
	for _, e in ipairs(self.extras) do
		e.motor.C0 = e.c0
	end
	if self.bodyMode == "root" and self.baseCF then
		self.root.CFrame = self.baseCF
	end
	for _, e in ipairs(self.eyes) do
		e.part.Size = e.size -- abre os olhos antes de escalar
	end
	self.eyesClosed = false
	pcall(function()
		model:ScaleTo(target)
	end)
	for _, e in ipairs(self.eyes) do
		e.size = e.part.Size
	end
	for _, j in pairs(self.joints) do
		j.c0 = j.motor.C0
		j.last = nil
	end
	for _, e in ipairs(self.extras) do
		e.c0 = e.motor.C0
		e.last = nil
	end
	if self.bodyMode == "root" then
		self.baseCF = self.root.CFrame
		self.lastRootSet = nil
	end
	self.scale = self.baseScaleUnit * math.max(f, 0.03)
	self.feetDrop = self.baseFeetDrop * math.max(f, 0.03)
end

function MonsterAnimator:_hide(hidden)
	self.hidden = hidden
	for _, p in ipairs(self.model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = hidden and 1 or 0
		elseif p:IsA("Decal") or p:IsA("Texture") then
			p.LocalTransparencyModifier = hidden and 1 or 0
		end
	end
end

--------------------------------------------------------------------------
-- Loop contínuo (idle / andar / correr / luta) por tipo de locomoção
--------------------------------------------------------------------------
function MonsterAnimator:_loopPose(state, dt)
	local t, s = self.t, self.scale
	local loco = self.locomotion
	local seed = self.seed
	local pose = {}
	local body = ID
	local breath = math.sin(t * 2.2)

	if state == "Walk" or state == "Run" then
		local run = state == "Run"
		local cadence = math.clamp(self.speed / (3.2 * math.max(s, 0.3)), 0.8, 4) * (run and 1.15 or 1)
		self.walkPhase += dt * cadence * math.pi
		local ph = self.walkPhase
		local sw = math.sin(ph)

		if loco == "voa" then
			local flap = math.sin(t * 20)
			body = CFrame.new(0, (1.5 + math.sin(t * 3) * 0.3) * s, 0)
				* ang(run and -0.4 or -0.25, 0, math.sin(ph * 0.5) * 0.08)
			pose.WingL = ang(0, 0, -0.1 - flap * 0.8)
			pose.WingR = ang(0, 0, 0.1 + flap * 0.8)
			pose.LegL = ang(-0.5, 0, -0.05)
			pose.LegR = ang(-0.45, 0, 0.05)
			pose.ArmL = ang(-0.3, 0, -0.25 + flap * 0.1)
			pose.ArmR = ang(-0.3, 0, 0.25 - flap * 0.1)
			pose.Head = ang(0.25, 0, 0)
			pose.Tail = ang(0.2 + math.sin(t * 6) * 0.15, math.sin(t * 4) * 0.2, 0)
		elseif loco == "pula" then
			local hop = math.abs(math.sin(ph))
			body = CFrame.new(0, hop * (run and 2.6 or 1.8) * s, 0) * ang(-0.12 - 0.12 * hop, 0, math.cos(ph) * 0.06)
			pose.LegL = ang(-0.5 * hop, 0, -0.1)
			pose.LegR = ang(-0.5 * hop, 0, 0.1)
			pose.ArmL = ang(0.4 * hop, 0, -0.6 * hop - 0.1)
			pose.ArmR = ang(0.4 * hop, 0, 0.6 * hop + 0.1)
			pose.Head = ang(0.1 - 0.1 * hop, 0, 0)
			pose.Tail = ang(0.4 * hop, 0, 0)
			local hopIdx = math.floor(ph / math.pi)
			if hopIdx ~= self.lastStep then
				self.lastStep = hopIdx
				self:_footDust(run and 1.2 or 0.8)
			end
		elseif loco == "nada" then
			body = CFrame.new(0, math.sin(t * 2) * 0.25 * s, 0) * ang(-0.1, math.sin(ph) * 0.22, math.sin(ph) * 0.06)
			pose.Tail = ang(0, math.sin(ph + 1.4) * 0.9, 0)
			pose.ArmL = ang(0, 0, -0.4 - sw * 0.5)
			pose.ArmR = ang(0, 0, 0.4 + sw * 0.5)
			pose.LegL = ang(sw * 0.4, 0, 0)
			pose.LegR = ang(-sw * 0.4, 0, 0)
			pose.Head = ang(0, -math.sin(ph) * 0.15, 0)
		else -- "anda"
			local amp = run and 0.95 or 0.6
			body = CFrame.new(0, math.abs(math.cos(ph)) * (run and 0.45 or 0.22) * s, 0)
				* ang(run and -0.2 or -0.06, sw * 0.07, math.cos(ph) * 0.05)
			pose.LegL = ang(sw * amp, 0, 0)
			pose.LegR = ang(-sw * amp, 0, 0)
			pose.ArmL = ang(-sw * amp * 0.85, 0, -0.12)
			pose.ArmR = ang(sw * amp * 0.85, 0, 0.12)
			pose.Head = ang(run and 0.15 or 0.05, -sw * 0.06, 0)
			pose.Tail = ang(0.1, math.sin(ph) * 0.4, 0)
			pose.WingL = ang(0, 0, -0.15 - math.abs(sw) * 0.15)
			pose.WingR = ang(0, 0, 0.15 + math.abs(sw) * 0.15)
			local stepIdx = math.floor(ph / math.pi)
			if stepIdx ~= self.lastStep then
				self.lastStep = stepIdx
				if run then
					self:_footDust(0.8)
				end
			end
		end
	else
		local k = (state == "Battle") and 1 or 0
		if loco == "voa" then
			local flap = math.sin(t * (k == 1 and 18 or 13))
			body = CFrame.new(0, (1.3 + math.sin(t * 2.4) * 0.45) * s, 0)
				* ang(math.sin(t * 1.2) * 0.05 - 0.1 * k, 0, math.sin(t * 1.7) * 0.06)
			pose.WingL = ang(0, 0, -0.2 - flap * 0.75)
			pose.WingR = ang(0, 0, 0.2 + flap * 0.75)
			pose.LegL = ang(0.2 + math.sin(t * 2.4 + 1) * 0.15, 0, -0.05)
			pose.LegR = ang(0.2 + math.sin(t * 2.4 + 1.4) * 0.15, 0, 0.05)
			pose.ArmL = ang(0.2 + 0.6 * k, 0, -0.25 + math.sin(t * 2.4) * 0.1)
			pose.ArmR = ang(0.2 + 0.6 * k, 0, 0.25 - math.sin(t * 2.4) * 0.1)
		elseif loco == "pula" then
			local period = k == 1 and 0.7 or 1.6
			local ph = ((t + seed) % period) / period
			local hop = ph < 0.4 and math.sin(ph / 0.4 * math.pi) or 0
			local crouch = ph > 0.8 and math.sin((ph - 0.8) / 0.2 * math.pi) or 0
			body = CFrame.new(0, (hop * (k == 1 and 1.4 or 0.9) - crouch * 0.15) * s, 0)
				* ang(-0.08 * hop + 0.06 * crouch, 0, math.sin(t * 1.3) * 0.04)
			pose.ArmL = ang(0.3 * hop + 0.5 * k, 0, -0.2 - 0.4 * hop)
			pose.ArmR = ang(0.3 * hop + 0.5 * k, 0, 0.2 + 0.4 * hop)
			pose.LegL = ang(-0.3 * hop, 0, 0)
			pose.LegR = ang(-0.3 * hop, 0, 0)
			if hop > 0 then
				self._hopUp = true
			elseif self._hopUp then
				self._hopUp = false
				self:_footDust(0.5)
			end
		elseif loco == "nada" then
			body = CFrame.new(0, math.sin(t * 1.6) * 0.35 * s, 0)
				* ang(math.sin(t * 1.6 + 0.6) * 0.06, math.sin(t * 0.9) * 0.12, math.sin(t * 1.1) * 0.04)
			pose.Tail = ang(0, math.sin(t * 3) * 0.5, 0)
			pose.ArmL = ang(0.3 * k, 0, -0.3 - math.sin(t * 3) * 0.3)
			pose.ArmR = ang(0.3 * k, 0, 0.3 + math.sin(t * 3) * 0.3)
			pose.LegL = ang(math.sin(t * 2) * 0.2, 0, 0)
			pose.LegR = ang(-math.sin(t * 2) * 0.2, 0, 0)
		else -- "anda"
			if k == 1 then
				local b = math.abs(math.sin(t * 5.5))
				body = CFrame.new(0, b * 0.3 * s, 0) * ang(-0.1, 0, math.sin(t * 2.75) * 0.04)
				pose.ArmL = ang(1.0 + b * 0.15, 0.2, -0.25)
				pose.ArmR = ang(1.0 + (1 - b) * 0.15, -0.2, 0.25)
				pose.LegL = ang(0.25, 0, -0.12)
				pose.LegR = ang(-0.25, 0, 0.12)
			else
				body = CFrame.new(0, (breath * 0.5 + 0.5) * 0.08 * s, 0) * ang(0, 0, math.sin(t * 1.1) * 0.025)
				pose.ArmL = ang(0.05 + breath * 0.06, 0, -0.08 - breath * 0.06)
				pose.ArmR = ang(0.05 + breath * 0.06, 0, 0.08 + breath * 0.06)
			end
			pose.WingL = ang(0, 0, -0.1 - math.sin(t * 2) * 0.12)
			pose.WingR = ang(0, 0, 0.1 + math.sin(t * 2) * 0.12)
		end
		-- cabeça olhando em volta
		pose.Head = pose.Head
			or ang(
				math.noise(t * 0.35, seed) * 0.25 + breath * 0.03 - 0.05 * k,
				math.noise(seed, t * 0.3) * 0.7 * (1 - k * 0.6),
				math.noise(t * 0.2, seed + 5) * 0.08
			)
		pose.Tail = pose.Tail or ang(0.05, math.sin(t * 2.5) * 0.35, 0)
	end
	return pose, body
end

--------------------------------------------------------------------------
-- Ações (animações de uma vez só)
--------------------------------------------------------------------------
-- fn(a, t, dt) -> poseTable, bodyCFrame   (a = 0..1)
function MonsterAnimator:_play(name, dur, fn, opts)
	if self.destroyed then
		return nil
	end
	opts = opts or {}
	self.held = nil
	local events = opts.events or {}
	table.sort(events, function(x, y)
		return x.at < y.at
	end)
	self.action = {
		name = name,
		t = 0,
		dur = dur,
		fn = fn,
		events = events,
		hold = opts.hold,
		weight = opts.weight or 0.85,
		onDone = opts.onDone,
	}
	return self.action
end

function MonsterAnimator:_impactEvent(ctx, opts, strength, light)
	return function()
		if not light and self:_near(220) then
			Effects.impact(ctx.hitPos, self.color, math.sqrt(self.scale) * strength)
			Effects.cameraShakeAt(ctx.hitPos, 0.22 * strength, 70)
		end
		if ctx.targetModel and opts.autoHit ~= false then
			local ta = MonsterAnimator.get(ctx.targetModel)
			if ta and ta ~= self then
				ta:Hit(self.root.Position, { strong = strength > 1.1, light = light })
			end
		end
		if opts.onImpact then
			task.spawn(opts.onImpact)
		end
	end
end

local ATTACKS = {}

ATTACKS.soco = function(self, ctx, opts)
	local s = self.scale
	local T = MonsterAnimator.Timings.soco
	return {
		dur = T.total,
		events = {
			{ at = T.impact, fn = self:_impactEvent(ctx, opts, 1) },
			{
				at = 0.34,
				fn = function()
					self:_footDust(0.7)
				end,
			},
		},
		fn = function(a)
			local back = EO(P(a, 0, 0.36)) * (1 - EO(P(a, 0.36, 0.46)))
			local fwd = EO(P(a, 0.36, 0.46)) * (1 - EIO(P(a, 0.62, 1)))
			local face = 1 - EIO(P(a, 0.7, 1))
			local body = CFrame.new(ctx.dir * (ctx.reach * fwd - 0.6 * s * back))
				* ang(0, ctx.yaw * face, 0)
				* ang(0.15 * back - 0.3 * fwd, 0.45 * back - 0.35 * fwd, 0)
			return {
				ArmR = ang(-0.8 * back + 1.8 * fwd, 0, 0.3 * back),
				ArmL = ang(0.5 * back - 0.5 * fwd, 0, -0.25 * fwd),
				Head = ang(0.1 * back - 0.15 * fwd, 0, 0),
				LegL = ang(0.6 * fwd, 0, 0),
				LegR = ang(-0.5 * fwd, 0, 0),
			},
				body
		end,
	}
end

ATTACKS.investida = function(self, ctx, opts)
	local s = self.scale
	local T = MonsterAnimator.Timings.investida
	local aImpact = T.impact / T.total
	local lastDust = 0
	return {
		dur = T.total,
		events = { { at = T.impact, fn = self:_impactEvent(ctx, opts, 1.3) } },
		fn = function(a, t)
			local crouch = EO(P(a, 0, 0.24)) * (1 - P(a, 0.24, 0.3))
			local dash = EI(P(a, 0.24, aImpact))
			local bounce = P(a, aImpact, 0.75)
			local rec = EIO(P(a, 0.75, 1))
			local d
			if a < aImpact then
				d = ctx.reach * dash
				if dash > 0 and t - lastDust > 0.05 then
					lastDust = t
					local cf = self:_baseCF()
					if self:_near(140) then
						Effects.dust(
							cf.Position - Vector3.new(0, self.feetDrop, 0) + ctx.worldDir * d,
							0.9 * math.sqrt(s)
						)
					end
				end
			else
				d = ctx.reach * (1 - 0.35 * EO(bounce)) * (1 - rec)
			end
			local h = math.sin(bounce * math.pi) * 1.2 * s * (1 - rec)
			local lean = -0.5 * dash * (1 - EO(bounce)) + 0.25 * crouch + 0.2 * math.sin(bounce * math.pi)
			local body = CFrame.new(ctx.dir * d + Vector3.new(0, h - 0.5 * s * crouch, 0))
				* ang(0, ctx.yaw * (1 - rec), 0)
				* ang(lean, 0, 0)
			local legs = math.sin(t * 30) * 0.8 * dash
			return {
				Head = ang(-0.3 * dash, 0, 0),
				ArmL = ang(-1.0 * dash, 0, -0.3 * dash),
				ArmR = ang(-1.0 * dash, 0, 0.3 * dash),
				LegL = ang(legs + 0.5 * crouch, 0, 0),
				LegR = ang(-legs + 0.5 * crouch, 0, 0),
				Tail = ang(0.6 * dash, 0, 0),
			},
				body
		end,
	}
end

ATTACKS.sopro = function(self, ctx, opts)
	local s = self.scale
	local T = MonsterAnimator.Timings.sopro
	local events = { { at = T.impact, fn = self:_impactEvent(ctx, opts, 1) } }
	table.insert(events, {
		at = 0.05,
		fn = function()
			if self:_near() then
				Effects.converge(self:_mouthWorld(), self.color, 4 * s, 10)
			end
		end,
	})
	local tt = 0.42
	while tt < 1.02 do
		table.insert(events, {
			at = tt,
			fn = function()
				if not self:_near(220) then
					return
				end
				local spread = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.6, 0.8), rng:NextNumber(-1, 1)) * s
				Effects.projectile(self:_mouthWorld(), ctx.hitPos + spread, {
					color = rng:NextNumber() < 0.7 and self.color or Color3.new(1, 1, 1),
					size = rng:NextNumber(0.5, 0.9) * math.sqrt(s),
					duration = 0.35,
					trail = false,
					onHit = function(p)
						if rng:NextNumber() < 0.35 then
							Effects.burst(p, { count = 2, color = self.color, speed = 8, size = 0.4, life = 0.3 })
						end
					end,
				})
			end,
		})
		tt += 0.045
	end
	return {
		dur = T.total,
		events = events,
		fn = function(a, t)
			local inhale = EO(P(a, 0, 0.25)) * (1 - EIO(P(a, 0.25, 0.32)))
			local exhale = EO(P(a, 0.27, 0.33)) * (1 - EIO(P(a, 0.62, 0.85)))
			local face = 1 - EIO(P(a, 0.8, 1))
			local shake = math.noise(t * 20, self.seed) * 0.08 * exhale
			local body = CFrame.new(0, 0.3 * s * inhale, 0)
				* ang(0, ctx.yaw * face, 0)
				* ang(0.25 * inhale - 0.15 * exhale + shake, 0, shake * 0.5)
			return {
				Head = ang(0.5 * inhale - 0.25 * exhale, 0, 0),
				ArmL = ang(-0.3 * inhale + 0.6 * exhale, 0, -0.6 * inhale),
				ArmR = ang(-0.3 * inhale + 0.6 * exhale, 0, 0.6 * inhale),
				WingL = ang(0, 0, -0.7 * inhale),
				WingR = ang(0, 0, 0.7 * inhale),
				Tail = ang(0.4 * inhale, 0, 0),
			},
				body
		end,
	}
end

ATTACKS.giro = function(self, ctx, opts)
	local s = self.scale
	local T = MonsterAnimator.Timings.giro
	local aImpact = T.impact / T.total
	local lastRing = 0
	return {
		dur = T.total,
		events = { { at = T.impact, fn = self:_impactEvent(ctx, opts, 1.1) } },
		fn = function(a, t)
			local rise = EO(P(a, 0, 0.15))
			local spinA = P(a, 0.12, aImpact)
			local ret = EIO(P(a, aImpact, 0.92))
			local angle = TAU * 3.5 * EI(spinA) + TAU * EO(ret)
			local d = ctx.reach * EIO(spinA) * (1 - ret)
			local h = 1.0 * s * rise * (1 - ret)
			if spinA > 0 and spinA < 1 and t - lastRing > 0.07 then
				lastRing = t
				if self:_near() then
					local pos = (self:_baseCF() * CFrame.new(ctx.dir * d + Vector3.new(0, h + 2 * s, 0))).Position
					Effects.ring(pos, {
						color = self.color,
						from = 3 * s,
						to = 7 * s,
						life = 0.25,
						thickness = 0.15,
						transparency = 0.4,
					})
				end
			end
			local k = rise * (1 - ret)
			local body = CFrame.new(ctx.dir * d + Vector3.new(0, h, 0)) * ang(0, angle + ctx.yaw * (1 - ret), 0)
			return {
				ArmL = ang(0, 0, -1.4 * k),
				ArmR = ang(0, 0, 1.4 * k),
				LegL = ang(-0.4 * k, 0, 0),
				LegR = ang(-0.4 * k, 0, 0),
				Tail = ang(0, 0.8 * k, 0),
			},
				body
		end,
	}
end

ATTACKS.pulo_esmagador = function(self, ctx, opts)
	local s = self.scale
	local T = MonsterAnimator.Timings.pulo_esmagador
	local aImpact = T.impact / T.total
	local jumpH = 7 * s + ctx.reach * 0.15
	local slam = function()
		local land = (self:_baseCF() * CFrame.new(ctx.dir * ctx.reach)).Position - Vector3.new(0, self.feetDrop, 0)
		if self:_near(260) then
			Effects.shockwave(land, math.clamp(s, 0.5, 4) * 1.1, self.color)
			Effects.cameraShakeAt(land, 0.6, 120)
		end
	end
	return {
		dur = T.total,
		events = {
			{ at = T.impact, fn = slam },
			{ at = T.impact, fn = self:_impactEvent(ctx, opts, 1.5) },
			{
				at = 0.2,
				fn = function()
					self:_footDust(1.3)
				end,
			},
		},
		fn = function(a)
			local crouch = EO(P(a, 0, 0.15)) * (1 - P(a, 0.15, 0.2))
			local u = P(a, 0.15, aImpact)
			local land = P(a, aImpact, 0.7)
			local back = P(a, 0.7, 1)
			local d, y, pitch, armsUp
			if a <= aImpact then
				d = ctx.reach * u
				y = 4 * jumpH * u * (1 - u) - crouch * 0.6 * s
				pitch = 0.2 * crouch - 0.3 * math.sin(u * math.pi) - 0.35 * EI(P(u, 0.75, 1))
				armsUp = math.sin(math.min(u * 1.3, 1) * math.pi * 0.5) * (1 - P(u, 0.8, 1))
			else
				d = ctx.reach * (1 - EIO(back))
				local squat = (1 - EO(land)) * (back > 0 and 0 or 1)
				y = math.sin(back * math.pi) * 2 * s - 0.5 * s * squat
				pitch = -0.35 * (1 - EO(land))
				armsUp = 0
			end
			local face = 1 - EIO(back)
			local body = CFrame.new(ctx.dir * d + Vector3.new(0, y, 0)) * ang(0, ctx.yaw * face, 0) * ang(pitch, 0, 0)
			local slamArms = (a > aImpact - 0.05 and a < 0.75) and 1 or 0
			return {
				ArmL = ang(2.6 * armsUp - 0.5 * slamArms, 0, -0.25),
				ArmR = ang(2.6 * armsUp - 0.5 * slamArms, 0, 0.25),
				LegL = ang(-0.6 * math.sin(u * math.pi) + 0.4 * crouch, 0, -0.1),
				LegR = ang(-0.6 * math.sin(u * math.pi) + 0.4 * crouch, 0, 0.1),
				Head = ang(0.2 * armsUp, 0, 0),
				WingL = ang(0, 0, -0.9 * armsUp),
				WingR = ang(0, 0, 0.9 * armsUp),
			},
				body
		end,
	}
end

ATTACKS.grito = function(self, ctx, opts)
	local s = self.scale
	local T = MonsterAnimator.Timings.grito
	local events = { { at = T.impact, fn = self:_impactEvent(ctx, opts, 0.6, true) } }
	local tt = 0.35
	while tt <= 1.0 do
		table.insert(events, {
			at = tt,
			fn = function()
				if not self:_near(220) then
					return
				end
				local mouth = self:_mouthWorld()
				local fwd = self:_baseCF():VectorToWorldSpace(ctx.dir)
				Effects.ring(CFrame.lookAt(mouth, mouth + fwd) * ang(-math.pi / 2, 0, 0), {
					color = self.color,
					from = 2 * s,
					to = 14 * s,
					life = 0.45,
					thickness = 0.2,
					transparency = 0.4,
				})
			end,
		})
		tt += 0.12
	end
	table.insert(events, {
		at = 0.4,
		fn = function()
			Effects.cameraShakeAt(self.root.Position, 0.45, 110)
		end,
	})
	return {
		dur = T.total,
		events = events,
		fn = function(a, t)
			local rear = EO(P(a, 0, 0.22)) * (1 - EIO(P(a, 0.22, 0.3)))
			local roar = EO(P(a, 0.24, 0.32)) * (1 - EIO(P(a, 0.75, 1)))
			local face = 1 - EIO(P(a, 0.8, 1))
			local shake = math.noise(t * 25, self.seed) * 0.06 * roar
			local body = CFrame.new(0, 0.2 * s * rear, 0)
				* ang(0, ctx.yaw * face, 0)
				* ang(0.3 * rear - 0.15 * roar + shake, shake * 0.5, shake)
			return {
				Head = ang(0.7 * rear - 0.35 * roar, 0, 0),
				ArmL = ang(0.3 * rear + 0.8 * roar, 0, -1.0 * rear - 1.3 * roar),
				ArmR = ang(0.3 * rear + 0.8 * roar, 0, 1.0 * rear + 1.3 * roar),
				Tail = ang(0.6 * roar, 0, 0),
				WingL = ang(0, 0, -1.0 * roar),
				WingR = ang(0, 0, 1.0 * roar),
			},
				body
		end,
	}
end

ATTACKS.rajada = function(self, ctx, opts)
	local s = self.scale
	local T = MonsterAnimator.Timings.rajada
	local events = { { at = T.impact, fn = self:_impactEvent(ctx, opts, 0.8) } }
	local tt, i = 0.25, 0
	while tt <= 1.35 do
		i += 1
		local hand = (i % 2 == 0) and "ArmL" or "ArmR"
		table.insert(events, {
			at = tt,
			fn = function()
				if not self:_near(220) then
					return
				end
				local spread = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.5, 1), rng:NextNumber(-1, 1))
					* s
					* 0.8
				Effects.projectile(self:_partWorld(hand), ctx.hitPos + spread, {
					color = self.color,
					size = 0.7 * math.sqrt(s),
					duration = 0.22,
					onHit = function(p)
						Effects.burst(p, {
							count = 4,
							color = { self.color, Color3.new(1, 1, 1) },
							speed = 12,
							size = 0.4,
							life = 0.3,
						})
					end,
				})
			end,
		})
		tt += 0.11
	end
	return {
		dur = T.total,
		events = events,
		fn = function(a, t)
			local on = EO(P(a, 0, 0.12)) * (1 - EIO(P(a, 0.8, 1)))
			local sL = math.max(0, math.sin(t * 28))
			local sR = math.max(0, math.sin(t * 28 + math.pi))
			local jitter = math.noise(t * 18, self.seed) * 0.15 * s * on
			local body = CFrame.new(ctx.dir * (0.5 * s * on) + Vector3.new(jitter, 0, 0))
				* ang(0, ctx.yaw * on, 0)
				* ang(-0.15 * on, (sL - sR) * 0.12 * on, 0)
			return {
				ArmL = ang((0.3 + 1.4 * sL) * on, 0, -0.1),
				ArmR = ang((0.3 + 1.4 * sR) * on, 0, 0.1),
				LegL = ang(0.3 * on, 0, -0.1),
				LegR = ang(-0.3 * on, 0, 0.1),
				Head = ang(-0.1 * on, 0, 0),
			},
				body
		end,
	}
end

-- Cura: brilho verde subindo (alvo = aliado ou nil para si mesmo)
ATTACKS.cura = function(self, ctx, opts)
	local s = self.scale
	local T = MonsterAnimator.Timings.cura
	local green = Color3.fromRGB(110, 255, 140)
	local events = {
		{
			at = T.impact,
			fn = function()
				local tm = ctx.targetModel
				local ta = tm and MonsterAnimator.get(tm)
				local who = (ta and ta ~= self) and ta or self
				if who:_near() then
					local c = who:_bodyWorld()
					Effects.flash(who.model, green, 0.4)
					Effects.glow(c, { color = green, from = 2 * who.scale, to = 9 * who.scale, life = 0.4 })
					Effects.sparkles(c, green, 18, 3 * who.scale)
					Effects.ring(
						who:_feetWorld() + Vector3.new(0, 0.2, 0),
						{ color = green, from = 2, to = 10 * who.scale, life = 0.6 }
					)
				end
				if opts.onImpact then
					task.spawn(opts.onImpact)
				end
			end,
		},
	}
	local tt = 0.1
	while tt < T.impact do
		table.insert(events, {
			at = tt,
			fn = function()
				if self:_near() then
					Effects.sparkles(self:_feetWorld() + Vector3.new(0, 0.5, 0), green, 3, 2.5 * s)
				end
			end,
		})
		tt += 0.1
	end
	return {
		dur = T.total,
		events = events,
		fn = function(a, t)
			local up = Util.pulse(a, 0, 0.3, 0.75, 1)
			local float = math.sin(t * 4) * 0.15 * s * up
			local body = CFrame.new(0, 0.6 * s * up + float, 0) * ang(0.15 * up, ctx.yaw * up * 0.5, 0)
			return {
				ArmL = ang(2.4 * up, 0, -0.5 * up),
				ArmR = ang(2.4 * up, 0, 0.5 * up),
				Head = ang(0.4 * up, 0, 0),
				WingL = ang(0, 0, -0.6 * up),
				WingR = ang(0, 0, 0.6 * up),
			},
				body
		end,
	}
end

-- Dança: rebola, gira e solta notas/brilhos (buff)
ATTACKS.danca = function(self, ctx, opts)
	local s = self.scale
	local T = MonsterAnimator.Timings.danca
	local events = {
		{
			at = T.impact,
			fn = function()
				if self:_near() then
					Effects.sparkles(self:_bodyWorld(), Color3.fromRGB(255, 120, 220), 16, 3 * s)
					Effects.ring(
						self:_feetWorld() + Vector3.new(0, 0.2, 0),
						{ color = Color3.fromRGB(255, 120, 220), from = 2, to = 9 * s, life = 0.5 }
					)
				end
				if opts.onImpact then
					task.spawn(opts.onImpact)
				end
			end,
		},
	}
	return {
		dur = T.total,
		events = events,
		fn = function(a, t)
			local on = EO(P(a, 0, 0.1)) * (1 - EIO(P(a, 0.85, 1)))
			local beat = math.sin(t * 12)
			local spin = TAU * EIO(P(a, 0.45, 0.7))
			local hop = math.abs(math.sin(t * 12)) * 0.4 * s * on
			local body = CFrame.new(beat * 0.5 * s * on, hop, 0) * ang(0, spin, beat * 0.2 * on)
			return {
				ArmL = ang((1.5 + beat) * on, 0, -0.8 * on),
				ArmR = ang((1.5 - beat) * on, 0, 0.8 * on),
				LegL = ang(0.4 * beat * on, 0, 0),
				LegR = ang(-0.4 * beat * on, 0, 0),
				Head = ang(0, 0, -beat * 0.3 * on),
				Tail = ang(0, beat * 0.8 * on, 0),
				WingL = ang(0, 0, (-0.4 - beat * 0.4) * on),
				WingR = ang(0, 0, (0.4 + beat * 0.4) * on),
			},
				body
		end,
	}
end

function MonsterAnimator:Attack(kind, target, opts)
	opts = opts or {}
	kind = ALIASES[kind] or kind
	local builder = ATTACKS[kind]
	if not builder then
		kind = "soco"
		builder = ATTACKS.soco
	end
	local def = builder(self, self:_targetInfo(target), opts)
	self:_play(kind, def.dur, def.fn, { events = def.events, onDone = opts.onComplete, weight = 0.9 })
	return MonsterAnimator.Timings[kind]
end

--------------------------------------------------------------------------
-- Reações
--------------------------------------------------------------------------
function MonsterAnimator:Hit(from, opts)
	opts = opts or {}
	if self.held or self.hidden then
		return -- desmaiado / escondido não reage
	end
	local cur = self.action
	if cur and (cur.name == "evolve" or cur.name == "capture" or cur.name == "popin") then
		return
	end
	local s = self.scale
	local rootCF = self:_baseCF()
	local fromPos = targetPosition(from)
	local away = Vector3.new(0, 0, 1)
	if fromPos then
		local lp = rootCF:PointToObjectSpace(fromPos)
		local flat = Vector3.new(lp.X, 0, lp.Z)
		if flat.Magnitude > 0.01 then
			away = -flat.Unit
		end
	end
	local strength = opts.strong and 1.6 or (opts.light and 0.5 or 1)
	if self:_near() then
		Effects.flash(self.model, Color3.new(1, 1, 1), 0.2)
		if not opts.light then
			Effects.burst(self:_bodyWorld(), {
				count = 6,
				color = { self.color, Color3.new(1, 1, 1) },
				speed = 14,
				size = 0.45 * math.sqrt(s),
				life = 0.45,
			})
		end
	end
	local dur = opts.strong and 0.6 or 0.45
	self:_play("hit", dur, function(a, t)
		local k = EO(P(a, 0, 0.15)) * (1 - EIO(P(a, 0.15, 1)))
		local shake = math.noise(t * 40, self.seed) * 0.12 * k
		local body = CFrame.new(away * 0.9 * s * k * strength + Vector3.new(0, 0.2 * s * k, 0))
			* ang(away.Z * 0.35 * k * strength + shake, 0, -away.X * 0.35 * k * strength + shake)
		return {
			Head = ang(0.4 * k, 0, shake),
			ArmL = ang(-0.6 * k, 0, -0.6 * k),
			ArmR = ang(-0.6 * k, 0, 0.6 * k),
			Tail = ang(0.5 * k, 0, 0),
		},
			body
	end, { weight = 0.7 })
end

function MonsterAnimator:Faint()
	local s = self.scale
	local dur = 1.1
	local side = rng:NextNumber() < 0.5 and 1 or -1
	if self:_near() then
		Effects.flash(self.model, Color3.fromRGB(120, 120, 140), 0.5, 0.4)
	end
	self:_play("faint", dur, function(a, t)
		local wob = math.sin(t * 14) * 0.15 * (1 - P(a, 0, 0.4))
		local fall = EI(P(a, 0.3, 0.75))
		local b = math.sin(P(a, 0.75, 0.95) * math.pi) * 0.12
		local body = CFrame.new(0, -0.3 * s * fall, 0) * ang(0, 0, side * (wob + 1.45 * fall - b))
		return {
			ArmL = ang(0.3 * fall, 0, -1.1 * fall),
			ArmR = ang(0.3 * fall, 0, 1.1 * fall),
			LegL = ang(0.4 * fall, 0, -0.2 * fall),
			LegR = ang(-0.2 * fall, 0, 0.2 * fall),
			Head = ang(0.3 * fall, 0, 0.3 * fall * side),
			WingL = ang(0, 0, 0.6 * fall),
			WingR = ang(0, 0, -0.6 * fall),
			Tail = ang(-0.3 * fall, 0, 0),
		},
			body
	end, {
		hold = true,
		weight = 1,
		events = {
			{
				at = dur * 0.75,
				fn = function()
					if self:_near() then
						Effects.landing(self:_feetWorld(), 0.8 * math.sqrt(s))
					end
				end,
			},
			{
				at = dur * 0.8,
				fn = function()
					if not self:_near() then
						return
					end
					-- estrelinhas girando
					local head = self:_partWorld("Head")
					for i = 1, 5 do
						local angle = i / 5 * TAU
						Effects.particle(
							head + Vector3.new(math.cos(angle), 0.5, math.sin(angle)) * 1.5 * s,
							Vector3.new(-math.sin(angle), 0.3, math.cos(angle)) * 4,
							{
								size = 0.5,
								color = Color3.fromRGB(255, 230, 80),
								life = 1.2,
								gravity = 0,
								drag = 0.5,
								spin = 4,
								shrink = 0.3,
							}
						)
					end
				end,
			},
		},
	})
end

function MonsterAnimator:Revive()
	self.held = nil
	self.action = nil
	self:_play("revive", 0.5, function(a)
		local k = 1 - EO(a)
		return { Head = ang(0.3 * k, 0, 0) },
			CFrame.new(0, math.sin(a * math.pi) * 0.8 * self.scale, 0) * ang(0, 0, 1.2 * k)
	end, { weight = 0.6 })
end

function MonsterAnimator:Celebrate()
	local s = self.scale
	self:_play("celebrate", 1.3, function(a)
		local hop1 = math.sin(P(a, 0, 0.35) * math.pi)
		local hop2 = math.sin(P(a, 0.4, 0.85) * math.pi)
		local spin = TAU * EIO(P(a, 0.4, 0.85))
		local up = Util.pulse(a, 0, 0.15, 0.85, 1)
		local body = CFrame.new(0, (hop1 * 1.5 + hop2 * 2.2) * s, 0) * ang(0, spin, 0)
		return {
			ArmL = ang(2.8 * up, 0, -0.3 * up),
			ArmR = ang(2.8 * up, 0, 0.3 * up),
			LegL = ang(-0.4 * (hop1 + hop2), 0, 0),
			LegR = ang(-0.4 * (hop1 + hop2), 0, 0),
			Head = ang(0.3 * up, 0, 0),
			WingL = ang(0, 0, -0.8 * up),
			WingR = ang(0, 0, 0.8 * up),
		},
			body
	end, {
		weight = 0.9,
		events = {
			{
				at = 0.6,
				fn = function()
					if self:_near() then
						Effects.sparkles(self:_bodyWorld(), Color3.fromRGB(255, 230, 120), 14, 3 * s)
					end
				end,
			},
		},
	})
end

-- Reação ao clique de captura nos "pontos certos"
function MonsterAnimator:ClickReact(quality, worldPos)
	local s = self.scale
	if worldPos and self:_near() then
		Effects.capturePoint(worldPos, quality)
	end
	if quality == "perfeito" then
		Effects.flash(self.model, Color3.fromRGB(255, 215, 60), 0.25)
		self:Hit(worldPos, { strong = true })
	elseif quality == "bom" then
		Effects.flash(self.model, Color3.fromRGB(110, 255, 140), 0.18)
		self:Hit(worldPos, { light = true })
	else
		-- errou: o monstro desvia pulando para o lado e provoca
		local side = rng:NextNumber() < 0.5 and 1 or -1
		self:_play("dodge", 0.55, function(a, t)
			local k = math.sin(a * math.pi)
			local body = CFrame.new(side * 2.2 * s * k, 0.8 * s * k, 0) * ang(0, 0, -side * 0.3 * k)
			local taunt = math.sin(t * 25) * 0.3 * P(a, 0.4, 1)
			return {
				ArmL = ang(0, 0, -0.9 * k + taunt),
				ArmR = ang(0, 0, 0.9 * k - taunt),
				Head = ang(0, taunt * 0.6, side * 0.2 * k),
			},
				body
		end, { weight = 0.6 })
	end
end

--------------------------------------------------------------------------
-- Aparecer / Evoluir / Capturar
--------------------------------------------------------------------------
function MonsterAnimator:PopIn()
	self:_hide(false)
	self:_setScaleFactor(0.05)
	if self:_near() then
		local center = self:_bodyWorld()
		Effects.glow(center, { color = Color3.new(1, 1, 1), from = 1, to = 6 * self.scale, life = 0.3 })
		Effects.sparkles(center, self.color, 12, 2.5 * self.scale)
		Effects.ring(
			self:_feetWorld() + Vector3.new(0, 0.2, 0),
			{ color = self.color, from = 1, to = 9 * self.scale, life = 0.45 }
		)
	end
	self:_play("popin", 0.7, function(a)
		self:_setScaleFactor(math.max(0.05, Util.backOut(a)))
		return {}, ang(0, (1 - EO(a)) * TAU, 0)
	end, {
		weight = 0.5,
		onDone = function()
			self:_setScaleFactor(1)
		end,
	})
end

function MonsterAnimator:Evolve(newModel, opts)
	if typeof(newModel) == "table" then
		opts = newModel
		newModel = opts.newModel
	end
	opts = opts or {}
	local s = self.scale
	local swap = MonsterAnimator.EVOLVE_SWAP_TIME
	local model = self.model
	local hl = Instance.new("Highlight")
	hl.FillColor = Color3.new(1, 1, 1)
	hl.FillTransparency = 1
	hl.OutlineColor = self.color
	hl.OutlineTransparency = 0.2
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = model
	hl.Parent = model
	local spinAngle = 0
	local lastFx = 0

	local function doSwap()
		local center = self:_bodyWorld()
		if self:_near(300) then
			Effects.glow(
				center,
				{ color = Color3.new(1, 1, 1), from = 3 * s, to = 18 * s, life = 0.55, transparency = 0 }
			)
			Effects.shockwave(self:_feetWorld(), math.clamp(s, 0.6, 4), self.color)
			Effects.burst(
				center,
				{ count = 30, color = { self.color, Color3.new(1, 1, 1) }, speed = 35, size = 0.7, life = 1 }
			)
			Effects.cameraShakeAt(center, 0.4, 100)
		end
		hl:Destroy()
		self:_hide(true)
		if opts.onSwap then
			task.spawn(opts.onSwap)
		end
		if typeof(newModel) == "Instance" then
			local na = MonsterAnimator.new(newModel)
			if na then
				na:PopIn()
			end
		end
	end

	self:_play("evolve", MonsterAnimator.EVOLVE_TOTAL, function(_a, t, dt)
		local charge = math.clamp(t / swap, 0, 1)
		spinAngle += (dt or 0) * (2 + charge * charge * 22)
		if hl.Parent then
			hl.FillTransparency = 1 - charge ^ 1.5
		end
		if charge < 1 and t - lastFx > 0.08 and self:_near() then
			lastFx = t
			Effects.converge(self:_bodyWorld(), self.color, 7 * s, 3 + math.floor(charge * 5))
		end
		local shake = math.noise(t * 30, self.seed) * 0.1 * charge
		local body = CFrame.new(0, 1.5 * s * EIO(charge) + shake * s, 0) * ang(0, spinAngle, 0) * ang(shake, 0, shake)
		return {
			ArmL = ang(0.5 * charge, 0, -1.2 * charge),
			ArmR = ang(0.5 * charge, 0, 1.2 * charge),
			Head = ang(0.4 * charge, 0, 0),
			WingL = ang(0, 0, -1.0 * charge),
			WingR = ang(0, 0, 1.0 * charge),
		},
			body
	end, {
		weight = 1,
		events = { { at = swap, fn = doSwap } },
		onDone = function()
			if hl.Parent then
				hl:Destroy()
			end
		end,
	})
end

function MonsterAnimator:CaptureSequence(success, opts)
	opts = opts or {}
	local s = self.scale
	local wobbles = opts.wobbles or 3
	local failAt = opts.failAt or rng:NextInteger(1, wobbles)
	local rootCF = self:_baseCF()
	local orbPos = opts.orbPosition
		or ((rootCF * CFrame.new(0, 0, -4.5 * s)).Position - Vector3.new(0, self.feetDrop - 1, 0))
	local orbColor = opts.color or Color3.fromRGB(255, 80, 130)

	task.spawn(function()
		-- cubo de captura aparece
		local orb = Effects.newPart(Vector3.new(1.8, 1.8, 1.8), orbColor, Enum.Material.SmoothPlastic)
		orb.CFrame = CFrame.new(orbPos + Vector3.new(0, 3, 0))
		orb.Size = Vector3.new(0.1, 0.1, 0.1)
		local box = Instance.new("SelectionBox")
		box.Adornee = orb
		box.LineThickness = 0.06
		box.Color3 = Color3.new(1, 1, 1)
		box.SurfaceTransparency = 1
		box.Parent = orb
		orb.Parent = Effects.getFolder()
		Effects.tween(
			orb,
			0.35,
			{ Size = Vector3.new(1.8, 1.8, 1.8), CFrame = CFrame.new(orbPos) * ang(0, math.pi, 0) },
			Enum.EasingStyle.Back
		)
		Effects.glow(orbPos, { color = orbColor, from = 0.5, to = 4, life = 0.3 })
		task.wait(0.3)

		-- monstro é sugado
		local lp = self:_baseCF():PointToObjectSpace(orbPos)
		Effects.flash(self.model, Color3.new(1, 1, 1), 0.6, 0)
		local suck = MonsterAnimator.CAPTURE_SUCK_TIME
		self:_play("capture", suck, function(a)
			self:_setScaleFactor(math.max(0.05, 1 - EI(a)))
			local k = EI(a)
			return {}, CFrame.new(lp * k) * ang(0, k * TAU * 1.5, 0)
		end, { weight = 1 })
		local lastBeam = 0
		local t0 = os.clock()
		while os.clock() - t0 < suck do
			if os.clock() - lastBeam > 0.05 then
				lastBeam = os.clock()
				Effects.beam(orbPos, self:_bodyWorld(), { color = orbColor, width = 0.5, life = 0.12 })
			end
			task.wait()
		end
		self.action = nil
		self:_hide(true)
		self:_setScaleFactor(1)
		Effects.glow(orbPos, { color = Color3.new(1, 1, 1), from = 1, to = 5, life = 0.25 })

		-- balança
		local caught = success
		for i = 1, wobbles do
			task.wait(0.35)
			local base = CFrame.new(orbPos) * ang(0, math.pi, 0)
			Effects.tween(orb, 0.12, { CFrame = base * ang(0, 0, 0.45) }).Completed:Wait()
			Effects.tween(orb, 0.2, { CFrame = base * ang(0, 0, -0.45) }).Completed:Wait()
			Effects.tween(orb, 0.12, { CFrame = base }).Completed:Wait()
			Effects.sparkles(orbPos + Vector3.new(0, 1, 0), orbColor, 4, 1)
			if not success and i == failAt then
				break
			end
		end
		task.wait(0.25)

		if caught then
			Effects.confetti(orbPos + Vector3.new(0, 1, 0), 40)
			Effects.sparkles(orbPos, Color3.fromRGB(255, 220, 80), 16, 2)
			Effects.ring(orbPos, { color = Color3.fromRGB(255, 220, 80), from = 1, to = 10, life = 0.5 })
			Effects.tween(
				orb,
				0.6,
				{ CFrame = CFrame.new(orbPos + Vector3.new(0, 4, 0)) * ang(0, 6, 0), Size = Vector3.new(0.1, 0.1, 0.1) },
				Enum.EasingStyle.Back,
				Enum.EasingDirection.In
			)
			task.wait(0.6)
			orb:Destroy()
		else
			Effects.burst(
				orbPos,
				{ count = 18, color = { orbColor, Color3.new(1, 1, 1) }, speed = 22, size = 0.6, life = 0.7 }
			)
			Effects.glow(orbPos, { color = orbColor, from = 1, to = 7, life = 0.3 })
			orb:Destroy()
			if self.model.Parent then
				self:PopIn()
				task.delay(0.75, function()
					if not self.destroyed then
						self:ClickReact("errou")
					end
				end)
			end
		end
		if opts.onDone then
			opts.onDone(caught)
		end
	end)
end

--------------------------------------------------------------------------
-- Chefes
--------------------------------------------------------------------------
local PHASE_COLORS = {
	[2] = Color3.fromRGB(255, 70, 40),
	[3] = Color3.fromRGB(190, 60, 255),
}

function MonsterAnimator:_setAura(phase)
	if self.aura then
		self.aura:Destroy()
		self.aura = nil
	end
	if phase < 2 then
		return
	end
	local c = PHASE_COLORS[math.min(phase, 3)]
	local h = Instance.new("Highlight")
	h.FillColor = c
	h.FillTransparency = phase >= 3 and 0.75 or 0.85
	h.OutlineColor = c
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = self.model
	h.Parent = self.model
	self.aura = h
end

function MonsterAnimator:PhaseChange(phase)
	self.phase = phase
	self:_setAura(phase)
	if self:_near(300) then
		local c = PHASE_COLORS[math.min(phase, 3)] or self.color
		Effects.shockwave(self:_feetWorld(), math.clamp(self.scale, 0.8, 4), c)
		Effects.glow(self:_bodyWorld(), { color = c, from = 2, to = 14 * self.scale, life = 0.5 })
	end
	self:Attack("grito", nil, { autoHit = false })
end

--------------------------------------------------------------------------
-- Estado
--------------------------------------------------------------------------
function MonsterAnimator:SetState(state)
	self.forcedState = state
end
function MonsterAnimator:SetBattle(on)
	self.inBattle = on and true or false
end
function MonsterAnimator:PlayIdle()
	self:SetState("Idle")
end
function MonsterAnimator:PlayWalk()
	self:SetState("Walk")
end
function MonsterAnimator:StopLoop()
	self:SetState(nil)
end

--------------------------------------------------------------------------
-- Atualização por frame
--------------------------------------------------------------------------
function MonsterAnimator:_update(dt)
	local root = self.root
	if not root.Parent then
		return
	end
	self.t += dt

	if self.bodyMode == "root" then
		local cur = root.CFrame
		if not self.baseCF or (self.lastRootSet and not Util.cfEqual(cur, self.lastRootSet)) then
			self.baseCF = cur -- o servidor moveu a Raiz
		end
	end

	-- velocidade (para andar/correr automático)
	local basePos = self:_baseCF().Position
	local delta = basePos - self.lastPos
	self.lastPos = basePos
	local hs = Vector3.new(delta.X, 0, delta.Z).Magnitude / math.max(dt, 1e-3)
	if hs > 250 then
		hs = 0 -- teleporte
	end
	self.speed += (hs - self.speed) * (1 - math.exp(-8 * dt))

	local M = Config.Monster
	local state = self.forcedState or self.model:GetAttribute("AnimState")
	if not state or state == "Auto" then
		if self.speed > M.RunSpeedThreshold * math.sqrt(math.max(self.scale, 0.3)) then
			state = "Run"
		elseif self.speed > M.WalkSpeedThreshold then
			state = "Walk"
		else
			state = self.inBattle and "Battle" or "Idle"
		end
	end

	local near = not RunService:IsClient() or Effects.distanceToCamera(root.Position) < M.MaxAnimDistance

	local pose, body = self:_loopPose(state, dt)

	local act = self.action
	if act then
		act.t += dt
		local a = math.min(act.t / act.dur, 1)
		for _, ev in ipairs(act.events) do
			if not ev.done and act.t >= ev.at then
				ev.done = true
				task.spawn(ev.fn)
			end
		end
		local ap, ab = act.fn(a, act.t, dt)
		ap = ap or {}
		ab = ab or ID
		local w = act.weight
		for k, cf in pairs(pose) do
			pose[k] = Util.weaken(cf, w)
		end
		for k, cf in pairs(ap) do
			pose[k] = (pose[k] or ID) * cf
		end
		body = CFrame.new(body.Position) * Util.weaken(body - body.Position, w) * ab
		if a >= 1 and self.action == act then
			self.action = nil
			if act.hold then
				self.held = { pose = ap, body = ab }
			end
			if act.onDone then
				task.spawn(act.onDone)
			end
		end
	elseif self.held then
		pose = table.clone(self.held.pose)
		body = self.held.body
	end

	-- chefe em fase 2+: brasas subindo
	if self.phase >= 2 and near and not self.hidden then
		self.emberAcc += dt * (self.phase - 1) * 14
		local c = PHASE_COLORS[math.min(self.phase, 3)]
		local center = self:_bodyWorld()
		while self.emberAcc >= 1 do
			self.emberAcc -= 1
			local off = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1))
				* 2.5
				* self.scale
			Effects.particle(center + off, Vector3.new(0, rng:NextNumber(4, 9), 0), {
				size = rng:NextNumber(0.25, 0.5) * math.sqrt(self.scale),
				color = { c, Color3.fromRGB(255, 200, 80) },
				life = rng:NextNumber(0.6, 1.1),
				gravity = -2,
				drag = 1,
			})
		end
	end

	-- monstros aquáticos: ondinhas na superfície
	if self.locomotion == "nada" and near and not self.hidden then
		self.waterTimer -= dt
		if self.waterTimer <= 0 then
			self.waterTimer = (state == "Idle" or state == "Battle") and 0.9 or 0.3
			local w = WaterDetector.query(self:_feetWorld() + Vector3.new(0, 0.2, 0), { self.model })
			if w then
				local p = self:_bodyWorld()
				Effects.ripple(Vector3.new(p.X, w.surfaceY, p.Z), math.sqrt(self.scale) * 1.2, nil)
			end
		end
	end

	if near then
		self:_fidget(state, dt)
		self:_secundarias(pose, dt)
		self:_apply(pose, body)
		self:_blink(dt)
	end
end

--------------------------------------------------------------------------
-- Juntas secundárias: joelhos, cotovelos, ponta da asa e cauda em segmentos
-- seguem o movimento das partes principais (com um pouquinho de atraso = mais "vivo").
--------------------------------------------------------------------------
local function eulerXZ(cf)
	if not cf then
		return 0, 0, 0
	end
	return cf:ToEulerAnglesXYZ()
end

function MonsterAnimator:_suave(nome, alvo, vel, dt)
	local cur = self.sec[nome]
	if cur == nil then
		cur = alvo
	end
	cur += (alvo - cur) * (1 - math.exp(-vel * dt))
	self.sec[nome] = cur
	return cur
end

function MonsterAnimator:_secundarias(pose, dt)
	local j = self.joints
	local t = self.t
	dt = math.max(dt, 1 / 240)
	-- joelhos: um pouco dobrados parados; dobram mais quando a perna vai para a frente
	for _, par in ipairs({ { "LegL", "KneeL" }, { "LegR", "KneeR" } }) do
		if j[par[2]] and not pose[par[2]] then
			local rx = eulerXZ(pose[par[1]])
			local ant = self.sec["prev" .. par[1]] or rx
			self.sec["prev" .. par[1]] = rx
			local vel = (rx - ant) / dt
			local alvo = 0.1 + math.max(0, rx) * 0.9 + math.clamp(vel * 0.09, 0, 0.8) + math.max(0, -rx) * 0.25
			pose[par[2]] = ang(-self:_suave(par[2], alvo, 16, dt), 0, 0)
		end
	end
	-- cotovelos: dobram para a frente (no quadrúpede as patas da frente dobram como joelho)
	for _, par in ipairs({ { "ArmL", "ElbowL" }, { "ArmR", "ElbowR" } }) do
		if j[par[2]] and not pose[par[2]] then
			local rx = eulerXZ(pose[par[1]])
			local ant = self.sec["prev" .. par[1]] or rx
			self.sec["prev" .. par[1]] = rx
			local vel = (rx - ant) / dt
			if self.quadrupede then
				local alvo = 0.1 + math.max(0, rx) * 0.9 + math.clamp(vel * 0.09, 0, 0.8)
				pose[par[2]] = ang(-self:_suave(par[2], alvo, 16, dt), 0, 0)
			else
				local alvo = 0.3 + math.max(0, rx) * 0.55 + math.min(math.abs(vel) * 0.05, 0.5) + math.sin(t * 2.2 + self.seed) * 0.05
				pose[par[2]] = ang(self:_suave(par[2], alvo, 12, dt), 0, 0)
			end
		end
	end
	-- ponta das asas: segue a batida com atraso (parece que a asa "chicoteia")
	for _, par in ipairs({ { "WingL", "WingTipL" }, { "WingR", "WingTipR" } }) do
		if j[par[2]] and not pose[par[2]] then
			local _, _, rz = eulerXZ(pose[par[1]])
			pose[par[2]] = ang(0, 0, self:_suave(par[2], rz * 0.8, 9, dt))
		end
	end
	-- cauda em segmentos: cada pedaço repete o anterior um pouco depois
	local _, ry, _ = eulerXZ(pose.Tail)
	local rx = eulerXZ(pose.Tail)
	local balanco = math.sin(t * 3.1 + self.seed) * 0.18
	if j.Tail2 and not pose.Tail2 then
		pose.Tail2 = ang(self:_suave("Tail2x", rx * 0.5, 8, dt), self:_suave("Tail2", ry * 0.9 + balanco, 7, dt), 0)
	end
	if j.Tail3 and not pose.Tail3 then
		pose.Tail3 = ang(self:_suave("Tail3x", rx * 0.4, 6, dt), self:_suave("Tail3", (self.sec.Tail2 or 0) * 1.1 + balanco * 0.6, 5, dt), 0)
	end
end

--------------------------------------------------------------------------
-- Manias: parado, de vez em quando o monstro faz uma gracinha
-- (olha em volta, pulinho, se espreguiça, dancinha, abana o rabo)
--------------------------------------------------------------------------
local MANIAS = {}
function MANIAS.olhar(self)
	return 1.8, function(a)
		local e = math.sin(a * math.pi)
		return {
			Head = ang(-0.1 * e, math.sin(a * math.pi * 2) * 0.8, math.sin(a * math.pi * 2) * 0.1),
		}, ang(0, math.sin(a * math.pi * 2) * 0.15, 0)
	end
end
function MANIAS.pulinho(self)
	local s = self.scale
	return 0.75, function(a)
		local sobe = math.sin(math.clamp((a - 0.2) / 0.6, 0, 1) * math.pi)
		local agacha = (a < 0.2 and math.sin(a / 0.2 * math.pi) or 0) + (a > 0.8 and math.sin((a - 0.8) / 0.2 * math.pi) or 0)
		return {
			LegL = ang(0.3 * agacha - 0.2 * sobe, 0, 0),
			LegR = ang(0.3 * agacha - 0.2 * sobe, 0, 0),
			KneeL = ang(-0.9 * agacha - 0.3 * sobe, 0, 0),
			KneeR = ang(-0.9 * agacha - 0.3 * sobe, 0, 0),
			ArmL = ang(0.4 * sobe, 0, -0.9 * sobe),
			ArmR = ang(0.4 * sobe, 0, 0.9 * sobe),
			Head = ang(-0.25 * sobe, 0, 0),
		}, CFrame.new(0, (sobe * 1.6 - agacha * 0.35) * s, 0) * ang(-0.1 * agacha, 0, 0)
	end
end
function MANIAS.espreguicar(self)
	return 2.0, function(a)
		local e = math.sin(math.clamp(a / 0.85, 0, 1) * math.pi)
		return {
			ArmL = ang(2.7 * e, 0, -0.25 * e),
			ArmR = ang(2.7 * e, 0, 0.25 * e),
			ElbowL = ang(0.1, 0, 0),
			ElbowR = ang(0.1, 0, 0),
			Head = ang(0.35 * e, 0, math.sin(a * 9) * 0.05 * e),
		}, ang(0.12 * e, 0, 0)
	end
end
function MANIAS.danca(self)
	local s = self.scale
	return 2.2, function(a, tt)
		local e = math.sin(a * math.pi)
		local b = math.sin(tt * 9)
		return {
			ArmL = ang(1.2 + b * 0.5, 0, -0.5) ,
			ArmR = ang(1.2 - b * 0.5, 0, 0.5),
			ElbowL = ang(1.0, 0, 0),
			ElbowR = ang(1.0, 0, 0),
			LegL = ang(math.max(0, b) * 0.5, 0, -0.1),
			LegR = ang(math.max(0, -b) * 0.5, 0, 0.1),
			Head = ang(0, 0, b * 0.2),
			Tail = ang(0.2, b * 0.8, 0),
		}, CFrame.new(0, math.abs(b) * 0.3 * s * e, 0) * ang(0, b * 0.25 * e, b * 0.12 * e)
	end
end
function MANIAS.rabo(self)
	return 1.4, function(a, tt)
		local e = math.sin(a * math.pi)
		return {
			Tail = ang(0.3 * e, math.sin(tt * 16) * 0.9 * e, 0),
			Head = ang(0, 0, math.sin(tt * 8) * 0.15 * e),
		}, ang(0, 0, math.sin(tt * 8) * 0.05 * e)
	end
end

function MonsterAnimator:_fidget(state, dt)
	if state ~= "Idle" or self.action or self.held or self.inBattle or self.hidden then
		return
	end
	self.fidgetTimer -= dt
	if self.fidgetTimer > 0 then
		return
	end
	self.fidgetTimer = rng:NextNumber(4, 10)
	local lista
	if self.locomotion == "voa" or self.locomotion == "nada" then
		lista = { "olhar" }
	elseif self.locomotion == "pula" then
		lista = { "olhar", "pulinho", "pulinho" }
	else
		lista = { "olhar", "pulinho", "espreguicar", "danca" }
	end
	if self.joints.Tail then
		table.insert(lista, "rabo")
	end
	local nome = lista[rng:NextInteger(1, #lista)]
	local dur, fn = MANIAS[nome](self)
	self:_play("mania_" .. nome, dur, fn, { weight = 0.5 })
end

function MonsterAnimator:_blink(dt)
	if #self.eyes == 0 or self.held then
		return
	end
	self.nextBlink -= dt
	local closed = self.nextBlink < 0 and self.nextBlink > -0.12
	if self.nextBlink <= -0.12 then
		self.nextBlink = rng:NextNumber(2, 5)
	end
	if closed ~= self.eyesClosed then
		self.eyesClosed = closed
		for _, e in ipairs(self.eyes) do
			if e.part.Parent then
				local sz = e.size
				e.part.Size = closed and Vector3.new(sz.X, math.max(sz.Y * 0.12, 0.05), sz.Z) or sz
			end
		end
	end
end

function MonsterAnimator:_apply(pose, body)
	local t = self.t
	for key, j in pairs(self.joints) do
		local m = j.motor
		if m.Parent then
			if j.last and not Util.cfEqual(m.C0, j.last) then
				j.c0 = m.C0 -- alguém mudou o C0 de fora: vira a nova base
			end
			local new
			if key == "Body" then
				new = body * j.c0
			else
				new = j.c0 * (pose[key] or ID)
			end
			m.C0 = new
			j.last = new
		end
	end
	for _, e in ipairs(self.extras) do
		local m = e.motor
		if m.Parent then
			if e.last and not Util.cfEqual(m.C0, e.last) then
				e.c0 = m.C0
			end
			local new = e.c0 * ang(math.sin(t * 3 + e.seed) * 0.12, 0, math.cos(t * 2.3 + e.seed) * 0.12)
			m.C0 = new
			e.last = new
		end
	end
	if self.bodyMode == "root" and self.baseCF then
		local target = self.baseCF * body
		self.root.CFrame = target
		self.lastRootSet = target
	end
end

function MonsterAnimator:Destroy()
	if self.destroyed then
		return
	end
	self.destroyed = true
	registry[self.model] = nil
	for _, c in ipairs(self.conns) do
		c:Disconnect()
	end
	if self.aura then
		self.aura:Destroy()
	end
	if self.model.Parent then
		for _, j in pairs(self.joints) do
			if j.motor.Parent then
				j.motor.C0 = j.c0
			end
		end
		for _, e in ipairs(self.extras) do
			if e.motor.Parent then
				e.motor.C0 = e.c0
			end
		end
		if self.bodyMode == "root" and self.baseCF and self.root.Parent then
			self.root.CFrame = self.baseCF
		end
	end
end

--------------------------------------------------------------------------
-- Loop global
--------------------------------------------------------------------------
function MonsterAnimator._ensureLoop()
	if loopConn then
		return
	end
	local signal = RunService:IsClient() and RunService.RenderStepped or RunService.Heartbeat
	loopConn = signal:Connect(function(dt)
		dt = math.min(dt, 0.1)
		for model, anim in pairs(registry) do
			local ok, err = pcall(anim._update, anim, dt)
			if not ok and not anim._warned then
				anim._warned = true
				warn("[MonsterAnimator] erro em " .. model:GetFullName() .. ": " .. tostring(err))
			end
		end
	end)
end

-- Métodos que o servidor pode chamar via AnimationNet
MonsterAnimator.RemoteMethods = {
	Attack = true,
	Hit = true,
	Faint = true,
	Revive = true,
	Celebrate = true,
	Evolve = true,
	PopIn = true,
	ClickReact = true,
	CaptureSequence = true,
	PhaseChange = true,
	SetState = true,
	SetBattle = true,
}

return MonsterAnimator
