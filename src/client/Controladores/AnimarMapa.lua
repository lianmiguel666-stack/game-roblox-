-- AnimarMapa.lua (cliente) — gira as gemas/troféus ("Girar") e faz o ovo da barraca flutuar ("Flutuar").
-- Roda só no seu computador e só nas peças perto da câmera: não pesa o servidor nem a internet.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local DISTANCIA = 250 -- longe disso a peça fica parada
local camera = workspace.CurrentCamera
local bases = {}
local girar, flutuar = {}, {}

local function ligar(lista, tag)
	local function add(p) if p:IsA("BasePart") then lista[p] = true end end
	for _, p in ipairs(CollectionService:GetTagged(tag)) do add(p) end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(p) lista[p] = nil; bases[p] = nil end)
end
ligar(girar, "Girar")
ligar(flutuar, "Flutuar")

local acumulado = 0
RunService.RenderStepped:Connect(function(dt)
	acumulado += dt
	if acumulado < 1 / 30 then return end -- 30 vezes por segundo já fica suave
	acumulado = 0
	local t = os.clock()
	local cam = camera.CFrame.Position
	for p in pairs(girar) do
		if p.Parent then
			if not bases[p] then bases[p] = p.CFrame end
			if (bases[p].Position - cam).Magnitude < DISTANCIA then
				p.CFrame = bases[p] * CFrame.Angles(0, t * 1.2 % (math.pi * 2), 0)
			end
		else
			girar[p] = nil; bases[p] = nil
		end
	end
	for p in pairs(flutuar) do
		if p.Parent then
			if not bases[p] then bases[p] = p.CFrame end
			if (bases[p].Position - cam).Magnitude < DISTANCIA then
				p.CFrame = bases[p] * CFrame.new(0, math.sin(t * 2) * 0.6, 0) * CFrame.Angles(0, math.sin(t) * 0.3, 0)
			end
		else
			flutuar[p] = nil; bases[p] = nil
		end
	end
end)

return {}
