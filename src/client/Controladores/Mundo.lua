-- Mundo.lua — interações com o mundo: prompts que abrem telas, clicar em monstros
-- selvagens (captura) e no seu monstro líder (treino), e convites de PvP.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local T = require(script.Parent.Parent.UI.Tema)
local Hud = require(script.Parent.Parent.UI.Hud)
local N = require(script.Parent.Parent.UI.Notificacoes)
local Lojas = require(script.Parent.Parent.UI.Lojas)
local Ovos = require(script.Parent.Parent.UI.Ovos)
local Pets = require(script.Parent.Pets)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local Mundo = {}

-- prompts que só abrem interface
ProximityPromptService.PromptTriggered:Connect(function(prompt, quem)
	if quem ~= player then return end
	local acao = prompt:GetAttribute("Acao")
	if acao == "Loja" then
		T.paineis.Loja.abrir()
	elseif acao == "Passes" then
		T.paineis.Passes.abrir()
	elseif acao == "Renascer" then
		Lojas.abrirRenascer()
	elseif acao == "Ovo" then
		Ovos.abrir(prompt:GetAttribute("Ilha"))
	elseif acao == "Viagem" then
		Lojas.abrirViagem()
	end
end)

-- esconde o prompt de "Desafiar" do seu próprio personagem
local function esconderMeuPrompt(char)
	local hrp = char:WaitForChild("HumanoidRootPart", 10)
	if not hrp then return end
	local pp = hrp:WaitForChild("DesafioPvP", 15)
	if pp then pp.Enabled = false end
	local pt = hrp:WaitForChild("TrocaPrompt", 15)
	if pt then pt.Enabled = false end
end
player.CharacterAdded:Connect(esconderMeuPrompt)
if player.Character then task.spawn(esconderMeuPrompt, player.Character) end

-- clicar/tocar no mundo
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local function clicarMundo(posTela)
	if player:GetAttribute("EmBatalha") then return end
	local raio = camera:ViewportPointToRay(posTela.X, posTela.Y)
	params.FilterDescendantsInstances = { player.Character }
	local r = workspace:Raycast(raio.Origin, raio.Direction * 250, params)
	if not r then return end
	local meu = Pets.ehMeuPet(r.Instance)
	if meu then
		Hud.treinar(Vector2.new(posTela.X, posTela.Y))
		return
	end
	local a = r.Instance
	while a and a ~= workspace do
		if a:IsA("Model") and a:GetAttribute("Selvagem") then
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp and a.PrimaryPart and (hrp.Position - a.PrimaryPart.Position).Magnitude <= Config.CAPTURA_DISTANCIA + 6 then
				Net.get("TentarCaptura"):FireServer(a)
			else
				N.mostrar("Chegue mais perto para capturar!", "info", 2)
			end
			return
		end
		a = a.Parent
	end
end

UserInputService.InputBegan:Connect(function(input, processado)
	if processado then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		clicarMundo(input.Position)
	end
end)

---------------------------------------------------------------------
-- CONVITE DE PVP
---------------------------------------------------------------------
local gui = Hud.gui
Net.get("PvPConvite").OnClientEvent:Connect(function(de)
	local f = T.novo("Frame", { Size = UDim2.fromOffset(380, 150), Position = UDim2.new(0.5, 0, 0, 120), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = T.cores.fundo, ZIndex = 40, Parent = gui })
	T.canto(f, 16)
	T.borda(f, T.cores.vermelho, 4)
	T.novo("TextLabel", { Size = UDim2.new(1, -20, 0, 44), Position = UDim2.fromOffset(10, 8), Text = "⚔️ " .. de.DisplayName .. " te desafiou!", ZIndex = 41, Parent = f })
	local tempo = T.novo("TextLabel", { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 52), Text = "", TextColor3 = Color3.fromRGB(220, 210, 255), ZIndex = 41, Parent = f })
	local respondeu = false
	local function responder(sim)
		if respondeu then return end
		respondeu = true
		Net.get("PvPResposta"):FireServer(sim)
		f:Destroy()
	end
	T.botao({ Size = UDim2.new(0.5, -15, 0, 50), Position = UDim2.new(0, 10, 1, -60), Text = "Aceitar", ZIndex = 41, Parent = f }, T.cores.verde, function() responder(true) end)
	T.botao({ Size = UDim2.new(0.5, -15, 0, 50), Position = UDim2.new(0.5, 5, 1, -60), Text = "Recusar", ZIndex = 41, Parent = f }, T.cores.vermelho, function() responder(false) end)
	local esc = T.escala(f)
	esc.Scale = 0.4
	T.tween(esc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	for s = Config.BATALHA.CONVITE_PVP_TEMPO, 1, -1 do
		if respondeu then return end
		tempo.Text = "Responda em " .. s .. "s"
		task.wait(1)
	end
	if not respondeu then
		respondeu = true
		f:Destroy()
	end
end)

return Mundo
