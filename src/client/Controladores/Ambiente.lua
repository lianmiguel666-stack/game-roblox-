-- Ambiente.lua — tela de carregamento, faixa com o nome da ilha (estilo aventura)
-- e clima/cores diferentes em cada ilha.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ilhas = require(Shared.Ilhas)
local Castelos = require(Shared.Castelos)
local Identidade = require(Shared.IdentidadeIlhas)
local Net = require(Shared.Net)
local T = require(script.Parent.Parent.UI.Tema)
local N = require(script.Parent.Parent.UI.Notificacoes)

local player = Players.LocalPlayer
local Amb = {}

---------------------------------------------------------------------
-- CARREGANDO
---------------------------------------------------------------------
local guiCarregar = T.gui("Carregando", 100)
local fundo = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = guiCarregar })
T.gradiente(fundo, Color3.fromRGB(120, 200, 255), Color3.fromRGB(225, 245, 255), 90)
-- nuvens quadradinhas passando
local nuvens = {}
for i = 1, 6 do
	local n = T.novo("Frame", { Size = UDim2.fromOffset(110 + i * 14, 34), Position = UDim2.new((i - 1) / 6, 0, 0.08 + (i % 3) * 0.1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.15, Parent = fundo })
	T.canto(n, 6)
	local topo = T.novo("Frame", { Size = UDim2.new(0.5, 0, 0, 26), Position = UDim2.new(0.2, 0, 0, -20), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.15, Parent = n })
	T.canto(topo, 6)
	nuvens[i] = { f = n, x = (i - 1) / 6, v = 0.012 + (i % 3) * 0.006 }
end
-- chão de grama e terra em blocos
local chao = T.novo("Frame", { Size = UDim2.new(1, 0, 0.16, 0), Position = UDim2.fromScale(0, 0.84), BackgroundColor3 = Color3.fromRGB(150, 95, 55), BorderSizePixel = 0, Parent = fundo })
T.novo("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = Color3.fromRGB(95, 200, 75), BorderSizePixel = 0, Parent = chao })
local CORES_LETRAS = {
	Color3.fromRGB(255, 85, 85), Color3.fromRGB(255, 160, 50), Color3.fromRGB(255, 215, 50), Color3.fromRGB(90, 210, 90),
	Color3.fromRGB(70, 170, 255), Color3.fromRGB(160, 110, 255), Color3.fromRGB(255, 110, 200),
}
local CONTORNO = Color3.fromRGB(30, 25, 60)
-- título em bloquinhos de brinquedo
local tituloC = T.novo("Frame", { Size = UDim2.fromOffset(560, 80), Position = UDim2.fromScale(0.5, 0.36), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Parent = fundo })
T.escala(tituloC)
local letrasC = {}
do
	local palavra = Config.NOME_JOGO:upper()
	local n = #palavra
	local passo = 560 / math.max(n, 1)
	for i = 1, n do
		local ch = palavra:sub(i, i)
		if ch ~= " " then
			local q = T.novo("TextLabel", {
				Size = UDim2.fromOffset(passo - 6, 70), Position = UDim2.fromOffset((i - 1) * passo + 3, 5),
				BackgroundColor3 = CORES_LETRAS[(i - 1) % #CORES_LETRAS + 1], BackgroundTransparency = 0, Text = ch, TextColor3 = Color3.new(1, 1, 1),
				TextStrokeTransparency = 0, TextStrokeColor3 = CONTORNO, TextSize = 46, Font = T.FONTE, Parent = tituloC,
			})
			T.canto(q, 10)
			T.borda(q, CONTORNO, 4)
			T.gradiente(q, Color3.new(1, 1, 1), Color3.fromRGB(205, 205, 205), 90)
			letrasC[#letrasC + 1] = { q = q, y = 5, i = i }
		end
	end
end
-- o fundo segura os cliques (nada atrás dele pode ser apertado sem querer)
fundo.Active = true
local subC = T.novo("TextLabel", { Size = UDim2.fromScale(0.8, 0.06), Position = UDim2.fromScale(0.5, 0.52), AnchorPoint = Vector2.new(0.5, 0.5), Text = "Conectando ao servidor...", TextColor3 = Color3.new(1, 1, 1), TextStrokeColor3 = CONTORNO, TextStrokeTransparency = 0, Parent = fundo })
-- barra de progresso em blocos
local barra = T.novo("Frame", { Size = UDim2.fromOffset(360, 30), Position = UDim2.fromScale(0.5, 0.62), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(255, 255, 255), Parent = fundo })
T.canto(barra, 8)
T.borda(barra, CONTORNO, 4)
local enche = T.novo("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(90, 210, 90), Parent = barra })
T.canto(enche, 8)
T.gradiente(enche, Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190), 90)
-- número da porcentagem em cima da barra
local pctC = T.novo("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "0%", TextColor3 = Color3.new(1, 1, 1), TextStrokeColor3 = CONTORNO, TextStrokeTransparency = 0, TextSize = 20, Font = T.FONTE, ZIndex = 3, Parent = barra })
-- bloquinhos pulando em cima do chão
local blocos = {}
for i = 1, 5 do
	local q = T.novo("Frame", { Size = UDim2.fromOffset(34, 34), Position = UDim2.new(0.5, (i - 3) * 52, 0.84, -17), AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = CORES_LETRAS[i], Parent = fundo })
	T.canto(q, 8)
	T.borda(q, CONTORNO, 3)
	-- olhinhos
	for k = -1, 1, 2 do
		local olho = T.novo("Frame", { Size = UDim2.fromOffset(7, 9), Position = UDim2.new(0.5, k * 7, 0.42, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = CONTORNO, Parent = q })
		T.canto(olho, 3)
	end
	blocos[i] = q
end
local progresso = 0
local dicas = {
	"Clique no botão TREINAR para evoluir seus monstros!",
	"Pegue um barco no porto para explorar outras ilhas.",
	"Monstros raros pedem mais pontos certos na captura.",
	"Aperte espaço no ar para dar um pulo duplo e Q para o dash!",
	"Baús do tesouro aparecem pelas ilhas. Fique de olho!",
	"Os chefes ficam nas arenas. Vença para ganhar muitas gemas!",
}
local dicaC = T.novo("TextLabel", { Size = UDim2.fromScale(0.8, 0.05), Position = UDim2.fromScale(0.5, 0.92), AnchorPoint = Vector2.new(0.5, 0.5), Text = "💡 " .. dicas[math.random(1, #dicas)], TextColor3 = Color3.new(1, 1, 1), TextStrokeColor3 = CONTORNO, TextStrokeTransparency = 0.2, Parent = fundo })
local con = RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	for i, q in ipairs(blocos) do
		local pulo = math.abs(math.sin(t * 4 + i * 0.8))
		q.Position = UDim2.new(0.5, (i - 3) * 52, 0.84, -pulo * 40)
		q.Rotation = math.sin(t * 4 + i * 0.8) * 8
		q.Size = UDim2.fromOffset(34 + (1 - pulo) * 4, 34 - (1 - pulo) * 4)
	end
	for _, l in ipairs(letrasC) do
		l.q.Position = UDim2.fromOffset(l.q.Position.X.Offset, l.y + math.sin(t * 3 + l.i * 0.5) * 6)
	end
	for _, n in ipairs(nuvens) do
		n.x += n.v * dt
		if n.x > 1.1 then n.x = -0.25 end
		n.f.Position = UDim2.new(n.x, 0, n.f.Position.Y.Scale, 0)
	end
	local x = enche.Size.X.Scale + (progresso - enche.Size.X.Scale) * math.min(1, dt * 4)
	enche.Size = UDim2.new(x, 0, 1, 0)
	pctC.Text = math.floor(x * 100 + 0.5) .. "%"
end)
-- Progresso de verdade: o servidor conta quanto do mapa já fez (CarregandoProgresso / CarregandoEtapa).
-- Depois falta só o seu personagem nascer. Nunca trava: no máximo TEMPO_MAXIMO segundos.
local TEMPO_MAXIMO = 75
local function fecharCarregando()
	if not guiCarregar.Parent then return end
	T.tween(fundo, 0.6, { BackgroundTransparency = 1 })
	for _, d in ipairs(fundo:GetDescendants()) do
		if d:IsA("TextLabel") then T.tween(d, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1, BackgroundTransparency = 1 }) end
		if d:IsA("Frame") then T.tween(d, 0.5, { BackgroundTransparency = 1 }) end
		if d:IsA("UIStroke") then T.tween(d, 0.5, { Transparency = 1 }) end
	end
	task.wait(0.7)
	con:Disconnect()
	guiCarregar:Destroy()
end
task.spawn(function()
	local ok, err = pcall(function()
		local t0 = os.clock()
		local ultimaDica = 0
		local function tempo() return os.clock() - t0 end
		local function trocarDica()
			if tempo() - ultimaDica > 4 then
				ultimaDica = tempo()
				dicaC.Text = "💡 " .. dicas[math.random(1, #dicas)]
			end
		end
		-- 1) mapa (até 85% da barra)
		while not workspace:GetAttribute("MapaPronto") and tempo() < TEMPO_MAXIMO do
			local p = workspace:GetAttribute("CarregandoProgresso")
			local etapa = workspace:GetAttribute("CarregandoEtapa")
			if typeof(p) == "number" then progresso = math.max(progresso, p * 0.85) end
			if typeof(etapa) == "string" then subC.Text = etapa end
			trocarDica()
			task.wait(0.15)
		end
		-- 2) personagem (até 100%)
		progresso = math.max(progresso, 0.88)
		subC.Text = "Chamando seu personagem..."
		while not player.Character and tempo() < TEMPO_MAXIMO do
			trocarDica()
			task.wait(0.15)
		end
		progresso = 1
		if tempo() >= TEMPO_MAXIMO then
			subC.Text = "Demorou um pouco... entrando assim mesmo!"
			warn("[Carregando] passou de " .. TEMPO_MAXIMO .. "s; fechando a tela mesmo assim")
		else
			subC.Text = "Pronto!"
		end
		task.wait(0.6)
	end)
	if not ok then warn("[Carregando] erro: " .. tostring(err)) end
	fecharCarregando()
end)

---------------------------------------------------------------------
-- CLIMA POR ILHA
---------------------------------------------------------------------
local PRESETS = {
	dia = { atm = Color3.fromRGB(200, 220, 255), dens = 0.28, tint = Color3.fromRGB(255, 255, 255), sat = 0.18 },
	tarde = { atm = Color3.fromRGB(255, 210, 160), dens = 0.32, tint = Color3.fromRGB(255, 240, 220), sat = 0.2 },
	nublado = { atm = Color3.fromRGB(170, 190, 160), dens = 0.42, tint = Color3.fromRGB(225, 240, 220), sat = 0.05 },
	frio = { atm = Color3.fromRGB(220, 240, 255), dens = 0.38, tint = Color3.fromRGB(230, 245, 255), sat = 0.05 },
	fogo = { atm = Color3.fromRGB(255, 140, 90), dens = 0.4, tint = Color3.fromRGB(255, 225, 205), sat = 0.25 },
	noite = { atm = Color3.fromRGB(120, 100, 200), dens = 0.3, tint = Color3.fromRGB(230, 220, 255), sat = 0.3 },
	sombrio = { atm = Color3.fromRGB(90, 50, 130), dens = 0.48, tint = Color3.fromRGB(220, 200, 255), sat = 0.1 },
	ceu = { atm = Color3.fromRGB(255, 230, 250), dens = 0.2, tint = Color3.fromRGB(255, 250, 255), sat = 0.25 },
	mar = { atm = Color3.fromRGB(180, 215, 255), dens = 0.3, tint = Color3.fromRGB(245, 250, 255), sat = 0.15 },
	espaco = { atm = Color3.fromRGB(30, 25, 60), dens = 0.05, tint = Color3.fromRGB(235, 230, 255), sat = 0.3 },
	nebulosa = { atm = Color3.fromRGB(90, 30, 120), dens = 0.12, tint = Color3.fromRGB(255, 225, 255), sat = 0.45 },
}

local function aplicarClima(nome)
	local p = PRESETS[nome] or PRESETS.dia
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if atm then T.tween(atm, 2, { Color = p.atm, Density = p.dens }) end
	if cc then T.tween(cc, 2, { TintColor = p.tint, Saturation = p.sat }) end
end


---------------------------------------------------------------------
-- CLIMA DE CADA ILHA: partículas em volta do jogador e cor da água
-- (pétalas no Prado, folhas na Floresta, vagalumes no Pântano, areia no
-- Deserto, brasas no Vulcão, neve na Geleira, chuva neon na Cidade...)
---------------------------------------------------------------------
local rgb = Color3.fromRGB
local function seq(...) return ColorSequence.new(...) end
local CLIMAS = {
	petalas = { Rate = 6, Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(3, 5), Size = NumberSequence.new(0.35),
		Color = seq(rgb(255, 170, 200), rgb(255, 255, 255)), RotSpeed = NumberRange.new(-90, 90), Acceleration = Vector3.new(2, -1, 0) },
	brisa = { Rate = 4, Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(4, 8), Size = NumberSequence.new(0.25),
		Color = seq(rgb(255, 255, 255)), Transparency = NumberSequence.new(0.3, 1), Acceleration = Vector3.new(6, 0, 2) },
	folhas = { Rate = 10, Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(2, 4), Size = NumberSequence.new(0.5),
		Color = seq(rgb(90, 170, 60), rgb(230, 160, 50)), RotSpeed = NumberRange.new(-120, 120), Acceleration = Vector3.new(1.5, -1.5, 1) },
	vagalumes = { Rate = 8, Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(0.5, 1.5), Size = NumberSequence.new(0.3),
		Color = seq(rgb(230, 255, 120)), LightEmission = 1, SpreadAngle = Vector2.new(180, 180), Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) }), baixo = true },
	areia = { Rate = 30, Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(2, 4), Size = NumberSequence.new(0.2),
		Color = seq(rgb(240, 200, 140)), Transparency = NumberSequence.new(0.3, 1), Acceleration = Vector3.new(25, -2, 6), baixo = true },
	brasas = { Rate = 18, Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(1, 3), Size = NumberSequence.new(0.3, 0),
		Color = seq(rgb(255, 180, 60), rgb(255, 70, 30)), LightEmission = 1, Acceleration = Vector3.new(1, 6, 0), baixo = true },
	neve = { Rate = 35, Lifetime = NumberRange.new(6, 8), Speed = NumberRange.new(4, 7), Size = NumberSequence.new(0.35),
		Color = seq(rgb(255, 255, 255)), Acceleration = Vector3.new(1, -1, 0) },
	neon = { Rate = 70, Lifetime = NumberRange.new(1, 1.4), Speed = NumberRange.new(55, 70), Size = NumberSequence.new(0.12),
		Color = seq(rgb(140, 220, 255), rgb(255, 120, 230)), LightEmission = 0.6, Transparency = NumberSequence.new(0.3) },
	plumas = { Rate = 5, Lifetime = NumberRange.new(7, 10), Speed = NumberRange.new(1, 3), Size = NumberSequence.new(0.5),
		Color = seq(rgb(255, 255, 255), rgb(255, 220, 240)), RotSpeed = NumberRange.new(-40, 40), Acceleration = Vector3.new(1, -0.6, 0) },
	pixels = { Rate = 10, Lifetime = NumberRange.new(2, 4), Speed = NumberRange.new(0, 2), Size = NumberSequence.new(0.4),
		Color = seq(rgb(150, 80, 255), rgb(80, 255, 230)), LightEmission = 0.8, SpreadAngle = Vector2.new(180, 180), baixo = true },
	estrelas = { Rate = 6, Lifetime = NumberRange.new(2, 4), Speed = NumberRange.new(0, 0.5), Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.4), NumberSequenceKeypoint.new(1, 0) }),
		Color = seq(rgb(255, 245, 200)), LightEmission = 1, SpreadAngle = Vector2.new(180, 180), baixo = true },
	confete = { Rate = 20, Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(3, 6), Size = NumberSequence.new(0.3),
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 90, 140)), ColorSequenceKeypoint.new(0.33, rgb(255, 220, 70)),
			ColorSequenceKeypoint.new(0.66, rgb(90, 200, 255)), ColorSequenceKeypoint.new(1, rgb(130, 230, 110)) }), RotSpeed = NumberRange.new(-200, 200) },
}

local peca = Instance.new("Part")
peca.Name = "ClimaDaIlha"
peca.Anchored = true
peca.CanCollide = false
peca.CanQuery = false
peca.CanTouch = false
peca.Transparency = 1
peca.Size = Vector3.new(120, 1, 120)
peca.Parent = workspace
local emissor = Instance.new("ParticleEmitter")
emissor.EmissionDirection = Enum.NormalId.Bottom
emissor.Enabled = false
emissor.Parent = peca
local climaAtual
local corAguaPadrao = workspace.Terrain.WaterColor

RunService.RenderStepped:Connect(function()
	if not emissor.Enabled then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local alto = (climaAtual and CLIMAS[climaAtual] and CLIMAS[climaAtual].baixo) and 6 or 35
	peca.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, alto, 0))
end)

local function aplicarClimaIlha(id)
	local idt = id and Identidade.ILHAS[id]
	local nome = idt and idt.clima
	if nome ~= climaAtual then
		climaAtual = nome
		local cfg = nome and CLIMAS[nome]
		if cfg then
			emissor.Enabled = false
			emissor.LightEmission, emissor.RotSpeed, emissor.SpreadAngle = 0, NumberRange.new(0), Vector2.new(0, 0)
			emissor.Transparency, emissor.Acceleration = NumberSequence.new(0), Vector3.zero
			emissor.Rotation = NumberRange.new(0, 360)
			for k, v in pairs(cfg) do
				if k ~= "baixo" then emissor[k] = v end
			end
			peca.Size = cfg.baixo and Vector3.new(70, 14, 70) or Vector3.new(120, 1, 120)
			emissor.EmissionDirection = cfg.baixo and Enum.NormalId.Top or Enum.NormalId.Bottom
			emissor.Shape = Enum.ParticleEmitterShape.Box
			emissor.Enabled = true
		else
			emissor.Enabled = false
		end
	end
	local agua = (idt and idt.agua) or corAguaPadrao
	T.tween(workspace.Terrain, 3, { WaterColor = agua })
end

---------------------------------------------------------------------
-- FAIXA DA ILHA
---------------------------------------------------------------------
local guiFaixa = T.gui("FaixaIlha", 40)
local function faixa(ilha, nova)
	local f = T.novo("Frame", { Size = UDim2.new(0.7, 0, 0, 110), Position = UDim2.fromScale(0.5, 0.2), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Parent = guiFaixa })
	local linha1 = T.novo("Frame", { Size = UDim2.new(0, 0, 0, 4), Position = UDim2.new(0.5, 0, 0, 0), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = T.cores.branco, Parent = f })
	local linha2 = T.novo("Frame", { Size = UDim2.new(0, 0, 0, 4), Position = UDim2.new(0.5, 0, 1, -4), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = T.cores.branco, Parent = f })
	local nome = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0.6, 0), Position = UDim2.fromScale(0, 0.08), Text = ilha.icone .. "  " .. ilha.nome:upper() .. "  " .. ilha.icone, TextTransparency = 1, TextStrokeTransparency = 1, Parent = f })
	T.limiteTexto(nome, 64)
	local sub = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0.26, 0), Position = UDim2.fromScale(0, 0.7), Text = (nova and "✨ NOVA ILHA DESCOBERTA! ✨   " or "") .. "Nível recomendado " .. ilha.nivel
		.. (Castelos.TEMAS[ilha.id] and ("   ·   🏰 " .. Castelos.TEMAS[ilha.id][7]) or ""), TextColor3 = nova and T.cores.amarelo or Color3.fromRGB(230, 230, 230), TextTransparency = 1, TextStrokeTransparency = 1, Parent = f })
	T.tween(linha1, 0.5, { Size = UDim2.new(1, 0, 0, 4) })
	T.tween(linha2, 0.5, { Size = UDim2.new(1, 0, 0, 4) })
	task.wait(0.25)
	T.tween(nome, 0.5, { TextTransparency = 0, TextStrokeTransparency = 0 })
	T.tween(sub, 0.5, { TextTransparency = 0, TextStrokeTransparency = 0.3 })
	nome.Position = UDim2.fromScale(-0.05, 0.08)
	T.tween(nome, 3.5, { Position = UDim2.fromScale(0.05, 0.08) }, Enum.EasingStyle.Linear)
	task.wait(3)
	T.tween(nome, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
	T.tween(sub, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
	T.tween(linha1, 0.5, { Size = UDim2.new(0, 0, 0, 4) })
	T.tween(linha2, 0.5, { Size = UDim2.new(0, 0, 0, 4) })
	task.wait(0.6)
	f:Destroy()
end

local ultimaIlha
player:GetAttributeChangedSignal("IlhaAtual"):Connect(function()
	local id = player:GetAttribute("IlhaAtual")
	if id == "Mar" then
		aplicarClima("mar")
		aplicarClimaIlha(nil)
		return
	end
	local ilha = Ilhas.porId[id]
	if not ilha then return end
	aplicarClima(ilha.ceu)
	aplicarClimaIlha(id)
	if ultimaIlha ~= id then
		ultimaIlha = id
		task.spawn(faixa, ilha, false)
	end
end)

Net.get("IlhaNova").OnClientEvent:Connect(function(id, gemas)
	local ilha = Ilhas.porId[id]
	if not ilha then return end
	N.mostrar(("Nova ilha: %s! +%d gemas 💎"):format(ilha.nome, gemas), "especial", 5)
end)

return Amb
