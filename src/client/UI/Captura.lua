-- Captura.lua — minigame: pontos aparecem em volta do monstro, clique quando o anel fechar!
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Net = require(Shared.Net)
local Monstros = require(Shared.MonstrosAdapter)
local T = require(script.Parent.Tema)
local Hud = require(script.Parent.Hud)
local N = require(script.Parent.Notificacoes)

local Captura = {}
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local gui = T.gui("Captura", 30)
local ativo = false

local tela = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = gui })
local vinheta = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Parent = tela })
local cabecalho = T.novo("Frame", { Size = UDim2.fromOffset(460, 90), Position = UDim2.new(0.5, 0, 0, 30), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = T.cores.fundo, Parent = tela })
T.canto(cabecalho, 16)
local bordaCab = T.borda(cabecalho, T.cores.rosa, 4)
local nomeL = T.novo("TextLabel", { Size = UDim2.new(1, -20, 0, 40), Position = UDim2.fromOffset(10, 4), Text = "", Parent = cabecalho })
local dicaL = T.novo("TextLabel", { Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 44), Text = "Clique nos pontos quando o anel encostar no círculo!", TextColor3 = Color3.fromRGB(220, 210, 255), Parent = cabecalho })
local bolinhas = T.novo("Frame", { Size = UDim2.new(1, -20, 0, 16), Position = UDim2.fromOffset(10, 68), BackgroundTransparency = 1, Parent = cabecalho })
local layoutB = Instance.new("UIListLayout")
layoutB.FillDirection = Enum.FillDirection.Horizontal
layoutB.HorizontalAlignment = Enum.HorizontalAlignment.Center
layoutB.Padding = UDim.new(0, 6)
layoutB.Parent = bolinhas

local function posTela(pos3)
	local v, visivel = camera:WorldToViewportPoint(pos3)
	return Vector2.new(v.X, v.Y), visivel and v.Z > 0
end

-- cubo de captura (cubinho que voa até o monstro)
local function cuboCaptura(modelo, sucesso)
	if Monstros.temAnimador and modelo and modelo.PrimaryPart then
		-- sequência do módulo de animações (cubo aparece, suga o monstro, treme)
		local anim = Monstros.animador(modelo)
		pcall(function() anim:CaptureSequence(sucesso) end)
		task.wait(2.4)
		return
	end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or not modelo or not modelo.PrimaryPart then return end
	local alvo = modelo.PrimaryPart.Position
	local cubo = Instance.new("Part")
	cubo.Size = Vector3.new(1.6, 1.6, 1.6)
	cubo.Anchored = true
	cubo.CanCollide = false
	cubo.Material = Enum.Material.Neon
	cubo.Color = T.cores.rosa
	cubo.CFrame = hrp.CFrame * CFrame.new(1, 2, -1)
	cubo.Parent = workspace
	local faixa = Instance.new("Part")
	faixa.Size = Vector3.new(1.7, 0.4, 1.7)
	faixa.Anchored = true
	faixa.CanCollide = false
	faixa.Color = Color3.new(1, 1, 1)
	faixa.Material = Enum.Material.SmoothPlastic
	faixa.Parent = cubo
	local inicio = cubo.Position
	local chao = alvo - Vector3.new(0, (modelo:GetAttribute("Altura") or 6) * 0.4, 0)
	local t0 = os.clock()
	while os.clock() - t0 < 0.5 do
		local a = (os.clock() - t0) / 0.5
		local p = inicio:Lerp(chao, a) + Vector3.new(0, math.sin(a * math.pi) * 8, 0)
		cubo.CFrame = CFrame.new(p) * CFrame.Angles(a * 10, a * 8, 0)
		faixa.CFrame = cubo.CFrame
		RunService.RenderStepped:Wait()
	end
	-- monstro é sugado
	local partes = {}
	for _, d in ipairs(modelo:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(partes, { p = d, t = d.Transparency }) end
	end
	for _, info in ipairs(partes) do
		TweenService:Create(info.p, TweenInfo.new(0.3), { Transparency = 1 }):Play()
	end
	local etiqueta = modelo.PrimaryPart:FindFirstChild("Etiqueta")
	if etiqueta then etiqueta.Enabled = false end
	local luz = Instance.new("PointLight")
	luz.Color = T.cores.rosa
	luz.Range = 14
	luz.Brightness = 4
	luz.Parent = cubo
	cubo.CFrame = CFrame.new(chao + Vector3.new(0, 0.8, 0))
	faixa.CFrame = cubo.CFrame
	task.wait(0.35)
	-- treme
	for i = 1, 3 do
		for _, ang in ipairs({ 0.4, -0.4, 0 }) do
			cubo.CFrame = CFrame.new(chao + Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, 0, ang)
			faixa.CFrame = cubo.CFrame
			task.wait(0.09)
		end
		T.som("clique", 0.4, 0.6 + i * 0.1)
		task.wait(0.25)
	end
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Rate = 0
	pe.Speed = NumberRange.new(10, 18)
	pe.Lifetime = NumberRange.new(0.5, 1)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new(1.2, 0)
	pe.Color = ColorSequence.new(sucesso and Color3.fromRGB(255, 230, 100) or Color3.fromRGB(255, 90, 90))
	pe.Parent = cubo
	pe:Emit(40)
	if not sucesso then
		for _, info in ipairs(partes) do
			if info.p.Parent then TweenService:Create(info.p, TweenInfo.new(0.2), { Transparency = info.t }):Play() end
		end
		if etiqueta then etiqueta.Enabled = true end
		cubo.Transparency = 1
		faixa.Transparency = 1
	else
		cubo.Color = T.cores.amarelo
	end
	game:GetService("Debris"):AddItem(cubo, 1.2)
end

local resultadoPendente
Net.get("CapturaResultado").OnClientEvent:Connect(function(r)
	resultadoPendente = r
end)

local function jogar(dados)
	if ativo then return end
	ativo = true
	local modelo = dados.modelo
	local params = dados.params
	local rar = Config.RARIDADES[dados.raridade] or Config.RARIDADES.Comum
	Hud.mostrar(false)
	T.fecharTudo()
	tela.Visible = true
	vinheta.BackgroundTransparency = 1
	T.tween(vinheta, 0.3, { BackgroundTransparency = 0.55 })
	nomeL.Text = (dados.brilhante and "✨ " or "") .. dados.nome .. "  ·  Nv. " .. dados.nivel
	nomeL.TextColor3 = rar.cor
	bordaCab.Color = rar.cor
	dicaL.Text = ("Acerte %d de %d pontos! Clique quando o anel ficar VERDE (amarelo também vale)."):format(params.minimo, params.pontos)
	for _, c in ipairs(bolinhas:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
	local marcas = {}
	for i = 1, params.pontos do
		local b = T.novo("Frame", { Size = UDim2.fromOffset(16, 16), BackgroundColor3 = T.cores.fundo3, Parent = bolinhas })
		T.canto(b, 8)
		marcas[i] = b
	end
	-- câmera foca no monstro
	local camAntes = camera.CameraType
	local alvoPos = modelo and modelo.PrimaryPart and modelo.PrimaryPart.Position or camera.CFrame.Position
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp and modelo and modelo.PrimaryPart then
		camera.CameraType = Enum.CameraType.Scriptable
		local dir = (hrp.Position - alvoPos) * Vector3.new(1, 0, 1)
		dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, 1)
		local altura = modelo:GetAttribute("Altura") or 6
		local camPos = alvoPos + dir * (altura * 1.6 + 8) + Vector3.new(0, altura * 0.6 + 2, 0)
		T.tween(camera, 0.5, { CFrame = CFrame.lookAt(camPos, alvoPos + Vector3.new(0, altura * 0.2, 0)) })
	end
	task.wait(0.7)

	local acertos, perfeitos = 0, 0
	local tela2 = gui.AbsoluteSize
	for i = 1, params.pontos do
		-- posição perto do monstro na tela (com um pouco de aleatoriedade)
		local centro = Vector2.new(tela2.X / 2, tela2.Y / 2)
		if modelo and modelo.PrimaryPart then
			local p2, vis = posTela(modelo.PrimaryPart.Position)
			if vis then centro = p2 end
		end
		local raioArea = math.min(tela2.X, tela2.Y) * 0.22
		local pos = centro + Vector2.new(math.random(-100, 100) / 100 * raioArea, math.random(-80, 80) / 100 * raioArea)
		pos = Vector2.new(math.clamp(pos.X, 80, tela2.X - 80), math.clamp(pos.Y, 140, tela2.Y - 80))
		-- se o módulo de monstros disse em qual parte do corpo fica o ponto, o alvo gruda nela
		local infoAlvo = params.alvos and params.alvos[i]
		local parteAlvo = infoAlvo and modelo and modelo:FindFirstChild(infoAlvo.parte, true)
		if parteAlvo and not parteAlvo:IsA("BasePart") then parteAlvo = nil end
		local function posMundo(t)
			if not parteAlvo or not parteAlvo.Parent then return nil end
			local off = infoAlvo.offset
			if params.movem then off += Vector3.new(math.sin(t * 2.2) * 0.3, math.cos(t * 1.7) * 0.3, 0) end
			return (parteAlvo.CFrame * CFrame.new(off * parteAlvo.Size)).Position
		end
		if parteAlvo then
			local p2, vis = posTela(posMundo(0))
			if vis then pos = p2 end
		end
		local tam = params.tamanho
		local alvo = T.novo("TextButton", { Size = UDim2.fromOffset(tam, tam), Position = UDim2.fromOffset(pos.X, pos.Y), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0.1, BackgroundColor3 = rar.cor, Text = tostring(i), AutoButtonColor = false, Parent = tela })
		T.canto(alvo, UDim.new(0.5, 0))
		T.borda(alvo, T.cores.branco, 4)
		local anel = T.novo("Frame", { Size = UDim2.fromScale(2.4, 2.4), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Parent = alvo })
		T.canto(anel, UDim.new(0.5, 0))
		local anelBorda = T.borda(anel, T.cores.amarelo, 5)
		local escAlvo = T.escala(alvo)
		escAlvo.Scale = 0
		T.tween(escAlvo, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
		local inicio = os.clock()
		local resultado
		local con = alvo.Activated:Connect(function()
			if resultado then return end
			local frac = (os.clock() - inicio) / params.tempo
			local escalaAnel = 2.4 - 1.5 * frac
			if escalaAnel <= 1.25 then resultado = "perfeito"
			elseif escalaAnel <= 1.9 then resultado = "bom"
			else resultado = "errou" end -- cedo demais!
		end)
		while not resultado and os.clock() - inicio < params.tempo do
			local frac = (os.clock() - inicio) / params.tempo
			local pm = posMundo(os.clock() - inicio)
			if pm then
				local p2, vis = posTela(pm)
				if vis then alvo.Position = UDim2.fromOffset(p2.X, p2.Y) end
			end
			local e = 2.4 - 1.5 * frac
			anel.Size = UDim2.fromScale(e, e)
			anelBorda.Color = e <= 1.25 and T.cores.verde or (e <= 1.9 and T.cores.amarelo or T.cores.vermelho)
			RunService.RenderStepped:Wait()
		end
		con:Disconnect()
		resultado = resultado or "errou"
		-- espera o anel terminar mesmo se clicou antes (o servidor confere o tempo total)
		if resultado ~= "errou" then task.wait(math.max(0, params.tempo * 0.35 - (os.clock() - inicio))) end
		if resultado ~= "errou" then
			acertos += 1
			if resultado == "perfeito" then perfeitos += 1 end
			marcas[i].BackgroundColor3 = resultado == "perfeito" and T.cores.amarelo or T.cores.verde
			N.flutuante(resultado == "perfeito" and "PERFEITO!" or "BOM!", UDim2.fromOffset(pos.X, pos.Y - 40), resultado == "perfeito" and T.cores.amarelo or T.cores.verde, 180)
			T.som("sucesso", 0.4, resultado == "perfeito" and 1.6 or 1.2)
			if modelo and modelo.PrimaryPart then
				Monstros.efeitoCapturaClique(modelo, resultado, posMundo(os.clock() - inicio) or modelo.PrimaryPart.Position)
			end
			T.tween(escAlvo, 0.15, { Scale = 1.4 })
			T.tween(alvo, 0.15, { BackgroundTransparency = 1, TextTransparency = 1 })
		else
			marcas[i].BackgroundColor3 = T.cores.vermelho
			Monstros.efeitoCapturaClique(modelo, "errou", nil)
			N.flutuante("ERROU", UDim2.fromOffset(pos.X, pos.Y - 40), T.cores.vermelho, 150)
			T.som("erro", 0.4, 0.6)
			T.tween(escAlvo, 0.15, { Scale = 0 })
		end
		game:GetService("Debris"):AddItem(alvo, 0.2)
		task.wait(0.18)
	end

	resultadoPendente = nil
	Net.get("CapturaFim"):FireServer(dados.token, acertos, perfeitos)
	local t = 0
	while not resultadoPendente and t < 5 do t += task.wait(0.05) end
	local r = resultadoPendente or { sucesso = false, motivo = "erro" }
	T.tween(vinheta, 0.3, { BackgroundTransparency = 1 })
	cabecalho.Visible = false
	cuboCaptura(modelo, r.sucesso)
	if r.sucesso then
		N.titulo(r.brilhante and "✨ CAPTUROU UM BRILHANTE! ✨" or "CAPTUROU!", r.nome .. (r.novo and "  ·  NOVO NA COLEÇÃO!" or ""), (Config.RARIDADES[r.raridade] or rar).cor, 2.8)
		N.mostrar(("+%s moedas%s"):format(Util.formatar(r.moedas or 0), (r.gemas or 0) > 0 and ("  +" .. r.gemas .. " gemas") or ""), "sucesso")
	else
		local msg = r.motivo == "fugiu" and "O monstro fugiu!" or (r.motivo == "cheio" and "Inventário cheio!" or "Escapou! Tente de novo")
		N.titulo(msg, r.acertos and ("Você acertou " .. r.acertos .. " de " .. (r.minimo or "?") .. " necessários") or nil, T.cores.vermelho, 2.2)
	end
	task.wait(0.6)
	camera.CameraType = (camAntes == Enum.CameraType.Scriptable) and Enum.CameraType.Custom or camAntes
	tela.Visible = false
	cabecalho.Visible = true
	Hud.mostrar(true)
	ativo = false
end

Net.get("CapturaInicio").OnClientEvent:Connect(function(dados)
	task.spawn(jogar, dados)
end)

function Captura.ativo() return ativo end
return Captura
