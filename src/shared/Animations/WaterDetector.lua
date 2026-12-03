-- WaterDetector.lua
-- Descobre se uma posição está na água: água do Terrain (natação nativa do Roblox)
-- ou Parts marcadas como água (tag "Agua" ou nome com "agua"/"water"/...).
--
-- WaterDetector.query(pos, ignoreList) -> nil | {
--     kind = "terrain" | "part",
--     surfaceY = number,   -- altura da superfície
--     depth = number,      -- profundidade até o chão naquele ponto (aprox.)
--     part = BasePart?,    -- a Part de água (se kind == "part")
--     color = Color3,
-- }

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Config)

local WaterDetector = {}

local waterParts = {} -- [BasePart] = true
local initialized = false

local function isWaterName(name)
	local lower = string.lower(name)
	for _, m in ipairs(Config.Water.NameMatches) do
		-- nomes curtos ("mar", "rio") precisam bater exatamente ou como palavra inicial
		if #m <= 3 then
			if lower == m or string.sub(lower, 1, #m + 1) == m .. "_" then
				return true
			end
		elseif string.find(lower, m, 1, true) then
			return true
		end
	end
	return false
end

local function consider(inst)
	if not inst:IsA("BasePart") or inst:IsA("Terrain") then
		return
	end
	if inst:GetAttribute("Agua") == false then
		return
	end
	if
		CollectionService:HasTag(inst, Config.Water.Tag)
		or inst:GetAttribute("Agua") == true
		or isWaterName(inst.Name)
	then
		if waterParts[inst] then
			return
		end
		waterParts[inst] = true
		inst.AncestryChanged:Connect(function(_, parent)
			if not parent then
				waterParts[inst] = nil
			end
		end)
	end
end

function WaterDetector.init()
	if initialized then
		return
	end
	initialized = true
	for _, p in ipairs(CollectionService:GetTagged(Config.Water.Tag)) do
		consider(p)
	end
	CollectionService:GetInstanceAddedSignal(Config.Water.Tag):Connect(consider)
	for _, d in ipairs(Workspace:GetDescendants()) do
		consider(d)
	end
	Workspace.DescendantAdded:Connect(consider)
end

-- Registra manualmente uma Part como água
function WaterDetector.register(part)
	WaterDetector.init()
	part:SetAttribute("Agua", true)
	consider(part)
end

local function worldHalfHeight(part)
	local cf, s = part.CFrame, part.Size
	if part:IsA("Part") and part.Shape == Enum.PartType.Cylinder then
		-- cilindro: eixo em X, raio = min(Y,Z)/2
		local r = math.min(s.Y, s.Z) / 2
		local ax = math.abs(cf.RightVector.Y)
		return ax * s.X / 2 + math.sqrt(math.max(0, 1 - ax * ax)) * r
	end
	return (math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z) / 2
end

-- O ponto (em XZ) está dentro da "pegada" da Part?
local function insideFootprint(part, pos)
	local lp = part.CFrame:PointToObjectSpace(pos)
	local s = part.Size
	if part:IsA("Part") and part.Shape == Enum.PartType.Cylinder then
		local r = math.min(s.Y, s.Z) / 2
		local axisUp = math.abs(part.CFrame.RightVector.Y) > 0.7
		if axisUp then
			return lp.Y * lp.Y + lp.Z * lp.Z <= r * r
		end
		return math.abs(lp.X) <= s.X / 2 and math.abs(lp.Z) <= r
	elseif part:IsA("Part") and part.Shape == Enum.PartType.Ball then
		local r = s.X / 2
		return lp.X * lp.X + lp.Z * lp.Z <= r * r
	end
	-- Bloco: projeta nos eixos horizontais da part
	return math.abs(lp.X) <= s.X / 2 + 0.01 and math.abs(lp.Z) <= s.Z / 2 + 0.01 and math.abs(lp.Y) <= s.Y / 2 + 50
end

local floorParams = RaycastParams.new()
floorParams.FilterType = Enum.RaycastFilterType.Exclude
floorParams.IgnoreWater = true

local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
terrainParams.IgnoreWater = false

local function depthBelow(surfacePos, ignore)
	local list = { Effects = Workspace:FindFirstChild("EfeitosAnimacao") }
	local filter = {}
	for p in pairs(waterParts) do
		filter[#filter + 1] = p
	end
	if list.Effects then
		filter[#filter + 1] = list.Effects
	end
	if ignore then
		for _, i in ipairs(ignore) do
			filter[#filter + 1] = i
		end
	end
	floorParams.FilterDescendantsInstances = filter
	local hit = Workspace:Raycast(surfacePos + Vector3.new(0, 0.05, 0), Vector3.new(0, -60, 0), floorParams)
	if hit then
		return surfacePos.Y - hit.Position.Y
	end
	return 60
end

function WaterDetector.query(pos, ignore)
	WaterDetector.init()

	-- 1) Parts de água
	local best
	for part in pairs(waterParts) do
		if part.Parent and insideFootprint(part, pos) then
			local top = part.Position.Y + worldHalfHeight(part)
			-- só conta se o ponto está abaixo da superfície e não muito abaixo da part
			if pos.Y <= top + 0.25 and pos.Y >= top - 80 then
				if not best or top > best.surfaceY then
					best = { kind = "part", part = part, surfaceY = top, color = part.Color }
				end
			end
		end
	end
	if best then
		best.depth = depthBelow(Vector3.new(pos.X, best.surfaceY, pos.Z), ignore)
		return best
	end

	-- 2) Água do Terrain
	local terrain = Workspace.Terrain
	terrainParams.FilterDescendantsInstances = { terrain }
	local origin = pos + Vector3.new(0, 40, 0)
	local hit = Workspace:Raycast(origin, Vector3.new(0, -80, 0), terrainParams)
	if hit and hit.Material == Enum.Material.Water and hit.Position.Y >= pos.Y - 0.25 then
		local surfaceY = hit.Position.Y
		floorParams.FilterDescendantsInstances = ignore or {}
		local floorHit = Workspace:Raycast(Vector3.new(pos.X, surfaceY, pos.Z), Vector3.new(0, -60, 0), floorParams)
		return {
			kind = "terrain",
			surfaceY = surfaceY,
			depth = floorHit and (surfaceY - floorHit.Position.Y) or 60,
			color = terrain.WaterColor,
		}
	end
	return nil
end

return WaterDetector
