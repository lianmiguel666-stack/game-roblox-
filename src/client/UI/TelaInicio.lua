-- TelaInicio.lua — tela de início do Monster CLICK (estilo da capa: terror vermelho e roxo)
-- Aparece por baixo da tela de carregamento; a câmera passeia pelo Prado e 3 monstros giram.
-- Botões: JOGAR, PASSES e COMO JOGAR.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ilhas = require(Shared.Ilhas)
local T = require(script.Parent.Tema)
local N = require(script.Parent.Notificacoes)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local Tela = {}
Tela.aberta = true

local VERMELHO = Color3.fromRGB(255, 40, 60)
local ROXO = Color3.fromRGB(150, 50, 230)
local ESCURO = Color3.fromRGB(14, 4, 12)

local gui = T.gui("TelaInicio", 90)

-- fundo: vinheta escura + gradiente vermelho/roxo semitransparente (o mapa aparece atrás)
local fundo = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = ESCURO, BackgroundTransparency = 0.25, Parent = gui })
local grad = T.gradiente(fundo, Color3.fromRGB(120, 0, 20), Color3.fromRGB(50, 10, 90), 35)
grad.Transparency = NumberSequence.new(0.15, 0.35)
local vinheta = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, ZIndex = 2, Parent = fundo })
local gv = T.gradiente(vinheta, Color3.new(0, 0, 0), Color3.new(0, 0, 0), 90)
gv.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.35, 1), NumberSequenceKeypoint.new(0.7, 1), NumberSequenceKeypoint.new(1, 0.1) })

-- cubinhos flutuando
local cubos = {}
for i = 1, 26 do
	local s = math.random(10, 34)
	local c = T.novo("Frame", { Size = UDim2.fromOffset(s, s), Position = UDim2.fromScale(math.random(), math.random()), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = (i % 3 == 0) and ROXO or VERMELHO, BackgroundTransparency = 0.55, Rotation = math.random(0, 90), ZIndex = 3, Parent = fundo })
	T.canto(c, 4)
	cubos[i] = { f = c, vel = math.random(15, 45) / 1000, giro = math.random(-60, 60), x = c.Position.X.Scale, y = c.Position.Y.Scale }
end

-- monstros girando (viewports)
local area = T.novo("Frame", { Size = UDim2.fromScale(1, 0.5), Position = UDim2.fromScale(0.5, 0.56), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 4, Parent = fundo })
local vps = {}
local function montarMonstros()
	local ok, Monstros = pcall(require, Shared.MonstrosAdapter)
	if not ok then return end
	local lista = Monstros.lista()
	if #lista == 0 then return end
	local posicoes = {
		{ UDim2.fromScale(0.16, 0.55), UDim2.fromScale(0.3, 0.9), 2 },
		{ UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.42, 1.1), 3 },
		{ UDim2.fromScale(0.84, 0.55), UDim2.fromScale(0.3, 0.9), 2 },
	}
	for i, pdef in ipairs(posicoes) do
		local id = lista[math.random(1, #lista)]
		local okM, m = pcall(Monstros.construir, id, pdef[3], CFrame.new(0, 0, 0), { brilhante = (i == 2 and math.random() < 0.3) })
		if okM and m then
			local holder = T.novo("Frame", { Size = pdef[2], Position = pdef[1], AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 4, Parent = area })
			local asp = Instance.new("UIAspectRatioConstraint"); asp.AspectRatio = 1; asp.Parent = holder
			local vp = T.viewport(holder, m, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4 })
			vp.vp.Ambient = Color3.fromRGB(150, 90, 120)
			vp.vp.LightColor = Color3.fromRGB(255, 200, 210)
			vp.angulo = (i - 2) * 0.9
			table.insert(vps, { vp = vp, holder = holder, fase = i })
		end
	end
end
task.spawn(montarMonstros)

-- título
local titulo = T.novo("TextLabel", { Size = UDim2.fromScale(0.9, 0.2), Position = UDim2.fromScale(0.5, 0.16), AnchorPoint = Vector2.new(0.5, 0.5),
	Text = "MONSTER CLICK", Font = Enum.Font.Creepster, TextColor3 = Color3.fromRGB(255, 235, 235), TextStrokeTransparency = 1, ZIndex = 6, Parent = fundo })
T.limiteTexto(titulo, 140)
local gt = T.gradiente(titulo, Color3.fromRGB(255, 70, 80), Color3.fromRGB(170, 70, 255), 90)
local contorno = Instance.new("UIStroke")
contorno.Color = Color3.fromRGB(30, 0, 10)
contorno.Thickness = 5
contorno.Parent = titulo
-- sombra brilhante atrás do título
local brilhoT = T.novo("TextLabel", { Size = titulo.Size, Position = titulo.Position + UDim2.fromOffset(0, 6), AnchorPoint = titulo.AnchorPoint,
	Text = titulo.Text, Font = titulo.Font, TextColor3 = VERMELHO, TextTransparency = 0.55, TextStrokeTransparency = 1, ZIndex = 5, Parent = fundo })
T.limiteTexto(brilhoT, 140)
local sub = T.novo("TextLabel", { Size = UDim2.fromScale(0.7, 0.05), Position = UDim2.fromScale(0.5, 0.275), AnchorPoint = Vector2.new(0.5, 0.5),
	Text = "👆 CLIQUE • 🎯 CAPTURE • 🧬 EVOLUA • ⚔️ BATALHE", TextColor3 = Color3.fromRGB(255, 210, 220), ZIndex = 6, Parent = fundo })
T.limiteTexto(sub, 30)

-- botões
local base = T.novo("Frame", { Size = UDim2.fromScale(0.5, 0.2), Position = UDim2.fromScale(0.5, 0.88), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 7, Parent = fundo })
local limite = Instance.new("UISizeConstraint"); limite.MaxSize = Vector2.new(560, 170); limite.Parent = base
local jogar
local function fechar()
	if not Tela.aberta then return end
	Tela.aberta = false
	T.som("sucesso", 0.6, 0.9)
	T.tween(fundo, 0.5, { BackgroundTransparency = 1 })
	for _, d in ipairs(fundo:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") then T.tween(d, 0.4, { TextTransparency = 1, BackgroundTransparency = 1 }) end
		if d:IsA("Frame") then T.tween(d, 0.4, { BackgroundTransparency = 1 }) end
		if d:IsA("ViewportFrame") then T.tween(d, 0.4, { ImageTransparency = 1 }) end
		if d:IsA("UIStroke") then T.tween(d, 0.4, { Transparency = 1 }) end
	end
	-- devolve a câmera e o controle
	camera.CameraType = Enum.CameraType.Custom
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then camera.CameraSubject = hum end
	pcall(function() require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls():Enable() end)
	task.delay(0.6, function() gui:Destroy() end)
	N.titulo("BEM-VINDO!", "Clique em TREINAR para evoluir seu monstro", VERMELHO, 3)
end
jogar = T.botao({ Size = UDim2.fromScale(0.62, 0.62), Position = UDim2.fromScale(0.5, 0), AnchorPoint = Vector2.new(0.5, 0), Text = "▶  JOGAR", ZIndex = 8, Parent = base }, VERMELHO, fechar)
T.limiteTexto(jogar, 54)
local passes = T.botao({ Size = UDim2.fromScale(0.36, 0.32), Position = UDim2.fromScale(0.3, 0.98), AnchorPoint = Vector2.new(0.5, 1), Text = "👑 PASSES", ZIndex = 8, Parent = base }, ROXO, function()
	fechar()
	task.delay(0.7, function() if T.paineis.Passes then T.paineis.Passes.abrir() end end)
end)
T.limiteTexto(passes, 28)
local comoJogar = T.botao({ Size = UDim2.fromScale(0.36, 0.32), Position = UDim2.fromScale(0.7, 0.98), AnchorPoint = Vector2.new(0.5, 1), Text = "❔ COMO JOGAR", ZIndex = 8, Parent = base }, Color3.fromRGB(90, 40, 120), nil)
T.limiteTexto(comoJogar, 28)

-- painel "como jogar"
local ajuda = T.novo("Frame", { Size = UDim2.fromScale(0.5, 0.55), Position = UDim2.fromScale(0.5, 0.52), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(25, 6, 20), Visible = false, ZIndex = 20, Parent = fundo })
T.canto(ajuda, 16)
T.borda(ajuda, VERMELHO, 3)
local ajudaLim = Instance.new("UISizeConstraint"); ajudaLim.MaxSize = Vector2.new(620, 520); ajudaLim.Parent = ajuda
local textoAjuda = T.novo("TextLabel", { Size = UDim2.new(1, -40, 1, -90), Position = UDim2.fromOffset(20, 20), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 21, Parent = ajuda,
	Text = "👆 Aperte TREINAR (ou clique no seu monstro) para ganhar moedas e XP.\n🎯 Chegue perto de um monstro selvagem e aperte E. Clique quando o anel encostar no círculo!\n🧬 Seu monstro evolui sozinho no nível 15 e no 35.\n⛵ Pegue um barco no porto para outras ilhas. 🚀 Foguete no Prado leva ao espaço.\n🧗 Suba as torres de parkour para pegar moedas.\n🪂 Com a asa delta, pule e aperte F no ar.\n⚔️ Vença treinadores e o chefe de cada ilha!" })
T.limiteTexto(textoAjuda, 22)
T.botao({ Size = UDim2.fromOffset(160, 46), Position = UDim2.new(0.5, 0, 1, -14), AnchorPoint = Vector2.new(0.5, 1), Text = "Entendi!", ZIndex = 21, Parent = ajuda }, VERMELHO, function()
	ajuda.Visible = false
end)
comoJogar.Activated:Connect(function()
	T.som("botao", 0.35, 1.2)
	ajuda.Visible = not ajuda.Visible
end)

-- versão / créditos
T.novo("TextLabel", { Size = UDim2.new(0.4, 0, 0, 22), Position = UDim2.new(1, -12, 1, -8), AnchorPoint = Vector2.new(1, 1), Text = "12 ilhas • 76 monstros", TextColor3 = Color3.fromRGB(200, 150, 170), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 6, Parent = fundo })

---------------------------------------------------------------------
-- câmera passeando pelo Prado enquanto o menu está aberto
---------------------------------------------------------------------
local prado = Ilhas.porId.Prado
local conCam
task.spawn(function()
	repeat task.wait(0.2) until workspace:GetAttribute("MapaPronto") or not Tela.aberta
	if not Tela.aberta then return end
	pcall(function() require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls():Disable() end)
	local t0 = os.clock()
	conCam = RunService.RenderStepped:Connect(function()
		if not Tela.aberta then
			conCam:Disconnect()
			return
		end
		camera.CameraType = Enum.CameraType.Scriptable
		local a = (os.clock() - t0) * 0.06
		local r = prado.raio * 0.75
		local pos = prado.centro + Vector3.new(math.cos(a) * r, 95 + math.sin(a * 2) * 15, math.sin(a) * r)
		camera.CFrame = CFrame.lookAt(pos, prado.centro + Vector3.new(0, 15, 0))
	end)
end)

-- animações da tela
local conAnim
conAnim = RunService.RenderStepped:Connect(function(dt)
	if not gui.Parent then conAnim:Disconnect() return end
	local t = os.clock()
	titulo.Rotation = math.sin(t * 1.3) * 1.5
	brilhoT.Rotation = titulo.Rotation
	brilhoT.TextTransparency = Tela.aberta and (0.5 + math.sin(t * 4) * 0.15) or 1
	gt.Offset = Vector2.new(0, math.sin(t * 0.8) * 0.2)
	-- piscada "glitch" de vez em quando
	if Tela.aberta then
		titulo.Position = (math.floor(t * 10) % 37 == 0) and UDim2.new(0.5, math.random(-6, 6), 0.16, math.random(-3, 3)) or UDim2.fromScale(0.5, 0.16)
	end
	for _, c in ipairs(cubos) do
		c.y -= c.vel * dt
		if c.y < -0.05 then c.y = 1.05; c.x = math.random() end
		c.f.Position = UDim2.fromScale(c.x + math.sin(t + c.x * 10) * 0.01, c.y)
		c.f.Rotation += c.giro * dt
	end
	for _, v in ipairs(vps) do
		v.vp.girar(dt)
		v.holder.Position = UDim2.new(v.holder.Position.X.Scale, 0, v.holder.Position.Y.Scale, math.sin(t * 1.6 + v.fase) * 8)
	end
	if Tela.aberta then
		local esc = T.escala(jogar)
		if not jogar:GetAttribute("Hover") then esc.Scale = 1 + math.sin(t * 3) * 0.035 end
	end
end)
jogar.MouseEnter:Connect(function() jogar:SetAttribute("Hover", true) end)
jogar.MouseLeave:Connect(function() jogar:SetAttribute("Hover", false) end)

-- se o personagem renascer com o menu aberto, a câmera continua presa no menu
player.CharacterAdded:Connect(function()
	if not Tela.aberta then
		camera.CameraType = Enum.CameraType.Custom
	end
end)

return Tela
