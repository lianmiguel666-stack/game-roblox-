-- Effects.lua
-- Efeitos visuais "quadradinhos" (estilo blocky) para animações:
-- poeira, anéis, ondas de choque, splash de água, bolhas, faíscas, projéteis,
-- flash de dano e tremida de câmera.
--
-- Feito para rodar no CLIENTE (os efeitos ficam só na tela de quem roda).
-- Se for chamado no servidor, os efeitos replicam para todos (funciona, mas fica menos suave).

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local Effects = {}

local IS_CLIENT = RunService:IsClient()
local rng = Random.new()

--------------------------------------------------------------------------
-- Pasta e criação de parts
--------------------------------------------------------------------------
local folder
local function getFolder()
	if folder and folder.Parent then
		return folder
	end
	folder = Workspace:FindFirstChild("EfeitosAnimacao")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "EfeitosAnimacao"
		folder.Parent = Workspace
	end
	return folder
end
Effects.getFolder = getFolder

local function newPart(size, color, material, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	return p
end
Effects.newPart = newPart

local function tween(inst, t, props, style, dir)
	local tw = TweenService:Create(
		inst,
		TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		props
	)
	tw:Play()
	return tw
end
Effects.tween = tween

local function pickColor(c)
	if typeof(c) == "table" then
		return c[rng:NextInteger(1, #c)]
	end
	return c
end

local function randomUnit()
	local v = rng:NextUnitVector()
	return v
end

--------------------------------------------------------------------------
-- Sistema de partículas de cubos (um único loop para todos)
--------------------------------------------------------------------------
local live = {}
local loopConn

local function step(dt)
	local n = #live
	if n == 0 then
		loopConn:Disconnect()
		loopConn = nil
		return
	end
	local parts, cfs = table.create(n), table.create(n)
	local i = 1
	while i <= #live do
		local d = live[i]
		d.age += dt
		local a = d.age / d.life
		if a >= 1 or not d.part.Parent then
			d.part:Destroy()
			live[i] = live[#live]
			live[#live] = nil
		else
			d.vel += Vector3.new(0, -d.gravity * dt, 0)
			d.vel *= math.max(0, 1 - d.drag * dt)
			d.pos += d.vel * dt
			d.rot *= CFrame.Angles(d.spin.X * dt, d.spin.Y * dt, d.spin.Z * dt)
			local shrink = 1 - (a ^ 1.5) * d.shrink
			d.part.Size = d.size * math.max(shrink, 0.05)
			d.part.Transparency = d.t0 + (1 - d.t0) * (a ^ 2)
			parts[#parts + 1] = d.part
			cfs[#cfs + 1] = CFrame.new(d.pos) * d.rot
			i += 1
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local MAX_LIVE = 450

-- Cria um cubinho com física simples.
-- opts: size(number|Vector3), color, material, life, gravity, drag, spin(number), shrink(0..1), transparency, shape
function Effects.particle(pos, vel, opts)
	opts = opts or {}
	if #live >= MAX_LIVE then
		return nil
	end
	local s = opts.size or 0.5
	local size = typeof(s) == "Vector3" and s or Vector3.new(s, s, s)
	local p = newPart(size, pickColor(opts.color or Color3.new(1, 1, 1)), opts.material, opts.shape)
	p.Transparency = opts.transparency or 0
	p.CFrame = CFrame.new(pos)
	p.Parent = getFolder()
	local spin = opts.spin or 6
	live[#live + 1] = {
		part = p,
		pos = pos,
		vel = vel,
		rot = CFrame.Angles(rng:NextNumber() * 6, rng:NextNumber() * 6, rng:NextNumber() * 6),
		spin = Vector3.new(rng:NextNumber(-spin, spin), rng:NextNumber(-spin, spin), rng:NextNumber(-spin, spin)),
		size = size,
		age = 0,
		life = opts.life or 0.8,
		gravity = opts.gravity or 40,
		drag = opts.drag or 1.5,
		shrink = opts.shrink or 0.8,
		t0 = opts.transparency or 0,
	}
	if not loopConn then
		loopConn = RunService.Heartbeat:Connect(step)
	end
	return p
end

-- Explosão de cubos. opts: count, color(s), speed, up (0..1 viés para cima), size, life, gravity, material, spread
function Effects.burst(pos, opts)
	opts = opts or {}
	local count = opts.count or 12
	local speed = opts.speed or 18
	local up = opts.up or 0.5
	for _ = 1, count do
		local dir = randomUnit()
		dir = (dir + Vector3.new(0, up * 1.5, 0)).Unit
		if opts.flat then
			dir = Vector3.new(dir.X, math.abs(dir.Y) * 0.25, dir.Z).Unit
		end
		local sz = opts.size or 0.5
		if typeof(sz) == "number" then
			sz *= rng:NextNumber(0.6, 1.3)
		end
		Effects.particle(pos, dir * speed * rng:NextNumber(0.5, 1.1), {
			size = sz,
			color = opts.color,
			material = opts.material,
			life = (opts.life or 0.8) * rng:NextNumber(0.7, 1.2),
			gravity = opts.gravity,
			drag = opts.drag,
			spin = opts.spin,
			transparency = opts.transparency,
			shrink = opts.shrink,
			shape = opts.shape,
		})
	end
end

--------------------------------------------------------------------------
-- Formas que crescem e somem
--------------------------------------------------------------------------

-- Anel plano. cf: CFrame cujo UpVector é a normal do anel (padrão: chão).
-- opts: color, from, to, life, thickness, transparency, material
function Effects.ring(cf, opts)
	opts = opts or {}
	if typeof(cf) == "Vector3" then
		cf = CFrame.new(cf)
	end
	local from, to = opts.from or 1, opts.to or 10
	local thick = opts.thickness or 0.2
	local p = newPart(
		Vector3.new(thick, from, from),
		opts.color or Color3.new(1, 1, 1),
		opts.material,
		Enum.PartType.Cylinder
	)
	p.Transparency = opts.transparency or 0.2
	p.CFrame = cf * CFrame.Angles(0, 0, math.pi / 2)
	p.Parent = getFolder()
	local life = opts.life or 0.5
	tween(p, life, { Size = Vector3.new(thick * 0.3, to, to), Transparency = 1 }, Enum.EasingStyle.Quart)
	Debris:AddItem(p, life + 0.05)
	return p
end

-- Esfera de luz que cresce e some
function Effects.glow(pos, opts)
	opts = opts or {}
	local from, to = opts.from or 1, opts.to or 6
	local p =
		newPart(Vector3.new(from, from, from), opts.color or Color3.new(1, 1, 1), opts.material, Enum.PartType.Ball)
	p.Transparency = opts.transparency or 0.15
	p.CFrame = CFrame.new(pos)
	p.Parent = getFolder()
	local life = opts.life or 0.35
	tween(p, life, { Size = Vector3.new(to, to, to), Transparency = 1 }, Enum.EasingStyle.Quad)
	Debris:AddItem(p, life + 0.05)
	return p
end

-- Cubo de luz girando (bom para impactos "blocky")
function Effects.cubeFlash(pos, opts)
	opts = opts or {}
	local from, to = opts.from or 1, opts.to or 5
	local p = newPart(Vector3.new(from, from, from), opts.color or Color3.new(1, 1, 1))
	p.Transparency = opts.transparency or 0.1
	p.CFrame = CFrame.new(pos) * CFrame.Angles(rng:NextNumber() * 3, rng:NextNumber() * 3, rng:NextNumber() * 3)
	p.Parent = getFolder()
	local life = opts.life or 0.3
	tween(p, life, {
		Size = Vector3.new(to, to, to),
		Transparency = 1,
		CFrame = p.CFrame * CFrame.Angles(1.2, 1.5, 0.6),
	})
	Debris:AddItem(p, life + 0.05)
	return p
end

-- Raio reto entre dois pontos
function Effects.beam(fromPos, toPos, opts)
	opts = opts or {}
	local dist = (toPos - fromPos).Magnitude
	local w = opts.width or 1
	local p = newPart(Vector3.new(w, w, dist), opts.color or Color3.new(1, 1, 1))
	p.Transparency = opts.transparency or 0.1
	p.CFrame = CFrame.lookAt((fromPos + toPos) / 2, toPos)
	p.Parent = getFolder()
	local life = opts.life or 0.3
	tween(p, life, { Size = Vector3.new(0.05, 0.05, dist), Transparency = 1 })
	Debris:AddItem(p, life + 0.05)
	return p
end

-- Projétil que voa de A até B (posição ou função que devolve posição) e chama onHit
-- opts: color, size, duration, arc (altura do arco), onHit, shape, trail(bool)
function Effects.projectile(fromPos, toPos, opts)
	opts = opts or {}
	local size = opts.size or 0.8
	local p = newPart(Vector3.new(size, size, size), opts.color or Color3.new(1, 1, 1), opts.material, opts.shape)
	p.CFrame = CFrame.new(fromPos)
	p.Parent = getFolder()
	local duration = opts.duration or 0.35
	local arc = opts.arc or 0
	local t = 0
	local conn
	local lastTrail = 0
	conn = RunService.Heartbeat:Connect(function(dt)
		t += dt
		local a = math.min(t / duration, 1)
		local target = typeof(toPos) == "function" and toPos() or toPos
		local pos = fromPos:Lerp(target, a) + Vector3.new(0, math.sin(a * math.pi) * arc, 0)
		p.CFrame = CFrame.new(pos) * CFrame.Angles(t * 9, t * 7, 0)
		if opts.trail ~= false and t - lastTrail > 0.03 then
			lastTrail = t
			Effects.particle(pos, Vector3.zero, {
				size = size * 0.6,
				color = p.Color,
				life = 0.25,
				gravity = 0,
				transparency = 0.3,
			})
		end
		if a >= 1 then
			conn:Disconnect()
			p:Destroy()
			if opts.onHit then
				task.spawn(opts.onHit, target)
			end
		end
	end)
	return p
end

--------------------------------------------------------------------------
-- Combinações prontas
--------------------------------------------------------------------------
local DUST_COLORS = { Color3.fromRGB(205, 190, 160), Color3.fromRGB(180, 165, 140), Color3.fromRGB(230, 220, 200) }

function Effects.dust(pos, scale)
	scale = scale or 1
	Effects.burst(pos + Vector3.new(0, 0.2, 0), {
		count = math.max(2, math.floor(4 * scale)),
		color = DUST_COLORS,
		speed = 5 * scale,
		up = 0.2,
		size = 0.55 * scale,
		life = 0.55,
		gravity = -2,
		drag = 4,
		material = Enum.Material.SmoothPlastic,
		transparency = 0.25,
		flat = true,
	})
end

function Effects.landing(pos, intensity)
	intensity = math.clamp(intensity or 1, 0.2, 3)
	Effects.ring(pos + Vector3.new(0, 0.15, 0), {
		color = Color3.fromRGB(235, 225, 205),
		from = 1.5,
		to = 7 * intensity,
		life = 0.4,
		transparency = 0.35,
		material = Enum.Material.SmoothPlastic,
	})
	Effects.burst(pos + Vector3.new(0, 0.3, 0), {
		count = math.floor(6 + 6 * intensity),
		color = DUST_COLORS,
		speed = 10 * intensity,
		up = 0.15,
		size = 0.6,
		life = 0.6,
		gravity = 10,
		drag = 3,
		material = Enum.Material.SmoothPlastic,
		flat = true,
	})
end

function Effects.shockwave(pos, scale, color)
	scale = scale or 1
	color = color or Color3.fromRGB(255, 240, 200)
	Effects.ring(
		pos + Vector3.new(0, 0.2, 0),
		{ color = color, from = 2 * scale, to = 22 * scale, life = 0.55, thickness = 0.4 }
	)
	Effects.ring(pos + Vector3.new(0, 0.3, 0), {
		color = Color3.new(1, 1, 1),
		from = 1 * scale,
		to = 12 * scale,
		life = 0.35,
		thickness = 0.3,
	})
	Effects.glow(pos, { color = color, from = 2 * scale, to = 9 * scale, life = 0.3 })
	Effects.burst(pos + Vector3.new(0, 0.5, 0), {
		count = math.floor(14 * math.min(scale, 2)),
		color = DUST_COLORS,
		speed = 26 * math.sqrt(scale),
		up = 0.9,
		size = 0.9 * scale,
		life = 0.9,
		gravity = 60,
		material = Enum.Material.SmoothPlastic,
	})
end

function Effects.impact(pos, color, scale)
	scale = scale or 1
	color = color or Color3.new(1, 1, 1)
	Effects.cubeFlash(pos, { color = Color3.new(1, 1, 1), from = 1 * scale, to = 4.5 * scale, life = 0.18 })
	Effects.glow(pos, { color = color, from = 1.5 * scale, to = 6 * scale, life = 0.25 })
	Effects.burst(pos, {
		count = 10,
		color = { color, Color3.new(1, 1, 1) },
		speed = 24 * scale,
		up = 0.3,
		size = 0.55 * scale,
		life = 0.5,
		gravity = 30,
	})
end

-- Splash ao cair na água. pos = ponto na superfície
function Effects.splash(pos, intensity, waterColor)
	intensity = math.clamp(intensity or 1, 0.3, 3)
	local c = waterColor or Color3.fromRGB(120, 205, 255)
	local foam = Color3.fromRGB(235, 250, 255)
	Effects.ring(pos + Vector3.new(0, 0.1, 0), {
		color = foam,
		from = 1.5,
		to = 9 * intensity,
		life = 0.6,
		transparency = 0.3,
		material = Enum.Material.SmoothPlastic,
	})
	Effects.ring(pos + Vector3.new(0, 0.08, 0), {
		color = c,
		from = 1,
		to = 5 * intensity,
		life = 0.8,
		transparency = 0.4,
		material = Enum.Material.Glass,
	})
	-- coluna de gotas
	for _ = 1, math.floor(10 + 12 * intensity) do
		local dir = Vector3.new(rng:NextNumber(-0.45, 0.45), 1, rng:NextNumber(-0.45, 0.45)).Unit
		Effects.particle(pos, dir * rng:NextNumber(14, 30) * math.sqrt(intensity), {
			size = rng:NextNumber(0.3, 0.7),
			color = { c, foam, foam },
			material = Enum.Material.Glass,
			life = rng:NextNumber(0.6, 1.0),
			gravity = 70,
			drag = 0.6,
			transparency = 0.15,
		})
	end
end

-- Ondinha na superfície (rastro ao nadar/andar na água)
function Effects.ripple(pos, scale, color)
	scale = scale or 1
	Effects.ring(pos + Vector3.new(0, 0.06, 0), {
		color = color or Color3.fromRGB(225, 245, 255),
		from = 1 * scale,
		to = 6 * scale,
		life = 0.9,
		thickness = 0.1,
		transparency = 0.45,
		material = Enum.Material.SmoothPlastic,
	})
end

-- Espirro de água ao correr dentro d'água
function Effects.spray(pos, dir, color)
	for _ = 1, 4 do
		local v = (dir * 6 + Vector3.new(rng:NextNumber(-3, 3), rng:NextNumber(6, 12), rng:NextNumber(-3, 3)))
		Effects.particle(pos, v, {
			size = rng:NextNumber(0.25, 0.5),
			color = { color or Color3.fromRGB(120, 205, 255), Color3.fromRGB(235, 250, 255) },
			material = Enum.Material.Glass,
			life = 0.5,
			gravity = 60,
			transparency = 0.2,
		})
	end
end

function Effects.bubbles(pos, count)
	for _ = 1, count or 2 do
		Effects.particle(
			pos + Vector3.new(rng:NextNumber(-0.6, 0.6), 0, rng:NextNumber(-0.6, 0.6)),
			Vector3.new(0, rng:NextNumber(3, 6), 0),
			{
				size = rng:NextNumber(0.2, 0.45),
				color = Color3.fromRGB(220, 245, 255),
				material = Enum.Material.Glass,
				shape = Enum.PartType.Ball,
				life = rng:NextNumber(0.8, 1.4),
				gravity = -3,
				drag = 0.5,
				spin = 0,
				shrink = 0.2,
				transparency = 0.35,
			}
		)
	end
end

-- Gotas pingando do corpo depois de sair da água
function Effects.drip(pos)
	Effects.particle(pos, Vector3.new(rng:NextNumber(-1, 1), -2, rng:NextNumber(-1, 1)), {
		size = rng:NextNumber(0.15, 0.3),
		color = Color3.fromRGB(150, 215, 255),
		material = Enum.Material.Glass,
		life = 0.5,
		gravity = 50,
		spin = 0,
		transparency = 0.2,
	})
end

function Effects.sparkles(pos, color, count, radius)
	radius = radius or 2
	for _ = 1, count or 8 do
		local off = randomUnit() * rng:NextNumber(0, radius)
		Effects.particle(pos + off, Vector3.new(0, rng:NextNumber(2, 6), 0), {
			size = rng:NextNumber(0.2, 0.5),
			color = { color or Color3.fromRGB(255, 240, 150), Color3.new(1, 1, 1) },
			life = rng:NextNumber(0.5, 0.9),
			gravity = -1,
			drag = 2,
			spin = 10,
		})
	end
end

-- Partículas que são sugadas para um ponto (carregar poder / evoluir)
function Effects.converge(pos, color, radius, count)
	radius = radius or 8
	for _ = 1, count or 6 do
		local start = pos + randomUnit() * radius
		local life = rng:NextNumber(0.35, 0.6)
		Effects.particle(start, (pos - start) / life, {
			size = rng:NextNumber(0.3, 0.6),
			color = { color or Color3.new(1, 1, 1), Color3.new(1, 1, 1) },
			life = life,
			gravity = 0,
			drag = 0,
			shrink = 0.6,
		})
	end
end

-- Confete de comemoração
function Effects.confetti(pos, count)
	local colors = {
		Color3.fromRGB(255, 90, 90),
		Color3.fromRGB(255, 210, 60),
		Color3.fromRGB(90, 220, 120),
		Color3.fromRGB(80, 170, 255),
		Color3.fromRGB(200, 110, 255),
	}
	Effects.burst(pos, {
		count = count or 30,
		color = colors,
		speed = 30,
		up = 1.2,
		size = Vector3.new(0.5, 0.1, 0.3),
		life = 1.6,
		gravity = 25,
		drag = 2.5,
		spin = 14,
		shrink = 0.2,
		material = Enum.Material.SmoothPlastic,
	})
end

-- Feedback 3D do clique de captura nos "pontos certos"
-- quality: "perfeito" | "bom" | "errou"
function Effects.capturePoint(pos, quality)
	if quality == "perfeito" then
		local gold = Color3.fromRGB(255, 215, 60)
		Effects.cubeFlash(pos, { color = gold, from = 0.8, to = 4, life = 0.25 })
		Effects.ring(
			CFrame.lookAt(pos, pos + Vector3.new(0, 1, 0)),
			{ color = gold, from = 0.5, to = 6, life = 0.35, thickness = 0.15 }
		)
		Effects.sparkles(pos, gold, 12, 1.5)
	elseif quality == "bom" then
		local green = Color3.fromRGB(110, 255, 140)
		Effects.cubeFlash(pos, { color = green, from = 0.6, to = 3, life = 0.2 })
		Effects.sparkles(pos, green, 6, 1)
	else
		Effects.burst(pos, {
			count = 5,
			color = Color3.fromRGB(150, 150, 160),
			speed = 6,
			size = 0.35,
			life = 0.4,
			gravity = 10,
			material = Enum.Material.SmoothPlastic,
		})
	end
end

--------------------------------------------------------------------------
-- Flash de cor no modelo (Highlight)
--------------------------------------------------------------------------
function Effects.flash(model, color, duration, fillStart)
	if not model or not model.Parent then
		return
	end
	local h = Instance.new("Highlight")
	h.FillColor = color or Color3.new(1, 1, 1)
	h.OutlineColor = color or Color3.new(1, 1, 1)
	h.FillTransparency = fillStart or 0.15
	h.OutlineTransparency = 0.2
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = model
	duration = duration or 0.2
	tween(h, duration, { FillTransparency = 1, OutlineTransparency = 1 })
	Debris:AddItem(h, duration + 0.05)
	return h
end

--------------------------------------------------------------------------
-- Tremida de câmera (só cliente)
--------------------------------------------------------------------------
local trauma = 0
local shakeTime = 0
local shakeBound = false

function Effects.cameraShake(amount)
	if not IS_CLIENT then
		return
	end
	trauma = math.min(1, trauma + (amount or 0.3))
	if shakeBound then
		return
	end
	shakeBound = true
	RunService:BindToRenderStep("AnimacoesCameraShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if trauma <= 0 then
			RunService:UnbindFromRenderStep("AnimacoesCameraShake")
			shakeBound = false
			return
		end
		shakeTime += dt
		local s = trauma * trauma
		local cam = Workspace.CurrentCamera
		if cam then
			local f = shakeTime * 28
			cam.CFrame *= CFrame.Angles(
				math.noise(f, 0.1) * s * 0.05,
				math.noise(0.2, f) * s * 0.05,
				math.noise(f, f + 3.3) * s * 0.035
			)
		end
		trauma = math.max(0, trauma - dt * 1.6)
	end)
end

-- Tremida que diminui com a distância da câmera
function Effects.cameraShakeAt(pos, amount, radius)
	if not IS_CLIENT then
		return
	end
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local d = (cam.CFrame.Position - pos).Magnitude
	local k = 1 - math.clamp(d / (radius or 80), 0, 1)
	if k > 0 then
		Effects.cameraShake((amount or 0.4) * k)
	end
end

-- Distância até a câmera (para cortar efeitos longe)
function Effects.distanceToCamera(pos)
	local cam = Workspace.CurrentCamera
	if not cam then
		return 0
	end
	return (cam.CFrame.Position - pos).Magnitude
end

return Effects
