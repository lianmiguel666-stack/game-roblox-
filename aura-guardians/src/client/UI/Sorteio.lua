-- Sorteio.lua: animação de abrir o fragmento (nomes girando e a revelação do guardião).
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Guardioes = require(Shared.Guardioes)
local C = require(script.Parent.Comum)

local Sorteio = {}
local COR = C.COR

function Sorteio.mostrar(res)
	local def = Guardioes.get(res.id)
	if not def then return end
	local r = Formulas.RARIDADE[def.raridade]
	local corFinal = res.radiante and COR.ouro or r.cor
	local g = C.tela()

	local fundo = C.novo("TextButton", { Name = "Sorteio", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromRGB(8, 4, 18), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 100), Position = UDim2.fromOffset(0, -60), ZIndex = 90, Parent = g })
	TweenService:Create(fundo, TweenInfo.new(0.3), { BackgroundTransparency = 0.25 }):Play()

	-- raios girando atrás do cartão
	local raios = C.novo("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), ZIndex = 91, Parent = fundo })
	for i = 1, 12 do
		local raio = C.novo("Frame", { BackgroundColor3 = corFinal, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(26, 420), Rotation = i * 30, ZIndex = 91, Parent = raios })
		C.novo("UIGradient", { Transparency = NumberSequence.new(0, 1), Rotation = 90, Parent = raio })
	end

	local cartao = C.novo("Frame", { BackgroundColor3 = COR.fundo, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(320, 150), ZIndex = 92, Parent = fundo })
	C.canto(cartao, 16)
	local contorno = C.novo("UIStroke", { Color = COR.borda, Thickness = 4, Parent = cartao })
	local sc = C.novo("UIScale", { Parent = cartao })
	local tNome = C.texto({ Text = "🔮", Size = UDim2.new(1, -20, 0, 50), Position = UDim2.fromOffset(10, 30), Font = C.TITULO, ZIndex = 93, Parent = cartao })
	local tRar = C.texto({ Text = "Awakening...", Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 90), ZIndex = 93, TextColor3 = COR.cinza, Parent = cartao })

	-- treme o fragmento
	for _ = 1, 8 do
		cartao.Rotation = math.random(-6, 6)
		task.wait(0.05)
	end
	cartao.Rotation = 0

	-- nomes girando, cada vez mais devagar
	local espera = 0.05
	for i = 1, 22 do
		local outro = (i == 22) and def or Guardioes.LISTA[math.random(1, #Guardioes.LISTA)]
		local ro = Formulas.RARIDADE[outro.raridade]
		tNome.Text = outro.nome
		tNome.TextColor3 = ro.cor
		tRar.Text = ro.nome
		contorno.Color = ro.cor
		sc.Scale = 1.08
		TweenService:Create(sc, TweenInfo.new(espera * 0.9), { Scale = 1 }):Play()
		task.wait(espera)
		espera *= 1.13
	end

	-- revelação
	tNome.Text = (res.radiante and "✨ " or "") .. def.nome
	tNome.TextColor3 = corFinal
	tRar.Text = (res.radiante and "RADIANT " or "") .. string.upper(r.nome) .. "!"
	tRar.TextColor3 = corFinal
	contorno.Color = corFinal
	sc.Scale = 0.6
	TweenService:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1.25 }):Play()
	for _, raio in ipairs(raios:GetChildren()) do
		TweenService:Create(raio, TweenInfo.new(0.4), { BackgroundTransparency = r.ordem >= 3 and 0.2 or 0.5 }):Play()
	end
	local conexao = RunService.RenderStepped:Connect(function(dt)
		raios.Rotation += dt * 40
	end)
	local sub = ""
	if res.anterior then
		local antigo = Guardioes.get(res.anterior.id)
		if antigo then
			sub = res.guardado and (antigo.nome .. " was saved in Storage.") or (antigo.nome .. " was released (storage full).")
		end
	end
	local tSub = C.texto({ Text = sub ~= "" and sub or def.desc, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 120), Size = UDim2.fromOffset(460, 24), Font = Enum.Font.Gotham, ZIndex = 93, Parent = fundo })
	C.texto({ Text = "Tap to continue", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 152), Size = UDim2.fromOffset(300, 18), TextColor3 = COR.cinza, ZIndex = 93, Parent = fundo })
	if res.radiante or r.ordem >= 4 then
		for _ = 1, 3 do
			cartao.Position = UDim2.new(0.5, math.random(-8, 8), 0.5, math.random(-8, 8))
			task.wait(0.04)
		end
		cartao.Position = UDim2.fromScale(0.5, 0.5)
	end

	local fechou = false
	local function fechar()
		if fechou then return end
		fechou = true
		conexao:Disconnect()
		TweenService:Create(fundo, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(sc, TweenInfo.new(0.25), { Scale = 0 }):Play()
		tSub.Visible = false
		task.delay(0.3, function()
			fundo:Destroy()
		end)
	end
	fundo.Activated:Connect(fechar)
	task.delay(4.5, fechar)
end

return Sorteio
