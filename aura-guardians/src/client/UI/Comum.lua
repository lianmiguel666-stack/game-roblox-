-- Comum.lua: peças de interface usadas em todo lugar (cores, botões, avisos, escala da tela).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local C = {}

C.COR = {
	fundo = Color3.fromRGB(24, 18, 44),
	fundo2 = Color3.fromRGB(40, 30, 70),
	borda = Color3.fromRGB(170, 110, 255),
	ouro = Color3.fromRGB(255, 205, 70),
	texto = Color3.fromRGB(245, 240, 255),
	cinza = Color3.fromRGB(170, 160, 190),
	verde = Color3.fromRGB(90, 220, 120),
	vermelho = Color3.fromRGB(240, 70, 90),
	azul = Color3.fromRGB(80, 170, 255),
}
C.TITULO = Enum.Font.FredokaOne
C.FONTE = Enum.Font.GothamBold

function C.novo(classe, props, filhos)
	local o = Instance.new(classe)
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then o[k] = v end
	end
	for _, f in ipairs(filhos or {}) do
		f.Parent = o
	end
	if props and props.Parent then o.Parent = props.Parent end
	return o
end

function C.canto(o, r)
	C.novo("UICorner", { CornerRadius = UDim.new(0, r or 12), Parent = o })
	return o
end

function C.contorno(o, cor, esp, transp)
	C.novo("UIStroke", { Color = cor or C.COR.borda, Thickness = esp or 2, Transparency = transp or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = o })
	return o
end

function C.gradiente(o, a, b, rot)
	C.novo("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rot or 90, Parent = o })
	return o
end

function C.texto(props)
	local t = C.novo("TextLabel", {
		BackgroundTransparency = 1,
		Font = C.FONTE,
		TextColor3 = C.COR.texto,
		TextScaled = true,
		Size = UDim2.fromScale(1, 1),
	})
	for k, v in pairs(props) do
		t[k] = v
	end
	if not props.SemSombra then
		C.novo("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Transparency = 0.35, Parent = t })
	end
	return t
end

-- botão com animação de apertar
function C.botao(props, aoClicar)
	local b = C.novo("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = C.COR.fundo2,
		Font = C.TITULO,
		TextColor3 = C.COR.texto,
		TextScaled = true,
		Text = "",
	})
	for k, v in pairs(props) do
		b[k] = v
	end
	C.canto(b, props.Raio or 12)
	local escala = C.novo("UIScale", { Parent = b })
	b.MouseEnter:Connect(function()
		TweenService:Create(escala, TweenInfo.new(0.12), { Scale = 1.06 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(escala, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(escala, TweenInfo.new(0.06), { Scale = 0.92 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(escala, TweenInfo.new(0.1), { Scale = 1 }):Play()
	end)
	if aoClicar then
		b.Activated:Connect(aoClicar)
	end
	return b
end

function C.ehCelular()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

-- tela principal (uma só, com escala que acompanha o tamanho da tela)
local gui, escala
function C.tela()
	if gui then return gui end
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = C.novo("ScreenGui", {
		Name = "AuraHud",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = false,
		Parent = pg,
	})
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)
	escala = C.novo("UIScale", { Parent = gui })
	local function ajustar()
		local cam = Workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1200, 760)
		escala.Scale = math.clamp(math.min(vp.Y / 760, vp.X / 1200), 0.6, 1.15)
	end
	ajustar()
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustar)
	return gui
end

function C.escala()
	return escala and escala.Scale or 1
end

-- avisos no topo da tela
local pilha
function C.aviso(texto, cor)
	local g = C.tela()
	if not pilha then
		pilha = C.novo("Frame", {
			Name = "Avisos",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 70),
			Size = UDim2.fromOffset(560, 300),
			ZIndex = 50,
			Parent = g,
		})
		C.novo("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = pilha })
	end
	local f = C.novo("Frame", {
		BackgroundColor3 = C.COR.fundo,
		BackgroundTransparency = 0.15,
		Size = UDim2.fromOffset(520, 40),
		ZIndex = 50,
		LayoutOrder = os.clock() * 100,
		Parent = pilha,
	})
	C.canto(f, 10)
	C.contorno(f, cor or C.COR.borda, 2)
	local t = C.texto({ Text = texto, TextColor3 = cor or C.COR.texto, Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), ZIndex = 51 })
	t.Parent = f
	local sc = C.novo("UIScale", { Scale = 0.6, Parent = f })
	TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(3.5, function()
		TweenService:Create(f, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		task.wait(0.45)
		f:Destroy()
	end)
	local filhos = 0
	for _, x in ipairs(pilha:GetChildren()) do
		if x:IsA("Frame") then filhos += 1 end
	end
	if filhos > 5 then
		for _, x in ipairs(pilha:GetChildren()) do
			if x:IsA("Frame") and x ~= f then
				x:Destroy()
				break
			end
		end
	end
end

return C
