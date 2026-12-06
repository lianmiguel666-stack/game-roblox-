-- Pincel.lua (cliente) — com o Pincel na mão:
--   • modo PINTAR (padrão): clique/toque num bloco do chão para pintar com a cor escolhida
--   • modo QUEBRAR: aperte G (ou o botão ⛏️ no painel) e clique para quebrar o bloco
-- O servidor (Servicos/Blocos.lua) confere a distância e faz de verdade; aqui só mandamos o pedido,
-- mostramos o painel de cores e os efeitos (respingos de tinta / pedacinhos).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local LARG = Config.BLOCOS.TAMANHO or 8
local ALT = Config.BLOCOS.ALTURA or 4

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local Pic = {}
local T = require(script.Parent.Parent.UI.Tema)
local CORES = Config.CORES_PINCEL or { { nome = "Vermelho", cor = Color3.fromRGB(240, 70, 70) } }
Pic.cor = 1          -- índice em Config.CORES_PINCEL (0 = borracha)
Pic.modo = "Pintar"  -- "Pintar" ou "Quebrar"
Pic.ferramenta = nil -- o Pincel que está na mão agora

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

-- caixinha que mostra qual bloco vai ser pintado/quebrado
local selecao = Instance.new("SelectionBox")
selecao.Name = "MiraPincel"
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
	-- o pincel sempre mexe no bloco de CIMA da coluna: acha o topo com um raio de cima para baixo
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

-- respingos de tinta
local function respingos(pos, cor)
	for _ = 1, 9 do
		local p = Instance.new("Part")
		local t = 0.35 + math.random() * 0.4
		p.Size = Vector3.new(t, t, t)
		p.Shape = Enum.PartType.Ball
		p.Color = cor
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CFrame = CFrame.new(pos + Vector3.new((math.random() - 0.5) * 3, 0.6, (math.random() - 0.5) * 3))
		p.AssemblyLinearVelocity = Vector3.new((math.random() - 0.5) * 16, 10 + math.random() * 10, (math.random() - 0.5) * 16)
		p.Parent = workspace
		Debris:AddItem(p, 0.9)
	end
end

local function corAtual()
	if Pic.cor == 0 then return Color3.new(1, 1, 1) end
	return CORES[Pic.cor].cor
end

---------------------------------------------------------------------
-- PAINEL DO PINCEL (aparece no lado direito quando o pincel está na mão)
---------------------------------------------------------------------
local gui = T.gui("Pincel", 7)
local CEL, ESP = 38, 6
local nCores = #CORES + 1 -- + borracha
local linhas = math.ceil(nCores / 2)
local painel = T.novo("Frame", { Size = UDim2.fromOffset(CEL * 2 + ESP * 3, 50 + 52 + linhas * (CEL + ESP) + ESP), Position = UDim2.new(1, -12, 0.58, 0), AnchorPoint = Vector2.new(1, 0.5),
	BackgroundColor3 = T.cores.fundo, BackgroundTransparency = 0.08, Visible = false, Parent = gui })
T.canto(painel, 14)
T.borda(painel, T.cores.escuro, 3)
local escPainel = T.escala(painel)
local tituloP = T.novo("TextLabel", { Size = UDim2.new(1, -8, 0, 26), Position = UDim2.fromOffset(4, 4), Text = "🎨 Pincel", TextSize = 20, Font = T.FONTE, TextColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Parent = painel })
local amostra = T.novo("Frame", { Size = UDim2.new(1, -16, 0, 12), Position = UDim2.fromOffset(8, 32), BackgroundColor3 = corAtual(), Parent = painel })
T.canto(amostra, 6)
T.borda(amostra, T.cores.escuro, 2)
local botaoModo -- definido abaixo
local celulas = {}

local function atualizar()
	amostra.BackgroundColor3 = corAtual()
	for i, c in pairs(celulas) do
		local sel = (i == Pic.cor) and Pic.modo == "Pintar"
		c.borda.Color = sel and Color3.new(1, 1, 1) or T.cores.escuro
		c.borda.Thickness = sel and 4 or 2
	end
	if botaoModo then
		if Pic.modo == "Quebrar" then
			botaoModo.Text = "⛏️ Quebrar"
			botaoModo.BackgroundColor3 = T.cores.laranja
		else
			botaoModo.Text = "🎨 Pintar"
			botaoModo.BackgroundColor3 = T.cores.verde
		end
	end
	tituloP.Text = Pic.modo == "Quebrar" and "⛏️ Quebrar" or (Pic.cor == 0 and "🧽 Borracha" or "🎨 " .. CORES[Pic.cor].nome)
	-- pinta a ponta do pincel na mão
	local tool = Pic.ferramenta
	local tinta = tool and tool:FindFirstChild("Tinta")
	if tinta then tinta.Color = Pic.cor == 0 and Color3.fromRGB(245, 225, 170) or corAtual() end
	selecao.Color3 = Pic.modo == "Quebrar" and Color3.fromRGB(255, 90, 60) or corAtual()
	selecao.SurfaceColor3 = selecao.Color3
	if tool then tool:SetAttribute("Modo", Pic.modo) end
end

function Pic.trocarModo(modo)
	Pic.modo = modo or (Pic.modo == "Pintar" and "Quebrar" or "Pintar")
	T.som("clique", 0.3, Pic.modo == "Quebrar" and 0.8 or 1.2)
	atualizar()
end

botaoModo = T.botao({ Size = UDim2.new(1, -ESP * 2, 0, 44), Position = UDim2.fromOffset(ESP, 50), Text = "🎨 Pintar", TextSize = 18, Font = T.FONTE, TextColor3 = Color3.new(1, 1, 1), Parent = painel }, T.cores.verde, function()
	Pic.trocarModo()
end)
T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 12), Position = UDim2.new(0, 0, 1, -2), Text = "tecla G", TextSize = 11, Font = T.FONTE, TextColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Parent = botaoModo })

for i = 1, nCores do
	local idx = (i <= #CORES) and i or 0
	local col, lin = (i - 1) % 2, math.floor((i - 1) / 2)
	local b = T.novo("TextButton", { Size = UDim2.fromOffset(CEL, CEL), Position = UDim2.fromOffset(ESP + col * (CEL + ESP), 102 + lin * (CEL + ESP)),
		BackgroundColor3 = idx == 0 and Color3.fromRGB(235, 235, 240) or CORES[idx].cor, BackgroundTransparency = 0, Text = idx == 0 and "🧽" or "", TextSize = 22, AutoButtonColor = false, Parent = painel })
	T.canto(b, 9)
	local borda = T.borda(b, T.cores.escuro, 2)
	if not borda then borda = b:FindFirstChildOfClass("UIStroke") end
	celulas[idx] = { b = b, borda = borda }
	b.Activated:Connect(function()
		Pic.cor = idx
		Pic.modo = "Pintar"
		T.som("clique", 0.3, 1 + i * 0.03)
		local esc = T.escala(b)
		esc.Scale = 0.8
		T.tween(esc, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		atualizar()
	end)
end
atualizar()

-- o painel acompanha o tamanho do HUD compacto
do
	local okHud, Hud = pcall(require, script.Parent.Parent.UI.Hud)
	if okHud and type(Hud) == "table" and Hud.aoLayout then
		local function seguir(area)
			if type(area) == "table" and area.escala then escPainel.Scale = math.clamp(area.escala, 0.7, 1.1) end
		end
		Hud.aoLayout.Event:Connect(seguir)
		seguir(Hud.area)
	end
end

UIS.InputBegan:Connect(function(input, processado)
	if processado or not Pic.ferramenta then return end
	if input.KeyCode == Enum.KeyCode.G then Pic.trocarModo() end
end)

local function ligar(tool)
	if tool:GetAttribute("_ligada") then return end
	tool:SetAttribute("_ligada", true)
	local conMira
	tool.Equipped:Connect(function()
		Pic.ferramenta = tool
		local m = tool:GetAttribute("Modo")
		if m == "Quebrar" or m == "Pintar" then Pic.modo = m end
		atualizar()
		painel.Visible = true
		escPainel.Scale = escPainel.Scale -- mantém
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
		painel.Visible = false
		if Pic.ferramenta == tool then Pic.ferramenta = nil end
	end)
	-- o poder Quebra-Tudo muda o modo direto na ferramenta
	tool:GetAttributeChangedSignal("Modo"):Connect(function()
		local m = tool:GetAttribute("Modo")
		if Pic.ferramenta == tool and (m == "Quebrar" or m == "Pintar") and m ~= Pic.modo then
			Pic.modo = m
			atualizar()
		end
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
			anim.Value = Pic.modo == "Quebrar" and "Slash" or "Lunge"
			anim.Parent = tool
		end
		if Pic.modo == "Quebrar" then
			Net.get("QuebrarBloco"):FireServer(p, pos, normal)
			pedacinhos(centroBloco, p.Color)
			Pic.ultimoLocal = centroBloco
		else
			Net.get("PintarBloco"):FireServer(p, pos, normal, Pic.cor)
			respingos(centroBloco + Vector3.new(0, ALT / 2, 0), corAtual())
			T.som("clique", 0.2, 1.4 + math.random() * 0.3)
		end
	end)
end

local function olharMochila(container)
	if not container then return end
	for _, t in ipairs(container:GetChildren()) do
		if t:IsA("Tool") and t.Name == "Pincel" then ligar(t) end
	end
	container.ChildAdded:Connect(function(t)
		if t:IsA("Tool") and t.Name == "Pincel" then ligar(t) end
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

-- respingos quando OUTRO jogador pinta um bloco perto de você
Net.get("BlocoPintado").OnClientEvent:Connect(function(pos, cor, quem)
	if quem == player.UserId then return end -- o meu já mostrou na hora
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp and (hrp.Position - pos).Magnitude < 200 then respingos(pos, cor) end
end)

return Pic
