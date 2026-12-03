-- Notificacoes.lua — avisos que deslizam na tela + textos grandes no meio
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local T = require(script.Parent.Tema)

local N = {}
local gui = T.gui("Notificacoes", 50)
local caixa = T.novo("Frame", {
	Size = UDim2.new(0, 360, 0.5, 0), Position = UDim2.new(1, -16, 1, -150), AnchorPoint = Vector2.new(1, 1),
	BackgroundTransparency = 1, Parent = gui,
})
local layout = Instance.new("UIListLayout")
layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = caixa

local CORES = { info = T.cores.azul, sucesso = T.cores.verde, erro = T.cores.vermelho, especial = T.cores.roxo, moeda = T.cores.amarelo }
local ICONES = { info = "💬", sucesso = "✅", erro = "⛔", especial = "✨", moeda = "🪙" }
local ordem = 0

function N.mostrar(texto, tipo, duracao)
	ordem += 1
	local cor = CORES[tipo] or CORES.info
	-- "vaga" invisível na lista; o cartão desliza dentro dela vindo da direita
	local vaga = T.novo("Frame", { Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, LayoutOrder = ordem, Parent = caixa })
	local f = T.novo("Frame", { Size = UDim2.new(1, 0, 0, 56), Position = UDim2.new(1, 40, 0, 0), BackgroundColor3 = T.cores.fundo, Parent = vaga })
	T.canto(f, 12)
	T.borda(f, cor, 3)
	T.gradiente(f, Color3.new(1, 1, 1), Color3.fromRGB(215, 215, 225), 90)
	local selo = T.novo("TextLabel", { Size = UDim2.fromOffset(40, 40), Position = UDim2.new(0, 8, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = cor, BackgroundTransparency = 0, Text = ICONES[tipo] or ICONES.info, TextSize = 22, Parent = f })
	T.canto(selo, 10)
	T.borda(selo, T.cores.escuro, 2)
	local l = T.novo("TextLabel", { Size = UDim2.new(1, -66, 1, -10), Position = UDim2.fromOffset(56, 5), Text = texto, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Parent = f })
	T.limiteTexto(l, 20)
	T.tween(vaga, 0.2, { Size = UDim2.new(1, 0, 0, 56) })
	T.tween(f, 0.4, { Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Back)
	-- selo dá um pulinho quando chega
	local escSelo = T.escala(selo)
	escSelo.Scale = 0.2
	task.delay(0.2, function() T.tween(escSelo, 0.35, { Scale = 1 }, Enum.EasingStyle.Back) end)
	if tipo == "erro" then T.som("erro", 0.4, 0.7) elseif tipo == "sucesso" then T.som("sucesso", 0.5, 1.3) end
	task.delay(duracao or 4, function()
		T.tween(f, 0.3, { Position = UDim2.new(1, 40, 0, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.25)
		local tw = T.tween(vaga, 0.2, { Size = UDim2.new(1, 0, 0, 0) })
		tw.Completed:Wait()
		vaga:Destroy()
	end)
end

-- texto gigante no meio da tela (ex.: "VITÓRIA!", nome da ilha)
function N.titulo(texto, subtitulo, cor, duracao)
	local f = T.novo("Frame", { Size = UDim2.fromScale(1, 0.25), Position = UDim2.fromScale(0.5, 0.3), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Parent = gui })
	local l = T.novo("TextLabel", { Size = UDim2.fromScale(1, 0.62), Text = texto, TextColor3 = cor or T.cores.amarelo, TextStrokeTransparency = 0, Parent = f })
	T.limiteTexto(l, 90)
	local s
	if subtitulo then
		s = T.novo("TextLabel", { Size = UDim2.fromScale(1, 0.3), Position = UDim2.fromScale(0, 0.65), Text = subtitulo, TextStrokeTransparency = 0, Parent = f })
		T.limiteTexto(s, 34)
	end
	local esc = T.escala(f)
	esc.Scale = 2.5
	l.TextTransparency = 1
	T.tween(esc, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	T.tween(l, 0.3, { TextTransparency = 0 })
	task.delay(duracao or 2.5, function()
		T.tween(l, 0.4, { TextTransparency = 1, TextStrokeTransparency = 1 })
		if s then T.tween(s, 0.4, { TextTransparency = 1, TextStrokeTransparency = 1 }) end
		T.tween(esc, 0.4, { Scale = 0.8 })
		task.wait(0.45)
		f:Destroy()
	end)
end

-- número que sobe e some (ex.: +25 moedas)
function N.flutuante(texto, pos, cor, tamanho)
	local l = T.novo("TextLabel", {
		Size = UDim2.fromOffset(tamanho or 160, (tamanho or 160) * 0.3), Position = pos, AnchorPoint = Vector2.new(0.5, 0.5),
		Text = texto, TextColor3 = cor or T.cores.amarelo, TextStrokeTransparency = 0, Rotation = math.random(-12, 12), Parent = gui,
	})
	local esc = T.escala(l)
	esc.Scale = 0.4
	T.tween(esc, 0.2, { Scale = 1.1 }, Enum.EasingStyle.Back)
	T.tween(l, 0.9, { Position = pos - UDim2.fromOffset(math.random(-40, 40), 90) }, Enum.EasingStyle.Quad)
	task.delay(0.5, function()
		T.tween(l, 0.4, { TextTransparency = 1, TextStrokeTransparency = 1 })
	end)
	game:GetService("Debris"):AddItem(l, 1)
end

N.gui = gui
Net.get("Aviso").OnClientEvent:Connect(function(texto, tipo) N.mostrar(texto, tipo) end)

return N
