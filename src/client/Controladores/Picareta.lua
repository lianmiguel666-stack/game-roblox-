-- Picareta.lua (cliente) — com a Picareta na mão, clique/toque num bloco do chão para quebrar.
-- O servidor (Servicos/Blocos.lua) confere a distância e quebra de verdade; aqui só mandamos o pedido
-- e mostramos os pedacinhos voando.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local LARG = Config.BLOCOS.TAMANHO or 8
local ALT = Config.BLOCOS.ALTURA or 4

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local Pic = {}

local NORMAIS = {
	[Enum.NormalId.Top] = Vector3.new(0, 1, 0), [Enum.NormalId.Bottom] = Vector3.new(0, -1, 0),
	[Enum.NormalId.Front] = Vector3.new(0, 0, -1), [Enum.NormalId.Back] = Vector3.new(0, 0, 1),
	[Enum.NormalId.Left] = Vector3.new(-1, 0, 0), [Enum.NormalId.Right] = Vector3.new(1, 0, 0),
}

local function pastaBlocos()
	local mapa = workspace:FindFirstChild("Mapa")
	local chao = mapa and mapa:FindFirstChild("Chao")
	return chao and chao:FindFirstChild("Blocos")
end

local function ehBloco(p)
	local pasta = pastaBlocos()
	return p and pasta and p:IsDescendantOf(pasta)
end

-- caixinha que mostra qual bloco vai quebrar
local selecao = Instance.new("SelectionBox")
selecao.Name = "MiraPicareta"
selecao.LineThickness = 0.08
selecao.Color3 = Color3.fromRGB(255, 255, 255)
selecao.SurfaceTransparency = 0.85
selecao.SurfaceColor3 = Color3.fromRGB(255, 255, 255)
local alvoBox = Instance.new("Part")
alvoBox.Name = "MiraBloco"
alvoBox.Anchored = true
alvoBox.CanCollide = false
alvoBox.CanQuery = false
alvoBox.CanTouch = false
alvoBox.Transparency = 1
alvoBox.Size = Vector3.new(LARG + 0.05, ALT + 0.05, LARG + 0.05)
selecao.Adornee = alvoBox

local function blocoMirado()
	local p = mouse.Target
	if not ehBloco(p) then return nil end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local pos = mouse.Hit.Position
	if not hrp or (hrp.Position - pos).Magnitude > 20 then return nil end
	local normalLocal = NORMAIS[mouse.TargetSurface] or Vector3.yAxis
	local normal = p.CFrame:VectorToWorldSpace(normalLocal)
	local dentro = pos - normal * 0.5
	local centro = Vector3.new(math.floor(dentro.X / LARG) * LARG + LARG / 2, 0, math.floor(dentro.Z / LARG) * LARG + LARG / 2)
	-- a picareta sempre tira o bloco de CIMA da coluna: acha o topo com um raio de cima para baixo
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { pastaBlocos() }
	local r = workspace:Raycast(Vector3.new(centro.X, pos.Y + 30, centro.Z), Vector3.new(0, -60, 0), params)
	local topo = r and r.Position.Y or (p.Position.Y + p.Size.Y / 2)
	return p, pos, normal, Vector3.new(centro.X, topo - ALT / 2, centro.Z)
end

local function pedacinhos(pos, cor)
	cor = cor or Color3.fromRGB(140, 110, 80)
	for _ = 1, 7 do
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.7, 0.7, 0.7)
		p.Color = cor:Lerp(Color3.new(0, 0, 0), math.random() * 0.25)
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CFrame = CFrame.new(pos + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2)
			* CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		p.AssemblyLinearVelocity = Vector3.new((math.random() - 0.5) * 22, 14 + math.random() * 12, (math.random() - 0.5) * 22)
		p.Parent = workspace
		Debris:AddItem(p, 1.2)
	end
end

local function ligar(tool)
	if tool:GetAttribute("_ligada") then return end
	tool:SetAttribute("_ligada", true)
	local conMira
	tool.Equipped:Connect(function()
		alvoBox.Parent = workspace
		selecao.Parent = player:WaitForChild("PlayerGui")
		conMira = game:GetService("RunService").RenderStepped:Connect(function()
			local p, _, _, centroBloco = blocoMirado()
			if p then
				alvoBox.CFrame = CFrame.new(centroBloco)
				selecao.Visible = true
			else
				selecao.Visible = false
			end
		end)
	end)
	tool.Unequipped:Connect(function()
		if conMira then conMira:Disconnect() conMira = nil end
		selecao.Visible = false
	end)
	tool.Activated:Connect(function()
		local p, pos, normal, centroBloco = blocoMirado()
		if not p then return end
		-- animação simples de bater
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			local anim = tool:FindFirstChild("toolanim") or Instance.new("StringValue")
			anim.Name = "toolanim"
			anim.Value = "Slash"
			anim.Parent = tool
		end
		Net.get("QuebrarBloco"):FireServer(p, pos, normal)
		pedacinhos(centroBloco, p.Color)
		Pic.ultimoLocal = centroBloco
	end)
end

local function olharMochila(container)
	if not container then return end
	for _, t in ipairs(container:GetChildren()) do
		if t:IsA("Tool") and t.Name == "Picareta" then ligar(t) end
	end
	container.ChildAdded:Connect(function(t)
		if t:IsA("Tool") and t.Name == "Picareta" then ligar(t) end
	end)
end

olharMochila(player:WaitForChild("Backpack"))
player.CharacterAdded:Connect(function(char)
	olharMochila(player:WaitForChild("Backpack"))
	olharMochila(char)
end)
if player.Character then olharMochila(player.Character) end

-- pedacinhos quando QUALQUER jogador quebra um bloco
Net.get("BlocoQuebrado").OnClientEvent:Connect(function(pos, cor)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if Pic.ultimoLocal and (Pic.ultimoLocal - pos).Magnitude < 3 then return end -- o meu já mostrou na hora
	if hrp and (hrp.Position - pos).Magnitude < 200 then pedacinhos(pos, cor) end
end)

return Pic
