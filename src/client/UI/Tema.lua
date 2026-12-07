-- Tema.lua — peças de interface reaproveitáveis (cores, botões animados, painéis, sons)
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local T = {}

T.FONTE = Enum.Font.FredokaOne
T.FONTE2 = Enum.Font.GothamBold
T.cores = {
	fundo = Color3.fromRGB(28, 20, 48),
	fundo2 = Color3.fromRGB(44, 32, 74),
	fundo3 = Color3.fromRGB(64, 48, 104),
	escuro = Color3.fromRGB(15, 10, 25),
	rosa = Color3.fromRGB(255, 80, 150),
	roxo = Color3.fromRGB(150, 90, 255),
	azul = Color3.fromRGB(70, 170, 255),
	verde = Color3.fromRGB(70, 210, 110),
	amarelo = Color3.fromRGB(255, 205, 50),
	laranja = Color3.fromRGB(255, 140, 40),
	vermelho = Color3.fromRGB(240, 70, 80),
	branco = Color3.new(1, 1, 1),
	moeda = Color3.fromRGB(255, 205, 50),
	gema = Color3.fromRGB(90, 220, 255),
}

-- ▶ troque pelos ids de áudio que quiser (Creator Store > Áudio)
T.SONS = {
	clique = "rbxasset://sounds/clickfast.wav",
	botao = "rbxasset://sounds/electronicpingshort.wav",
	abrir = "rbxasset://sounds/swoosh.wav",
	sucesso = "rbxasset://sounds/electronicpingshort.wav",
	erro = "rbxasset://sounds/clickfast.wav",
}

local cacheSons = {}
function T.som(nome, volume, pitch)
	local id = T.SONS[nome] or nome
	if not id or id == "" then return end
	local s = cacheSons[id]
	if not s then
		s = Instance.new("Sound")
		s.SoundId = id
		s.Parent = SoundService
		cacheSons[id] = s
	end
	if not s.SoundGroup then s.SoundGroup = SoundService:FindFirstChild("Efeitos") end -- volume dos efeitos (Controladores/Audio)
	s.Volume = volume or 0.5
	s.PlaybackSpeed = pitch or 1
	pcall(function() SoundService:PlayLocalSound(s) end)
end

function T.tween(obj, tempo, props, estilo, direcao)
	local tw = TweenService:Create(obj, TweenInfo.new(tempo, estilo or Enum.EasingStyle.Quad, direcao or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

function T.novo(classe, props, filhos)
	local o = Instance.new(classe)
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
		o.Font = T.FONTE
		o.TextColor3 = T.cores.branco
		o.TextStrokeColor3 = T.cores.escuro
		o.TextStrokeTransparency = 0.3
		o.BackgroundTransparency = 1
		o.TextScaled = true
	end
	local pai
	for k, v in pairs(props or {}) do
		if k == "Parent" then pai = v else o[k] = v end
	end
	for _, f in ipairs(filhos or {}) do f.Parent = o end
	if pai then o.Parent = pai end
	return o
end

function T.canto(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = typeof(r) == "UDim" and r or UDim.new(0, r or 12)
	c.Parent = o
	return c
end

function T.borda(o, cor, esp, transp)
	local s = Instance.new("UIStroke")
	s.Color = cor or T.cores.escuro
	s.Thickness = esp or 3
	s.Transparency = transp or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end

function T.gradiente(o, c1, c2, rot)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(c1, c2 or c1)
	g.Rotation = rot or 90
	g.Parent = o
	return g
end

function T.padding(o, px)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, px)
	p.PaddingBottom = UDim.new(0, px)
	p.PaddingLeft = UDim.new(0, px)
	p.PaddingRight = UDim.new(0, px)
	p.Parent = o
	return p
end

function T.escala(o)
	local s = o:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	s.Parent = o
	return s
end

function T.limiteTexto(o, max)
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = max or 32
	c.Parent = o
	return c
end

-- botão com animação de passar o mouse e de clicar
function T.botao(props, cor, aoClicar)
	local b = T.novo("TextButton", props)
	b.AutoButtonColor = false
	b.BackgroundTransparency = 0
	b.BackgroundColor3 = cor or T.cores.azul
	T.canto(b, 12)
	T.borda(b, T.cores.escuro, 3)
	T.gradiente(b, Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200), 90)
	local esc = T.escala(b)
	b.MouseEnter:Connect(function() T.tween(esc, 0.12, { Scale = 1.06 }, Enum.EasingStyle.Back) end)
	b.MouseLeave:Connect(function() T.tween(esc, 0.12, { Scale = 1 }) end)
	b.MouseButton1Down:Connect(function() T.tween(esc, 0.07, { Scale = 0.92 }) end)
	b.MouseButton1Up:Connect(function() T.tween(esc, 0.18, { Scale = 1.06 }, Enum.EasingStyle.Back) end)
	if aoClicar then
		b.Activated:Connect(function()
			T.som("botao", 0.35, 1.2)
			aoClicar(b)
		end)
	end
	return b
end

-- painel com título e botão de fechar. Retorna {frame, conteudo, abrir(), fechar(), aberto}
local painelAberto = nil
-- T.aoPainel dispara true quando algum painel abre e false quando todos fecham
-- (o HUD usa para esconder o botão TREINAR enquanto um menu está aberto)
T.aoPainel = Instance.new("BindableEvent")
local avisado = false
local function avisarPainel()
	task.defer(function()
		local agora = painelAberto ~= nil
		if agora ~= avisado then
			avisado = agora
			T.aoPainel:Fire(agora)
		end
	end)
end
function T.algumPainelAberto() return painelAberto ~= nil end
function T.painel(gui, titulo, tamanho, corTitulo)
	local p = {}
	local frame = T.novo("Frame", {
		Name = "Painel_" .. titulo,
		Size = tamanho or UDim2.fromScale(0.6, 0.7),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = T.cores.fundo,
		Visible = false,
		ZIndex = 20,
		Parent = gui,
	})
	T.canto(frame, 18)
	T.borda(frame, corTitulo or T.cores.rosa, 4)
	T.gradiente(frame, T.cores.fundo2, T.cores.fundo, 90)
	local asp = Instance.new("UISizeConstraint")
	asp.MaxSize = Vector2.new(900, 640)
	asp.MinSize = Vector2.new(300, 260)
	asp.Parent = frame
	local esc = T.escala(frame)
	local barra = T.novo("Frame", {
		Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = corTitulo or T.cores.rosa, ZIndex = 21, Parent = frame,
	})
	T.canto(barra, 18)
	T.gradiente(barra, Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190), 90)
	T.novo("Frame", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, -18), BackgroundColor3 = corTitulo or T.cores.rosa, ZIndex = 21, Parent = barra })
	T.novo("TextLabel", { Size = UDim2.new(1, -120, 1, -12), Position = UDim2.fromOffset(18, 6), Text = titulo, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22, Parent = barra })
	local fechar = T.botao({ Size = UDim2.fromOffset(40, 40), Position = UDim2.new(1, -48, 0, 6), Text = "X", ZIndex = 23, Parent = barra }, T.cores.vermelho)
	local conteudo = T.novo("Frame", {
		Size = UDim2.new(1, -24, 1, -68), Position = UDim2.fromOffset(12, 60), BackgroundTransparency = 1, ZIndex = 21, Parent = frame,
	})
	p.frame, p.conteudo, p.barra = frame, conteudo, barra
	p.aoAbrir = Instance.new("BindableEvent")
	function p.abrir()
		if painelAberto and painelAberto ~= p then painelAberto.fechar(true) end
		painelAberto = p
		p.aberto = true
		frame.Visible = true
		esc.Scale = 0.6
		frame.Rotation = -3
		T.tween(esc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		T.tween(frame, 0.35, { Rotation = 0 }, Enum.EasingStyle.Back)
		T.som("abrir", 0.4)
		p.aoAbrir:Fire()
		avisarPainel()
	end
	function p.fechar(rapido)
		if painelAberto == p then painelAberto = nil end
		p.aberto = false
		avisarPainel()
		if rapido then frame.Visible = false return end
		local tw = T.tween(esc, 0.18, { Scale = 0.7 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		tw.Completed:Once(function()
			if not p.aberto then frame.Visible = false end
		end)
	end
	function p.alternar()
		if p.aberto then p.fechar() else p.abrir() end
	end
	fechar.Activated:Connect(function() p.fechar() end)
	return p
end

function T.fecharTudo()
	if painelAberto then painelAberto.fechar() end
end

-- lista rolável com grade
function T.grade(pai, tamCelula, espaco)
	local sf = T.novo("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScrollBarThickness = 8, ScrollBarImageColor3 = T.cores.rosa,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 22, Parent = pai,
	})
	local g = Instance.new("UIGridLayout")
	g.CellSize = tamCelula
	g.CellPadding = espaco or UDim2.fromOffset(10, 10)
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.HorizontalAlignment = Enum.HorizontalAlignment.Center
	g.Parent = sf
	T.padding(sf, 6)
	return sf, g
end

function T.lista(pai, espaco)
	local sf = T.novo("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScrollBarThickness = 8, ScrollBarImageColor3 = T.cores.rosa,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 22, Parent = pai,
	})
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, espaco or 8)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	l.Parent = sf
	T.padding(sf, 6)
	return sf, l
end

-- número que anima até o valor novo
function T.contador(label, formatar, prefixo)
	local atual = 0
	local alvo = 0
	local conexao
	local obj = {}
	function obj.definir(v, instantaneo)
		alvo = v
		if instantaneo then
			atual = v
			label.Text = (prefixo or "") .. formatar(v)
			return
		end
		if conexao then return end
		conexao = game:GetService("RunService").RenderStepped:Connect(function(dt)
			atual += (alvo - atual) * math.min(1, dt * 10)
			if math.abs(alvo - atual) < 1 then
				atual = alvo
				conexao:Disconnect()
				conexao = nil
			end
			label.Text = (prefixo or "") .. formatar(atual)
		end)
	end
	return obj
end

function T.gui(nome, ordem)
	local g = Instance.new("ScreenGui")
	g.Name = nome
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.DisplayOrder = ordem or 0
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return g
end

-- visualização 3D de um modelo dentro de um ViewportFrame (gira devagar)
function T.viewport(pai, modelo, props)
	local vp = T.novo("ViewportFrame", props or { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	vp.BackgroundTransparency = vp.BackgroundTransparency
	vp.Ambient = Color3.fromRGB(200, 200, 210)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	vp.Parent = pai
	local world = Instance.new("WorldModel")
	world.Parent = vp
	local cam = Instance.new("Camera")
	cam.FieldOfView = 40
	cam.Parent = vp
	vp.CurrentCamera = cam
	local obj = { vp = vp, cam = cam }
	function obj.definir(m)
		world:ClearAllChildren()
		if not m then return end
		m.Parent = world
		local cf, tam = m:GetBoundingBox()
		local raio = math.max(tam.X, tam.Y, tam.Z)
		local centro = cf.Position
		obj.centro, obj.raio, obj.modelo = centro, raio, m
		obj.angulo = 0
		cam.CFrame = CFrame.lookAt(centro + Vector3.new(0, raio * 0.25, -raio * 1.8), centro)
	end
	function obj.girar(dt)
		if not obj.modelo or not obj.centro then return end
		obj.angulo += dt * 0.8
		local r = obj.raio * 1.8
		cam.CFrame = CFrame.lookAt(obj.centro + Vector3.new(math.sin(obj.angulo) * r, obj.raio * 0.25, -math.cos(obj.angulo) * r), obj.centro)
	end
	if modelo then obj.definir(modelo) end
	return obj
end

-- faixa de brilho que passa na diagonal pelo botão de tempos em tempos
function T.brilho(b, intervalo)
	b.ClipsDescendants = true
	local faixa = T.novo("Frame", {
		Name = "Brilho", Size = UDim2.new(0.35, 0, 2.2, 0), Position = UDim2.new(-0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 20, BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = b.ZIndex + 1, Parent = b,
	})
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = faixa
	task.spawn(function()
		while b.Parent do
			faixa.Position = UDim2.new(-0.5, 0, 0.5, 0)
			T.tween(faixa, 0.7, { Position = UDim2.new(1.5, 0, 0.5, 0) }, Enum.EasingStyle.Quad)
			task.wait((intervalo or 2.6) + 0.7)
		end
	end)
	return faixa
end

-- balanço suave contínuo (sobe e desce) — para ícones e botões importantes
function T.flutuar(o, altura, velocidade)
	local base = o.Position
	local fase = math.random() * 6
	task.spawn(function()
		local RunService = game:GetService("RunService")
		local con
		con = RunService.RenderStepped:Connect(function()
			if not o.Parent then con:Disconnect() return end
			local y = math.sin(os.clock() * (velocidade or 2) + fase) * (altura or 4)
			o.Position = base + UDim2.fromOffset(0, y)
		end)
	end)
end

-- entrada com "pulo": começa pequeno/deslocado e encaixa no lugar
function T.entrar(o, atraso, de)
	local alvo = o.Position
	local esc = o:FindFirstChildOfClass("UIScale") or T.escala(o)
	esc.Scale = 0
	if de then o.Position = alvo + de end
	task.delay(atraso or 0, function()
		if not o.Parent then return end
		T.tween(esc, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		if de then T.tween(o, 0.5, { Position = alvo }, Enum.EasingStyle.Back) end
	end)
end

return T
