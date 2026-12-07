-- ItensAdmin.lua — ferramentas que só o dono do jogo (e os admins) podem dar.
--
--   👋 Tapa Kick      : um tapa TÃO forte que o jogador voa e é expulso do servidor
--   💨 Tapa Voador    : manda o jogador voando longe (não expulsa)
--   ❄️ Varinha de Gelo: congela o jogador por alguns segundos
--
-- Só funciona a ferramenta que o SERVIDOR criou (ninguém consegue "fabricar" uma).
-- Admin.lua entrega com:  /itens   ou   /dar <jogador> tapa|voador|gelo|itens
-- Ninguém consegue usar um item de admin contra o dono do jogo ou outro admin.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local ItensAdmin = {}

-- Admin.lua troca estas duas funções pelas de verdade
ItensAdmin.protegido = function(_pl) return false end -- true = não leva tapa (dono/admin)
ItensAdmin.avisar = function(_pl, _texto, _tipo) end

local ALCANCE = 12       -- distância máxima do tapa (studs)
local ESPERA = 0.8       -- segundos entre um uso e outro
local TEMPO_GELO = 6     -- segundos congelado

local M = Enum.Material

ItensAdmin.ITENS = {
	tapa = { nome = "Slap Kick", icone = "👋", dica = "Get close to someone and click: a SLAP that kicks them from the server!", cor = Color3.fromRGB(235, 50, 60) },
	voador = { nome = "Flying Slap", icone = "💨", dica = "Get close and click: sends the player flying far away", cor = Color3.fromRGB(60, 150, 255) },
	gelo = { nome = "Ice Wand", icone = "❄️", dica = "Get close and click: freezes the player for 6 seconds", cor = Color3.fromRGB(140, 220, 255) },
}
ItensAdmin.ORDEM = { "tapa", "voador", "gelo" }

-- nomes que o /dar aceita para cada item
local APELIDOS = {
	tapa = "tapa", tapakick = "tapa", kick = "tapa", luva = "tapa", slap = "tapa",
	voador = "voador", tapavoador = "voador", voar = "voador", fling = "voador",
	gelo = "gelo", varinha = "gelo", varinhadegelo = "gelo", congelar = "gelo", freeze = "gelo",
	slapkick = "tapa", flyer = "voador", flyingslap = "voador", fly = "voador", ice = "gelo", wand = "gelo", icewand = "gelo",
}
function ItensAdmin.acharItem(texto)
	if not texto then return nil end
	return APELIDOS[texto:lower():gsub("[%s%-_]", "")]
end

---------------------------------------------------------------------
-- MODELOS
---------------------------------------------------------------------
local function peca(pai, nome, tam, cf, cor, mat, forma)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat or M.SmoothPlastic
	if forma then p.Shape = forma end
	p.CanCollide = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = pai
	return p
end

local function soldar(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

-- luva/mão aberta: palma + 4 dedos + dedão + punho. "s" = tamanho.
-- A palma fica de frente para -Z (é o lado que bate).
function ItensAdmin.montarMao(pai, origem, s, cor, corPunho, nomePalma)
	local palma = peca(pai, nomePalma or "Palma", Vector3.new(1.5, 1.6, 0.55) * s, origem, cor, M.SmoothPlastic)
	local function parte(nome, tam, off, c, forma)
		local p = peca(pai, nome, tam * s, origem * off, c or cor, M.SmoothPlastic, forma)
		soldar(palma, p)
		return p
	end
	-- cantos arredondados da palma
	parte("PalmaBaixo", Vector3.new(0.55, 1.5, 1.5), CFrame.new(0, -0.55 * s, 0) * CFrame.Angles(0, math.rad(90), 0), nil, Enum.PartType.Cylinder)
	-- dedos (um pouco abertos, como quem vai dar um tapa)
	local dedos = { { -0.56, 0.95, 0.85, -8 }, { -0.19, 1.05, 1.0, -3 }, { 0.19, 1.02, 0.95, 3 }, { 0.55, 0.9, 0.75, 9 } }
	for i, d in ipairs(dedos) do
		local x, y, comp, ang = d[1], d[2], d[3], d[4]
		local base = CFrame.new(x * s, (0.8 + comp / 2 - 0.15) * s, 0) * CFrame.Angles(0, 0, math.rad(-ang))
		parte("Dedo" .. i, Vector3.new(0.34, comp, 0.42), base)
		parte("Ponta" .. i, Vector3.new(0.42, 0.34, 0.34), base * CFrame.new(0, comp / 2 * s, 0) * CFrame.Angles(0, math.rad(90), 0), nil, Enum.PartType.Ball)
		-- dobrinha (junta) em cada dedo
		parte("Junta" .. i, Vector3.new(0.36, 0.06, 0.44), base * CFrame.new(0, comp * 0.12 * s, 0), (cor:Lerp(Color3.new(0, 0, 0), 0.25)))
	end
	-- dedão pro lado
	local dedao = CFrame.new(-0.92 * s, -0.05 * s, 0.05 * s) * CFrame.Angles(0, 0, math.rad(48))
	parte("Dedao", Vector3.new(0.4, 0.85, 0.44), dedao)
	parte("PontaDedao", Vector3.new(0.46, 0.4, 0.4), dedao * CFrame.new(0, 0.42 * s, 0) * CFrame.Angles(0, math.rad(90), 0), nil, Enum.PartType.Ball)
	-- punho da luva (faixa clarinha) e a manga
	parte("Punho", Vector3.new(0.7, 1.55, 1.55), CFrame.new(0, -1.05 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), corPunho, Enum.PartType.Cylinder)
	parte("Manga", Vector3.new(0.6, 1.3, 1.3), CFrame.new(0, -1.55 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), cor:Lerp(Color3.new(0, 0, 0), 0.3), Enum.PartType.Cylinder)
	-- costura branca no meio da palma
	parte("Costura", Vector3.new(1.0, 0.08, 0.58), CFrame.new(0, 0.25 * s, 0), corPunho)
	return palma
end

local function montarVarinha(tool)
	local cabo = peca(tool, "Handle", Vector3.new(0.3, 2.6, 0.3), CFrame.new(), Color3.fromRGB(70, 90, 140), M.SmoothPlastic)
	local function parte(nome, tam, off, cor, mat, forma)
		local p = peca(tool, nome, tam, cabo.CFrame * off, cor, mat, forma)
		soldar(cabo, p)
		return p
	end
	parte("Fita1", Vector3.new(0.36, 0.12, 0.36), CFrame.new(0, -0.6, 0), Color3.fromRGB(230, 240, 255), M.Metal)
	parte("Fita2", Vector3.new(0.36, 0.12, 0.36), CFrame.new(0, 0.7, 0), Color3.fromRGB(230, 240, 255), M.Metal)
	parte("Suporte", Vector3.new(0.55, 0.25, 0.55), CFrame.new(0, 1.35, 0), Color3.fromRGB(200, 215, 240), M.Metal)
	-- cristal de gelo: losango em cima + pontinhas
	local cristal = parte("Cristal", Vector3.new(0.75, 0.75, 0.75), CFrame.new(0, 1.95, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), ItensAdmin.ITENS.gelo.cor, M.Glass)
	cristal.Transparency = 0.15
	for i = 0, 3 do
		local a = math.rad(i * 90 + 45)
		local pt = parte("Lasca" .. i, Vector3.new(0.18, 0.55, 0.18), CFrame.new(math.cos(a) * 0.38, 1.85, math.sin(a) * 0.38) * CFrame.Angles(math.sin(a) * 0.6, 0, -math.cos(a) * 0.6), Color3.fromRGB(220, 245, 255), M.Glass)
		pt.Transparency = 0.2
	end
	local luz = Instance.new("PointLight")
	luz.Color = ItensAdmin.ITENS.gelo.cor
	luz.Range = 8
	luz.Brightness = 1.5
	luz.Parent = cristal
	return cabo
end

---------------------------------------------------------------------
-- FERRAMENTAS
---------------------------------------------------------------------
local criados = setmetatable({}, { __mode = "k" }) -- [tool] = chave do item (só as do servidor)

function ItensAdmin.criar(chave)
	local info = ItensAdmin.ITENS[chave]
	if not info then return nil end
	local tool = Instance.new("Tool")
	tool.Name = info.nome
	tool.ToolTip = info.icone .. " " .. info.dica
	tool.CanBeDropped = false
	tool:SetAttribute("ItemAdmin", chave)
	if chave == "gelo" then
		montarVarinha(tool)
		tool.Grip = CFrame.new(0, -0.6, 0)
	else
		local branco = Color3.fromRGB(250, 245, 235)
		ItensAdmin.montarMao(tool, CFrame.new(), 0.75, info.cor, branco, "Handle")
		-- segura pelo punho: dedos para cima e a palma virada para a frente
		tool.Grip = CFrame.new(0, -0.9, 0)
	end
	criados[tool] = chave
	if tool.Activated then tool.Activated:Connect(function() ItensAdmin._usar(tool) end) end
	return tool
end

-- dá o item (não duplica se a pessoa já tiver)
function ItensAdmin.dar(pl, chave)
	local info = ItensAdmin.ITENS[chave]
	if not info then return false end
	local bp = pl:FindFirstChildOfClass("Backpack")
	if not bp then return false end
	local char = pl.Character
	if bp:FindFirstChild(info.nome) or (char and char:FindFirstChild(info.nome)) then return true end
	local tool = ItensAdmin.criar(chave)
	tool:SetAttribute("Dono", pl.UserId)
	tool.Parent = bp
	return true
end

function ItensAdmin.tirarTodos(pl)
	for _, onde in ipairs({ pl:FindFirstChildOfClass("Backpack"), pl.Character }) do
		if onde then
			for _, t in ipairs(onde:GetChildren()) do
				if t:IsA("Tool") and t:GetAttribute("ItemAdmin") then t:Destroy() end
			end
		end
	end
end

---------------------------------------------------------------------
-- EFEITOS
---------------------------------------------------------------------
local function hrpDe(pl)
	local char = pl and pl.Character
	return char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
end

local function som(pai, id, volume, tom)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume or 1
	s.PlaybackSpeed = tom or 1
	s.RollOffMaxDistance = 200
	s.Parent = pai
	s:Play()
	Debris:AddItem(s, 4)
end

-- textão "PLAFT!" em cima da cabeça
local function balao(pai, texto, cor)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(260, 90)
	bb.StudsOffset = Vector3.new(0, 4, 0)
	bb.AlwaysOnTop = true
	bb.Parent = pai
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Text = texto
	l.TextScaled = true
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = cor
	l.TextStrokeTransparency = 0
	l.Rotation = math.random(-12, 12)
	l.Parent = bb
	TweenService:Create(bb, TweenInfo.new(0.9), { StudsOffset = Vector3.new(0, 8, 0) }):Play()
	TweenService:Create(l, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(bb, 1)
end

-- estrelinhas que espirram do impacto
local function estrelas(pos, cor)
	for _ = 1, 10 do
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.5, 0.5, 0.5)
		p.Shape = Enum.PartType.Ball
		p.Material = M.Neon
		p.Color = cor
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Anchored = true
		p.CFrame = CFrame.new(pos)
		p.Parent = workspace
		local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5).Unit * math.random(4, 8)
		TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { CFrame = CFrame.new(pos + dir), Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 }):Play()
		Debris:AddItem(p, 0.6)
	end
end

-- empurra o personagem (o servidor pega o controle do corpo por um instante)
local function arremessar(alvo, direcao, forca, subida)
	local hrp, hum = hrpDe(alvo)
	if not hrp or not hum then return end
	pcall(function() hrp:SetNetworkOwner(nil) end)
	hum.PlatformStand = true
	local d = Vector3.new(direcao.X, 0, direcao.Z)
	d = d.Magnitude > 0.01 and d.Unit or Vector3.new(0, 0, -1)
	hrp.AssemblyLinearVelocity = d * forca + Vector3.new(0, subida, 0)
	hrp.AssemblyAngularVelocity = Vector3.new(math.random(-20, 20), math.random(20, 35), math.random(-20, 20))
	return hrp, hum
end

local function devolver(alvo)
	local hrp, hum = hrpDe(alvo)
	if hum then hum.PlatformStand = false end
	if hrp then
		hrp.AssemblyAngularVelocity = Vector3.zero
		pcall(function() hrp:SetNetworkOwnershipAuto() end)
		pcall(function() hrp:SetNetworkOwner(alvo) end)
	end
end

local function chutarDoServidor(alvo, quem)
	task.delay(0.9, function()
		if alvo and alvo.Parent == Players then
			alvo:Kick("👋 You got SLAPPED so hard by " .. (quem and quem.Name or "an admin") .. " that you flew out of the server!")
		end
	end)
end

-- aplica o efeito do item no alvo. Retorna true se deu certo.
function ItensAdmin.aplicar(chave, quem, alvo)
	if not alvo or alvo == quem then return false end
	if ItensAdmin.protegido(alvo) then
		if quem then ItensAdmin.avisar(quem, "You can't use admin items on another admin! 😅", "erro") end
		return false
	end
	local hrpAlvo = hrpDe(alvo)
	if not hrpAlvo then return false end
	local hrpQuem = quem and hrpDe(quem)
	local direcao = hrpQuem and (hrpAlvo.Position - hrpQuem.Position) or hrpAlvo.CFrame.LookVector * -1
	local info = ItensAdmin.ITENS[chave]

	if chave == "tapa" then
		som(hrpAlvo, "rbxasset://sounds/swoosh.wav", 2, 0.6)
		som(hrpAlvo, "rbxasset://sounds/uuhhh.mp3", 1.5, 1)
		balao(hrpAlvo, "PLAFT! 👋", info.cor)
		estrelas(hrpAlvo.Position, Color3.fromRGB(255, 230, 80))
		arremessar(alvo, direcao, 160, 120)
		chutarDoServidor(alvo, quem)
		ItensAdmin.avisar(alvo, "👋 SLAP KICK!", "erro")
	elseif chave == "voador" then
		som(hrpAlvo, "rbxasset://sounds/swoosh.wav", 2, 0.8)
		balao(hrpAlvo, "WHOOOOSH! 💨", info.cor)
		estrelas(hrpAlvo.Position, info.cor)
		arremessar(alvo, direcao, 130, 150)
		task.delay(2.5, devolver, alvo)
	elseif chave == "gelo" then
		if hrpAlvo.Anchored then return false end
		som(hrpAlvo, "rbxasset://sounds/electronicpingshort.wav", 1.5, 0.5)
		balao(hrpAlvo, "FROZEN! ❄️", info.cor)
		hrpAlvo.Anchored = true
		local bloco = Instance.new("Part")
		bloco.Name = "GeloAdmin"
		bloco.Size = Vector3.new(5, 7, 5)
		bloco.CFrame = hrpAlvo.CFrame * CFrame.new(0, -0.5, 0)
		bloco.Anchored = true
		bloco.CanCollide = false
		bloco.CanQuery = false
		bloco.Material = M.Ice
		bloco.Color = info.cor
		bloco.Transparency = 0.45
		bloco.Parent = workspace
		Debris:AddItem(bloco, TEMPO_GELO + 0.5)
		task.delay(TEMPO_GELO, function()
			if hrpAlvo and hrpAlvo.Parent then hrpAlvo.Anchored = false end
			if bloco.Parent then bloco:Destroy() end
		end)
	end
	return true
end

-- quem está na frente de "quem", dentro do alcance (o mais perto)
local function alvoNaFrente(quem)
	local hrp = hrpDe(quem)
	if not hrp then return nil end
	local melhor, melhorD
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl ~= quem then
			local h = hrpDe(pl)
			if h then
				local v = h.Position - hrp.Position
				local d = v.Magnitude
				local naFrente = d < 4 or hrp.CFrame.LookVector:Dot(v.Unit) > 0.1
				if d <= ALCANCE and naFrente and (not melhorD or d < melhorD) then
					melhor, melhorD = pl, d
				end
			end
		end
	end
	return melhor
end

local ultimoUso = setmetatable({}, { __mode = "k" })
function ItensAdmin._usar(tool)
	local chave = criados[tool]
	if not chave then return end -- não foi o servidor que criou
	local char = tool.Parent
	local quem = char and Players:GetPlayerFromCharacter(char)
	if not quem then return end
	local agora = os.clock()
	if ultimoUso[quem] and agora - ultimoUso[quem] < ESPERA then return end
	ultimoUso[quem] = agora

	-- balança a luva/varinha (o Grip anda e volta)
	local grip = tool.Grip
	tool.Grip = grip * CFrame.Angles(math.rad(50), 0, math.rad(-40))
	task.delay(0.18, function() if tool.Parent then tool.Grip = grip end end)

	local alvo = alvoNaFrente(quem)
	if not alvo then
		local hrp = hrpDe(quem)
		if hrp then som(hrp, "rbxasset://sounds/swoosh.wav", 0.8, 1.3) end
		return
	end
	ItensAdmin.aplicar(chave, quem, alvo)
end

-- MÃO GIGANTE: /tapa <jogador> — uma mão enorme desce do céu e dá o tapa, de qualquer lugar do mapa
function ItensAdmin.tapaGigante(quem, alvo)
	if ItensAdmin.protegido(alvo) then
		ItensAdmin.avisar(quem, "You can't slap another admin! 😅", "erro")
		return false
	end
	local hrp = hrpDe(alvo)
	if not hrp then return false end
	local modelo = Instance.new("Model")
	modelo.Name = "MaoGigante"
	local info = ItensAdmin.ITENS.tapa
	local lado = hrp.CFrame.RightVector
	local centro = hrp.Position + Vector3.new(0, 3, 0)
	-- começa no alto, de lado, com a palma virada para o jogador
	local inicio = CFrame.lookAt(centro + lado * 26 + Vector3.new(0, 30, 0), centro)
	local palma = ItensAdmin.montarMao(modelo, CFrame.new(), 5, info.cor, Color3.fromRGB(250, 245, 235))
	for _, p in ipairs(modelo:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = p == palma
			p.CanQuery = false
		end
	end
	modelo.PrimaryPart = palma
	-- lookAt deixa o -Z (lado da palma) virado para o alvo, com os dedos para cima
	palma.CFrame = inicio
	modelo.Parent = workspace
	som(palma, "rbxasset://sounds/swoosh.wav", 3, 0.5)
	local fim = CFrame.lookAt(centro + lado * 4, centro)
	local tw = TweenService:Create(palma, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.In), { CFrame = fim })
	tw:Play()
	tw.Completed:Once(function()
		if alvo.Parent == Players then
			if hrpDe(alvo) and ItensAdmin.aplicar("tapa", quem, alvo) then
				-- empurra para longe da mão
				arremessar(alvo, -lado, 200, 140)
			end
		end
		task.delay(0.6, function()
			TweenService:Create(palma, TweenInfo.new(0.5), { CFrame = inicio }):Play()
		end)
		Debris:AddItem(modelo, 1.4)
	end)
	return true
end

function ItensAdmin.iniciar()
	Players.PlayerRemoving:Connect(function(pl) ultimoUso[pl] = nil end)
end

return ItensAdmin
