-- Efeitos.lua: anima os guardiões de todo mundo (flutuar, socar, rajada) e desenha os poderes.
-- Tudo aqui é só visual e roda em cada cliente; quem decide dano é o servidor.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)

local Efeitos = {}
local player = Players.LocalPlayer
local pasta
local OFFSET = CFrame.new(2.4, 1.3, 2.6)
local FRENTE = CFrame.new(0, 1.1, -3.4)
local estados = {} -- [modelGuardiao] = { acao, ate, lado, base = {} }

local function peca(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = pasta
	return p
end

local function sumir(p, t, props)
	props = props or {}
	props.Transparency = 1
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
	Debris:AddItem(p, t + 0.05)
end

local function bola(pos, tam, cor, t, cresce, transp)
	local p = peca({ Shape = Enum.PartType.Ball, Size = Vector3.one * tam, CFrame = CFrame.new(pos), Color = cor, Transparency = transp or 0.2 })
	sumir(p, t or 0.4, { Size = Vector3.one * tam * (cresce or 2) })
	return p
end

local function anel(pos, raio, cor, t, altura)
	local p = peca({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(altura or 0.4, 2, 2), CFrame = CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = cor, Transparency = 0.2 })
	sumir(p, t or 0.5, { Size = Vector3.new(altura or 0.4, raio * 2, raio * 2) })
	return p
end

local function tremer(forca, dur)
	local cam = Workspace.CurrentCamera
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not cam or not hum then return end
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur do
			local f = forca * (1 - (os.clock() - t0) / dur)
			hum.CameraOffset = Vector3.new((math.random() - 0.5) * f, (math.random() - 0.5) * f, 0)
			RunService.RenderStepped:Wait()
		end
		hum.CameraOffset = Vector3.zero
	end)
end

local function texto3D(adornee, txt, cor, tam, dur)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(tam * 10, tam * 1.6)
	bb.StudsOffset = Vector3.new(0, 4, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 120
	bb.Adornee = adornee
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = txt
	t.TextColor3 = cor
	t.TextStrokeTransparency = 0
	t.Parent = bb
	bb.Parent = pasta
	TweenService:Create(bb, TweenInfo.new(dur, Enum.EasingStyle.Quad), { StudsOffset = Vector3.new(0, 7, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(dur * 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, dur * 0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(bb, dur + 0.1)
end

local function guardiaoDe(char)
	return char and char:FindFirstChild("Guardiao")
end

local function estadoDe(m)
	local s = estados[m]
	if not s then
		s = { acao = nil, ate = 0, lado = 0, fase = math.random() * 6, base = {} }
		local tronco = m:FindFirstChild("Tronco")
		if tronco then
			for _, n in ipairs({ "OmbroE", "OmbroD", "Pescoco" }) do
				local w = tronco:FindFirstChild(n)
				if w then s.base[n] = w.C0 end
			end
		end
		estados[m] = s
		m.Destroying:Connect(function()
			estados[m] = nil
		end)
	end
	return s
end

local function acao(char, nome, dur, lado)
	local m = guardiaoDe(char)
	if not m then return end
	local s = estadoDe(m)
	s.acao = nome
	s.ate = os.clock() + dur
	s.lado = lado or s.lado
end

-- punhos fantasmas da rajada
local function punhoFantasma(m, cor)
	local raiz = m.PrimaryPart
	if not raiz then return end
	local cf = raiz.CFrame * CFrame.new((math.random() - 0.5) * 3.2, (math.random() - 0.5) * 2.4 + 0.3, -1.5)
	local p = peca({ Size = Vector3.new(1, 1, 1.3), CFrame = cf, Color = cor, Transparency = 0.35 })
	TweenService:Create(p, TweenInfo.new(0.16, Enum.EasingStyle.Linear), { CFrame = cf * CFrame.new(0, 0, -4.5), Transparency = 1 }):Play()
	Debris:AddItem(p, 0.2)
end

local function animarGuardioes(dt)
	local t = os.clock()
	local alfa = 1 - math.exp(-dt * 14)
	for _, pl in ipairs(Players:GetPlayers()) do
		local m = guardiaoDe(pl.Character)
		local raiz = m and m.PrimaryPart
		local ancora = raiz and raiz:FindFirstChild("Ancora")
		if ancora then
			local s = estadoDe(m)
			local ativo = s.acao and t < s.ate
			local bob = CFrame.new(0, math.sin(t * 2 + s.fase) * 0.25, 0) * CFrame.Angles(math.sin(t * 1.3 + s.fase) * 0.04, 0, math.sin(t * 1.7) * 0.03)
			local alvo = (ativo and FRENTE or OFFSET) * bob
			ancora.C0 = ancora.C0:Lerp(alvo, ativo and math.min(1, alfa * 1.8) or alfa)
			local tronco = m:FindFirstChild("Tronco")
			local oe = tronco and tronco:FindFirstChild("OmbroE")
			local od = tronco and tronco:FindFirstChild("OmbroD")
			if oe and od and s.base.OmbroE then
				local soltoE = s.base.OmbroE * CFrame.Angles(math.sin(t * 2 + s.fase) * 0.08, 0, -0.08)
				local soltoD = s.base.OmbroD * CFrame.Angles(-math.sin(t * 2 + s.fase) * 0.08, 0, 0.08)
				local frente = CFrame.new(0, 0, -0.6) * CFrame.Angles(math.rad(90), 0, 0)
				local aE, aD = soltoE, soltoD
				if ativo and s.acao == "soco" then
					if s.lado == 0 then aE = s.base.OmbroE * frente else aD = s.base.OmbroD * frente end
				elseif ativo and s.acao == "rajada" then
					local v = math.sin(t * 40)
					aE = s.base.OmbroE * CFrame.new(0, 0, -0.6 * math.max(v, 0)) * CFrame.Angles(math.rad(60 + 30 * v), 0, 0)
					aD = s.base.OmbroD * CFrame.new(0, 0, -0.6 * math.max(-v, 0)) * CFrame.Angles(math.rad(60 - 30 * v), 0, 0)
				elseif ativo and s.acao == "poder" then
					aE = s.base.OmbroE * frente * CFrame.Angles(0, 0, 0.2)
					aD = s.base.OmbroD * frente * CFrame.Angles(0, 0, -0.2)
				end
				oe.C0 = oe.C0:Lerp(aE, math.min(1, alfa * 2))
				od.C0 = od.C0:Lerp(aD, math.min(1, alfa * 2))
			end
		end
	end
end

---------------------------------------------------------------------------
-- EFEITOS DOS PODERES
---------------------------------------------------------------------------
local FX = {}

function FX.Invocar(d)
	local r = d.char and d.char:FindFirstChild("HumanoidRootPart")
	if not r then return end
	local pos = (r.CFrame * OFFSET).Position
	bola(pos, 2, d.cor, 0.5, 4)
	anel(r.Position - Vector3.new(0, 2.8, 0), 9, d.cor, 0.5)
end

function FX.Soco(d)
	acao(d.char, "soco", 0.22, d.lado)
	local r = d.char and d.char:FindFirstChild("HumanoidRootPart")
	if not r then return end
	task.delay(0.08, function()
		local pos = (r.CFrame * CFrame.new(0, 1, -6)).Position
		bola(pos, d.forte and 2.5 or 1.2, d.cor, 0.25, d.forte and 3 or 2)
		if d.forte then
			local p = peca({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2, 2), CFrame = r.CFrame * CFrame.new(0, 1, -5) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.new(1, 1, 1), Transparency = 0.3 })
			sumir(p, 0.3, { Size = Vector3.new(0.3, 9, 9) })
			if d.char == player.Character then tremer(0.5, 0.15) end
		end
	end)
end

function FX.Rajada(d)
	acao(d.char, "rajada", d.duracao)
	local m = guardiaoDe(d.char)
	if not m then return end
	task.spawn(function()
		local fim = os.clock() + d.duracao
		while os.clock() < fim and m.Parent do
			punhoFantasma(m, d.cor)
			punhoFantasma(m, d.cor)
			task.wait(0.04)
		end
	end)
end

function FX.Poder(d)
	acao(d.char, "poder", d.ult and 0.9 or 0.5)
	local r = d.char and d.char:FindFirstChild("HumanoidRootPart")
	if not r then return end
	texto3D(r, d.nome .. "!", d.cor, d.ult and 30 or 20, 1.2)
	if d.ult then
		bola(r.Position, 4, d.cor, 0.6, 5, 0.4)
		local perto = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if perto and (perto.Position - r.Position).Magnitude < 80 then
			tremer(0.8, 0.4)
			local cc = Instance.new("ColorCorrectionEffect")
			cc.TintColor = d.cor
			cc.Brightness = 0.2
			cc.Parent = Lighting
			TweenService:Create(cc, TweenInfo.new(0.5), { Brightness = 0, TintColor = Color3.new(1, 1, 1) }):Play()
			Debris:AddItem(cc, 0.6)
		end
	end
end

local function pertoDeAlguem(pos, raio)
	local inimigos = Workspace:FindFirstChild("Inimigos")
	if inimigos then
		for _, m in ipairs(inimigos:GetChildren()) do
			local r = m.PrimaryPart
			if r and (r.Position - pos).Magnitude <= raio + math.max(r.Size.X, r.Size.Z) * 0.5 then return true end
		end
	end
	return false
end

function FX.Projetil(d)
	local tam = d.raio * 1.1
	local p = peca({ Shape = Enum.PartType.Ball, Size = Vector3.one * tam, CFrame = CFrame.new(d.origem), Color = d.cor, Transparency = 0.1 })
	local nucleo = peca({ Shape = Enum.PartType.Ball, Size = Vector3.one * tam * 0.55, CFrame = CFrame.new(d.origem), Color = Color3.new(1, 1, 1) })
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, tam * 0.4, 0)
	a0.Parent = p
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -tam * 0.4, 0)
	a1.Parent = p
	local trilha = Instance.new("Trail")
	trilha.Attachment0 = a0
	trilha.Attachment1 = a1
	trilha.Color = ColorSequence.new(d.cor)
	trilha.LightEmission = 1
	trilha.Lifetime = 0.25
	trilha.Transparency = NumberSequence.new(0.2, 1)
	trilha.Parent = p
	local t0 = os.clock()
	local con
	con = RunService.RenderStepped:Connect(function()
		local dist = math.min((os.clock() - t0) * d.vel, d.alcance)
		local pos = d.origem + d.dir * dist
		p.CFrame = CFrame.new(pos)
		nucleo.CFrame = CFrame.new(pos)
		if dist >= d.alcance or (dist > 3 and pertoDeAlguem(pos, d.raio + 1)) then
			con:Disconnect()
			bola(pos, tam * 1.5, d.cor, 0.3, 2.5)
			p:Destroy()
			nucleo:Destroy()
		end
	end)
end

function FX.Area(d)
	local pulsos = d.ticks or 1
	task.spawn(function()
		for _ = 1, pulsos do
			anel(d.pos, d.raio, d.cor, 0.45)
			local s = peca({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, CFrame = CFrame.new(d.pos), Color = d.cor, Transparency = 0.5 })
			sumir(s, 0.45, { Size = Vector3.one * d.raio * 2 })
			for _ = 1, 6 do
				local a = math.random() * math.pi * 2
				local dd = math.random() * d.raio
				local cubo = peca({ Size = Vector3.one * math.random(1, 2), CFrame = CFrame.new(d.pos + Vector3.new(math.cos(a) * dd, 0.5, math.sin(a) * dd)) * CFrame.Angles(math.random(), math.random(), math.random()), Color = d.cor, Material = d.inimigo and Enum.Material.Slate or Enum.Material.Neon })
				sumir(cubo, 0.5, { CFrame = cubo.CFrame + Vector3.new(0, 5, 0) })
			end
			task.wait(0.35)
		end
	end)
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if r and (r.Position - d.pos).Magnitude < d.raio + 20 then tremer(d.raio > 15 and 0.7 or 0.35, 0.25) end
end

function FX.Investida(d)
	local meio = (d.de + d.para) / 2
	local len = (d.para - d.de).Magnitude
	if len < 0.5 then return end
	local p = peca({ Size = Vector3.new(2.5, 2.5, len), CFrame = CFrame.lookAt(meio, d.para), Color = d.cor, Transparency = 0.3 })
	sumir(p, 0.4, { Size = Vector3.new(0.2, 0.2, len) })
	for i = 1, 4 do
		bola(d.de:Lerp(d.para, i / 5), 3, d.cor, 0.35, 1.5, 0.5)
	end
end

function FX.Feixe(d)
	local fim = d.origem + d.dir * d.alcance
	local meio = (d.origem + fim) / 2
	local dur = 0.35 * (d.ticks or 1) + 0.2
	local p = peca({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(d.alcance, 0.5, 0.5), CFrame = CFrame.lookAt(meio, fim) * CFrame.Angles(0, math.rad(90), 0), Color = d.cor, Transparency = 0.1 })
	local nucleo = peca({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(d.alcance, 0.3, 0.3), CFrame = p.CFrame, Color = Color3.new(1, 1, 1) })
	TweenService:Create(p, TweenInfo.new(0.12), { Size = Vector3.new(d.alcance, d.largura, d.largura) }):Play()
	TweenService:Create(nucleo, TweenInfo.new(0.12), { Size = Vector3.new(d.alcance, d.largura * 0.4, d.largura * 0.4) }):Play()
	task.delay(dur, function()
		sumir(p, 0.25, { Size = Vector3.new(d.alcance, 0.2, 0.2) })
		sumir(nucleo, 0.25, { Size = Vector3.new(d.alcance, 0.1, 0.1) })
	end)
	bola(d.origem, d.largura, d.cor, 0.4, 1.5)
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if r and (r.Position - d.origem).Magnitude < 40 then tremer(0.4, 0.3) end
end

function FX.Teleporte(d)
	for _, pos in ipairs({ d.de, d.para }) do
		bola(pos, 4, Color3.fromRGB(20, 10, 30), 0.45, 2, 0.2)
		bola(pos, 2.5, d.cor, 0.35, 2.5, 0.4)
	end
end

function FX.Escudo(d)
	local r = d.char and d.char:FindFirstChild("HumanoidRootPart")
	if not r then return end
	local p = peca({ Shape = Enum.PartType.Ball, Size = Vector3.one * 8, CFrame = r.CFrame, Color = d.cor, Material = Enum.Material.ForceField, Transparency = 0 })
	p.Anchored = false
	p.Massless = true
	local w = Instance.new("WeldConstraint")
	w.Part0 = r
	w.Part1 = p
	w.Parent = p
	if d.veloz then
		p.Size = Vector3.one * 6
		p.Material = Enum.Material.Neon
		p.Transparency = 0.85
	end
	task.delay(d.duracao, function()
		if p.Parent then sumir(p, 0.3) end
	end)
end

function FX.Cura(d)
	anel(d.pos - Vector3.new(0, 2.5, 0), d.raio, Color3.fromRGB(120, 255, 160), 0.8)
	for _ = 1, 16 do
		local a = math.random() * math.pi * 2
		local dd = math.random() * d.raio
		local pos = d.pos + Vector3.new(math.cos(a) * dd, -2, math.sin(a) * dd)
		local cruz = peca({ Size = Vector3.new(0.4, 1.2, 0.4), CFrame = CFrame.new(pos), Color = Color3.fromRGB(140, 255, 170) })
		sumir(cruz, 1, { CFrame = CFrame.new(pos + Vector3.new(0, 7, 0)) })
	end
end

function FX.Voltar(d)
	anel(d.de, 6, d.cor, 0.6, 0.6)
	local meio = (d.de + d.para) / 2
	local len = (d.para - d.de).Magnitude
	if len > 0.5 then
		local p = peca({ Size = Vector3.new(0.6, 0.6, len), CFrame = CFrame.lookAt(meio, d.para), Color = Color3.fromRGB(150, 220, 255), Transparency = 0.3 })
		sumir(p, 0.6)
	end
	bola(d.para, 5, Color3.fromRGB(150, 220, 255), 0.5, 2, 0.4)
	if d.char == player.Character then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.TintColor = Color3.fromRGB(170, 210, 255)
		cc.Saturation = -0.5
		cc.Parent = Lighting
		TweenService:Create(cc, TweenInfo.new(0.7), { TintColor = Color3.new(1, 1, 1), Saturation = 0 }):Play()
		Debris:AddItem(cc, 0.8)
	end
end

function FX.Parar(d)
	local dome = peca({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, CFrame = CFrame.new(d.pos), Color = Color3.fromRGB(200, 200, 230), Material = Enum.Material.ForceField, Transparency = 0 })
	TweenService:Create(dome, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Size = Vector3.one * d.raio * 2 }):Play()
	task.delay(d.duracao, function()
		TweenService:Create(dome, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.one * 1 }):Play()
		Debris:AddItem(dome, 0.45)
	end)
	-- o relógio que gira em volta de quem parou o tempo
	local r = d.char and d.char:FindFirstChild("HumanoidRootPart")
	if r then
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			local marca = peca({ Size = Vector3.new(0.4, 0.4, 1.4), CFrame = CFrame.new(r.Position + Vector3.new(math.cos(a) * 7, -2.6, math.sin(a) * 7)) * CFrame.Angles(0, -a, 0), Color = d.cor })
			task.delay(d.duracao, function()
				sumir(marca, 0.3)
			end)
		end
	end
	local meu = player.Character
	local mr = meu and meu:FindFirstChild("HumanoidRootPart")
	if mr and (mr.Position - d.pos).Magnitude <= d.raio + 10 then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Saturation = -1
		cc.Contrast = 0.2
		cc.TintColor = d.char == meu and Color3.fromRGB(220, 210, 255) or Color3.fromRGB(200, 200, 210)
		cc.Parent = Lighting
		task.delay(d.duracao, function()
			TweenService:Create(cc, TweenInfo.new(0.4), { Saturation = 0, Contrast = 0, TintColor = Color3.new(1, 1, 1) }):Play()
			Debris:AddItem(cc, 0.5)
		end)
		tremer(0.6, 0.3)
	end
end

function FX.Puxar(d)
	local nucleo = peca({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1, CFrame = CFrame.new(d.pos + Vector3.new(0, 3, 0)), Color = Color3.fromRGB(10, 5, 20), Material = Enum.Material.SmoothPlastic })
	local brilho = peca({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1, CFrame = nucleo.CFrame, Color = d.cor, Transparency = 0.5 })
	TweenService:Create(nucleo, TweenInfo.new(0.4), { Size = Vector3.one * math.min(d.raio * 0.3, 9) }):Play()
	TweenService:Create(brilho, TweenInfo.new(0.4), { Size = Vector3.one * math.min(d.raio * 0.42, 12) }):Play()
	local aneis = {}
	for i = 1, 3 do
		aneis[i] = peca({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, d.raio * (0.5 + i * 0.4), d.raio * (0.5 + i * 0.4)), CFrame = nucleo.CFrame, Color = d.cor, Transparency = 0.6 })
	end
	local t0 = os.clock()
	local con
	con = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		for i, a in ipairs(aneis) do
			a.CFrame = CFrame.new(nucleo.Position) * CFrame.Angles(0.3 * i, t * (2 + i), math.rad(90))
		end
		if t > d.duracao then
			con:Disconnect()
			for _, a in ipairs(aneis) do
				sumir(a, 0.3)
			end
			sumir(nucleo, 0.3, { Size = Vector3.one * 0.5 })
			sumir(brilho, 0.3, { Size = Vector3.one * d.raio })
		end
	end)
end

function FX.Aviso(d)
	local fundo = peca({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, d.raio * 2, d.raio * 2), CFrame = CFrame.new(d.pos + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = d.cor, Transparency = 0.7 })
	local enche = peca({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 0.5, 0.5), CFrame = fundo.CFrame, Color = d.cor, Transparency = 0.45 })
	TweenService:Create(enche, TweenInfo.new(d.duracao, Enum.EasingStyle.Linear), { Size = Vector3.new(0.25, d.raio * 2, d.raio * 2) }):Play()
	Debris:AddItem(fundo, d.duracao + 0.05)
	Debris:AddItem(enche, d.duracao + 0.05)
end

function FX.Meteoro(d)
	if d.estilo == "fera" or d.estilo == "anjo" then
		local cor = d.estilo == "anjo" and Color3.fromRGB(255, 245, 200) or d.cor
		task.delay(0.35, function()
			local raio = peca({ Size = Vector3.new(d.estilo == "anjo" and 5 or 1.2, 80, d.estilo == "anjo" and 5 or 1.2), CFrame = CFrame.new(d.pos + Vector3.new(0, 40, 0)), Color = cor, Transparency = 0.1 })
			sumir(raio, 0.35, { Size = Vector3.new(0.2, 80, 0.2) })
			bola(d.pos, 4, cor, 0.4, 3)
		end)
		return
	end
	local de = d.pos + Vector3.new(-14, 70, 10)
	local m = peca({ Shape = Enum.PartType.Ball, Size = Vector3.one * 3.5, CFrame = CFrame.new(de), Color = d.cor })
	local brilho = peca({ Shape = Enum.PartType.Ball, Size = Vector3.one * 5, CFrame = CFrame.new(de), Color = Color3.new(1, 1, 1), Transparency = 0.6 })
	TweenService:Create(m, TweenInfo.new(0.45, Enum.EasingStyle.Linear), { CFrame = CFrame.new(d.pos) }):Play()
	TweenService:Create(brilho, TweenInfo.new(0.45, Enum.EasingStyle.Linear), { CFrame = CFrame.new(d.pos) }):Play()
	task.delay(0.45, function()
		m:Destroy()
		brilho:Destroy()
		bola(d.pos, 4, d.cor, 0.45, 3.5)
		anel(d.pos, 8, d.cor, 0.4)
	end)
end

local function numero(pos, valor, cor)
	local a = peca({ Size = Vector3.one * 0.2, CFrame = CFrame.new(pos + Vector3.new((math.random() - 0.5) * 3, 2.5, (math.random() - 0.5) * 3)), Transparency = 1 })
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(110, 40)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 140
	bb.Parent = a
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = Formulas.curto(valor)
	t.TextColor3 = cor
	t.TextStrokeTransparency = 0
	t.Parent = bb
	local sc = Instance.new("UIScale")
	sc.Scale = 1.6
	sc.Parent = t
	TweenService:Create(sc, TweenInfo.new(0.15), { Scale = 1 }):Play()
	TweenService:Create(a, TweenInfo.new(0.8, Enum.EasingStyle.Quad), { CFrame = a.CFrame + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(a, 0.85)
end

function FX.Acerto(d)
	local cor = d.cor or Color3.new(1, 1, 1)
	local p = peca({ Size = Vector3.one * 0.8, CFrame = CFrame.new(d.pos + Vector3.new(0, 1, 0)) * CFrame.Angles(math.random(), math.random(), math.random()), Color = cor, Transparency = 0.1 })
	sumir(p, 0.18, { Size = Vector3.one * 2.4 })
	if d.quem == player then
		numero(d.pos, d.valor, d.cor or Color3.fromRGB(255, 240, 120))
	elseif d.quem == nil then
		local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if r and (r.Position - d.pos).Magnitude < 3 then
			numero(d.pos, d.valor, Color3.fromRGB(255, 70, 70))
			tremer(0.3, 0.12)
		end
	end
end

function FX.GolpeInimigo(d)
	local r = d.model and d.model.PrimaryPart
	if not r then return end
	if d.forte then
		local h = peca({ Shape = Enum.PartType.Ball, Size = r.Size * 2.2, CFrame = r.CFrame, Color = Color3.fromRGB(255, 40, 40), Transparency = 0.6 })
		sumir(h, 0.6, { Size = r.Size * 3 })
	else
		local pos = (r.CFrame * CFrame.new(0, 0, -r.Size.Z * 1.5)).Position
		bola(pos, 1.5, Color3.fromRGB(255, 80, 80), 0.2, 2)
	end
end

function FX.Morte(d)
	local n = d.grande and 24 or 10
	for _ = 1, n do
		local cubo = peca({ Size = Vector3.one * (d.grande and 2 or 1), CFrame = CFrame.new(d.pos) * CFrame.Angles(math.random(), math.random(), math.random()), Color = d.cor })
		local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5).Unit * (d.grande and 18 or 8)
		sumir(cubo, 0.7, { CFrame = cubo.CFrame + dir })
	end
	bola(d.pos, d.grande and 10 or 4, d.cor, 0.5, 2.5, 0.3)
end

function FX.Moedas(d)
	if d.quem ~= player then return end
	for _ = 1, d.qtd do
		local m = peca({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 1.2, 1.2), CFrame = CFrame.new(d.pos + Vector3.new(0, 2, 0)), Color = Color3.fromRGB(255, 205, 60), Material = Enum.Material.Neon })
		local alvo = d.pos + Vector3.new((math.random() - 0.5) * 8, 5 + math.random() * 3, (math.random() - 0.5) * 8)
		TweenService:Create(m, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { CFrame = CFrame.new(alvo) * CFrame.Angles(0, math.random() * 6, 0) }):Play()
		task.delay(0.4, function()
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if r then
				TweenService:Create(m, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = r.CFrame, Size = Vector3.new(0.1, 0.3, 0.3) }):Play()
			end
			Debris:AddItem(m, 0.32)
		end)
	end
end

function FX.Renascer(d)
	local r = d.char and d.char:FindFirstChild("HumanoidRootPart")
	if not r then return end
	local pilar = peca({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(120, 4, 4), CFrame = CFrame.new(r.Position + Vector3.new(0, 55, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 220, 90), Transparency = 0.2 })
	sumir(pilar, 1.2, { Size = Vector3.new(120, 14, 14) })
	anel(r.Position - Vector3.new(0, 2.8, 0), 20, Color3.fromRGB(255, 220, 90), 0.8)
end

function Efeitos.iniciar()
	pasta = Instance.new("Folder")
	pasta.Name = "EfeitosLocais"
	pasta.Parent = Workspace

	Net.get("Fx").OnClientEvent:Connect(function(tipo, dados)
		local f = FX[tipo]
		if f then
			local ok, err = pcall(f, dados)
			if not ok then warn("[Efeitos] " .. tostring(tipo) .. ": " .. tostring(err)) end
		end
	end)
	Net.get("Empurrao").OnClientEvent:Connect(function(vel)
		local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if r and typeof(vel) == "Vector3" then
			r.AssemblyLinearVelocity = vel
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		local ok, err = pcall(animarGuardioes, dt)
		if not ok then warn("[Efeitos] animar: " .. tostring(err)) end
	end)
end

return Efeitos
