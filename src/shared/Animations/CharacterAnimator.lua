-- CharacterAnimator.lua
-- Camada procedural POR CIMA das animações padrão do Roblox (Animate):
--   * inclinação ao correr e nas curvas, com molas (fica "vivo")
--   * agachadinha ao aterrissar + poeira + tremida de câmera em quedas altas
--   * poeira nos pés ao correr, rastro ao correr com Shift
--   * pulo duplo com mortal (efeito; a mecânica pode ser de outro sistema)
--   * dash com imagens fantasma
--   * água: splash ao entrar, ondinhas, espirros, bolhas, gotas ao sair
--   * natação em água feita de Part (o Terrain já nada sozinho)
--
-- Uso (já feito em src/client/Animations/CharacterAnimations.client.lua):
--   CharacterAnimator.new(character, isLocalPlayer)
--   CharacterAnimator.get(character) -> animator | nil

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Effects = require(script.Parent.Effects)
local WaterDetector = require(script.Parent.WaterDetector)

local Spring = Util.Spring
local TAU = Util.TAU

local CharacterAnimator = {}
CharacterAnimator.__index = CharacterAnimator

local registry = {} -- [character] = animator
local loopConn

local function updateAll(dt)
	dt = math.min(dt, 0.1)
	for character, anim in pairs(registry) do
		local ok, err = pcall(anim._update, anim, dt)
		if not ok and not anim._warned then
			anim._warned = true
			warn("[CharacterAnimator] erro em " .. character:GetFullName() .. ": " .. tostring(err))
		end
	end
end

local function ensureLoop()
	if loopConn then
		return
	end
	local signal = RunService:IsClient() and RunService.RenderStepped or RunService.Heartbeat
	loopConn = signal:Connect(updateAll)
end

function CharacterAnimator.get(character)
	return registry[character]
end

function CharacterAnimator.new(character, isLocal)
	if registry[character] then
		return registry[character]
	end
	local humanoid = character:WaitForChild("Humanoid", 10)
	local hrp = character:WaitForChild("HumanoidRootPart", 10)
	if not humanoid or not hrp or not character.Parent then
		return nil
	end
	if registry[character] then
		return registry[character]
	end

	local self = setmetatable({}, CharacterAnimator)
	self.character = character
	self.humanoid = humanoid
	self.hrp = hrp
	self.isLocal = isLocal == true
	self.isR15 = humanoid.RigType == Enum.HumanoidRigType.R15
	self.conns = {}

	if self.isR15 then
		local lower = character:WaitForChild("LowerTorso", 5)
		self.rootJoint = lower and lower:WaitForChild("Root", 5)
	else
		self.rootJoint = hrp:WaitForChild("RootJoint", 5)
	end
	if self.rootJoint then
		self.rootC0 = self.rootJoint.C0
	end

	self.pitch = Spring.new(0, 9, 0.7)
	self.roll = Spring.new(0, 9, 0.7)
	self.dip = Spring.new(0, 15, 0.5)
	self.swimPitch = Spring.new(0, 5, 1)
	self.airborne = false
	self.airTime = 0
	self.minVelY = 0
	self.dustTimer = 0
	self.waterTimer = 0
	self.rippleTimer = 0
	self.bubbleTimer = 0
	self.dripTimer = 0
	self.inWater = false
	self.swimming = false
	self.swimCooldownUntil = 0

	self:_makeTrail()

	table.insert(
		self.conns,
		humanoid.StateChanged:Connect(function(old, new)
			self:_onState(old, new)
		end)
	)
	table.insert(
		self.conns,
		character.AncestryChanged:Connect(function(_, parent)
			if not parent then
				self:Destroy()
			end
		end)
	)
	table.insert(
		self.conns,
		humanoid.Died:Connect(function()
			self:_stopSprint()
			self:_stopSwim()
		end)
	)

	if self.isLocal then
		self:_bindInput()
	end

	-- Asa delta vista pelos outros jogadores: o servidor marca o atributo "Planando" no personagem
	local function syncGlide()
		if character:GetAttribute("Planando") then
			self:StartGlide(character:FindFirstChild("AsaDelta", true))
		else
			self:StopGlide()
		end
	end
	table.insert(self.conns, character:GetAttributeChangedSignal("Planando"):Connect(syncGlide))
	if character:GetAttribute("Planando") then
		task.defer(syncGlide)
	end

	WaterDetector.init()
	registry[character] = self
	ensureLoop()
	return self
end

--------------------------------------------------------------------------
-- Utilidades
--------------------------------------------------------------------------
function CharacterAnimator:_feetPos()
	local extra = self.isR15 and self.humanoid.HipHeight or 2
	return self.hrp.Position - Vector3.new(0, self.hrp.Size.Y / 2 + extra, 0)
end

function CharacterAnimator:_effectsAllowed()
	if self.isLocal then
		return true
	end
	return Effects.distanceToCamera(self.hrp.Position) < Config.Character.EffectsMaxDistance
end

function CharacterAnimator:_makeTrail()
	local a0 = Instance.new("Attachment")
	a0.Name = "AnimTrailTop"
	a0.Position = Vector3.new(0, 1.3, 0.2)
	a0.Parent = self.hrp
	local a1 = Instance.new("Attachment")
	a1.Name = "AnimTrailBottom"
	a1.Position = Vector3.new(0, -1.6, 0.2)
	a1.Parent = self.hrp
	local trail = Instance.new("Trail")
	trail.Name = "AnimTrail"
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.22
	trail.LightEmission = 0.7
	trail.FaceCamera = false
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 210, 255))
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.Enabled = false
	trail.Parent = self.hrp
	self.trail = trail
	self.trailParts = { a0, a1, trail }
	self.trailUntil = 0
end

function CharacterAnimator:_trailFor(seconds)
	self.trailUntil = math.max(self.trailUntil, os.clock() + seconds)
end

--------------------------------------------------------------------------
-- Entrada do jogador local (sprint, mergulho, pulo duplo opcional)
--------------------------------------------------------------------------
function CharacterAnimator:_bindInput()
	local C = Config.Character
	local W = Config.Water
	table.insert(
		self.conns,
		UserInputService.InputBegan:Connect(function(input, processed)
			if processed then
				return
			end
			if input.KeyCode == C.SprintKey and C.Sprint then
				self:_startSprint()
			elseif
				input.KeyCode == W.DiveKey
				or input.KeyCode == W.DiveKeyAlt
				or input.KeyCode == Enum.KeyCode.ButtonL2
			then
				self.diveHeld = true
			end
		end)
	)
	table.insert(
		self.conns,
		UserInputService.InputEnded:Connect(function(input)
			if input.KeyCode == C.SprintKey then
				self:_stopSprint()
			elseif
				input.KeyCode == W.DiveKey
				or input.KeyCode == W.DiveKeyAlt
				or input.KeyCode == Enum.KeyCode.ButtonL2
			then
				self.diveHeld = false
			end
		end)
	)
end

function CharacterAnimator:_startSprint()
	if self.sprinting or self.humanoid.Health <= 0 then
		return
	end
	local hum = self.humanoid
	self.sprinting = true
	self.sprintBase = hum.WalkSpeed
	self.sprintSpeed = hum.WalkSpeed * Config.Character.SprintMultiplier
	hum.WalkSpeed = self.sprintSpeed
	local cam = Workspace.CurrentCamera
	if cam then
		self.baseFov = self.baseFov or cam.FieldOfView
		TweenService:Create(cam, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {
			FieldOfView = self.baseFov + Config.Character.SprintFovBoost,
		}):Play()
	end
end

function CharacterAnimator:_stopSprint()
	if not self.sprinting then
		return
	end
	self.sprinting = false
	local hum = self.humanoid
	-- só volta a velocidade se ninguém mais mudou enquanto corria
	if hum and math.abs(hum.WalkSpeed - self.sprintSpeed) < 0.01 then
		hum.WalkSpeed = self.sprintBase
	end
	local cam = Workspace.CurrentCamera
	if cam and self.baseFov then
		TweenService:Create(cam, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { FieldOfView = self.baseFov }):Play()
	end
end

--------------------------------------------------------------------------
-- Eventos de estado
--------------------------------------------------------------------------
function CharacterAnimator:_onState(_old, new)
	if new == Enum.HumanoidStateType.Jumping then
		if self.inWater then
			return
		end
		self.pitch:Impulse(1.4) -- joga o corpo um pouco para trás no impulso
		if self:_effectsAllowed() then
			Effects.dust(self:_feetPos(), 1.2)
		end
	end
end

function CharacterAnimator:_onLand(fallSpeed)
	if self.inWater then
		return
	end
	local C = Config.Character
	if fallSpeed < 10 then
		return
	end
	self.dip:Impulse(-math.clamp(fallSpeed, 0, 130) * 0.085)
	if fallSpeed >= C.LandingDustMinFall and self:_effectsAllowed() then
		local feet = self:_feetPos()
		local k = math.clamp((fallSpeed - C.LandingDustMinFall) / 40 + 0.5, 0.5, 2.5)
		Effects.landing(feet, k)
		if fallSpeed > 95 then
			Effects.shockwave(feet, 0.7)
		end
		if self.isLocal and C.CameraShake and fallSpeed > 55 then
			Effects.cameraShake(math.clamp((fallSpeed - 55) / 90, 0.08, 0.5))
		end
	end
end

--------------------------------------------------------------------------
-- API pública de efeitos (usada pelo CharacterFx)
--------------------------------------------------------------------------
function CharacterAnimator:PlayDoubleJump()
	self.flip = { t = 0, dur = 0.48 }
	self:_trailFor(0.5)
	if self:_effectsAllowed() then
		local feet = self:_feetPos()
		Effects.ring(feet + Vector3.new(0, 0.4, 0), {
			color = Color3.fromRGB(220, 240, 255),
			from = 1.5,
			to = 8,
			life = 0.35,
			thickness = 0.15,
		})
		Effects.burst(feet, {
			count = 8,
			color = { Color3.new(1, 1, 1), Color3.fromRGB(180, 225, 255) },
			speed = 12,
			up = -0.2,
			size = 0.4,
			life = 0.4,
			gravity = 5,
			flat = true,
		})
	end
end

function CharacterAnimator:PlayDash(direction)
	local hrp = self.hrp
	local dir = direction
	if typeof(dir) ~= "Vector3" or dir.Magnitude < 1e-3 then
		local v = hrp.AssemblyLinearVelocity
		local flat = Vector3.new(v.X, 0, v.Z)
		dir = flat.Magnitude > 1 and flat.Unit or hrp.CFrame.LookVector
	end
	dir = Vector3.new(dir.X, 0, dir.Z)
	dir = dir.Magnitude > 0 and dir.Unit or hrp.CFrame.LookVector
	local localDir = hrp.CFrame:VectorToObjectSpace(dir)
	self.dash = { t = 0, dur = 0.38, fwd = -localDir.Z, side = localDir.X }
	self:_trailFor(0.4)
	if not self:_effectsAllowed() then
		return
	end
	local pos = hrp.Position
	Effects.ring(CFrame.lookAt(pos, pos + dir) * CFrame.Angles(-math.pi / 2, 0, 0), {
		color = Color3.fromRGB(210, 235, 255),
		from = 2,
		to = 9,
		life = 0.3,
		thickness = 0.15,
	})
	Effects.burst(pos - dir * 1.5, {
		count = 10,
		color = { Color3.new(1, 1, 1), Color3.fromRGB(170, 220, 255) },
		speed = 14,
		up = 0,
		size = Vector3.new(0.15, 0.15, 1.2),
		life = 0.3,
		gravity = 0,
		spin = 0,
	})
	Effects.dust(self:_feetPos(), 1.4)
	if self.isLocal and Config.Character.CameraShake then
		Effects.cameraShake(0.12)
	end
	-- imagens fantasma
	task.spawn(function()
		for i = 1, 4 do
			self:_afterimage(0.55 + i * 0.08)
			task.wait(0.05)
		end
	end)
end

--------------------------------------------------------------------------
-- Asa delta (a mecânica e o modelo são da thread principal)
--------------------------------------------------------------------------
function CharacterAnimator:_limbJoints()
	if self.limbs then
		return self.limbs
	end
	local c = self.character
	local function motor(partName, jointName)
		local part = c:FindFirstChild(partName)
		local m = part and part:FindFirstChild(jointName)
		if m and m:IsA("Motor6D") then
			return { motor = m, c0 = m.C0 }
		end
		return nil
	end
	local limbs = {}
	if self.isR15 then
		-- R15: girar em X para frente/cima
		limbs.armL = motor("LeftUpperArm", "LeftShoulder")
		limbs.armR = motor("RightUpperArm", "RightShoulder")
		limbs.legL = motor("LeftUpperLeg", "LeftHip")
		limbs.legR = motor("RightUpperLeg", "RightHip")
		limbs.poses = {
			armL = CFrame.Angles(2.75, 0, -0.25),
			armR = CFrame.Angles(2.75, 0, 0.25),
			legL = CFrame.Angles(-0.2, 0, -0.08),
			legR = CFrame.Angles(-0.2, 0, 0.08),
		}
	else
		-- R6: as juntas giram em Z
		limbs.armL = motor("Torso", "Left Shoulder")
		limbs.armR = motor("Torso", "Right Shoulder")
		limbs.legL = motor("Torso", "Left Hip")
		limbs.legR = motor("Torso", "Right Hip")
		limbs.poses = {
			armL = CFrame.Angles(0, 0, -2.75),
			armR = CFrame.Angles(0, 0, 2.75),
			legL = CFrame.Angles(0, 0, 0.2),
			legR = CFrame.Angles(0, 0, -0.2),
		}
	end
	self.limbs = limbs
	return limbs
end

function CharacterAnimator:_gliderTrail(att)
	local a1 = Instance.new("Attachment")
	a1.Name = "AnimGlideTrail"
	a1.Position = att.Position + Vector3.new(0, 0.25, 0)
	a1.Parent = att.Parent
	local tr = Instance.new("Trail")
	tr.Attachment0 = att
	tr.Attachment1 = a1
	tr.Lifetime = 0.6
	tr.MinLength = 0.05
	tr.LightEmission = 0.8
	tr.FaceCamera = true
	tr.Color = ColorSequence.new(Color3.new(1, 1, 1))
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new(1, 0.2)
	tr.Parent = att.Parent
	table.insert(self.gliding.temp, a1)
	table.insert(self.gliding.temp, tr)
end

function CharacterAnimator:StartGlide(gliderModel)
	if self.gliding then
		return
	end
	self:_stopSprint()
	self.gliding = { model = gliderModel, temp = {}, windTimer = 0 }
	self.glideWeight = self.glideWeight or 0
	-- rastros nas pontas das asas (Attachments "PontaE"/"PontaD"), ou nas laterais do corpo
	local tips = {}
	if typeof(gliderModel) == "Instance" then
		for _, d in ipairs(gliderModel:GetDescendants()) do
			if d:IsA("Attachment") and (d.Name == "PontaE" or d.Name == "PontaD") then
				table.insert(tips, d)
			end
		end
	end
	if #tips == 0 then
		for _, x in ipairs({ -4, 4 }) do
			local a = Instance.new("Attachment")
			a.Name = "AnimGlideTip"
			a.Position = Vector3.new(x, 1.5, 0)
			a.Parent = self.hrp
			table.insert(self.gliding.temp, a)
			table.insert(tips, a)
		end
	end
	for _, a in ipairs(tips) do
		self:_gliderTrail(a)
	end
	if self:_effectsAllowed() then
		local pos = self.hrp.Position
		Effects.ring(
			CFrame.new(pos + Vector3.new(0, 1, 0)),
			{ color = Color3.new(1, 1, 1), from = 2, to = 12, life = 0.4, thickness = 0.15 }
		)
		Effects.burst(pos + Vector3.new(0, 2, 0), {
			count = 10,
			color = { Color3.new(1, 1, 1), Color3.fromRGB(190, 230, 255) },
			speed = 14,
			up = 0.4,
			size = 0.4,
			life = 0.5,
			gravity = 5,
		})
	end
	local cam = Workspace.CurrentCamera
	if self.isLocal and cam then
		self.baseFov = self.baseFov or cam.FieldOfView
	end
end

function CharacterAnimator:StopGlide()
	local g = self.gliding
	if not g then
		return
	end
	self.gliding = nil
	for _, inst in ipairs(g.temp) do
		inst:Destroy()
	end
	local cam = Workspace.CurrentCamera
	if self.isLocal and cam and self.baseFov then
		TweenService:Create(cam, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { FieldOfView = self.baseFov }):Play()
	end
	if self:_effectsAllowed() and not self.destroyed then
		Effects.burst(
			self.hrp.Position + Vector3.new(0, 2, 0),
			{ count = 6, color = Color3.new(1, 1, 1), speed = 8, size = 0.35, life = 0.4, gravity = 5 }
		)
	end
end

function CharacterAnimator:_updateGlide(dt, vel)
	local target = self.gliding and 1 or 0
	local w = self.glideWeight or 0
	if w == 0 and target == 0 then
		return
	end
	w += (target - w) * math.min(1, dt * 8)
	if math.abs(w - target) < 0.01 then
		w = target
	end
	self.glideWeight = w

	-- braços erguidos segurando a barra, pernas esticadas para trás
	local limbs = self:_limbJoints()
	for _, key in ipairs({ "armL", "armR", "legL", "legR" }) do
		local j = limbs[key]
		if j and j.motor.Parent then
			if j.last and not Util.cfEqual(j.motor.C0, j.last) then
				j.c0 = j.motor.C0
			end
			local new = j.c0 * CFrame.identity:Lerp(limbs.poses[key], w)
			j.motor.C0 = new
			j.last = new
		end
	end

	local g = self.gliding
	if not g then
		return
	end
	local speed = vel.Magnitude
	-- FOV aumenta com a velocidade (só jogador local)
	local cam = Workspace.CurrentCamera
	if self.isLocal and cam and self.baseFov then
		local want = self.baseFov + math.clamp((speed - 20) / 3, 0, 16)
		cam.FieldOfView += (want - cam.FieldOfView) * math.min(1, dt * 3)
	end
	-- linhas de vento passando
	if self.isLocal and speed > 15 then
		g.windTimer -= dt
		if g.windTimer <= 0 then
			g.windTimer = math.clamp(0.12 - speed / 800, 0.03, 0.12)
			local dir = vel.Unit
			local r = Random.new()
			local pos = self.hrp.Position
				+ dir * r:NextNumber(6, 14)
				+ Vector3.new(r:NextNumber(-6, 6), r:NextNumber(-3, 5), r:NextNumber(-6, 6))
			local len = math.clamp(speed / 6, 2, 8)
			local p = Effects.newPart(Vector3.new(0.08, 0.08, len), Color3.new(1, 1, 1))
			p.Transparency = 0.5
			p.CFrame = CFrame.lookAt(pos, pos + dir)
			p.Parent = Effects.getFolder()
			Effects.tween(p, 0.35, { Transparency = 1, CFrame = p.CFrame - dir * len * 1.5 }, Enum.EasingStyle.Linear)
			game:GetService("Debris"):AddItem(p, 0.4)
		end
	end
end

function CharacterAnimator:PlayLanding(intensity)
	intensity = intensity or 1
	self.dip:Impulse(-1.2 * intensity)
	if self:_effectsAllowed() then
		local feet = self:_feetPos()
		Effects.landing(feet, intensity)
		if intensity > 1.6 then
			Effects.shockwave(feet, intensity * 0.5)
		end
		if self.isLocal and Config.Character.CameraShake then
			Effects.cameraShake(0.12 * intensity)
		end
	end
end

function CharacterAnimator:_afterimage(transparency)
	local folder = Effects.getFolder()
	for _, p in ipairs(self.character:GetChildren()) do
		if p:IsA("BasePart") and p ~= self.hrp and p.Transparency < 0.9 then
			local g = Effects.newPart(p.Size, Color3.fromRGB(170, 220, 255))
			g.CFrame = p.CFrame
			g.Transparency = transparency
			g.Parent = folder
			Effects.tween(g, 0.3, { Transparency = 1 })
			game:GetService("Debris"):AddItem(g, 0.35)
		end
	end
end

--------------------------------------------------------------------------
-- Natação em água feita de Part (só jogador local)
--------------------------------------------------------------------------
function CharacterAnimator:_startSwim()
	if self.swimming then
		return
	end
	self.swimming = true
	local hrp = self.hrp
	local att = Instance.new("Attachment")
	att.Name = "AnimNadoAttachment"
	att.Parent = hrp
	local lv = Instance.new("LinearVelocity")
	lv.Name = "AnimNado"
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	lv.LineDirection = Vector3.yAxis
	lv.LineVelocity = 0
	lv.MaxForce = hrp.AssemblyMass * Workspace.Gravity * 4
	lv.Parent = hrp
	self.swimAtt, self.swimLV = att, lv
	self:_stopSprint()

	if self.isR15 and not self.swimTracksFailed and not self.swimTrack then
		local animator = self.humanoid:FindFirstChildOfClass("Animator")
		if animator then
			local ok = pcall(function()
				local a = Instance.new("Animation")
				a.AnimationId = Config.Water.SwimAnimation
				local b = Instance.new("Animation")
				b.AnimationId = Config.Water.SwimIdleAnimation
				self.swimTrack = animator:LoadAnimation(a)
				self.swimIdleTrack = animator:LoadAnimation(b)
				for _, tr in ipairs({ self.swimTrack, self.swimIdleTrack }) do
					tr.Priority = Enum.AnimationPriority.Action
					tr.Looped = true
				end
			end)
			if not ok then
				self.swimTracksFailed = true
				self.swimTrack, self.swimIdleTrack = nil, nil
			end
		end
	end
end

function CharacterAnimator:_stopSwim()
	if not self.swimming then
		return
	end
	self.swimming = false
	if self.swimLV then
		self.swimLV:Destroy()
	end
	if self.swimAtt then
		self.swimAtt:Destroy()
	end
	self.swimLV, self.swimAtt = nil, nil
	if self.swimTrack then
		self.swimTrack:Stop(0.25)
	end
	if self.swimIdleTrack then
		self.swimIdleTrack:Stop(0.25)
	end
end

function CharacterAnimator:_updateSwim(w, hSpeed)
	local hrp, hum = self.hrp, self.humanoid
	local y = hrp.Position.Y
	local targetY = w.surfaceY - 0.9 + math.sin(os.clock() * 2.2) * 0.12
	local wantsUp = hum.Jump
	local v
	if self.diveHeld then
		v = -10
	elseif wantsUp and y < targetY - 0.6 then
		v = 10
	elseif wantsUp then
		-- na superfície + pulo = sai da água com impulso
		self:_stopSwim()
		self.swimCooldownUntil = os.clock() + 0.6
		local vel = hrp.AssemblyLinearVelocity
		hrp.AssemblyLinearVelocity = Vector3.new(vel.X, 42, vel.Z)
		Effects.splash(Vector3.new(hrp.Position.X, w.surfaceY, hrp.Position.Z), 0.8, w.color)
		return
	else
		v = math.clamp((targetY - y) * 3, -8, 6)
	end
	self.swimLV.LineVelocity = v

	local moving = hSpeed > 1.5
	if self.swimTrack and self.swimIdleTrack then
		if moving and not self.swimTrack.IsPlaying then
			self.swimIdleTrack:Stop(0.25)
			self.swimTrack:Play(0.25)
		elseif not moving and not self.swimIdleTrack.IsPlaying then
			self.swimTrack:Stop(0.25)
			self.swimIdleTrack:Play(0.25)
		end
		if self.swimTrack.IsPlaying then
			self.swimTrack:AdjustSpeed(math.clamp(hSpeed / 12, 0.6, 1.6))
		end
		self.swimPitch.Target = 0
	else
		-- R6 / sem animação: deita o corpo proceduralmente
		self.swimPitch.Target = moving and -1.25 or -0.25
	end
end

--------------------------------------------------------------------------
-- Água: efeitos + decidir natação
--------------------------------------------------------------------------
function CharacterAnimator:_updateWater(dt, vel, hSpeed)
	local hrp = self.hrp
	self.waterTimer -= dt
	if self.waterTimer <= 0 then
		self.waterTimer = 0.1
		self.water = WaterDetector.query(self:_feetPos() + Vector3.new(0, 0.1, 0), { self.character })
	end
	local w = self.water
	local feet = self:_feetPos()
	local nativeSwim = self.humanoid:GetState() == Enum.HumanoidStateType.Swimming
	local inWater = (w ~= nil and feet.Y < w.surfaceY - 0.05) or nativeSwim
	local allowed = self:_effectsAllowed()
	local surfaceY = w and w.surfaceY or hrp.Position.Y
	local color = w and w.color or Config.Water.SurfaceColor
	local surfacePos = Vector3.new(hrp.Position.X, surfaceY, hrp.Position.Z)

	if inWater and not self.inWater then
		local intensity = math.clamp(-vel.Y / 35, 0.35, 2.5)
		if allowed then
			Effects.splash(surfacePos, intensity, color)
		end
		if self.isLocal and intensity > 1.3 and Config.Character.CameraShake then
			Effects.cameraShake(0.15)
		end
	elseif not inWater and self.inWater then
		self.dripUntil = os.clock() + 2.5
	end
	self.inWater = inWater

	-- natação em Part (jogador local)
	if self.isLocal then
		local deep = w ~= nil and w.kind == "part" and w.depth >= Config.Water.MinSwimDepth
		if
			not self.swimming
			and deep
			and hrp.Position.Y < w.surfaceY + 0.2
			and os.clock() > self.swimCooldownUntil
			and self.humanoid.Health > 0
		then
			self:_startSwim()
		elseif self.swimming and not deep then
			self:_stopSwim()
		end
		if self.swimming then
			self:_updateSwim(w, hSpeed)
		else
			self.swimPitch.Target = 0
		end
	end

	if not allowed then
		return
	end

	if inWater then
		local flat = Vector3.new(vel.X, 0, vel.Z)
		self.rippleTimer -= dt
		if self.rippleTimer <= 0 then
			if hSpeed > 2 then
				Effects.ripple(surfacePos - flat.Unit * 0.8, 0.7 + hSpeed / 30)
				self.rippleTimer = 0.16
				if hSpeed > 12 and not (self.swimming or nativeSwim) then
					Effects.spray(surfacePos, flat.Unit, color)
				end
			else
				Effects.ripple(surfacePos, 0.6)
				self.rippleTimer = 0.9
			end
		end
		local head = self.character:FindFirstChild("Head")
		if head and head.Position.Y < surfaceY - 0.3 then
			self.bubbleTimer -= dt
			if self.bubbleTimer <= 0 then
				self.bubbleTimer = 0.35
				Effects.bubbles(head.Position, 1)
			end
		end
	elseif self.dripUntil and os.clock() < self.dripUntil then
		self.dripTimer -= dt
		if self.dripTimer <= 0 then
			self.dripTimer = 0.07
			local r = Random.new()
			Effects.drip(
				hrp.Position + Vector3.new(r:NextNumber(-1, 1), r:NextNumber(-1.5, 1), r:NextNumber(-0.6, 0.6))
			)
		end
	end
end

--------------------------------------------------------------------------
-- Loop principal
--------------------------------------------------------------------------
function CharacterAnimator:_update(dt)
	local hrp, hum = self.hrp, self.humanoid
	if not hrp.Parent or not self.rootJoint or not self.rootJoint.Parent then
		return
	end
	local C = Config.Character
	local cf = hrp.CFrame
	local vel = hrp.AssemblyLinearVelocity
	local lv = cf:VectorToObjectSpace(vel)
	local hSpeed = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local _, yaw = cf:ToOrientation()
	local dyaw = self.lastYaw and Util.wrapAngle(yaw - self.lastYaw) / math.max(dt, 1e-3) or 0
	self.lastYaw = yaw

	local state = hum:GetState()
	local nativeSwim = state == Enum.HumanoidStateType.Swimming
	local grounded = hum.FloorMaterial ~= Enum.Material.Air

	-- Água primeiro (define inWater / swimming)
	self:_updateWater(dt, vel, hSpeed)
	local inSwim = self.swimming or nativeSwim

	-- Ar / chão
	if grounded or inSwim then
		if self.airborne then
			self:_onLand(-self.minVelY)
		end
		self.airborne = false
		self.airTime = 0
		self.minVelY = 0
		self.doubleJumpUsed = false
	else
		self.airborne = true
		self.airTime += dt
		self.minVelY = math.min(self.minVelY, vel.Y)
		-- outros jogadores: detecta pulo duplo pelo pico de velocidade
		if not self.isLocal and self.airTime > 0.15 and vel.Y > 25 and (self.lastVelY or 0) < 8 and not self.flip then
			self:PlayDoubleJump()
		end
	end
	self.lastVelY = vel.Y

	-- Pulo duplo como mecânica (desligado por padrão)
	if self.isLocal and C.DoubleJumpMechanic then
		local jumpNow = hum.Jump
		if
			jumpNow
			and not self.lastJumpFlag
			and self.airborne
			and self.airTime > 0.12
			and not self.doubleJumpUsed
			and not inSwim
		then
			self.doubleJumpUsed = true
			local power = hum.UseJumpPower and hum.JumpPower or math.sqrt(2 * Workspace.Gravity * hum.JumpHeight)
			hrp.AssemblyLinearVelocity = Vector3.new(vel.X, power * C.DoubleJumpPower, vel.Z)
			self:PlayDoubleJump()
		end
		self.lastJumpFlag = jumpNow
	end

	-- Inclinações
	local fwd, side = -lv.Z, lv.X
	local speedK = math.clamp(hSpeed / 16, 0, 1.8)
	local pitchT, rollT = 0, 0
	if self.gliding then
		-- deitado na asa delta: mergulha mais quando cai rápido, inclina forte nas curvas
		pitchT = -1.25 + math.clamp(vel.Y / 80, -0.35, 0.25)
		rollT = math.clamp(dyaw * 0.35, -0.75, 0.75)
	elseif inSwim then
		pitchT, rollT = 0, math.clamp(dyaw * 0.05, -0.2, 0.2)
	elseif grounded then
		pitchT = -math.clamp(fwd / 16, -0.6, 1.8) * C.LeanForward
		rollT = math.clamp(dyaw * speedK * C.LeanTurn * 0.35, -0.35, 0.35) - math.clamp(side / 16, -1, 1) * C.LeanStrafe
	else
		pitchT = math.clamp(vel.Y / 70, -1, 1) * 0.12 - math.clamp(fwd / 16, 0, 1.5) * 0.05
		rollT = math.clamp(dyaw * 0.03, -0.15, 0.15)
	end
	self.pitch.Target = pitchT
	self.roll.Target = rollT
	self.pitch:Step(dt)
	self.roll:Step(dt)
	self.dip:Step(dt)
	self.swimPitch:Step(dt)
	local dipY = math.clamp(self.dip.Position, -1.3, 0.5)

	-- Mortal do pulo duplo
	local flipAngle = 0
	if self.flip then
		self.flip.t += dt
		local a = self.flip.t / self.flip.dur
		if a >= 1 then
			self.flip = nil
		else
			flipAngle = -TAU * Util.easeInOut(a)
		end
	end

	-- Dash: inclina forte na direção
	local dashPitch, dashRoll = 0, 0
	if self.dash then
		self.dash.t += dt
		local a = self.dash.t / self.dash.dur
		if a >= 1 then
			self.dash = nil
		else
			local k = math.sin(a * math.pi)
			dashPitch = -0.55 * k * self.dash.fwd
			dashRoll = -0.45 * k * self.dash.side
		end
	end

	-- Poeira ao correr
	if C.RunDust and grounded and not self.inWater and hSpeed > C.RunDustMinSpeed then
		self.dustTimer -= dt
		if self.dustTimer <= 0 then
			self.dustTimer = 0.2 * (16 / hSpeed)
			if self:_effectsAllowed() then
				local back = Vector3.new(vel.X, 0, vel.Z).Unit
				Effects.dust(self:_feetPos() - back * 0.8, self.sprinting and 1.2 or 0.8)
			end
		end
	end

	-- Rastro
	local wantTrail = os.clock() < self.trailUntil or (self.sprinting and hSpeed > 20 and grounded)
	if self.trail.Enabled ~= wantTrail then
		self.trail.Enabled = wantTrail
	end

	-- Asa delta: braços, pernas, rastros, vento e FOV
	self:_updateGlide(dt, vel)

	-- Aplica no RootJoint (C0 pré-multiplicado = no espaço do HumanoidRootPart)
	local joint = self.rootJoint
	if self.lastC0 and not Util.cfEqual(joint.C0, self.lastC0) then
		self.rootC0 = joint.C0 -- outro script mudou o C0: adota como nova base
	end
	local offset = CFrame.new(0, dipY, 0)
		* CFrame.Angles(
			self.pitch.Position + flipAngle + dashPitch + self.swimPitch.Position,
			0,
			self.roll.Position + dashRoll
		)
	local newC0 = offset * self.rootC0
	joint.C0 = newC0
	self.lastC0 = newC0
end

function CharacterAnimator:Destroy()
	if self.destroyed then
		return
	end
	self.destroyed = true
	registry[self.character] = nil
	for _, c in ipairs(self.conns) do
		c:Disconnect()
	end
	self:_stopSprint()
	self:_stopSwim()
	self:StopGlide()
	self:_updateGlide(1, Vector3.zero) -- devolve braços e pernas
	if self.rootJoint and self.rootJoint.Parent and self.rootC0 then
		self.rootJoint.C0 = self.rootC0
	end
	for _, inst in ipairs(self.trailParts or {}) do
		inst:Destroy()
	end
end

-- Liga automaticamente todos os personagens (chamado pelo script do cliente)
function CharacterAnimator.bindAllPlayers()
	local localPlayer = Players.LocalPlayer
	local function onCharacter(player, character)
		task.spawn(CharacterAnimator.new, character, player == localPlayer)
	end
	local function onPlayer(player)
		if player.Character then
			onCharacter(player, player.Character)
		end
		player.CharacterAdded:Connect(function(c)
			onCharacter(player, c)
		end)
	end
	for _, p in ipairs(Players:GetPlayers()) do
		onPlayer(p)
	end
	Players.PlayerAdded:Connect(onPlayer)
end

return CharacterAnimator
