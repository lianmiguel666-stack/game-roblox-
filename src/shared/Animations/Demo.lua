-- Demo.lua
-- Arena de TESTE das animações (só roda se Workspace tiver o atributo DemoAnimacoes = true).
-- Monta monstros blocky de teste com as mesmas juntas da thread Monstros e fica
-- tocando todos os ataques, dano, desmaio, evolução, captura, fases de chefe, voo e nado.
-- Também cria uma piscina funda ("AguaDemo") para testar a natação do personagem.

local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Config)
local MonsterAnimator = require(script.Parent.MonsterAnimator)
local AnimationNet = require(script.Parent.AnimationNet)

local Demo = {}

local function block(parent, name, size, color, cf, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.Anchored = false
	p.Massless = true
	p.CFrame = cf
	p.Parent = parent
	return p
end

local function motor(name, p0, p1, pivot)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = p0
	m.Part1 = p1
	m.C0 = p0.CFrame:ToObjectSpace(pivot)
	m.C1 = p1.CFrame:ToObjectSpace(pivot)
	m.Parent = p0
	return m
end

local function weld(p0, p1)
	local w = Instance.new("WeldConstraint")
	w.Part0 = p0
	w.Part1 = p1
	w.Parent = p1
end

-- Monstro de teste. opts: name, color, loco, scale, element, wings, tail
function Demo.buildRig(cf, opts)
	local s = opts.scale or 1
	local c = opts.color or Color3.fromRGB(255, 120, 60)
	local dark = Color3.fromRGB(30, 25, 40)
	local m = Instance.new("Model")
	m.Name = opts.name or "MonstroTeste"

	local root = block(m, "Raiz", Vector3.new(1, 1, 1) * s, c, cf)
	root.Transparency = 1
	root.Anchored = true
	m.PrimaryPart = root

	local function at(x, y, z)
		return cf * CFrame.new(x * s, y * s, z * s)
	end
	local body = block(m, "Corpo", Vector3.new(3, 2.6, 2.4) * s, c, at(0, 2.5, 0))
	motor("Corpo", root, body, at(0, 2.5, 0))
	local belly = block(m, "Barriga", Vector3.new(2, 1.6, 0.3) * s, c:Lerp(Color3.new(1, 1, 1), 0.5), at(0, 2.4, -1.3))
	weld(body, belly)

	local head = block(m, "Cabeca", Vector3.new(3.4, 3, 3) * s, c, at(0, 5.3, 0))
	motor("Cabeca", body, head, at(0, 3.8, 0))
	for _, side in ipairs({ -1, 1 }) do
		local eye = block(m, "Olho", Vector3.new(0.9, 1.1, 0.2) * s, Color3.new(1, 1, 1), at(side * 0.8, 5.5, -1.55))
		weld(head, eye)
		local pupil = block(m, "Pupila", Vector3.new(0.45, 0.6, 0.2) * s, dark, at(side * 0.75, 5.4, -1.65))
		weld(head, pupil)
	end
	local mouth = block(m, "Boca", Vector3.new(1.4, 0.35, 0.2) * s, dark, at(0, 4.5, -1.55))
	weld(head, mouth)

	for _, side in ipairs({ -1, 1 }) do
		local arm =
			block(m, side < 0 and "BracoE" or "BracoD", Vector3.new(0.9, 1.9, 0.9) * s, c, at(side * 1.95, 2.5, 0))
		motor(side < 0 and "BracoE" or "BracoD", body, arm, at(side * 1.95, 3.3, 0))
		local leg =
			block(m, side < 0 and "PernaE" or "PernaD", Vector3.new(1.1, 1.2, 1.2) * s, dark, at(side * 0.8, 0.6, 0))
		motor(side < 0 and "PernaE" or "PernaD", body, leg, at(side * 0.8, 1.2, 0))
	end
	if opts.wings then
		for _, side in ipairs({ -1, 1 }) do
			local wing = block(
				m,
				side < 0 and "AsaE" or "AsaD",
				Vector3.new(2.4, 0.3, 1.8) * s,
				c:Lerp(Color3.new(1, 1, 1), 0.3),
				at(side * 2.6, 3.2, 0.9)
			)
			motor(side < 0 and "AsaE" or "AsaD", body, wing, at(side * 1.4, 3.2, 0.9))
		end
	end
	if opts.tail then
		local tail = block(m, "Cauda", Vector3.new(0.7, 0.7, 2) * s, c, at(0, 1.6, 2.1))
		motor("Cauda", body, tail, at(0, 1.6, 1.2))
	end
	local spike = block(
		m,
		"Extra1",
		Vector3.new(0.8, 1.2, 0.8) * s,
		Color3.fromRGB(255, 230, 90),
		at(0, 7.3, 0),
		Enum.Material.Neon
	)
	motor("Extra1", head, spike, at(0, 6.8, 0))

	m:SetAttribute("Locomocao", opts.loco or "anda")
	m:SetAttribute("Tamanho", s)
	m:SetAttribute("Elemento", opts.element or "Normal")
	if opts.boss then
		m:SetAttribute("Fase", 1)
	end
	CollectionService:AddTag(m, Config.Monster.Tag)
	m.Parent = Workspace
	return m
end

local function groundAt(pos)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {}
	local hit = Workspace:Raycast(pos + Vector3.new(0, 500, 0), Vector3.new(0, -1000, 0), params)
	return hit and hit.Position.Y or pos.Y
end

local function buildPool(center)
	local f = Instance.new("Folder")
	f.Name = "PiscinaDemo"
	f.Parent = Workspace
	local function solid(size, cf, color)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size
		p.CFrame = cf
		p.Color = color or Color3.fromRGB(200, 200, 210)
		p.Material = Enum.Material.Slate
		p.TopSurface = Enum.SurfaceType.Smooth
		p.Parent = f
		return p
	end
	local W, H = 30, 8
	solid(Vector3.new(W + 4, 1, W + 4), CFrame.new(center + Vector3.new(0, 0.5, 0)))
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
		local size = d[1] ~= 0 and Vector3.new(2, H, W + 4) or Vector3.new(W + 4, H, 2)
		solid(size, CFrame.new(center + Vector3.new(d[1] * (W / 2 + 1), H / 2 + 1, d[2] * (W / 2 + 1))))
	end
	-- rampa para subir na borda
	local ramp = Instance.new("WedgePart")
	ramp.Anchored = true
	ramp.Size = Vector3.new(8, H + 1, 16)
	ramp.CFrame = CFrame.new(center + Vector3.new(0, (H + 1) / 2, -(W / 2 + 2 + 8))) * CFrame.Angles(0, 0, 0)
	ramp.Color = Color3.fromRGB(200, 200, 210)
	ramp.Parent = f
	local water = Instance.new("Part")
	water.Name = "AguaDemo"
	water.Anchored = true
	water.CanCollide = false
	water.CanQuery = false
	water.Size = Vector3.new(W, H - 1, W)
	water.CFrame = CFrame.new(center + Vector3.new(0, 1 + (H - 1) / 2, 0))
	water.Color = Config.Water.SurfaceColor
	water.Material = Enum.Material.Glass
	water.Transparency = 0.45
	water.Parent = f
	CollectionService:AddTag(water, Config.Water.Tag)
	return water
end

local function patrol(model, a, b, time)
	task.spawn(function()
		local root = model.PrimaryPart
		while model.Parent do
			for _, target in ipairs({ b, a }) do
				local from = root.Position
				local look = CFrame.lookAt(from, Vector3.new(target.X, from.Y, target.Z))
				root.CFrame = look
				local tw = TweenService:Create(root, TweenInfo.new(time, Enum.EasingStyle.Linear), {
					CFrame = CFrame.lookAt(
						Vector3.new(target.X, from.Y, target.Z),
						Vector3.new(target.X, from.Y, target.Z) + look.LookVector
					),
				})
				tw:Play()
				tw.Completed:Wait()
				task.wait(1.5)
				if not model.Parent then
					return
				end
			end
		end
	end)
end

function Demo.run()
	local origin = Workspace:GetAttribute("DemoAnimacoesPos")
	if typeof(origin) ~= "Vector3" then
		origin = Vector3.new(0, 0, -60)
	end
	origin = Vector3.new(origin.X, groundAt(origin), origin.Z)

	local function cfAt(offset, lookOffset)
		local p = origin + offset
		return CFrame.lookAt(p, p + (lookOffset or Vector3.new(0, 0, -1)))
	end

	local a = Demo.buildRig(cfAt(Vector3.new(-9, 0, 0), Vector3.new(1, 0, 0)), {
		name = "Brasao (teste)",
		color = Color3.fromRGB(255, 110, 50),
		loco = "anda",
		element = "Fogo",
		tail = true,
	})
	local b = Demo.buildRig(cfAt(Vector3.new(9, 0, 0), Vector3.new(-1, 0, 0)), {
		name = "Pulinho (teste)",
		color = Color3.fromRGB(80, 170, 255),
		loco = "pula",
		element = "Agua",
	})
	local flyer = Demo.buildRig(cfAt(Vector3.new(-12, 0, 18)), {
		name = "Voador (teste)",
		color = Color3.fromRGB(250, 220, 60),
		loco = "voa",
		element = "Eletrico",
		wings = true,
		scale = 0.8,
	})
	patrol(flyer, origin + Vector3.new(-12, 0, 18), origin + Vector3.new(12, 0, 18), 4)
	local walker = Demo.buildRig(cfAt(Vector3.new(-12, 0, 30)), {
		name = "Andarilho (teste)",
		color = Color3.fromRGB(110, 210, 90),
		loco = "anda",
		element = "Planta",
		tail = true,
	})
	patrol(walker, origin + Vector3.new(-12, 0, 30), origin + Vector3.new(12, 0, 30), 3)
	local boss = Demo.buildRig(cfAt(Vector3.new(0, 0, -22)), {
		name = "Chefe (teste)",
		color = Color3.fromRGB(110, 50, 170),
		loco = "anda",
		element = "Sombra",
		scale = 2.2,
		tail = true,
		boss = true,
	})

	local poolCenter = origin + Vector3.new(45, 0, 0)
	local water = buildPool(poolCenter)
	local swimmer = Demo.buildRig(CFrame.new(poolCenter + Vector3.new(0, water.Size.Y - 1.5, 0)), {
		name = "Nadador (teste)",
		color = Color3.fromRGB(60, 200, 200),
		loco = "nada",
		element = "Agua",
		tail = true,
		scale = 0.8,
	})
	patrol(
		swimmer,
		poolCenter + Vector3.new(-9, water.Size.Y - 1.5, -9),
		poolCenter + Vector3.new(9, water.Size.Y - 1.5, 9),
		5
	)

	task.spawn(function()
		task.wait(4)
		AnimationNet.monster(a, "SetBattle", true)
		AnimationNet.monster(b, "SetBattle", true)
		local attacks = { "soco", "investida", "sopro", "giro", "pulo_esmagador", "grito", "rajada", "cura", "danca" }
		local round = 0
		while a.Parent and b.Parent do
			round += 1
			for _, atk in ipairs(attacks) do
				AnimationNet.monster(a, "Attack", atk, b)
				task.wait(AnimationNet.timing(atk).total + 0.7)
				AnimationNet.monster(b, "Attack", atk, a)
				task.wait(AnimationNet.timing(atk).total + 0.7)
			end
			-- desmaio + vitória
			AnimationNet.monster(b, "Faint")
			task.wait(1.3)
			AnimationNet.monster(a, "Celebrate")
			task.wait(2)
			AnimationNet.monster(b, "Revive")
			task.wait(1)

			-- chefe muda de fase
			boss:SetAttribute("Fase", (boss:GetAttribute("Fase") % 3) + 1)
			task.wait(2)

			-- cliques de captura e captura
			local hitPos = b.PrimaryPart.Position + Vector3.new(0, 4, 0)
			for _, q in ipairs({ "perfeito", "bom", "errou", "perfeito" }) do
				AnimationNet.monster(b, "ClickReact", q, hitPos)
				task.wait(0.8)
			end
			local success = round % 2 == 1
			AnimationNet.monster(b, "CaptureSequence", success)
			task.wait(4.5)
			if success then
				local cf = b.PrimaryPart.CFrame
				b:Destroy()
				b = Demo.buildRig(cf, {
					name = "Pulinho (teste)",
					color = Color3.fromRGB(80, 170, 255),
					loco = "pula",
					element = "Agua",
				})
				AnimationNet.monster(b, "PopIn")
				task.wait(1)
				AnimationNet.monster(b, "SetBattle", true)
			end

			-- evolução do monstro A
			AnimationNet.monster(a, "Evolve")
			task.wait(MonsterAnimator.EVOLVE_SWAP_TIME)
			local cf = a.PrimaryPart.CFrame
			local newScale = (a:GetAttribute("Tamanho") or 1) < 1.4 and 1.4 or 1
			a:Destroy()
			a = Demo.buildRig(cf, {
				name = "Brasao (teste)",
				color = newScale > 1 and Color3.fromRGB(230, 60, 40) or Color3.fromRGB(255, 110, 50),
				loco = "anda",
				element = "Fogo",
				tail = true,
				wings = newScale > 1,
				scale = newScale,
			})
			AnimationNet.monster(a, "PopIn")
			task.wait(1.5)
			AnimationNet.monster(a, "SetBattle", true)
		end
	end)
end

return Demo
