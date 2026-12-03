-- WorldAnimator.lua
-- Animações do mundo, feitas no CLIENTE (cada jogador vê o mundo se mexendo,
-- sem custo para o servidor):
--   * árvores balançando com o vento (o tronco mexe pouco e a copa mais)
--   * nuvens andando pelo céu e dando a volta no mapa
--   * ondas: cristas de espuma quadradinhas que correm até as praias das ilhas,
--     espuma estourando na beira e espuminhas no mar aberto perto da câmera
--
-- Uso (já feito em src/client/Animations/WorldAnimations.client.lua):
--   WorldAnimator.start()
-- Outros sistemas podem marcar modelos com a tag "Balancar" (balança como árvore)
-- ou "NuvemMovel" (anda como nuvem).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Effects = require(script.Parent.Effects)

local WorldAnimator = {}

local Settings = {
	TreeNames = {
		Arvore = 1,
		Bananeira = 1.3,
		BananeiraGigante = 0.8,
		Palmeira = 1.3,
		Pinheiro = 0.8,
		Cogumelo = 0.4,
	},
	TreeTag = "Balancar",
	TreeDistance = 280, -- só balança árvores perto da câmera
	TreeAmplitude = 0.035, -- radianos
	TreeHz = 30,

	CloudName = "Nuvem",
	CloudTag = "NuvemMovel",
	CloudSpeed = 7, -- studs por segundo
	CloudHz = 20,

	WaveDistance = 650, -- ilhas mais longe que isso não geram ondas
	WaveInterval = 1.6, -- segundos entre cristas por ilha
	WaveLife = 3.2,
	WaveArc = math.rad(70), -- metade do arco de onda virado para a câmera
	SeaLevel = 0,
	WhitecapDistance = 160,

	Wind = Vector3.new(1, 0, 0.35).Unit,
}
WorldAnimator.Settings = Settings

local started = false
local rng = Random.new()

-- pasta de chão (nuvens pisáveis do Céu não podem se mexer)
local function isGroundFolder(inst)
	local mapa = Workspace:FindFirstChild("Mapa")
	local chao = mapa and mapa:FindFirstChild("Chao")
	return chao ~= nil and inst:IsDescendantOf(chao)
end

--------------------------------------------------------------------------
-- ÁRVORES
--------------------------------------------------------------------------
local trees = {} -- [model] = data

local function bindTree(model, strength)
	if trees[model] then
		return
	end
	local ok, cf, size = pcall(function()
		return model:GetBoundingBox()
	end)
	if not ok then
		return
	end
	local pivot = CFrame.new(cf.Position - Vector3.new(0, size.Y / 2, 0))
	local parts, rel, factor = {}, {}, {}
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Anchored then
			table.insert(parts, p)
			table.insert(rel, pivot:ToObjectSpace(p.CFrame))
			-- tronco (madeira) mexe menos que as folhas
			local wood = p.Material == Enum.Material.Wood or p.Material == Enum.Material.WoodPlanks
			table.insert(factor, wood and 0.35 or 1)
		end
	end
	if #parts == 0 then
		return
	end
	trees[model] = {
		parts = parts,
		rel = rel,
		factor = factor,
		pivot = pivot,
		pos = pivot.Position,
		phase = rng:NextNumber(0, 10),
		amp = Settings.TreeAmplitude * (strength or 1) * math.clamp(12 / math.max(size.Y, 4), 0.5, 1.4),
		active = false,
	}
	model.AncestryChanged:Connect(function(_, parent)
		if not parent then
			trees[model] = nil
		end
	end)
end

local function restoreTree(d)
	local cfs = table.create(#d.parts)
	for i = 1, #d.parts do
		cfs[i] = d.pivot * d.rel[i]
	end
	Workspace:BulkMoveTo(d.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

local function updateTrees(t)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local wind = Settings.Wind
	local axis = Vector3.new(0, 1, 0):Cross(wind) -- girar em volta disto empurra o topo a favor do vento
	if axis.Magnitude < 1e-3 then
		axis = Vector3.xAxis
	end
	axis = axis.Unit
	local gust = 0.75 + 0.5 * (math.noise(t * 0.15, 3.1) + 0.5)
	local allParts, allCfs = {}, {}
	local maxD = Settings.TreeDistance
	for _, d in pairs(trees) do
		local near = (d.pos - camPos).Magnitude < maxD
		if near then
			d.active = true
			local ph = d.phase
			local sway = (math.sin(t * 1.3 + ph) + 0.35 * math.sin(t * 2.9 + ph * 1.7)) * d.amp * gust
			-- o vento empurra um pouco mais para um lado do que para o outro
			sway += d.amp * 0.5 * gust
			local flutter = math.sin(t * 7 + ph * 3) * d.amp * 0.15
			for i, p in ipairs(d.parts) do
				local f = d.factor[i]
				local rot = CFrame.fromAxisAngle(axis, (sway + (f == 1 and flutter or 0)) * f)
				allParts[#allParts + 1] = p
				allCfs[#allCfs + 1] = d.pivot * rot * d.rel[i]
			end
		elseif d.active then
			d.active = false
			restoreTree(d)
		end
	end
	if #allParts > 0 then
		Workspace:BulkMoveTo(allParts, allCfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

--------------------------------------------------------------------------
-- NUVENS
--------------------------------------------------------------------------
local clouds = {} -- [model] = data
local half = 1800

local function bindCloud(model)
	if clouds[model] or isGroundFolder(model) then
		return
	end
	local parts, rel = {}, {}
	local ok, cf = pcall(function()
		return model:GetBoundingBox()
	end)
	if not ok then
		return
	end
	local center = CFrame.new(cf.Position)
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			if p.CanCollide then
				return -- nuvem pisável: não mexe
			end
			table.insert(parts, p)
			table.insert(rel, center:ToObjectSpace(p.CFrame))
		end
	end
	if #parts == 0 then
		return
	end
	clouds[model] = {
		parts = parts,
		rel = rel,
		base = center.Position,
		phase = rng:NextNumber(0, 10),
		speed = Settings.CloudSpeed * rng:NextNumber(0.6, 1.4),
	}
	model.AncestryChanged:Connect(function(_, parent)
		if not parent then
			clouds[model] = nil
		end
	end)
end

local function wrap(v, origin)
	return ((v - origin + half) % (half * 2)) - half + origin
end

local function updateClouds(t)
	local wind = Settings.Wind
	local allParts, allCfs = {}, {}
	for _, d in pairs(clouds) do
		local travel = wind * d.speed * t
		local p = d.base + travel
		p = Vector3.new(wrap(p.X, 0), d.base.Y + math.sin(t * 0.4 + d.phase) * 1.5, wrap(p.Z, 0))
		local cf = CFrame.new(p) * CFrame.Angles(0, math.sin(t * 0.05 + d.phase) * 0.15, 0)
		for i, part in ipairs(d.parts) do
			allParts[#allParts + 1] = part
			allCfs[#allCfs + 1] = cf * d.rel[i]
		end
	end
	if #allParts > 0 then
		Workspace:BulkMoveTo(allParts, allCfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

--------------------------------------------------------------------------
-- ONDAS
--------------------------------------------------------------------------
local islands = {}
local waves = {} -- cristas vivas
local FOAM = Color3.fromRGB(240, 250, 255)
local SEA_FOAM = Color3.fromRGB(200, 235, 255)

local function loadIslands()
	local shared = ReplicatedStorage:FindFirstChild("Shared")
	local mod = shared and shared:FindFirstChild("Ilhas")
	if not mod then
		return
	end
	local ok, Ilhas = pcall(require, mod)
	if not ok or type(Ilhas) ~= "table" or type(Ilhas.lista) ~= "table" then
		return
	end
	if Ilhas.TAMANHO_OCEANO then
		half = Ilhas.TAMANHO_OCEANO / 2
	end
	if Ilhas.NIVEL_MAR then
		Settings.SeaLevel = Ilhas.NIVEL_MAR
	end
	for _, ilha in ipairs(Ilhas.lista) do
		-- ilhas flutuantes (céu/espaço) não têm praia
		if not ilha.flutuante and not ilha.espacial and ilha.centro and ilha.raio and ilha.centro.Y <= 50 then
			table.insert(
				islands,
				{ center = ilha.centro, radius = ilha.raio, timer = rng:NextNumber(0, Settings.WaveInterval) }
			)
		end
	end
end

local function spawnCrest(island, camAngle)
	local segs = 14
	local folder = Effects.getFolder()
	local parts = {}
	local angles = {}
	local arc = Settings.WaveArc
	local mid = camAngle + rng:NextNumber(-0.4, 0.4)
	for i = 1, segs do
		local a = mid - arc + (i - 0.5) / segs * arc * 2
		local p = Effects.newPart(Vector3.new(1, 0.35, 1), FOAM, Enum.Material.SmoothPlastic)
		p.Transparency = 1
		p.Parent = folder
		parts[i] = p
		angles[i] = a
	end
	table.insert(waves, {
		island = island,
		parts = parts,
		angles = angles,
		age = 0,
		life = Settings.WaveLife,
		r0 = island.radius * rng:NextNumber(1.28, 1.4),
		r1 = island.radius * 1.0,
		broke = false,
	})
end

local function updateWaves(dt)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local sea = Settings.SeaLevel

	-- novas cristas
	if camPos.Y < sea + 260 then
		for _, isl in ipairs(islands) do
			local c = isl.center
			local flat = Vector3.new(camPos.X - c.X, 0, camPos.Z - c.Z)
			local dist = flat.Magnitude - isl.radius
			if dist < Settings.WaveDistance then
				isl.timer -= dt
				if isl.timer <= 0 then
					isl.timer = Settings.WaveInterval * rng:NextNumber(0.8, 1.25)
					spawnCrest(isl, math.atan2(flat.Z, flat.X))
				end
			end
		end
	end

	-- anima as cristas
	local allParts, allCfs = {}, {}
	local i = 1
	while i <= #waves do
		local w = waves[i]
		w.age += dt
		local a = w.age / w.life
		if a >= 1 then
			for _, p in ipairs(w.parts) do
				p:Destroy()
			end
			waves[i] = waves[#waves]
			waves[#waves] = nil
		else
			local c = w.island.center
			local r = w.r0 + (w.r1 - w.r0) * (1 - (1 - a) ^ 1.6)
			local rise = math.sin(math.min(a / 0.8, 1) * math.pi)
			local y = sea + 0.15 + rise * 0.9
			local transp = 0.25 + 0.75 * (1 - rise)
			if a > 0.8 then
				transp = 0.25 + 0.75 * ((a - 0.8) / 0.2)
			end
			local thick = 1.2 + rise * 1.6
			local segLen = (r * w.angles[1] - r * w.angles[2])
			segLen = math.abs(segLen) * 1.08
			for k, p in ipairs(w.parts) do
				local ang = w.angles[k]
				local pos = Vector3.new(c.X + math.cos(ang) * r, y, c.Z + math.sin(ang) * r)
				p.Size = Vector3.new(segLen, 0.3 + rise * 0.5, thick)
				p.Transparency = transp
				allParts[#allParts + 1] = p
				-- X do bloco tangente ao círculo
				allCfs[#allCfs + 1] = CFrame.lookAt(pos, Vector3.new(c.X, y, c.Z))
			end
			-- quebra na praia: espuma estourando
			if not w.broke and a > 0.8 then
				w.broke = true
				if Effects.distanceToCamera(Vector3.new(c.X, sea, c.Z)) < w.island.radius + 400 then
					for k = 1, #w.parts, 3 do
						local ang = w.angles[k]
						local pos = Vector3.new(c.X + math.cos(ang) * w.r1, sea + 0.5, c.Z + math.sin(ang) * w.r1)
						if (pos - camPos).Magnitude < 260 then
							Effects.burst(pos, {
								count = 3,
								color = { FOAM, SEA_FOAM },
								speed = 7,
								up = 1,
								size = 0.6,
								life = 0.7,
								gravity = 25,
								material = Enum.Material.SmoothPlastic,
								transparency = 0.2,
							})
						end
					end
				end
			end
			i += 1
		end
	end
	if #allParts > 0 then
		Workspace:BulkMoveTo(allParts, allCfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- espuminhas no mar aberto perto da câmera
local whitecapTimer = 0
local seaParams = RaycastParams.new()
seaParams.FilterType = Enum.RaycastFilterType.Include
seaParams.IgnoreWater = false

local function updateWhitecaps(dt)
	whitecapTimer -= dt
	if whitecapTimer > 0 then
		return
	end
	whitecapTimer = 0.25
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local sea = Settings.SeaLevel
	if camPos.Y > sea + 140 then
		return
	end
	local look = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.zAxis
	local d = rng:NextNumber(25, Settings.WhitecapDistance)
	local side = rng:NextNumber(-0.8, 0.8)
	local right = Vector3.new(-look.Z, 0, look.X)
	local pos = Vector3.new(camPos.X, sea, camPos.Z) + look * d + right * side * d
	-- só no mar (água do Terrain)
	seaParams.FilterDescendantsInstances = { Workspace.Terrain }
	local hit = Workspace:Raycast(pos + Vector3.new(0, 8, 0), Vector3.new(0, -12, 0), seaParams)
	if not hit or hit.Material ~= Enum.Material.Water then
		return
	end
	local p = Vector3.new(pos.X, hit.Position.Y + 0.1, pos.Z)
	Effects.ring(p, {
		color = SEA_FOAM,
		from = 1,
		to = rng:NextNumber(5, 9),
		life = 1.4,
		thickness = 0.12,
		transparency = 0.5,
		material = Enum.Material.SmoothPlastic,
	})
	Effects.burst(p, {
		count = 2,
		color = FOAM,
		speed = 4,
		up = 1,
		size = 0.5,
		life = 0.6,
		gravity = 15,
		material = Enum.Material.SmoothPlastic,
		transparency = 0.3,
	})
end

--------------------------------------------------------------------------
-- Início
--------------------------------------------------------------------------
local function consider(inst)
	if not inst:IsA("Model") then
		return
	end
	-- por nome, só decoração do mapa (nunca monstros com o mesmo nome)
	local mapa = Workspace:FindFirstChild("Mapa")
	local byName = mapa ~= nil
		and inst:IsDescendantOf(mapa)
		and inst:GetAttribute("Locomocao") == nil
		and not CollectionService:HasTag(inst, "Monstro")
	local strength = byName and Settings.TreeNames[inst.Name] or nil
	if strength or CollectionService:HasTag(inst, Settings.TreeTag) then
		task.defer(bindTree, inst, strength or 1)
	elseif (byName and inst.Name == Settings.CloudName) or CollectionService:HasTag(inst, Settings.CloudTag) then
		task.defer(bindCloud, inst)
	end
end

function WorldAnimator.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true
	loadIslands()

	-- vento global: mexe as nuvens dinâmicas do Terrain e partículas com vento
	pcall(function()
		Workspace.GlobalWind = Settings.Wind * 10
	end)
	-- ondas um pouco maiores no mar do Terrain (só visual, só neste cliente)
	pcall(function()
		local terrain = Workspace.Terrain
		terrain.WaterWaveSize = math.max(terrain.WaterWaveSize, 0.4)
		terrain.WaterWaveSpeed = math.max(terrain.WaterWaveSpeed, 14)
	end)

	for _, d in ipairs(Workspace:GetDescendants()) do
		consider(d)
	end
	Workspace.DescendantAdded:Connect(consider)
	CollectionService:GetInstanceAddedSignal(Settings.TreeTag):Connect(consider)
	CollectionService:GetInstanceAddedSignal(Settings.CloudTag):Connect(consider)

	local treeAcc, cloudAcc = 0, 0
	local clock0 = os.clock()
	RunService.Heartbeat:Connect(function(dt)
		local t = os.clock() - clock0
		treeAcc += dt
		cloudAcc += dt
		if treeAcc >= 1 / Settings.TreeHz then
			treeAcc = 0
			updateTrees(t)
		end
		if cloudAcc >= 1 / Settings.CloudHz then
			cloudAcc = 0
			updateClouds(t)
		end
		updateWaves(math.min(dt, 0.1))
		updateWhitecaps(dt)
	end)
end

return WorldAnimator
