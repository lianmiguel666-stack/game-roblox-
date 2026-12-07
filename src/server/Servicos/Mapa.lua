-- Mapa.lua — gera o mapa inteiro por script quando o servidor liga:
-- oceano de verdade (água do Terrain), 9 ilhas de terreno + 1 ilha no céu + 2 ilhas
-- no espaço, portos, arenas de chefe, treinadores, ovos, torres de parkour com moedas,
-- decoração de cada bioma e iluminação.

local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Ilhas = require(Shared.Ilhas)
local Monstros = require(Shared.MonstrosAdapter)
local Config = require(Shared.Config)
local NPCs = require(Shared.NPCs)
local Cons = require(Shared.Construcoes)
local Caprichados = require(Shared.Caprichados)
local Blocos = require(script.Parent.Blocos)
local Castelos = require(Shared.Castelos)
local Barcos = require(Shared.Barcos)
local Identidade = require(Shared.IdentidadeIlhas)
local Estruturas = require(script.Parent.Estruturas) -- construções grandes, parkours novos, segredos, Zona dos Ovos
local vox = Blocos -- chão de blocos quadrados (mesma "cara" do Terrain: vox:FillCylinder, vox:FillBall...)

local Mapa = {}
Mapa.dados = {}         -- [ilhaId] = { arena = CFrame, treinadores = {...}, ovo = CFrame, porto = CFrame }
Mapa.pronto = false
Mapa.aoFicarPronto = Instance.new("BindableEvent")

local terrain = workspace.Terrain
local pasta, pastaChao
local M = Enum.Material

local CORES = {
	madeira = Color3.fromRGB(140, 95, 55),
	madeiraEscura = Color3.fromRGB(95, 62, 36),
	pedra = Color3.fromRGB(150, 150, 160),
	pedraEscura = Color3.fromRGB(90, 90, 100),
	branco = Color3.fromRGB(250, 248, 245),
	ouro = Color3.fromRGB(255, 205, 60),
	rosa = Color3.fromRGB(255, 105, 180),
}

---------------------------------------------------------------------
-- AJUDANTES
---------------------------------------------------------------------
local function parte(pai, props)
	local p = Instance.new(props.Classe or "Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = M.SmoothPlastic
	for k, v in pairs(props) do
		if k ~= "Classe" then p[k] = v end
	end
	p.Parent = pai
	return p
end

local function bloco(pai, tam, cf, cor, mat, nome)
	return parte(pai, { Size = tam, CFrame = cf, Color = cor, Material = mat or M.SmoothPlastic, Name = nome or "Bloco" })
end

local function cilindro(pai, altura, raio, cf, cor, mat)
	-- cilindro "em pé": o eixo do cilindro do Roblox é X, então giramos
	return parte(pai, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(altura, raio * 2, raio * 2),
		CFrame = cf * CFrame.Angles(0, 0, math.rad(90)), Color = cor, Material = mat or M.SmoothPlastic, Name = "Cilindro" })
end

local function modelo(pai, nome)
	local m = Instance.new("Model")
	m.Name = nome
	m.Parent = pai
	return m
end

local function placa(parteAlvo, texto, cor, tamanho, offset, distancia)
	local bb = Instance.new("BillboardGui")
	bb.Size = tamanho or UDim2.fromOffset(260, 60)
	bb.StudsOffset = offset or Vector3.new(0, 4, 0)
	bb.MaxDistance = distancia or 150
	bb.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Text = texto
	l.TextScaled = true
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = cor or Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0
	l.TextStrokeColor3 = Color3.fromRGB(20, 10, 30)
	l.Parent = bb
	bb.Parent = parteAlvo
	return bb, l
end

local function prompt(parteAlvo, acao, objeto, texto, extra)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = texto
	pp.ObjectText = objeto
	pp.MaxActivationDistance = 14
	pp.RequiresLineOfSight = false
	pp.HoldDuration = 0
	pp.KeyboardKeyCode = Enum.KeyCode.E
	pp:SetAttribute("Acao", acao)
	if extra then
		for k, v in pairs(extra) do pp:SetAttribute(k, v) end
	end
	pp.Parent = parteAlvo
	return pp
end
Mapa.prompt = prompt
Mapa.placa = placa

local function luz(parteAlvo, cor, alcance, brilho)
	local l = Instance.new("PointLight")
	l.Color = cor
	l.Range = alcance or 16
	l.Brightness = brilho or 1.5
	l.Parent = parteAlvo
	return l
end

local function particulas(parteAlvo, props)
	local pe = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do pe[k] = v end
	pe.Parent = parteAlvo
	return pe
end

local lago, trilha -- definidas mais abaixo
local TOPO = 6 -- altura do platô central
local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Include

-- altura do chão (terreno ou partes de chão) numa posição X/Z
function Mapa.chao(x, z, yInicio)
	local r = workspace:Raycast(Vector3.new(x, yInicio or 400, z), Vector3.new(0, -800, 0), raycastParams)
	if not Blocos.pronto then
		-- enquanto o mapa é gerado os blocos ainda não existem: usa a grade do Blocos
		local yb, matb = Blocos.altura(x, z)
		if yb and yb <= (yInicio or 400) and (not r or yb >= r.Position.Y) then
			return yb, matb, nil
		end
	end
	if r then return r.Position.Y, r.Material, r.Instance end
	return nil
end

-- áreas reservadas (praça, arena, castelo...): a decoração não nasce dentro delas
local reservas = {}
local function reservar(x, z, raio)
	table.insert(reservas, { x = x, z = z, r2 = raio * raio })
	Blocos.proteger(x, z, raio)
end
local function reservado(x, z)
	for _, r in ipairs(reservas) do
		if (x - r.x) ^ 2 + (z - r.z) ^ 2 <= r.r2 then return true end
	end
	return false
end

local function noChao(x, z, yInicio)
	if reservado(x, z) then return nil end
	local y, mat = Mapa.chao(x, z, yInicio)
	if not y or mat == M.Water then return nil end
	return Vector3.new(x, y, z)
end

---------------------------------------------------------------------
-- ILUMINAÇÃO
---------------------------------------------------------------------
local function iluminacao()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.2
	Lighting.Ambient = Color3.fromRGB(90, 85, 110)
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 135, 150)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.GlobalShadows = true
	pcall(function() Lighting.Technology = Enum.Technology.Future end)
	local function efeito(classe, props)
		local o = Lighting:FindFirstChildOfClass(classe) or Instance.new(classe)
		for k, v in pairs(props) do o[k] = v end
		o.Parent = Lighting
		return o
	end
	efeito("Atmosphere", { Density = 0.28, Offset = 0.15, Color = Color3.fromRGB(200, 220, 255), Decay = Color3.fromRGB(120, 140, 200), Glare = 0.2, Haze = 1.2 })
	efeito("BloomEffect", { Intensity = 0.6, Size = 30, Threshold = 1.4 })
	efeito("ColorCorrectionEffect", { Saturation = 0.18, Contrast = 0.08, Brightness = 0.02 })
	efeito("SunRaysEffect", { Intensity = 0.06, Spread = 0.6 })
	efeito("DepthOfFieldEffect", { FarIntensity = 0.12, FocusDistance = 120, InFocusRadius = 90, NearIntensity = 0 })
	local ceu = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	ceu.CelestialBodiesShown = true
	ceu.SunAngularSize = 14
	ceu.MoonAngularSize = 9
	ceu.StarCount = 3000
	ceu.Parent = Lighting
	local clouds = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.55
	clouds.Density = 0.6
	clouds.Parent = terrain
	-- grama 3D balançando e cores mais vivas no terreno
	pcall(function() terrain.Decoration = true end)
	local coresTerreno = {
		Grass = Color3.fromRGB(95, 185, 70), LeafyGrass = Color3.fromRGB(70, 150, 55), Sand = Color3.fromRGB(240, 215, 150),
		Mud = Color3.fromRGB(95, 80, 55), Snow = Color3.fromRGB(240, 248, 255), Basalt = Color3.fromRGB(55, 45, 50),
		CrackedLava = Color3.fromRGB(255, 90, 30), Slate = Color3.fromRGB(70, 60, 90), Cobblestone = Color3.fromRGB(165, 155, 145),
		Ground = Color3.fromRGB(110, 90, 60), Sandstone = Color3.fromRGB(215, 160, 100), Glacier = Color3.fromRGB(170, 220, 245),
		-- Vale Brigadeiro: chão de glacê rosa, praia de biscoito e morros de chocolate
		Salt = Color3.fromRGB(255, 195, 220), Limestone = Color3.fromRGB(230, 190, 130), Brick = Color3.fromRGB(115, 65, 40),
	}
	for nome, cor in pairs(coresTerreno) do
		pcall(function() terrain:SetMaterialColor(Enum.Material[nome], cor) end)
	end
	terrain.WaterColor = Color3.fromRGB(30, 160, 210)
	terrain.WaterReflectance = 0.5
	terrain.WaterTransparency = 0.6
	terrain.WaterWaveSize = 0.25
	terrain.WaterWaveSpeed = 12
	-- ciclo dia/noite (1 dia = 16 minutos)
	task.spawn(function()
		while true do
			task.wait(1)
			Lighting.ClockTime = (Lighting.ClockTime + 24 / (16 * 60)) % 24
		end
	end)
end

---------------------------------------------------------------------
-- OCEANO
---------------------------------------------------------------------
local function oceano()
	local T = Ilhas.TAMANHO_OCEANO
	local passo = 700 -- 8400 / 700 = 12 pedaços por lado
	for x = -T / 2, T / 2 - passo, passo do
		for z = -T / 2, T / 2 - passo, passo do
			terrain:FillBlock(CFrame.new(x + passo / 2, -40, z + passo / 2), Vector3.new(passo, 16, passo), M.Sand)
			terrain:FillBlock(CFrame.new(x + passo / 2, -16, z + passo / 2), Vector3.new(passo, 32, passo), M.Water)
		end
		task.wait()
	end
	-- bordas invisíveis bem longe para ninguém sair do mapa
	local borda = modelo(pasta, "Bordas")
	-- (uma Part tem no máximo 2048 studs por lado, então cada borda é feita em pedaços)
	local pedaco = 1400
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
		for k = -T / 2 + pedaco / 2, T / 2 - pedaco / 2, pedaco do
			local pos = d[1] ~= 0 and Vector3.new(d[1] * T / 2, 150, k) or Vector3.new(k, 150, d[2] * T / 2)
			local tam = d[1] ~= 0 and Vector3.new(4, 400, pedaco) or Vector3.new(pedaco, 400, 4)
			local b = bloco(borda, tam, CFrame.new(pos), Color3.new(1, 1, 1))
			b.Transparency = 1
		end
	end
end

---------------------------------------------------------------------
-- DECORAÇÃO (tudo quadradão, combinando com os monstros)
---------------------------------------------------------------------
local Deco = {}

function Deco.arvore(pai, pos, rng, corFolha)
	return Cons.arvore(pai, CFrame.new(pos), rng, corFolha)
end

function Deco.bananeira(pai, pos, rng)
	local m = modelo(pai, "Bananeira")
	local h = rng:NextNumber(12, 18)
	bloco(m, Vector3.new(1.6, h, 1.6), CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, rng:NextNumber(-0.1, 0.1)), Color3.fromRGB(120, 140, 60), M.Wood)
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		bloco(m, Vector3.new(1.4, 0.4, 7), CFrame.new(pos + Vector3.new(0, h, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -3.2) * CFrame.Angles(-0.35, 0, 0), Color3.fromRGB(60, 170, 60), M.Grass)
	end
	for i = 1, 3 do
		bloco(m, Vector3.new(0.8, 2.2, 0.8), CFrame.new(pos + Vector3.new(math.cos(i * 2) * 1.2, h - 1.5, math.sin(i * 2) * 1.2)) * CFrame.Angles(0, 0, 0.3), Color3.fromRGB(255, 225, 60))
	end
	return m
end

function Deco.palmeira(pai, pos, rng)
	return Cons.palmeira(pai, CFrame.new(pos), rng)
end

function Deco.pinheiro(pai, pos, rng)
	return Cons.pinheiro(pai, CFrame.new(pos), rng)
end

function Deco.cacto(pai, pos, rng)
	return Cons.cacto(pai, CFrame.new(pos), rng)
end

function Deco.pedra(pai, pos, rng, cor, mat)
	return Cons.pedra(pai, CFrame.new(pos), rng, cor, mat)
end

function Deco.cogumelo(pai, pos, rng, gigante)
	return Cons.cogumelo(pai, CFrame.new(pos), rng, gigante)
end

function Deco.espinhoGelo(pai, pos, rng)
	local h = rng:NextNumber(6, 16)
	local p = parte(pai, { Classe = "WedgePart", Size = Vector3.new(2.5, h, 3), CFrame = CFrame.new(pos + Vector3.new(0, h / 2 - 0.5, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), rng:NextNumber(-0.2, 0.2)),
		Color = Color3.fromRGB(170, 225, 255), Material = M.Ice, Transparency = 0.15, Name = "EspinhoGelo" })
	return p
end

function Deco.cristal(pai, pos, rng, cor)
	local h = rng:NextNumber(5, 14)
	local p = bloco(pai, Vector3.new(2.2, h, 2.2), CFrame.new(pos + Vector3.new(0, h / 2 - 1, 0)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 3), rng:NextNumber(-0.3, 0.3)) * CFrame.Angles(0, math.rad(45), 0),
		cor or Color3.fromRGB(170, 90, 255), M.Neon, "Cristal")
	p.Transparency = 0.1
	if rng:NextNumber() < 0.3 then luz(p, p.Color, 22, 1.5) end
	return p
end

function Deco.rochaLava(pai, pos, rng)
	local m = modelo(pai, "RochaLava")
	local s = rng:NextNumber(4, 9)
	local r = bloco(m, Vector3.new(s, s * 0.7, s), CFrame.new(pos + Vector3.new(0, s * 0.3, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color3.fromRGB(45, 35, 35), M.Basalt)
	bloco(m, Vector3.new(s * 1.02, 0.3, 0.5), r.CFrame * CFrame.new(0, 0.1, 0), Color3.fromRGB(255, 110, 30), M.Neon)
	return m
end

function Deco.predio(pai, pos, rng)
	local m = modelo(pai, "Predio")
	local w, d = rng:NextNumber(14, 24), rng:NextNumber(14, 24)
	local h = rng:NextNumber(25, 80)
	local cor = ({ Color3.fromRGB(90, 100, 130), Color3.fromRGB(130, 90, 120), Color3.fromRGB(70, 120, 130), Color3.fromRGB(150, 140, 120) })[rng:NextInteger(1, 4)]
	local corpo = bloco(m, Vector3.new(w, h, d), CFrame.new(pos + Vector3.new(0, h / 2, 0)), cor, M.Concrete, "Predio")
	local neon = ({ Color3.fromRGB(0, 255, 230), Color3.fromRGB(255, 60, 200), Color3.fromRGB(255, 220, 60) })[rng:NextInteger(1, 3)]
	for y = 6, h - 4, 7 do
		bloco(m, Vector3.new(w + 0.2, 1.2, d + 0.2), corpo.CFrame * CFrame.new(0, y - h / 2, 0), neon:Lerp(Color3.new(0, 0, 0), 0.25), M.Neon, "Janelas")
	end
	bloco(m, Vector3.new(1, 10, 1), corpo.CFrame * CFrame.new(w / 4, h / 2 + 5, 0), CORES.pedraEscura, M.Metal)
	local topo = bloco(m, Vector3.new(1.5, 1.5, 1.5), corpo.CFrame * CFrame.new(w / 4, h / 2 + 10.5, 0), Color3.fromRGB(255, 50, 50), M.Neon)
	luz(topo, Color3.fromRGB(255, 50, 50), 20, 2)
	return m
end

function Deco.nuvem(pai, pos, rng, chao)
	local m = modelo(pai, "Nuvem")
	for i = 1, rng:NextInteger(3, 6) do
		local s = rng:NextNumber(8, 18)
		local p = bloco(m, Vector3.new(s, s * 0.6, s), CFrame.new(pos + Vector3.new(rng:NextNumber(-10, 10), rng:NextNumber(-2, 3), rng:NextNumber(-10, 10))), Color3.fromRGB(255, 255, 255), M.SmoothPlastic, "Nuvem")
		p.CanCollide = chao or false
		if not chao then p.Transparency = 0.15 end
		if chao then p.Parent = pastaChao end
	end
	return m
end

function Deco.casa(pai, cf, rng, corParede)
	return Cons.casa(pai, cf, rng, corParede)
end

function Deco.poste(pai, pos, cor)
	return Cons.poste(pai, CFrame.new(pos), cor)
end

---------------------------------------------------------------------
-- NPC quadradão (treinadores, vendedores)
---------------------------------------------------------------------
function Mapa.npc(pai, cf, nome, corRoupa, corCabelo, chapeu)
	-- modelo detalhado do módulo Shared.NPCs (feito à mão se existir, senão gerado pelo nome)
	local m, partes = NPCs.buildPorNome(nome, cf, { pai = pai }, corRoupa, corCabelo, chapeu)
	m.Name = nome
	local raiz = m.PrimaryPart
	raiz.CanCollide = true -- para o jogador esbarrar no NPC
	local torso, cabeca = partes.Corpo, partes.Cabeca
	CollectionService:AddTag(m, "NPC")
	placa(cabeca, nome, Color3.fromRGB(255, 240, 200), UDim2.fromOffset(200, 40), Vector3.new(0, 3, 0), 60)
	return m, torso, cabeca
end

---------------------------------------------------------------------
-- ESTRUTURAS COMUNS DE CADA ILHA
---------------------------------------------------------------------
local NOMES_TREINADORES = {
	{ "Captain Cookie", "Sailor Pudding" }, { "Surfer Flip-Flop", "Popsicle Auntie" }, { "Ranger Banana Joe", "Scout Lili" },
	{ "Witch Gooey", "Fisherman Sludge" }, { "Sheriff Toast", "Nomad Sandy" }, { "Blacksmith Sparky", "Firefighter Popcorn" },
	{ "Skier Brrr", "Granny Igloo" }, { "Hacker Bit", "Courier Turbo" }, { "Pilot Nimbus", "Little Angel Cotton" },
	{ "Silent Shadow", "Monk Yawn" }, { "Astronaut Cream Cheese", "Scientist Crater" }, { "Pilot Comet", "Star Witch" },
	{ "Captain Toothless", "Cabin Boy Tide" }, { "Chef Fudge", "Baker Sprinkles" },
}
local CORES_TREINADOR = {
	Color3.fromRGB(220, 60, 60), Color3.fromRGB(60, 120, 220), Color3.fromRGB(60, 170, 80), Color3.fromRGB(150, 70, 200), Color3.fromRGB(240, 170, 40), Color3.fromRGB(255, 110, 40), Color3.fromRGB(240, 240, 250), Color3.fromRGB(40, 220, 210), Color3.fromRGB(255, 190, 230), Color3.fromRGB(70, 40, 100),
	Color3.fromRGB(245, 245, 255), Color3.fromRGB(200, 90, 255), Color3.fromRGB(150, 30, 40), Color3.fromRGB(255, 130, 180),
}

local function praca(pai, ilha, topo)
	local c = Vector3.new(ilha.centro.X, topo, ilha.centro.Z)
	if not ilha.flutuante then
		-- troca a grama embaixo da praça por pedra (senão a grama 3D atravessa o chão)
		vox:FillCylinder(CFrame.new(c.X, topo - 2, c.Z), 4, 64, M.Cobblestone)
	end
	-- praça quadrada (combina com o chão de blocos)
	local chao = bloco(pastaChao, Vector3.new(88, 1, 88), CFrame.new(c + Vector3.new(0, 0.3, 0)), CORES.pedra, M.Cobblestone, "Praca")
	bloco(pai, Vector3.new(92, 1.2, 92), CFrame.new(c + Vector3.new(0, 0.1, 0)), CORES.pedraEscura, M.Slate, "BordaPraca")
	reservar(c.X, c.Z, 66)
	-- totem central com o nome da ilha
	local base = bloco(pai, Vector3.new(8, 3, 8), CFrame.new(c + Vector3.new(0, 2, 0)), CORES.pedraEscura, M.Slate)
	local pilar = bloco(pai, Vector3.new(4, 12, 4), CFrame.new(c + Vector3.new(0, 9.5, 0)) * CFrame.Angles(0, math.rad(45), 0), ilha.cor, M.SmoothPlastic, "Totem")
	local gema = bloco(pai, Vector3.new(3, 3, 3), CFrame.new(c + Vector3.new(0, 18, 0)) * CFrame.Angles(math.rad(45), math.rad(45), 0), CORES.ouro, M.Neon, "GemaTotem")
	CollectionService:AddTag(gema, "Girar")
	luz(gema, CORES.ouro, 30, 2)
	placa(pilar, ilha.icone .. " " .. ilha.nome, Color3.new(1, 1, 1), UDim2.fromOffset(420, 70), Vector3.new(0, 13, 0), 250)
	placa(base, "Recommended level: " .. ilha.nivel, Color3.fromRGB(255, 230, 120), UDim2.fromOffset(260, 34), Vector3.new(0, 4, 0), 80)
	-- postes em volta
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		Deco.poste(pai, c + Vector3.new(math.cos(a) * 42, 0.8, math.sin(a) * 42), ilha.cor:Lerp(Color3.new(1, 1, 1), 0.5))
	end
	return c
end

local function porto(pai, ilha)
	local pos, dir = Ilhas.porto(ilha)
	local cf = CFrame.lookAt(Vector3.new(pos.X, 3, pos.Z), Vector3.new(pos.X, 3, pos.Z) + dir)
	local m = modelo(pai, "Porto")
	local comprimento = 70
	-- píer começa na areia e entra no mar
	local piso = bloco(pastaChao, Vector3.new(12, 1, comprimento), cf * CFrame.new(0, 0, -comprimento / 2 + 30), CORES.madeira, M.WoodPlanks, "Pier")
	for z = -comprimento + 34, 28, 8 do
		for _, x in ipairs({ -5.5, 5.5 }) do
			bloco(m, Vector3.new(1.4, 14, 1.4), cf * CFrame.new(x, -6, z), CORES.madeiraEscura, M.Wood, "Estaca")
		end
	end
	local ponta = cf * CFrame.new(0, 0, -comprimento + 32)
	local placaP = bloco(m, Vector3.new(6, 4, 0.5), ponta * CFrame.new(0, 5, 2), CORES.madeira, M.WoodPlanks, "PlacaPorto")
	bloco(m, Vector3.new(0.6, 5, 0.6), ponta * CFrame.new(0, 2, 2.2), CORES.madeiraEscura, M.Wood)
	placa(placaP, "⚓ Port", Color3.fromRGB(255, 240, 200), UDim2.fromOffset(160, 40), Vector3.new(0, 3, 0), 120)
	prompt(placaP, "Barco", "Port", "Take boat", { Ilha = ilha.id }).KeyboardKeyCode = Enum.KeyCode.E
	local pp2 = prompt(placaP, "Viagem", "Port", "Fast travel", { Ilha = ilha.id })
	pp2.KeyboardKeyCode = Enum.KeyCode.F
	pp2.UIOffset = Vector2.new(0, 70)
	-- barqueiro
	Mapa.npc(m, ponta * CFrame.new(4, 0.5, 4) * CFrame.Angles(0, math.pi, 0), "Boatman Oar", Color3.fromRGB(40, 90, 160), Color3.fromRGB(90, 60, 30), "pirata")
	Deco.poste(m, (ponta * CFrame.new(-5, 0.5, 6)).Position, Color3.fromRGB(255, 200, 120))
	-- onde o barco aparece (água ao lado do píer)
	local spawnBarco = ponta * CFrame.new(16, -2.5, 0)
	-- arco de boas-vindas no começo do píer, com a cor e o nome da ilha
	local corArco = ilha.cor
	for _, x in ipairs({ -7.5, 7.5 }) do
		bloco(m, Vector3.new(2.2, 12, 2.2), cf * CFrame.new(x, 9.5, 22), CORES.madeiraEscura, M.Wood, "ArcoPilar")
		bloco(m, Vector3.new(2.8, 1, 2.8), cf * CFrame.new(x, 4, 22), corArco, M.SmoothPlastic, "ArcoBase")
		local lanterna = bloco(m, Vector3.new(1.2, 1.2, 1.2), cf * CFrame.new(x, 16.4, 22), Color3.fromRGB(255, 220, 130), M.Neon, "ArcoLanterna")
		luz(lanterna, Color3.fromRGB(255, 200, 120), 16, 1)
	end
	bloco(m, Vector3.new(19, 2.4, 2.6), cf * CFrame.new(0, 15, 22), corArco, M.SmoothPlastic, "ArcoViga")
	bloco(m, Vector3.new(19.6, 0.6, 3), cf * CFrame.new(0, 16.4, 22), CORES.madeiraEscura, M.Wood, "ArcoTopo")
	local placaArco = bloco(m, Vector3.new(11, 2.6, 0.5), cf * CFrame.new(0, 12.6, 21.4), Color3.fromRGB(255, 245, 220), M.WoodPlanks, "ArcoPlaca")
	placa(placaArco, ilha.icone .. " " .. ilha.nome, Color3.fromRGB(255, 240, 200), UDim2.fromOffset(260, 40), Vector3.new(0, 0, 0), 80)
	-- barquinho parado do outro lado do píer, com as cores da ilha (só enfeite)
	local enfeite = Barcos.construir(ponta * CFrame.new(-16, -2.6, 6) * CFrame.Angles(0, 0.12, 0), { tema = ilha.id, ancorado = true })
	enfeite.Name = "BarcoAncorado"
	enfeite.Parent = m
	local banco = enfeite:FindFirstChild("Leme")
	if banco then banco.Disabled = true end
	reservar(pos.X, pos.Z, 40)
	return { cf = ponta, barco = spawnBarco }
end

local function arena(pai, ilha, topo, rng)
	local a = math.rad(200 + ilha.indice * 23)
	ilha._anguloArena = a
	local dist = ilha.flutuante and ilha.raio * 0.3 or ilha.raio * 0.5
	local c = Vector3.new(ilha.centro.X + math.cos(a) * dist, 0, ilha.centro.Z + math.sin(a) * dist)
	local y = topo
	if not ilha.flutuante then
		-- aplaina o chão da arena
		vox:FillCylinder(CFrame.new(c.X, topo - 20, c.Z), 40, 44, Enum.Material[ilha.chao] or M.Grass)
		vox:FillCylinder(CFrame.new(c.X, topo + 15, c.Z), 30, 44, M.Air)
		vox:FillCylinder(CFrame.new(c.X, topo - 2, c.Z), 4, 42, M.Slate)
	end
	local centro = Vector3.new(c.X, y, c.Z)
	local m = modelo(pai, "ArenaChefe")
	bloco(pastaChao, Vector3.new(60, 2, 60), CFrame.new(centro + Vector3.new(0, 1, 0)), Color3.fromRGB(70, 60, 90), M.Slate, "ArenaChao")
	bloco(m, Vector3.new(44, 0.2, 44), CFrame.new(centro + Vector3.new(0, 2.05, 0)), ilha.cor, M.Neon, "ArenaLinha").Transparency = 0.5
	bloco(m, Vector3.new(40, 0.25, 40), CFrame.new(centro + Vector3.new(0, 2.1, 0)), Color3.fromRGB(70, 60, 90), M.Slate, "ArenaMeio")
	reservar(centro.X, centro.Z, 46)
	for i = 1, 8 do
		local ang = i / 8 * math.pi * 2
		local pp = centro + Vector3.new(math.cos(ang) * 29, 0, math.sin(ang) * 29)
		bloco(m, Vector3.new(3, 14, 3), CFrame.new(pp + Vector3.new(0, 8, 0)), CORES.pedraEscura, M.Slate, "Pilar")
		local f = bloco(m, Vector3.new(2, 2, 2), CFrame.new(pp + Vector3.new(0, 16, 0)) * CFrame.Angles(0.6, 0.6, 0), ilha.cor:Lerp(Color3.fromRGB(255, 80, 60), 0.4), M.Neon, "Chama")
		luz(f, f.Color, 18, 2)
		particulas(f, { Rate = 12, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(2, 4), Size = NumberSequence.new(1.2, 0), Color = ColorSequence.new(f.Color), LightEmission = 1, SpreadAngle = Vector2.new(20, 20) })
	end
	-- chefe parado no meio da arena (decoração; a luta acontece na batalha)
	local olhar = CFrame.lookAt(centro + Vector3.new(0, 2.2, 0), Vector3.new(ilha.centro.X, centro.Y + 2.2, ilha.centro.Z))
	local okChefe, chefe = pcall(Monstros.construirChefe, ilha.id, olhar * CFrame.new(0, 0, 8))
	if okChefe and chefe then
		chefe.Name = "ChefeEstatua"
		chefe.Parent = m
		CollectionService:AddTag(chefe, "MonstroDecor")
	end
	local info = Monstros.chefe(ilha.id)
	local pedestal = bloco(m, Vector3.new(5, 3, 5), olhar * CFrame.new(0, 1.5, -14), CORES.pedraEscura, M.Slate, "PedestalChefe")
	local orbe = bloco(m, Vector3.new(2.5, 2.5, 2.5), pedestal.CFrame * CFrame.new(0, 3, 0), Color3.fromRGB(255, 60, 90), M.Neon, "OrbeChefe")
	CollectionService:AddTag(orbe, "Girar")
	luz(orbe, orbe.Color, 20, 3)
	placa(orbe, "☠️ BOSS: " .. info.nome .. " (Lv. " .. info.nivel .. ")", Color3.fromRGB(255, 120, 120), UDim2.fromOffset(380, 50), Vector3.new(0, 4, 0), 160)
	prompt(orbe, "Chefe", info.nome, "Challenge boss", { Ilha = ilha.id }).HoldDuration = 0.5
	pcall(Mapa.npc, m, olhar * CFrame.new(5, -0.2, -14), "Referee Whistle")
	return olhar
end

local function treinadores(pai, ilha, topo)
	local lista = {}
	local nomes = NOMES_TREINADORES[ilha.indice] or { "Trainer", "Trainer" }
	local specs = NPCs.TREINADORES[ilha.id]
	if specs then nomes = { specs[1].nome, specs[2].nome } end
	for i, ang in ipairs({ 55, 305 }) do
		local a = math.rad(ang)
		local pos = Vector3.new(ilha.centro.X + math.cos(a) * 34, topo + 0.8, ilha.centro.Z + math.sin(a) * 34)
		local cf = CFrame.lookAt(pos, Vector3.new(ilha.centro.X, pos.Y, ilha.centro.Z))
		local m, torso = Mapa.npc(pai, cf, nomes[i], CORES_TREINADOR[ilha.indice], Color3.fromRGB(60, 40, 30), i == 1 and "palha" or nil)
		local pp = prompt(torso, "Treinador", nomes[i], "Battle!", { Ilha = ilha.id, Indice = i })
		pp.HoldDuration = 0.3
		-- mascote: um monstrinho da ilha do lado do treinador
		local ids = Monstros.porArea(ilha.id)
		if #ids > 0 then
			local idM = ids[((ilha.indice * 3 + i) % #ids) + 1]
			local okM, mascote = pcall(Monstros.construir, idM, 2, cf * CFrame.new(i == 1 and 3.8 or -3.8, 0, -1.5), { pai = pai, escala = 0.55, semAura = true })
			if okM and mascote then
				mascote.Name = "Mascote_" .. nomes[i]
				mascote.Parent = pai
				CollectionService:AddTag(mascote, "Mascote")
			end
		end
		table.insert(lista, { nome = nomes[i], cf = cf, indice = i, modelo = m })
	end
	return lista
end

local function barracaOvo(pai, ilha, topo)
	local a = math.rad(125)
	local pos = Vector3.new(ilha.centro.X + math.cos(a) * 34, topo + 0.8, ilha.centro.Z + math.sin(a) * 34)
	local cf = CFrame.lookAt(pos, Vector3.new(ilha.centro.X, pos.Y, ilha.centro.Z))
	-- barraca caprichada: pedestal com ninho, ovo em camadas, toldo listrado e ovinhos (Shared.Caprichados)
	local m, ovo = Caprichados.barracaOvo(pai, cf, ilha.cor, { nome = "Ovo_" .. ilha.id, corToldo = ilha.cor })
	CollectionService:AddTag(ovo, "Flutuar")
	luz(ovo, ilha.cor, 18, 1.5)
	particulas(ovo, { Rate = 4, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(1, 2), Size = NumberSequence.new(0.5, 0), LightEmission = 1, Texture = "rbxasset://textures/particles/sparkles_main.dds" })
	placa(ovo, "🥚 " .. ilha.nome .. " Egg", Color3.fromRGB(255, 250, 200), UDim2.fromOffset(300, 44), Vector3.new(0, 9, 0), 100)
	prompt(ovo, "Ovo", ilha.nome .. " Egg", "Open egg", { Ilha = ilha.id })
	pcall(Mapa.npc, m, cf * CFrame.new(-7.6, 0, -5.2) * CFrame.Angles(0, math.rad(20), 0), "Mr. Gem")
	return cf
end

---------------------------------------------------------------------
-- BIOMAS
---------------------------------------------------------------------
local function pontoAnel(ilha, rng, rMin, rMax)
	local a = rng:NextNumber(0, math.pi * 2)
	local d = rng:NextNumber(rMin, rMax) * ilha.raio
	return ilha.centro.X + math.cos(a) * d, ilha.centro.Z + math.sin(a) * d
end

-- ponto do lado oposto da arena (para montanhas/vulcões não taparem nada)
local function pontoLivre(ilha, rng)
	local a = (ilha._anguloArena or 0) + math.pi + rng:NextNumber(-0.4, 0.4)
	local d = ilha.raio * rng:NextNumber(0.55, 0.6)
	return ilha.centro.X + math.cos(a) * d, ilha.centro.Z + math.sin(a) * d
end

local DENSIDADE = 3.2 -- ilhas maiores => mais decoração

local function espalhar(pai, ilha, rng, quantidade, rMin, rMax, func, ...)
	local n = 0
	local tent = 0
	quantidade = math.floor(quantidade * DENSIDADE)
	while n < quantidade and tent < quantidade * 4 do
		tent += 1
		local x, z = pontoAnel(ilha, rng, rMin, rMax)
		local p = noChao(x, z)
		if p and p.Y > 1.5 then
			func(pai, p, rng, ...)
			n += 1
		end
	end
end

local BIOMAS = {}

function BIOMAS.Prado(pai, ilha, rng, topo)
	espalhar(pai, ilha, rng, 45, 0.3, 0.92, Deco.arvore)
	espalhar(pai, ilha, rng, 25, 0.3, 0.95, Deco.pedra)
	espalhar(pai, ilha, rng, 18, 0.3, 0.9, Deco.cogumelo, false)
	-- vila de casinhas
	-- casas novas são maiores: mais espaço entre elas e um vão livre para o foguete da Lua (215°)
	for _, graus in ipairs({ 158, 176, 194, 236, 254 }) do
		local a = math.rad(graus)
		local pos = Vector3.new(ilha.centro.X + math.cos(a) * 75, 0, ilha.centro.Z + math.sin(a) * 75)
		local p = noChao(pos.X, pos.Z)
		if p then Deco.casa(pai, CFrame.lookAt(p, Vector3.new(ilha.centro.X, p.Y, ilha.centro.Z)), rng) end
	end
	-- flores
	for _ = 1, 120 do
		local x, z = pontoAnel(ilha, rng, 0.25, 0.85)
		local p = noChao(x, z)
		if p and p.Y > 2 then
			local cor = ({ Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 230, 80), Color3.fromRGB(150, 120, 255), Color3.new(1, 1, 1) })[rng:NextInteger(1, 4)]
			bloco(pai, Vector3.new(0.8, 0.8, 0.8), CFrame.new(p + Vector3.new(0, 0.6, 0)), cor, M.SmoothPlastic, "Flor").CanCollide = false
		end
	end
end

function BIOMAS.Praia(pai, ilha, rng)
	espalhar(pai, ilha, rng, 40, 0.25, 0.95, Deco.palmeira)
	espalhar(pai, ilha, rng, 15, 0.3, 0.95, Deco.pedra, Color3.fromRGB(220, 200, 160), M.Sandstone)
	for _ = 1, 10 do -- guarda-sóis
		local x, z = pontoAnel(ilha, rng, 0.6, 0.9)
		local p = noChao(x, z)
		if p then
			local m = modelo(pai, "GuardaSol")
			bloco(m, Vector3.new(0.4, 7, 0.4), CFrame.new(p + Vector3.new(0, 3.5, 0)), Color3.new(1, 1, 1))
			local cor = ({ Color3.fromRGB(255, 80, 80), Color3.fromRGB(80, 160, 255), Color3.fromRGB(255, 220, 60) })[rng:NextInteger(1, 3)]
			cilindro(m, 0.6, 5, CFrame.new(p + Vector3.new(0, 7, 0)), cor)
			bloco(m, Vector3.new(3, 0.3, 6), CFrame.new(p + Vector3.new(3, 0.4, 0)), cor:Lerp(Color3.new(1, 1, 1), 0.5)).Name = "Toalha"
		end
	end
	for _ = 1, 6 do -- castelos de areia
		local x, z = pontoAnel(ilha, rng, 0.4, 0.8)
		local p = noChao(x, z)
		if p then
			local m = modelo(pai, "CasteloAreia")
			local areia = Color3.fromRGB(235, 210, 150)
			bloco(m, Vector3.new(8, 3, 8), CFrame.new(p + Vector3.new(0, 1.5, 0)), areia, M.Sand)
			for _, o in ipairs({ { -3, -3 }, { 3, -3 }, { -3, 3 }, { 3, 3 } }) do
				bloco(m, Vector3.new(2, 5, 2), CFrame.new(p + Vector3.new(o[1], 2.5, o[2])), areia, M.Sand)
			end
		end
	end
end

function BIOMAS.Floresta(pai, ilha, rng)
	espalhar(pai, ilha, rng, 70, 0.28, 0.95, Deco.arvore, Color3.fromRGB(40, 140, 50))
	espalhar(pai, ilha, rng, 25, 0.28, 0.95, Deco.bananeira)
	espalhar(pai, ilha, rng, 15, 0.3, 0.9, Deco.cogumelo, false)
	-- bananeira gigante
	local x, z = pontoLivre(ilha, rng)
	local p = noChao(x, z)
	if p then
		local m = modelo(pai, "BananeiraGigante")
		bloco(m, Vector3.new(8, 60, 8), CFrame.new(p + Vector3.new(0, 30, 0)), Color3.fromRGB(120, 140, 60), M.Wood)
		for i = 1, 8 do
			bloco(m, Vector3.new(6, 1.4, 34), CFrame.new(p + Vector3.new(0, 60, 0)) * CFrame.Angles(0, i / 8 * math.pi * 2, 0) * CFrame.new(0, 0, -15) * CFrame.Angles(-0.3, 0, 0), Color3.fromRGB(60, 170, 60), M.Grass).Parent = pastaChao
		end
		for i = 1, 5 do
			bloco(m, Vector3.new(3, 9, 3), CFrame.new(p + Vector3.new(math.cos(i) * 5, 54, math.sin(i) * 5)) * CFrame.Angles(0, 0, 0.3), Color3.fromRGB(255, 225, 60))
		end
		-- escada em espiral para subir
		for i = 0, 28 do
			local a = i * 0.45
			bloco(pastaChao, Vector3.new(6, 1, 4), CFrame.new(p + Vector3.new(math.cos(a) * 8, 1 + i * 2.1, math.sin(a) * 8)) * CFrame.Angles(0, -a, 0), CORES.madeira, M.WoodPlanks, "Degrau")
		end
	end
end

function BIOMAS.Deserto(pai, ilha, rng)
	espalhar(pai, ilha, rng, 40, 0.25, 0.95, Deco.cacto)
	espalhar(pai, ilha, rng, 20, 0.3, 0.95, Deco.pedra, Color3.fromRGB(200, 150, 90), M.Sandstone)
	-- pirâmide de degraus
	local x, z = pontoLivre(ilha, rng)
	local p = noChao(x, z)
	if p then
		local m = modelo(pai, "Piramide")
		for i = 0, 9 do
			local s = 60 - i * 6
			bloco(pastaChao, Vector3.new(s, 4, s), CFrame.new(p + Vector3.new(0, 2 + i * 4, 0)), Color3.fromRGB(230, 190, 110):Lerp(Color3.fromRGB(200, 150, 80), i / 10), M.Sandstone, "Piramide")
		end
		local topo = bloco(m, Vector3.new(4, 4, 4), CFrame.new(p + Vector3.new(0, 44, 0)) * CFrame.Angles(0.6, 0.6, 0), CORES.ouro, M.Neon)
		CollectionService:AddTag(topo, "Girar")
		luz(topo, CORES.ouro, 40, 3)
	end
end

function BIOMAS.Pantano(pai, ilha, rng)
	espalhar(pai, ilha, rng, 18, 0.3, 0.95, Deco.cogumelo, true)
	espalhar(pai, ilha, rng, 30, 0.3, 0.95, Deco.arvore, Color3.fromRGB(80, 110, 50))
	-- poças de água do pântano
	for _ = 1, 10 do
		local x, z = pontoAnel(ilha, rng, 0.35, 0.85)
		local y = Mapa.chao(x, z)
		if y and y > 2 then
			vox:FillCylinder(CFrame.new(x, y - 2, z), 4, rng:NextNumber(8, 16), M.Water)
		end
	end
	-- névoa
	local nevoa = bloco(pai, Vector3.new(4, 4, 4), CFrame.new(ilha.centro + Vector3.new(0, 10, 0)), Color3.new(1, 1, 1))
	nevoa.Transparency = 1
	nevoa.CanCollide = false
	particulas(nevoa, { Rate = 8, Lifetime = NumberRange.new(8, 12), Speed = NumberRange.new(2, 5), Size = NumberSequence.new(30, 40),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.75), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(Color3.fromRGB(170, 200, 150)), SpreadAngle = Vector2.new(180, 180) })
end

function BIOMAS.Gelo(pai, ilha, rng)
	-- montanha de neve
	local x, z = pontoLivre(ilha, rng)
	vox:FillBall(Vector3.new(x, -30, z), 95, M.Snow)
	vox:FillBall(Vector3.new(x, 20, z), 55, M.Glacier)
	vox:FillBall(Vector3.new(x, 48, z), 30, M.Snow)
	espalhar(pai, ilha, rng, 50, 0.28, 0.95, Deco.pinheiro)
	espalhar(pai, ilha, rng, 35, 0.3, 0.95, Deco.espinhoGelo)
	local neve = bloco(pai, Vector3.new(ilha.raio * 2, 1, ilha.raio * 2), CFrame.new(ilha.centro + Vector3.new(0, 90, 0)), Color3.new(1, 1, 1))
	neve.Transparency = 1
	neve.CanCollide = false
	neve.CanQuery = false
	particulas(neve, { Rate = 60, Lifetime = NumberRange.new(8, 10), Speed = NumberRange.new(8, 12), EmissionDirection = Enum.NormalId.Bottom,
		Size = NumberSequence.new(0.5), Color = ColorSequence.new(Color3.new(1, 1, 1)), SpreadAngle = Vector2.new(15, 15) })
end

function BIOMAS.Vulcao(pai, ilha, rng)
	local x, z = pontoLivre(ilha, rng)
	-- vulcão grande em degraus (basalto embaixo, lava rachada em cima)
	for i = 0, 8 do
		vox:FillCylinder(CFrame.new(x, 4 + i * 12, z), 12, 125 - i * 13, i < 6 and M.Basalt or M.CrackedLava)
	end
	vox:FillCylinder(CFrame.new(x, 106, z), 14, 18, M.Air)
	local lava = cilindro(pai, 2, 17, CFrame.new(x, 100, z), Color3.fromRGB(255, 100, 20), M.Neon)
	luz(lava, Color3.fromRGB(255, 120, 30), 60, 4)
	particulas(lava, { Rate = 15, Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(10, 20), Size = NumberSequence.new(8, 20),
		Color = ColorSequence.new(Color3.fromRGB(80, 70, 70)), Transparency = NumberSequence.new(0.3, 1), SpreadAngle = Vector2.new(20, 20), EmissionDirection = Enum.NormalId.Right })
	particulas(lava, { Rate = 25, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(20, 35), Size = NumberSequence.new(1, 0),
		Color = ColorSequence.new(Color3.fromRGB(255, 160, 40)), LightEmission = 1, SpreadAngle = Vector2.new(30, 30), Acceleration = Vector3.new(0, -30, 0), EmissionDirection = Enum.NormalId.Right })
	espalhar(pai, ilha, rng, 40, 0.28, 0.95, Deco.rochaLava)
	-- rios de lava
	for _ = 1, 6 do
		local x2, z2 = pontoAnel(ilha, rng, 0.3, 0.85)
		local p = noChao(x2, z2)
		if p then
			local l = bloco(pai, Vector3.new(rng:NextNumber(6, 10), 0.6, rng:NextNumber(20, 40)), CFrame.new(p + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color3.fromRGB(255, 90, 20), M.Neon, "Lava")
			l.CanCollide = false
		end
	end
end

function BIOMAS.Cidade(pai, ilha, rng)
	-- grade de ruas e prédios
	local c = ilha.centro
	for gx = -10, 10 do
		for gz = -10, 10 do
			local px, pz = c.X + gx * 50, c.Z + gz * 50
			local d = math.sqrt((gx * 50) ^ 2 + (gz * 50) ^ 2)
			if d > 70 and d < ilha.raio * 0.85 then
				local p = noChao(px, pz)
				if p and rng:NextNumber() < 0.75 then Deco.predio(pai, p, rng) end
			end
		end
	end
	for i = -10, 9 do
		for _, horizontal in ipairs({ true, false }) do
			local off = i * 50 + 25
			local cf = horizontal and CFrame.new(c.X, 6.5, c.Z + off) or CFrame.new(c.X + off, 6.5, c.Z)
			local tam = horizontal and Vector3.new(ilha.raio * 1.6, 0.2, 2) or Vector3.new(2, 0.2, ilha.raio * 1.6)
			local faixa = bloco(pai, tam, cf, Color3.fromRGB(255, 220, 60), M.Neon, "Faixa")
			faixa.CanCollide = false
			faixa.Transparency = 0.4
		end
	end
	espalhar(pai, ilha, rng, 20, 0.3, 0.9, function(p2, pos) Deco.poste(p2, pos, Color3.fromRGB(0, 255, 230)) end)
end

function BIOMAS.Abismo(pai, ilha, rng)
	-- buraco sem fundo (com água bem lá embaixo)
	local x, z = pontoLivre(ilha, rng)
	vox:FillCylinder(CFrame.new(x, -5, z), 80, 40, M.Air)
	terrain:FillCylinder(CFrame.new(x, -18, z), 40, 40, M.Air)
	terrain:FillCylinder(CFrame.new(x, -42, z), 6, 40, M.Water)
	local brilho = cilindro(pai, 1, 38, CFrame.new(x, -36, z), Color3.fromRGB(150, 60, 255), M.Neon)
	brilho.Transparency = 0.3
	brilho.CanCollide = false
	luz(brilho, Color3.fromRGB(150, 60, 255), 60, 5)
	espalhar(pai, ilha, rng, 50, 0.28, 0.95, Deco.cristal)
	espalhar(pai, ilha, rng, 25, 0.28, 0.95, Deco.pedra, Color3.fromRGB(50, 40, 60), M.Slate)
	local nevoa = bloco(pai, Vector3.new(4, 4, 4), CFrame.new(ilha.centro + Vector3.new(0, 12, 0)), Color3.new(1, 1, 1))
	nevoa.Transparency = 1
	nevoa.CanCollide = false
	particulas(nevoa, { Rate = 10, Lifetime = NumberRange.new(8, 12), Speed = NumberRange.new(3, 6), Size = NumberSequence.new(30, 45),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.7), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(Color3.fromRGB(110, 60, 160)), SpreadAngle = Vector2.new(180, 180) })
end


---------------------------------------------------------------------
-- PARKOUR: moedinhas e torres em espiral (o serviço Parkour dá as recompensas)
---------------------------------------------------------------------
local contMoeda = 0
-- Baía Banguela: navio no mar perto da beira, farol num penhasco, Rocha Caveira, taverna, baús, canhões e palmeiras
function BIOMAS.Pirata(pai, ilha, rng, topo)
	local c, R = ilha.centro, ilha.raio
	-- Rocha Caveira do lado oposto da arena
	local x, z = pontoLivre(ilha, rng)
	local p = noChao(x, z)
	if p then
		vox:FillCylinder(CFrame.new(x, p.Y - 3, z), 6, 34, M.Rock)
		Cons.rochaCaveira(pai, CFrame.lookAt(p, Vector3.new(c.X, p.Y, c.Z)), rng)
		for i = 1, 4 do
			local a = i * 1.4
			local q = noChao(x + math.cos(a) * 30, z + math.sin(a) * 30)
			if q then Cons.bau(pai, CFrame.new(q) * CFrame.Angles(0, a, 0), rng) end
		end
	end
	-- farol num penhasco perto da beira
	local aF = (ilha._anguloArena or 0) + math.pi * 0.75
	local fx, fz = c.X + math.cos(aF) * R * 0.82, c.Z + math.sin(aF) * R * 0.82
	vox:FillCylinder(CFrame.new(fx, 8, fz), 26, 22, M.Rock)
	vox:FillCylinder(CFrame.new(fx, 21.5, fz), 1, 22, M.Grass)
	Cons.farol(pai, CFrame.new(fx, 22, fz))
	for i = -1, 1 do
		local ang = aF + i * 0.08
		Cons.canhao(pai, CFrame.new(fx + math.cos(ang) * 14, 22, fz + math.sin(ang) * 14) * CFrame.Angles(0, -ang - math.pi / 2, 0))
	end
	-- navio ancorado no mar, ao lado do porto
	local pos, dir = Ilhas.porto(ilha)
	local lado = Vector3.new(-dir.Z, 0, dir.X)
	local naviop = pos + dir * 75 + lado * 70
	Cons.navio(pai, CFrame.lookAt(Vector3.new(naviop.X, 0, naviop.Z), Vector3.new(naviop.X, 0, naviop.Z) + lado))
	-- taverna perto da praça
	local aT = (ilha._anguloArena or 0) - math.pi / 2
	local tp = noChao(c.X + math.cos(aT) * 95, c.Z + math.sin(aT) * 95)
	if tp then Cons.taverna(pai, CFrame.lookAt(tp, Vector3.new(c.X, tp.Y, c.Z)) * CFrame.Angles(0, math.pi, 0)) end
	espalhar(pai, ilha, rng, 28, 0.3, 0.97, Deco.palmeira)
	espalhar(pai, ilha, rng, 10, 0.3, 0.95, Deco.pedra)
	espalhar(pai, ilha, rng, 4, 0.35, 0.9, function(p2, pos2, r2) Cons.bau(p2, CFrame.new(pos2) * CFrame.Angles(0, r2:NextNumber() * 6, 0), r2) end)
end

-- Vale Brigadeiro: bolo gigante, rio de chocolate com pontes, casas cupcake, pirulitos, jujubas, donut, sorveteria e arco
function BIOMAS.Doce(pai, ilha, rng, topo)
	local c, R = ilha.centro, ilha.raio
	local x, z = pontoLivre(ilha, rng)
	local p = noChao(x, z)
	if p then
		vox:FillCylinder(CFrame.new(x, p.Y - 4, z), 8, 48, M.Salt)
		vox:FillCylinder(CFrame.new(x, p.Y + 40, z), 80, 48, M.Air)
		Cons.boloGigante(pai, CFrame.lookAt(Vector3.new(x, p.Y, z), Vector3.new(c.X, p.Y, c.Z)), rng)
	end
	-- rio de chocolate atravessando a ilha (faixa de Part marrom brilhante sobre o chão)
	local aR = (ilha._anguloArena or 0) + math.pi / 2
	local dirR = Vector3.new(math.cos(aR), 0, math.sin(aR))
	local perp = Vector3.new(-dirR.Z, 0, dirR.X)
	for dist = -R * 0.85, R * 0.85, 12 do
		local q = c + perp * 120 + dirR * dist + perp * math.sin(dist / 60) * 25
		local y = Mapa.chao(q.X, q.Z)
		if y and y > 2 then
			local rio = bloco(pai, Vector3.new(16, 0.6, 14), CFrame.lookAt(Vector3.new(q.X, y + 0.2, q.Z), Vector3.new(q.X, y + 0.2, q.Z) + dirR), Color3.fromRGB(95, 50, 30), M.SmoothPlastic, "RioChocolate")
			rio.CanCollide = false
			rio.Reflectance = 0.1
		end
	end
	for _, t in ipairs({ -0.3, 0.35 }) do
		local dist = R * t
		local q = c + perp * 120 + dirR * dist + perp * math.sin(dist / 60) * 25
		local y = Mapa.chao(q.X, q.Z)
		if y then Cons.ponteWafer(pai, CFrame.lookAt(Vector3.new(q.X, y - 1.5, q.Z), Vector3.new(q.X, y - 1.5, q.Z) + perp), 24) end
	end
	-- arco de bengalas na trilha do porto
	local _, dirP = Ilhas.porto(ilha)
	local ap = c + dirP * 75
	local ya = Mapa.chao(ap.X, ap.Z)
	if ya then Cons.arcoBengalas(pai, CFrame.lookAt(Vector3.new(ap.X, ya, ap.Z), Vector3.new(ap.X, ya, ap.Z) + dirP)) end
	-- sorveteria e donut perto da praça
	local aS = (ilha._anguloArena or 0) - math.pi / 2
	local sp = noChao(c.X + math.cos(aS) * 85, c.Z + math.sin(aS) * 85)
	if sp then Cons.sorveteria(pai, CFrame.lookAt(sp, Vector3.new(c.X, sp.Y, c.Z))) end
	local dp = noChao(c.X + math.cos(aS + 0.5) * 120, c.Z + math.sin(aS + 0.5) * 120)
	if dp then Cons.donut(pai, CFrame.lookAt(dp, Vector3.new(c.X, dp.Y, c.Z)), 9) end
	-- vila de casas cupcake
	for i = 1, 7 do
		local a = aS + math.pi + (i - 4) * 0.22
		local hp = noChao(c.X + math.cos(a) * 150, c.Z + math.sin(a) * 150)
		if hp then Cons.casaCupcake(pai, CFrame.lookAt(hp, Vector3.new(c.X, hp.Y, c.Z)) * CFrame.Angles(0, math.pi, 0), rng) end
	end
	espalhar(pai, ilha, rng, 34, 0.3, 0.95, function(p2, pos2, r2) Cons.pirulito(p2, CFrame.new(pos2), r2) end)
	espalhar(pai, ilha, rng, 22, 0.3, 0.98, function(p2, pos2, r2) Cons.jujuba(p2, CFrame.new(pos2), r2) end)
	espalhar(pai, ilha, rng, 6, 0.4, 0.9, function(p2, pos2, r2) Cons.bengala(p2, CFrame.new(pos2) * CFrame.Angles(0, r2:NextNumber() * 6, 0), 12 + r2:NextInteger(0, 3) * 2) end)
end

local function moedaParkour(pai, pos, ilha, mult)
	contMoeda += 1
	local m = parte(pai, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 3, 3), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, 0),
		Color = CORES.ouro, Material = M.Neon, Name = "MoedaParkour", CanCollide = false, CanQuery = false })
	m:SetAttribute("Valor", math.floor((Config.PARKOUR_MOEDA_BASE * 1.8 ^ (ilha.indice - 1)) * (mult or 1)))
	m:SetAttribute("Id", contMoeda)
	CollectionService:AddTag(m, "MoedaParkour")
	return m
end

local function trofeuParkour(pai, pos, ilha)
	local t = modelo(pai, "TrofeuParkour")
	bloco(t, Vector3.new(3, 1, 3), CFrame.new(pos + Vector3.new(0, 0.5, 0)), CORES.pedraEscura, M.Slate)
	bloco(t, Vector3.new(1, 2, 1), CFrame.new(pos + Vector3.new(0, 2, 0)), CORES.ouro, M.Metal)
	local taca = bloco(t, Vector3.new(3, 2.4, 3), CFrame.new(pos + Vector3.new(0, 4.2, 0)), CORES.ouro, M.Neon, "Taca")
	taca.CanCollide = false
	local toque = bloco(t, Vector3.new(8, 8, 8), CFrame.new(pos + Vector3.new(0, 3, 0)), CORES.ouro, M.SmoothPlastic, "FimParkour")
	toque.Transparency = 1
	toque.CanCollide = false
	toque.CanQuery = false
	toque:SetAttribute("Ilha", ilha.id)
	CollectionService:AddTag(toque, "FimParkour")
	CollectionService:AddTag(taca, "Girar")
	luz(taca, CORES.ouro, 26, 3)
	particulas(taca, { Rate = 8, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(2, 4), Size = NumberSequence.new(0.6, 0), LightEmission = 1,
		Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(CORES.ouro) })
	placa(taca, "🏆 PARKOUR TOP", Color3.fromRGB(255, 230, 120), UDim2.fromOffset(240, 40), Vector3.new(0, 3, 0), 120)
	return t
end

-- torre em espiral: blocos que sobem em volta de um pilar, com moedas pelo caminho
local function torreParkour(pai, ilha, rng, base, cores)
	local m = modelo(pai, "Parkour")
	local passos = 26 + math.min(ilha.indice, 10)
	local raio, giro, subida = 16, 0.5, 3.2
	local altura = passos * subida
	local pilar = bloco(m, Vector3.new(12, altura + 6, 12), CFrame.new(base + Vector3.new(0, (altura + 6) / 2, 0)), cores[2], M.Slate, "PilarParkour")
	pilar.Transparency = 0
	-- placa de entrada
	local entrada = bloco(m, Vector3.new(8, 4, 0.6), CFrame.new(base + Vector3.new(raio + 8, 5, 0)) * CFrame.Angles(0, math.rad(90), 0), CORES.madeira, M.WoodPlanks, "PlacaParkour")
	bloco(m, Vector3.new(0.6, 4, 0.6), CFrame.new(base + Vector3.new(raio + 8, 1.5, 0)), CORES.madeiraEscura, M.Wood)
	placa(entrada, "🧗 PARKOUR — climb up and grab the coins!", Color3.fromRGB(255, 240, 160), UDim2.fromOffset(300, 46), Vector3.new(0, 3.5, 0), 140)
	for i = 1, passos do
		local a = i * giro
		-- fica um pouquinho mais difícil perto do topo
		local r = raio + (i > passos * 0.6 and rng:NextNumber(-1.5, 2) or 0)
		local pos = base + Vector3.new(math.cos(a) * r, i * subida, math.sin(a) * r)
		local lado = i > passos * 0.75 and 4.5 or 6
		local cor = cores[1]:Lerp(Color3.new(1, 1, 1), (i % 2) * 0.25)
		local b = bloco(m, Vector3.new(lado, 1, lado), CFrame.new(pos) * CFrame.Angles(0, -a, 0), cor, M.SmoothPlastic, "BlocoParkour")
		if i % 3 == 0 then
			moedaParkour(m, pos + Vector3.new(0, 3, 0), ilha, 1 + i / passos)
		end
		if i % 10 == 0 then luz(b, cores[1], 14, 1) end
	end
	-- plataforma do topo
	local topoPos = base + Vector3.new(0, altura + 6.5, 0)
	bloco(m, Vector3.new(18, 1, 18), CFrame.new(topoPos), cores[1], M.SmoothPlastic, "TopoParkour")
	-- último bloco liga no topo
	local aFim = passos * giro
	local pFim = base + Vector3.new(math.cos(aFim) * raio, altura + 3.2, math.sin(aFim) * raio)
	bloco(m, Vector3.new(5, 1, 5), CFrame.new((pFim + topoPos) / 2 + Vector3.new(0, 0.5, 0)), cores[1], M.SmoothPlastic, "BlocoParkour")
	trofeuParkour(m, topoPos + Vector3.new(0, 0.5, 0), ilha)
	-- bandeirinha visível de longe
	bloco(m, Vector3.new(0.5, 14, 0.5), CFrame.new(topoPos + Vector3.new(7, 7.5, 7)), CORES.madeiraEscura, M.Wood)
	local band = bloco(m, Vector3.new(5, 3, 0.3), CFrame.new(topoPos + Vector3.new(9.5, 12.5, 7)), cores[1], M.Fabric, "Bandeira")
	band.CanCollide = false
	return m
end

local CORES_PARKOUR = {
	Prado = { Color3.fromRGB(255, 120, 60), Color3.fromRGB(120, 110, 100) },
	Praia = { Color3.fromRGB(60, 200, 255), Color3.fromRGB(230, 200, 140) },
	Floresta = { Color3.fromRGB(140, 230, 80), Color3.fromRGB(100, 75, 50) },
	Pantano = { Color3.fromRGB(190, 120, 255), Color3.fromRGB(70, 80, 50) },
	Deserto = { Color3.fromRGB(255, 90, 90), Color3.fromRGB(200, 150, 90) },
	Vulcao = { Color3.fromRGB(255, 170, 40), Color3.fromRGB(50, 40, 40) },
	Gelo = { Color3.fromRGB(120, 220, 255), Color3.fromRGB(200, 230, 245) },
	Cidade = { Color3.fromRGB(0, 255, 200), Color3.fromRGB(70, 70, 85) },
	Abismo = { Color3.fromRGB(170, 80, 255), Color3.fromRGB(40, 30, 55) },
	Pirata = { Color3.fromRGB(230, 50, 50), Color3.fromRGB(140, 90, 50) },
	Doce = { Color3.fromRGB(255, 120, 180), Color3.fromRGB(120, 70, 45) },
}

local function parkourDaIlha(pai, ilha, rng, topo, matChao)
	local a = (ilha._anguloArena or 0) + math.pi / 2
	local d = ilha.raio * 0.62
	local x, z = ilha.centro.X + math.cos(a) * d, ilha.centro.Z + math.sin(a) * d
	-- limpa os morros e aplaina o chão em volta da torre
	vox:FillCylinder(CFrame.new(x, topo - 10, z), 20, 30, matChao)
	vox:FillCylinder(CFrame.new(x, topo + 70, z), 140, 30, M.Air)
	reservar(x, z, 32)
	torreParkour(pai, ilha, rng, Vector3.new(x, topo, z), CORES_PARKOUR[ilha.id] or { ilha.cor, CORES.pedraEscura })
end

-- caminho de pedras flutuantes entre dois pontos (usado no espaço), com moedas
local function caminhoFlutuante(pai, de, ate, n, cor, ilha, rng, comMoedas)
	for k = 1, n do
		local t = k / (n + 1)
		local p = de:Lerp(ate, t) + Vector3.new(rng:NextNumber(-2, 2), math.sin(t * math.pi) * 14, rng:NextNumber(-2, 2))
		local s = rng:NextNumber(5, 7)
		local b = bloco(pai, Vector3.new(s, 1.4, s), CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), cor, M.SmoothPlastic, "PedraFlutuante")
		if k % 3 == 0 then luz(b, cor, 12, 1) end
		if comMoedas and k % 2 == 0 then moedaParkour(pai, p + Vector3.new(0, 3, 0), ilha, 1.2) end
	end
end

---------------------------------------------------------------------
-- LAGOS E TRILHAS (deixam as ilhas grandes menos vazias)
---------------------------------------------------------------------
local ILHAS_COM_LAGO = { Prado = true, Floresta = true, Pantano = true, Praia = true, Gelo = true, Pirata = true }

function lago(ilha, rng)
	if not ILHAS_COM_LAGO[ilha.id] then return end
	local a = (ilha._anguloArena or 0) - math.pi / 2 + rng:NextNumber(-0.3, 0.3)
	local d = ilha.raio * 0.42
	local x, z = ilha.centro.X + math.cos(a) * d, ilha.centro.Z + math.sin(a) * d
	local r = ilha.raio * 0.09
	local agua = ilha.id == "Gelo" and M.Ice or M.Water
	vox:FillCylinder(CFrame.new(x, TOPO + 15, z), 34, r + 6, M.Air)
	vox:FillCylinder(CFrame.new(x, TOPO - 10, z), 6, r + 8, M.Sand)
	vox:FillCylinder(CFrame.new(x, TOPO - 4, z), 6, r, agua)
	-- pedrinhas na beira
	for i = 1, 14 do
		local ang = i / 14 * math.pi * 2
		Deco.pedra(pasta, Vector3.new(x + math.cos(ang) * (r + 3), TOPO - 1, z + math.sin(ang) * (r + 3)), rng, CORES.pedra, M.Slate)
	end
end

-- trilha de pedra da praça até o porto
function trilha(ilha, matChao)
	if ilha.id == "Cidade" then return end
	local _, dir = Ilhas.porto(ilha)
	local mat = (ilha.id == "Gelo") and M.Glacier or M.Cobblestone
	for dist = 50, ilha.raio * 0.98, 7 do
		local p = ilha.centro + dir * dist
		local y, matAqui = Mapa.chao(p.X, p.Z)
		if y and matAqui ~= M.Water and y > 1 then
			vox:FillBlock(CFrame.lookAt(Vector3.new(p.X, y - 1.2, p.Z), Vector3.new(p.X, y - 1.2, p.Z) + dir), Vector3.new(11, 3, 8), mat)
		end
	end
end

---------------------------------------------------------------------
-- GERAÇÃO DE UMA ILHA DE TERRENO
---------------------------------------------------------------------

-- castelo da ilha: entre a arena e a torre de parkour, com o portão virado para a praça
local function castelo(pai, ilha, topo, matChao, angulo, dist)
	local a = angulo or ((ilha._anguloArena or 0) + math.pi / 4)
	local d = dist or ilha.raio * 0.36
	local x, z = ilha.centro.X + math.cos(a) * d, ilha.centro.Z + math.sin(a) * d
	if not ilha.flutuante then
		vox:FillCylinder(CFrame.new(x, topo - 10, z), 20, 50, matChao)
		vox:FillCylinder(CFrame.new(x, topo + 60, z), 120, 50, M.Air)
	end
	local pos = Vector3.new(x, topo, z)
	local m, info = Castelos.construir(pai, CFrame.lookAt(pos, Vector3.new(ilha.centro.X, topo, ilha.centro.Z)), ilha.id)
	-- o pátio, as muralhas e as escadas são chão (o raio dos monstros e baús acha eles)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and (p.Name == "Patio" or p.Name == "Degrau" or p.Name == "DegrauTorre" or p.Name == "TopoTorre") then
			p.Parent = pastaChao
		end
	end
	if info.placa then
		placa(info.placa, "🏰 " .. info.nome, Color3.fromRGB(255, 235, 170), UDim2.fromOffset(340, 50), Vector3.new(0, 3, 0), 220)
	end
	reservar(x, z, 50)
	return info.topo
end


---------------------------------------------------------------------
-- RELEVO DE CADA ILHA (IdentidadeIlhas.relevo): cada uma tem um formato de chão
---------------------------------------------------------------------
local RELEVOS = {}

-- ponto aleatório no anel [dmin, dmax] * raio, longe da direção do porto
local function pontoRelevo(ilha, rng, dmin, dmax)
	local c, R = ilha.centro, ilha.raio
	local _, dirP = Ilhas.porto(ilha)
	local aP = math.atan2(dirP.Z, dirP.X)
	for _ = 1, 12 do
		local a = rng:NextNumber(0, math.pi * 2)
		local dif = math.abs(((a - aP) + math.pi) % (math.pi * 2) - math.pi)
		if dif > 0.3 then
			local d = R * rng:NextNumber(dmin, dmax)
			return c.X + math.cos(a) * d, c.Z + math.sin(a) * d, a
		end
	end
	return c.X + R * dmin, c.Z, 0
end

-- Prado: colinas redondinhas (o jeito de sempre)
function RELEVOS.colinas(ilha, rng, matChao, matMorro)
	local R = ilha.raio
	for _ = 1, 40 do
		local x, z = pontoRelevo(ilha, rng, 0.5, 0.8)
		local r = R * rng:NextNumber(0.1, 0.2)
		local altura = rng:NextNumber(6, 28)
		vox:FillBall(Vector3.new(x, TOPO + altura - r, z), r, rng:NextNumber() < 0.5 and matMorro or matChao)
	end
end

-- Praia: chão baixinho com dunas pequenas e rochas de arenito na beira
function RELEVOS.dunas(ilha, rng, matChao, matMorro)
	local R = ilha.raio
	for _ = 1, 26 do
		local x, z = pontoRelevo(ilha, rng, 0.35, 0.8)
		local r = R * rng:NextNumber(0.06, 0.12)
		vox:FillBall(Vector3.new(x, TOPO + rng:NextNumber(2, 7) - r, z), r, matChao)
	end
	for _ = 1, 7 do
		local x, z = pontoRelevo(ilha, rng, 0.8, 0.95)
		local r = rng:NextNumber(14, 26)
		vox:FillCylinder(CFrame.new(x, 4, z), rng:NextNumber(14, 26), r, matMorro)
		vox:FillCylinder(CFrame.new(x + r * 0.3, 10, z), rng:NextNumber(10, 20), r * 0.6, matMorro)
	end
end

-- Floresta: morros altos e cheios, um do lado do outro
function RELEVOS.morros(ilha, rng, matChao, matMorro)
	local R = ilha.raio
	for _ = 1, 38 do
		local x, z = pontoRelevo(ilha, rng, 0.42, 0.85)
		local r = R * rng:NextNumber(0.09, 0.17)
		vox:FillBall(Vector3.new(x, TOPO + rng:NextNumber(14, 40) - r, z), r, rng:NextNumber() < 0.7 and matChao or matMorro)
	end
end

-- Pântano: tudo baixo e molhado, só uns montinhos de lama
function RELEVOS.baixada(ilha, rng, matChao, matMorro)
	local R = ilha.raio
	for _ = 1, 22 do
		local x, z = pontoRelevo(ilha, rng, 0.3, 0.85)
		local r = R * rng:NextNumber(0.04, 0.09)
		vox:FillBall(Vector3.new(x, TOPO + rng:NextNumber(2, 6) - r, z), r, rng:NextNumber() < 0.6 and matMorro or matChao)
	end
end

-- Deserto: dunas compridas + mesas (morros de topo reto, cor de cânion)
function RELEVOS.mesas(ilha, rng, matChao, matMorro)
	local R = ilha.raio
	for _ = 1, 14 do
		local x, z, a = pontoRelevo(ilha, rng, 0.35, 0.85)
		local dir = Vector3.new(math.cos(a + math.pi / 2), 0, math.sin(a + math.pi / 2))
		local r = R * rng:NextNumber(0.05, 0.08)
		for k = -2, 2 do
			vox:FillBall(Vector3.new(x + dir.X * k * r * 0.9, TOPO + rng:NextNumber(3, 8) - r, z + dir.Z * k * r * 0.9), r, matChao)
		end
	end
	for _ = 1, 6 do
		local x, z = pontoRelevo(ilha, rng, 0.45, 0.82)
		local r = rng:NextNumber(26, 44)
		local alto = rng:NextNumber(24, 44)
		vox:FillCylinder(CFrame.new(x, TOPO + alto / 2 - 4, z), alto, r, matMorro)
		vox:FillCylinder(CFrame.new(x + r * 0.25, TOPO + alto + 4, z - r * 0.15), 16, r * 0.55, matMorro)
	end
end

-- Vulcão: rochedos pontudos de pedra escura
function RELEVOS.rochedos(ilha, rng, matChao, matMorro)
	local R = ilha.raio
	for _ = 1, 36 do
		local x, z = pontoRelevo(ilha, rng, 0.4, 0.88)
		local r = rng:NextNumber(12, 26)
		local alto = rng:NextNumber(18, 50)
		vox:FillCylinder(CFrame.new(x, TOPO + alto / 2 - 2, z), alto, r, rng:NextNumber() < 0.6 and M.Basalt or M.Rock)
		vox:FillCylinder(CFrame.new(x, TOPO + alto + 3, z), 8, r * 0.5, M.Basalt)
	end
	for _ = 1, 14 do
		local x, z = pontoRelevo(ilha, rng, 0.45, 0.85)
		local r = R * rng:NextNumber(0.06, 0.1)
		vox:FillBall(Vector3.new(x, TOPO + rng:NextNumber(4, 12) - r, z), r, matChao)
	end
end

-- Geleira: picos em degraus com ponta de neve
function RELEVOS.picos(ilha, rng, matChao, matMorro)
	for _ = 1, 12 do
		local x, z = pontoRelevo(ilha, rng, 0.48, 0.86)
		local r = rng:NextNumber(30, 48)
		local n = rng:NextInteger(4, 6)
		for k = 0, n - 1 do
			local rr = r * (1 - k / n)
			local mat = (k >= n - 2) and M.Snow or ((k % 2 == 0) and M.Ice or M.Glacier)
			vox:FillCylinder(CFrame.new(x, TOPO + k * 12 + 4, z), 12, math.max(5, rr), mat)
		end
	end
	for _ = 1, 16 do
		local x, z = pontoRelevo(ilha, rng, 0.4, 0.85)
		local r = ilha.raio * rng:NextNumber(0.05, 0.09)
		vox:FillBall(Vector3.new(x, TOPO + rng:NextNumber(2, 8) - r, z), r, matChao)
	end
end

-- Cidade: chão reto com quarteirões-praça um pouco mais altos
function RELEVOS.plano(ilha, rng, matChao, matMorro)
	for _ = 1, 10 do
		local x, z = pontoRelevo(ilha, rng, 0.35, 0.8)
		local lado = rng:NextNumber(30, 46)
		vox:FillBlock(CFrame.new(x, TOPO + 2, z), Vector3.new(lado, 4, lado), M.Grass)
	end
end

-- Abismo: morros médios e fendas fundas que rasgam o chão
function RELEVOS.fendas(ilha, rng, matChao, matMorro)
	local R = ilha.raio
	for _ = 1, 26 do
		local x, z = pontoRelevo(ilha, rng, 0.5, 0.85)
		local r = R * rng:NextNumber(0.08, 0.15)
		vox:FillBall(Vector3.new(x, TOPO + rng:NextNumber(8, 30) - r, z), r, matMorro)
	end
	for _ = 1, 5 do
		local x, z, a = pontoRelevo(ilha, rng, 0.35, 0.75)
		local dir = Vector3.new(math.cos(a + math.pi / 2), 0, math.sin(a + math.pi / 2))
		for k = -6, 6 do
			local q = Vector3.new(x, 0, z) + dir * k * 9 + Vector3.new(math.sin(k) * 5, 0, math.cos(k) * 5)
			vox:FillCylinder(CFrame.new(q.X, TOPO + 4, q.Z), 30, 13 - math.abs(k) * 0.9, M.Air)
		end
	end
end

-- Baía Banguela: falésias de pedra na beira e colinas no meio
function RELEVOS.falesias(ilha, rng, matChao, matMorro)
	local R = ilha.raio
	for _ = 1, 12 do
		local x, z = pontoRelevo(ilha, rng, 0.78, 0.92)
		local r = rng:NextNumber(22, 36)
		local alto = rng:NextNumber(20, 38)
		vox:FillCylinder(CFrame.new(x, alto / 2 - 2, z), alto + 4, r, matMorro)
		vox:FillCylinder(CFrame.new(x, alto + 1, z), 4, r * 0.85, matChao)
	end
	for _ = 1, 22 do
		local x, z = pontoRelevo(ilha, rng, 0.45, 0.75)
		local r = R * rng:NextNumber(0.08, 0.15)
		vox:FillBall(Vector3.new(x, TOPO + rng:NextNumber(5, 18) - r, z), r, matChao)
	end
end

-- Vale Brigadeiro: gotinhas de bala de goma coloridas
local CORES_GOMA = { Color3.fromRGB(255, 120, 170), Color3.fromRGB(130, 220, 120), Color3.fromRGB(255, 220, 90),
	Color3.fromRGB(140, 200, 255), Color3.fromRGB(200, 140, 255), Color3.fromRGB(255, 160, 90) }
function RELEVOS.gotinhas(ilha, rng, matChao, matMorro)
	local R = ilha.raio
	for _ = 1, 34 do
		local x, z = pontoRelevo(ilha, rng, 0.45, 0.85)
		local r = R * rng:NextNumber(0.05, 0.1)
		local cor = CORES_GOMA[rng:NextInteger(1, #CORES_GOMA)]
		vox:FillBall(Vector3.new(x, TOPO + r * 0.9 - r, z), r, M.Salt, cor)
	end
	for _ = 1, 10 do
		local x, z = pontoRelevo(ilha, rng, 0.5, 0.8)
		local r = R * rng:NextNumber(0.1, 0.15)
		vox:FillBall(Vector3.new(x, TOPO + rng:NextNumber(8, 20) - r, z), r, matMorro)
	end
end

-- ajudantes que o módulo Estruturas usa
Estruturas.configurar({
	bloco = bloco, cilindro = cilindro, placa = placa, prompt = prompt, luz = luz, particulas = particulas,
	vox = vox, reservar = reservar, chao = Mapa.chao, npc = function(...) return Mapa.npc(...) end,
	moeda = function(...) return moedaParkour(...) end,
	pastaChao = function() return pastaChao end,
})

local function gerarIlha(ilha)
	local rng = Random.new(1000 + ilha.indice * 77)
	local c = ilha.centro
	local R = ilha.raio
	local matChao = Enum.Material[ilha.chao] or M.Grass
	local matBeira = Enum.Material[ilha.beira] or M.Sand
	local matMorro = Enum.Material[ilha.morro] or M.Rock
	local pai = modelo(pasta, "Ilha_" .. ilha.id)

	-- praia (bordas irregulares)
	vox:FillCylinder(CFrame.new(c.X, -16, c.Z), 36, R, matBeira)
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local r = R * rng:NextNumber(0.12, 0.22)
		local d = R * rng:NextNumber(0.88, 1.02)
		vox:FillBall(Vector3.new(c.X + math.cos(a) * d, 2 - r * 0.92, c.Z + math.sin(a) * d), r, matBeira)
	end
	task.wait()
	-- platô principal
	vox:FillCylinder(CFrame.new(c.X, TOPO - 20, c.Z), 40, R * 0.78, matChao)
	-- relevo com o jeito da ilha (colinas, dunas, picos, mesas, falésias...)
	local relevo = RELEVOS[Identidade.get(ilha.id).relevo] or RELEVOS.colinas
	local okR, errR = pcall(relevo, ilha, rng, matChao, matMorro, matBeira)
	if not okR then warn("[Mapa] relevo " .. ilha.id .. ": " .. tostring(errR)) end
	-- garante a praça plana no meio
	vox:FillCylinder(CFrame.new(c.X, TOPO - 10, c.Z), 20, 66, matChao)
	vox:FillCylinder(CFrame.new(c.X, TOPO + 25, c.Z), 50, 66, M.Air)
	task.wait()

	praca(pai, ilha, TOPO)
	local d = {}
	d.porto = porto(pai, ilha)
	d.arena = arena(pai, ilha, TOPO, rng)
	d.treinadores = treinadores(pai, ilha, TOPO)
	d.ovo = barracaOvo(pai, ilha, TOPO)
	pcall(lago, ilha, rng)
	pcall(trilha, ilha, matChao)
	local okP, errP = pcall(parkourDaIlha, pai, ilha, rng, TOPO, matChao)
	if not okP then warn("[Mapa] parkour " .. ilha.id .. ": " .. tostring(errP)) end
	local okC, errC = pcall(function() d.castelo = castelo(pai, ilha, TOPO, matChao) end)
	if not okC then warn("[Mapa] castelo " .. ilha.id .. ": " .. tostring(errC)) end
	-- construções grandes, mirante, desafio de parkour e segredos (antes da decoração)
	local okE, errE = pcall(Estruturas.ilha, pai, ilha, rng, TOPO)
	if not okE then warn("[Mapa] estruturas " .. ilha.id .. ": " .. tostring(errE)) end
	local bioma = BIOMAS[ilha.id]
	if bioma then bioma(pai, ilha, rng, TOPO) end
	Mapa.dados[ilha.id] = d
end

---------------------------------------------------------------------
-- ILHA DO CÉU (feita de nuvens)
---------------------------------------------------------------------
local function gerarCeu(ilha)
	local rng = Random.new(4242)
	local c = ilha.centro
	local pai = modelo(pasta, "Ilha_" .. ilha.id)
	local topo = c.Y
	local BRANCO_NUVEM = Color3.fromRGB(250, 250, 255)
	Blocos.referencia = topo
	-- plataforma central de nuvem feita de blocos, com "barriga" em degraus por baixo
	-- (maior que antes: mais espaço para andar e menos gente caindo da beira)
	local rBase = ilha.raio * 0.7
	vox:FillCylinder(CFrame.new(c + Vector3.new(0, -6, 0)), 12, rBase, M.Cloud, BRANCO_NUVEM)
	for i = 1, 26 do
		local a = i / 26 * math.pi * 2
		local d = ilha.raio * rng:NextNumber(0.6, 0.72)
		local s = rng:NextNumber(18, 34)
		local p = c + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		local alto = (rng:NextNumber() < 0.4) and 4 or 0 -- uns montinhos de nuvem
		vox:FillCylinder(CFrame.new(p + Vector3.new(0, alto - 6, 0)), 12, s / 2, M.Cloud, BRANCO_NUVEM)
	end
	vox:Barriga(c + Vector3.new(0, -8, 0), ilha.raio * 0.78, 80)
	-- ilhotas flutuantes ao redor ligadas por pontes de arco-íris
	local cores = { Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 170, 40), Color3.fromRGB(255, 240, 60), Color3.fromRGB(80, 220, 90), Color3.fromRGB(60, 160, 255), Color3.fromRGB(170, 90, 255) }
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2 + 0.3
		local dy = math.floor(rng:NextNumber(-10, 25) / 4 + 0.5) * 4 -- alinhado com os degraus dos blocos
		local alvo = c + Vector3.new(math.cos(a) * ilha.raio * 0.95, dy, math.sin(a) * ilha.raio * 0.95)
		vox:FillCylinder(CFrame.new(alvo - Vector3.new(0, 4, 0)), 8, 22, M.Cloud, BRANCO_NUVEM)
		vox:Barriga(alvo - Vector3.new(0, 4, 0), 24, 18)
		Deco.nuvem(pai, alvo - Vector3.new(0, 12, 0), rng, false)
		Deco.cristal(pai, alvo + Vector3.new(6, 0, 0), rng, Color3.fromRGB(255, 200, 255))
		local inicio = c + Vector3.new(math.cos(a) * ilha.raio * 0.5, 0, math.sin(a) * ilha.raio * 0.5)
		local fim = alvo
		local dist = (fim - inicio).Magnitude
		for k, cor in ipairs(cores) do
			local p = bloco(pastaChao, Vector3.new(1.5, 0.6, dist), CFrame.lookAt((inicio + fim) / 2, fim) * CFrame.new((k - 3.5) * 1.5, 0, 0), cor, M.Neon, "ArcoIris")
			p.Transparency = 0.1
		end
	end
	for _ = 1, 25 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(ilha.raio, ilha.raio * 2.2)
		Deco.nuvem(pai, c + Vector3.new(math.cos(a) * d, rng:NextNumber(-60, 30), math.sin(a) * d), rng, false)
	end
	-- (o templo pequeno virou o Templo dos Ventos, feito em Estruturas.ceu)
	-- lançador de volta
	local volta = cilindro(pai, 1, 6, CFrame.new(c + Vector3.new(-40, 0.6, 0)), Color3.fromRGB(80, 200, 255), M.Neon)
	volta.Name = "LancadorVolta"
	CollectionService:AddTag(volta, "Lancador")
	volta:SetAttribute("Destino", "Prado")
	placa(volta, "⬇️ Back to the Meadow", Color3.new(1, 1, 1), UDim2.fromOffset(240, 40), Vector3.new(0, 4, 0), 100)

	praca(pai, ilha, topo)
	local d = {}
	d.arena = arena(pai, ilha, topo, rng)
	d.treinadores = treinadores(pai, ilha, topo)
	d.ovo = barracaOvo(pai, ilha, topo)
	-- castelo nas nuvens, do lado oposto da arena
	local okC, errC = pcall(function() d.castelo = castelo(pai, ilha, topo, M.Cloud, (ilha._anguloArena or 0) + math.pi, 130) end)
	if not okC then warn("[Mapa] castelo Ceu: " .. tostring(errC)) end
	reservar(c.X - 40, c.Z, 12) -- lançador de volta
	local okE, errE = pcall(Estruturas.ceu, pai, ilha, rng, rBase)
	if not okE then warn("[Mapa] estruturas Ceu: " .. tostring(errE)) end
	Blocos.referencia = TOPO
	Mapa.dados[ilha.id] = d
end


---------------------------------------------------------------------
-- ILHAS ESPACIAIS (Lua de Queijo e Nebulosa Neon)
---------------------------------------------------------------------
local function planeta(pai, pos, raio, cor, anel)
	local p = parte(pai, { Shape = Enum.PartType.Ball, Size = Vector3.one * raio * 2, CFrame = CFrame.new(pos), Color = cor, Material = M.SmoothPlastic, Name = "Planeta", CanCollide = false, CastShadow = false })
	if anel then
		local a = parte(pai, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, raio * 3.4, raio * 3.4), CFrame = CFrame.new(pos) * CFrame.Angles(0.35, 0, math.rad(90) + 0.3),
			Color = anel, Material = M.Neon, Name = "AnelPlaneta", CanCollide = false, CastShadow = false, Transparency = 0.35 })
		a.Parent = pai
	end
	return p
end

local function cupula(pai, pos, raio, cor)
	local m = modelo(pai, "Cupula")
	cilindro(m, 1.5, raio + 1, CFrame.new(pos + Vector3.new(0, 0.75, 0)), Color3.fromRGB(200, 205, 215), M.Metal)
	local vidro = parte(m, { Shape = Enum.PartType.Ball, Size = Vector3.one * raio * 2, CFrame = CFrame.new(pos), Color = cor, Material = M.Glass, Transparency = 0.55, Name = "Vidro", CanCollide = false })
	luz(vidro, cor, raio * 2, 1.5)
	-- antena
	bloco(m, Vector3.new(0.6, 10, 0.6), CFrame.new(pos + Vector3.new(raio * 0.7, 5, 0)), Color3.fromRGB(200, 205, 215), M.Metal)
	local ponta = bloco(m, Vector3.new(1.4, 1.4, 1.4), CFrame.new(pos + Vector3.new(raio * 0.7, 10.5, 0)), Color3.fromRGB(255, 60, 60), M.Neon, "Pisca")
	luz(ponta, ponta.Color, 14, 2)
	return m
end

local function foguete(pai, cf, corpo, detalhe)
	local m = modelo(pai, "Foguete")
	local h = 26
	local tronco = parte(m, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 8, 8), CFrame = cf * CFrame.new(0, h / 2 + 4, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = corpo, Name = "Corpo" })
	parte(m, { Shape = Enum.PartType.Ball, Size = Vector3.new(8, 8, 8), CFrame = cf * CFrame.new(0, h + 4, 0), Color = detalhe, Name = "Bico" })
	bloco(m, Vector3.new(4, 4, 4), cf * CFrame.new(0, h + 7, 0) * CFrame.Angles(0, math.rad(45), 0), detalhe, M.SmoothPlastic, "Ponta")
	for i = 0, 3 do
		local a = i * math.pi / 2
		bloco(m, Vector3.new(1, 8, 5), cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 6, 5), detalhe, M.SmoothPlastic, "Aleta")
	end
	local janela = parte(m, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 3.4, 3.4), CFrame = cf * CFrame.new(0, h * 0.7, -4) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(120, 220, 255), Material = M.Neon, Name = "Janela" })
	local fogo = bloco(m, Vector3.new(4, 2, 4), cf * CFrame.new(0, 2, 0), Color3.fromRGB(255, 140, 40), M.Neon, "Motor")
	luz(fogo, fogo.Color, 20, 3)
	particulas(fogo, { Rate = 25, Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(6, 10), EmissionDirection = Enum.NormalId.Bottom, Size = NumberSequence.new(2, 0),
		Color = ColorSequence.new(Color3.fromRGB(255, 220, 80), Color3.fromRGB(255, 80, 30)), LightEmission = 1, SpreadAngle = Vector2.new(15, 15) })
	return m, tronco, janela
end

local function padLancador(pai, pos, destino, texto, cor)
	local base = cilindro(pastaChao, 1, 10, CFrame.new(pos + Vector3.new(0, 0.5, 0)), CORES.pedraEscura, M.Metal)
	base.Name = "BaseLancador"
	local pad = cilindro(pai, 0.6, 7, CFrame.new(pos + Vector3.new(0, 1.3, 0)), cor, M.Neon)
	pad.Name = "Lancador_" .. destino
	pad.CanCollide = false
	CollectionService:AddTag(pad, "Lancador")
	pad:SetAttribute("Destino", destino)
	luz(pad, cor, 30, 3)
	particulas(pad, { Rate = 25, Lifetime = NumberRange.new(1, 1.5), Speed = NumberRange.new(16, 24), Size = NumberSequence.new(1, 0), EmissionDirection = Enum.NormalId.Right,
		Color = ColorSequence.new(cor), LightEmission = 1, SpreadAngle = Vector2.new(8, 8) })
	placa(pad, texto, Color3.new(1, 1, 1), UDim2.fromOffset(320, 44), Vector3.new(0, 6, 0), 140)
	return pad
end

local function gerarEspaco(ilha)
	local rng = Random.new(7000 + ilha.indice * 31)
	local c = ilha.centro
	local R = ilha.raio
	local pai = modelo(pasta, "Ilha_" .. ilha.id)
	local ehLua = ilha.id == "Lua"
	local corSolo = ehLua and Color3.fromRGB(255, 205, 80) or Color3.fromRGB(60, 25, 95)
	local corBorda = ehLua and Color3.fromRGB(235, 175, 55) or Color3.fromRGB(255, 80, 220)
	local corDetalhe = ehLua and Color3.fromRGB(215, 150, 40) or Color3.fromRGB(0, 230, 255)
	local matSolo = ehLua and M.Slate or M.Glass
	local rBase = R * 0.62

	-- solo principal (topo em c.Y) feito de blocos, com a "barriga" em degraus embaixo
	Blocos.referencia = c.Y
	vox:FillCylinder(CFrame.new(c - Vector3.new(0, 6, 0)), 12, rBase, matSolo, corSolo)
	-- borda irregular (montinhos de bloco)
	for i = 1, 36 do
		local a = i / 36 * math.pi * 2
		local s = rng:NextNumber(14, 26)
		local alto = (i % 3 == 0) and 4 or 0
		vox:FillCylinder(CFrame.new(c + Vector3.new(math.cos(a) * rBase, alto - 6, math.sin(a) * rBase)), 12, s / 2, matSolo, corBorda)
	end
	vox:Barriga(c - Vector3.new(0, 8, 0), rBase + 14, rBase * 0.85)
	if not ehLua then
		-- anel neon em volta da Nebulosa
		local anel = parte(pai, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, rBase * 2 + 30, rBase * 2 + 30), CFrame = CFrame.new(c - Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = corDetalhe, Material = M.Neon, Name = "AnelNeon", CanCollide = false, Transparency = 0.6 })
		anel.CastShadow = false
	end

	-- crateras (Lua) ou poças de luz (Nebulosa)
	for _ = 1, 22 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(60, rBase - 25)
		local r = rng:NextNumber(6, 16)
		local p = c + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		-- cratera = buraco de 1 bloco com o fundo colorido e a beirada mais clara
		vox:FillCylinder(CFrame.new(p - Vector3.new(0, 1, 0)), 2, r + 4, matSolo, corBorda)
		vox:FillCylinder(CFrame.new(p), 8, r, M.Air)
		vox:FillCylinder(CFrame.new(p - Vector3.new(0, 5, 0)), 2, r, ehLua and M.Slate or M.Neon, corDetalhe)
	end
	-- cristais e pedras
	for _ = 1, 40 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(55, rBase - 12)
		local p = c + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		if ehLua and rng:NextNumber() < 0.6 then
			Deco.pedra(pai, p, rng, Color3.fromRGB(240, 190, 70), M.Slate)
		else
			Deco.cristal(pai, p, rng, ehLua and Color3.fromRGB(255, 250, 200) or ({ Color3.fromRGB(255, 80, 220), Color3.fromRGB(0, 230, 255), Color3.fromRGB(180, 120, 255) })[rng:NextInteger(1, 3)])
		end
	end
	-- base espacial
	local aBase = math.rad(200 + ilha.indice * 23) + math.pi * 0.6 -- longe da arena e dos lançadores
	local pBase = c + Vector3.new(math.cos(aBase) * rBase * 0.78, 0, math.sin(aBase) * rBase * 0.78)
	cupula(pai, pBase, 16, ehLua and Color3.fromRGB(150, 230, 255) or Color3.fromRGB(255, 140, 240))
	cupula(pai, pBase + Vector3.new(26, 0, 12), 10, ehLua and Color3.fromRGB(150, 255, 190) or Color3.fromRGB(140, 220, 255))
	cupula(pai, pBase + Vector3.new(-20, 0, 20), 8, Color3.fromRGB(255, 230, 150))

	-- asteroides em volta, ligados por pedras flutuantes (parkour espacial com moedas)
	local corPedra = ehLua and Color3.fromRGB(150, 140, 130) or Color3.fromRGB(120, 60, 200)
	local anterior = nil
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2 + 0.6
		local alt = math.floor(rng:NextNumber(-20, 70) / 4 + 0.5) * 4 -- alinhado com os degraus dos blocos
		local pos = c + Vector3.new(math.cos(a) * (R * 0.95), alt, math.sin(a) * (R * 0.95))
		local s = rng:NextNumber(22, 30)
		vox:FillCylinder(CFrame.new(pos - Vector3.new(0, 4, 0)), 8, s, M.Slate, corPedra)
		vox:Barriga(pos - Vector3.new(0, 4, 0), s + 2, s * 0.8)
		Deco.cristal(pai, pos + Vector3.new(rng:NextNumber(-6, 6), 0, rng:NextNumber(-6, 6)), rng, corDetalhe)
		moedaParkour(pai, pos + Vector3.new(0, 3, 0), ilha, 2)
		-- caminho vindo da borda do solo
		local borda = c + Vector3.new(math.cos(a) * (rBase + 8), 1, math.sin(a) * (rBase + 8))
		local nPedras = math.max(3, math.floor((pos - borda).Magnitude / 9))
		caminhoFlutuante(pai, borda, pos + Vector3.new(0, 1, 0), nPedras, corDetalhe, ilha, rng, true)
		-- o maior desafio: ir de um asteroide para o outro
		if anterior then
			caminhoFlutuante(pai, anterior + Vector3.new(0, 1, 0), pos + Vector3.new(0, 1, 0), math.floor((pos - anterior).Magnitude / 11), corPedra:Lerp(Color3.new(1, 1, 1), 0.3), ilha, rng, true)
		end
		anterior = pos
		if i == 3 then trofeuParkour(pai, pos + Vector3.new(8, 0, 8), ilha) end
	end

	-- planetas e luas no fundo (só decoração)
	planeta(pai, c + Vector3.new(-700, 250, -500), 120, ehLua and Color3.fromRGB(80, 140, 255) or Color3.fromRGB(255, 120, 60), ehLua and nil or Color3.fromRGB(255, 220, 140))
	planeta(pai, c + Vector3.new(650, 380, 400), 80, ehLua and Color3.fromRGB(255, 100, 140) or Color3.fromRGB(120, 255, 200), Color3.fromRGB(220, 200, 255))
	planeta(pai, c + Vector3.new(200, -300, -800), 60, Color3.fromRGB(180, 180, 200))
	-- estrelinhas
	local brilho = bloco(pai, Vector3.new(2, 2, 2), CFrame.new(c + Vector3.new(0, 40, 0)), Color3.new(1, 1, 1))
	brilho.Transparency = 1
	brilho.CanCollide = false
	brilho.CanQuery = false
	particulas(brilho, { Rate = 25, Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(0.5, 1.5), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, 0) }),
		LightEmission = 1, Texture = "rbxasset://textures/particles/sparkles_main.dds", SpreadAngle = Vector2.new(180, 180), Shape = Enum.ParticleEmitterShape.Box,
		Color = ColorSequence.new(corDetalhe, Color3.new(1, 1, 1)) })
	brilho.Size = Vector3.new(R * 2, 60, R * 2)

	-- foguete estacionado e os lançadores de volta / para a próxima ilha
	local aPad = math.rad(250)
	local pPad = c + Vector3.new(math.cos(aPad) * 70, 0, math.sin(aPad) * 70)
	foguete(pai, CFrame.new(pPad + Vector3.new(-16, 0, 0)), Color3.fromRGB(240, 240, 250), ehLua and Color3.fromRGB(230, 60, 60) or Color3.fromRGB(200, 90, 255))
	padLancador(pai, pPad, "Prado", "⬇️ Back to the Meadow", Color3.fromRGB(80, 200, 255))
	if ehLua then
		local pPortal = c + Vector3.new(math.cos(aPad + 0.5) * 80, 0, math.sin(aPad + 0.5) * 80)
		padLancador(pai, pPortal, "Nebulosa", "🌌 Portal to the Neon Nebula (Lv. 92)", Color3.fromRGB(220, 90, 255))
	else
		local pPortal = c + Vector3.new(math.cos(aPad + 0.5) * 80, 0, math.sin(aPad + 0.5) * 80)
		padLancador(pai, pPortal, "Lua", "🌙 Back to the Cheese Moon", Color3.fromRGB(255, 210, 80))
	end

	praca(pai, ilha, c.Y)
	local d = {}
	d.arena = arena(pai, ilha, c.Y, rng)
	d.treinadores = treinadores(pai, ilha, c.Y)
	d.ovo = barracaOvo(pai, ilha, c.Y)
	local okE, errE = pcall(Estruturas.espaco, pai, ilha, rng, rBase)
	if not okE then warn("[Mapa] estruturas " .. ilha.id .. ": " .. tostring(errE)) end
	reservar(pPad.X, pPad.Z, 26) -- foguete e lançadores
	reservar(pBase.X, pBase.Z, 40) -- base espacial
	Blocos.referencia = TOPO
	Mapa.dados[ilha.id] = d
end

---------------------------------------------------------------------
-- EXTRAS DO PRADO (ilha inicial)
---------------------------------------------------------------------
local function extrasPrado()
	local ilha = Ilhas.porId.Prado
	local c = Vector3.new(ilha.centro.X, TOPO, ilha.centro.Z)
	local pai = pasta:FindFirstChild("Ilha_Prado")
	-- spawn
	local sp = Instance.new("SpawnLocation")
	sp.Size = Vector3.new(12, 1, 12)
	sp.CFrame = CFrame.new(c + Vector3.new(0, 0.9, 22))
	sp.Anchored = true
	sp.Neutral = true
	sp.Duration = 0
	sp.Color = Color3.fromRGB(255, 220, 90)
	sp.Material = M.Neon
	sp.Transparency = 0.3
	sp.Parent = pai
	local decal = sp:FindFirstChildOfClass("Decal")
	if decal then decal:Destroy() end
	-- barracas: loja, passes, renascer
	local function barraca(ang, nome, cor, acao, texto)
		local a = math.rad(ang)
		local pos = c + Vector3.new(math.cos(a) * 36, 0.8, math.sin(a) * 36)
		local cf = CFrame.lookAt(pos, Vector3.new(c.X, pos.Y, c.Z))
		local m = modelo(pai, nome)
		bloco(m, Vector3.new(12, 4, 6), cf * CFrame.new(0, 2, 0), CORES.madeira, M.WoodPlanks, "Balcao")
		for _, x in ipairs({ -5.5, 5.5 }) do
			bloco(m, Vector3.new(1, 10, 1), cf * CFrame.new(x, 5, 2.5), CORES.madeiraEscura, M.Wood)
		end
		for i = -3, 2 do
			bloco(m, Vector3.new(2, 0.6, 8), cf * CFrame.new(i * 2 + 1, 10.2, 0) * CFrame.Angles(0.2, 0, 0), i % 2 == 0 and cor or CORES.branco, M.Fabric, "Toldo")
		end
		local vendedor, torso = Mapa.npc(m, cf * CFrame.new(0, 0, 4.5) * CFrame.Angles(0, math.pi, 0), nome, cor, Color3.fromRGB(50, 30, 20), "palha")
		local pp = prompt(m.Balcao, acao, nome, texto)
		pp.MaxActivationDistance = 12
		return m
	end
	barraca(90, "Clicker Shop", Color3.fromRGB(80, 170, 255), "Loja", "Open shop")
	barraca(160, "VIP Stand", Color3.fromRGB(255, 200, 40), "Passes", "View passes")
	barraca(20, "Rebirth Altar", Color3.fromRGB(200, 80, 255), "Renascer", "Rebirth")
	-- lançador para o Céu
	local a = math.rad(280)
	local pos = c + Vector3.new(math.cos(a) * 85, 0, math.sin(a) * 85)
	local p = noChao(pos.X, pos.Z) or pos
	local plataforma = cilindro(pastaChao, 2, 12, CFrame.new(p + Vector3.new(0, 1, 0)), CORES.pedraEscura, M.Slate)
	local pad = cilindro(pai, 0.6, 8, CFrame.new(p + Vector3.new(0, 2.2, 0)), Color3.fromRGB(80, 220, 255), M.Neon)
	pad.Name = "LancadorCeu"
	pad.CanCollide = false
	CollectionService:AddTag(pad, "Lancador")
	pad:SetAttribute("Destino", "Ceu")
	luz(pad, pad.Color, 30, 3)
	particulas(pad, { Rate = 30, Lifetime = NumberRange.new(1, 1.5), Speed = NumberRange.new(20, 30), Size = NumberSequence.new(1, 0), EmissionDirection = Enum.NormalId.Right,
		Color = ColorSequence.new(Color3.fromRGB(150, 240, 255)), LightEmission = 1, SpreadAngle = Vector2.new(8, 8) })
	placa(pad, "🚀 LAUNCHER TO THE SKY (Lv. 60 recommended)", Color3.fromRGB(200, 250, 255), UDim2.fromOffset(420, 46), Vector3.new(0, 7, 0), 160)
	plataforma.Name = "BaseLancador"
	reservar(p.X, p.Z, 16)
	-- foguete para a Lua de Queijo
	local aF = math.rad(215)
	local posF = c + Vector3.new(math.cos(aF) * 100, 0, math.sin(aF) * 100)
	local pF = noChao(posF.X, posF.Z) or posF
	vox:FillCylinder(CFrame.new(pF.X, pF.Y - 6, pF.Z), 12, 24, M.Grass)
	vox:FillCylinder(CFrame.new(pF.X, pF.Y + 30, pF.Z), 60, 24, M.Air)
	cilindro(pastaChao, 2, 22, CFrame.new(pF + Vector3.new(0, 0.5, 0)), Color3.fromRGB(70, 70, 85), M.Metal).Name = "BaseFoguete"
	foguete(pai, CFrame.new(pF + Vector3.new(-10, 1.5, 0)), Color3.fromRGB(240, 240, 250), Color3.fromRGB(230, 60, 60))
	padLancador(pai, pF + Vector3.new(9, 1, 0), "Lua", "🌙 ROCKET TO THE CHEESE MOON (Lv. 80)", Color3.fromRGB(255, 210, 80))
	reservar(pF.X, pF.Z, 26)
	-- placar do ranking (quem mais clicou no mundo todo) virado para o spawn
	local aR = math.rad(330)
	local posR = c + Vector3.new(math.cos(aR) * 42, 0, math.sin(aR) * 42)
	local pR = noChao(posR.X, posR.Z) or posR
	local olhar = c + Vector3.new(0, 0, 22)
	local cfR = CFrame.lookAt(pR + Vector3.new(0, 10, 0), Vector3.new(olhar.X, pR.Y + 10, olhar.Z))
	local mR = modelo(pai, "PlacarRanking")
	for _, x in ipairs({ -8.5, 8.5 }) do
		bloco(mR, Vector3.new(1.4, 20, 1.4), cfR * CFrame.new(x, -1, 0.6), CORES.madeiraEscura, M.Wood)
	end
	local tela = bloco(mR, Vector3.new(16, 15, 0.6), cfR * CFrame.new(0, 1, 0), Color3.fromRGB(28, 20, 48), M.SmoothPlastic, "Tela")
	bloco(mR, Vector3.new(17.4, 1, 1.2), cfR * CFrame.new(0, 9, 0), Color3.fromRGB(255, 205, 50), M.Neon)
	bloco(mR, Vector3.new(17.4, 1, 1.2), cfR * CFrame.new(0, -7, 0), Color3.fromRGB(255, 80, 150), M.Neon)
	local sg = Instance.new("SurfaceGui")
	sg.Name = "RankingGui"
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(640, 600)
	sg.LightInfluence = 0
	sg.Parent = tela
	local tit = Instance.new("TextLabel")
	tit.BackgroundTransparency = 1
	tit.Size = UDim2.new(1, -20, 0, 80)
	tit.Position = UDim2.fromOffset(10, 6)
	tit.Font = Enum.Font.FredokaOne
	tit.TextScaled = true
	tit.TextColor3 = Color3.fromRGB(255, 205, 50)
	tit.TextStrokeTransparency = 0
	tit.Text = "🏆 TOP CLICKERS 🏆"
	tit.Parent = sg
	local corpo = Instance.new("Frame")
	corpo.Name = "Corpo"
	corpo.BackgroundTransparency = 1
	corpo.Size = UDim2.new(1, -30, 1, -110)
	corpo.Position = UDim2.fromOffset(15, 96)
	corpo.Parent = sg
	local lay = Instance.new("UIListLayout")
	lay.Padding = UDim.new(0, 6)
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Parent = corpo
	luz(tela, Color3.fromRGB(255, 205, 50), 18, 1.5)
	CollectionService:AddTag(tela, "PlacarRanking")
	-- Zona dos Ovos (mercado e chocadeira separados) e o Pé de Feijão até o Céu
	local okE, errE = pcall(Estruturas.prado, pai, ilha, TOPO)
	if not okE then warn("[Mapa] estruturas do Prado: " .. tostring(errE)) end
end

---------------------------------------------------------------------
-- ANIMAÇÕES SIMPLES DO MAPA (gira/flutua)
---------------------------------------------------------------------
local function animarMapa()
	-- As peças com a etiqueta "Girar" / "Flutuar" agora são animadas NO CLIENTE
	-- (Controladores/AnimarMapa.lua), só perto da câmera. Antes o servidor mexia nelas
	-- todo frame e mandava cada movimento pela rede para todos os jogadores.
end

---------------------------------------------------------------------
function Mapa.gerar()
	local t0 = os.clock()
	local antigo = workspace:FindFirstChild("Mapa")
	if antigo then antigo:Destroy() end
	pasta = Instance.new("Folder")
	pasta.Name = "Mapa"
	pasta.Parent = workspace
	pastaChao = Instance.new("Folder")
	pastaChao.Name = "Chao"
	pastaChao.Parent = pasta
	raycastParams.FilterDescendantsInstances = { terrain, pastaChao }
	-- remove a Baseplate padrão se existir
	local bp = workspace:FindFirstChild("Baseplate")
	if bp then bp:Destroy() end
	for _, o in ipairs(workspace:GetChildren()) do
		if o:IsA("SpawnLocation") then o:Destroy() end
	end

	-- progresso de verdade para a tela de carregamento dos jogadores
	local function etapa(p, texto)
		workspace:SetAttribute("CarregandoProgresso", math.clamp(p, 0, 1))
		if texto then workspace:SetAttribute("CarregandoEtapa", texto) end
	end
	etapa(0.02, "Turning on the sun...")
	iluminacao()
	etapa(0.04, "Filling the sea...")
	oceano()
	local totalIlhas = #Ilhas.lista
	for i, ilha in ipairs(Ilhas.lista) do
		etapa(0.05 + 0.55 * (i - 1) / totalIlhas, "Building island " .. (ilha.nome or ilha.id) .. "...")
		local ok, err = pcall(function()
			if ilha.espacial then
				gerarEspaco(ilha)
			elseif ilha.flutuante then
				gerarCeu(ilha)
			else
				gerarIlha(ilha)
			end
		end)
		if not ok then warn("[Mapa] erro na ilha " .. ilha.id .. ": " .. tostring(err)) end
		task.wait()
	end
	etapa(0.6, "Tidying up the Meadow...")
	local ok, err = pcall(extrasPrado)
	if not ok then warn("[Mapa] extras do Prado: " .. tostring(err)) end
	-- agora sim cria as peças do chão de blocos
	etapa(0.62, "Placing the ground blocks...")
	local okB, nBlocos = pcall(Blocos.materializar, pastaChao, function(f)
		etapa(0.62 + 0.33 * f)
	end)
	if okB then
		print(("[Mapa] chão de blocos: %d peças"):format(nBlocos))
	else
		warn("[Mapa] erro nos blocos: " .. tostring(nBlocos))
	end
	etapa(0.96, "Bringing the map to life...")
	local okO, nS, nT = pcall(Mapa.otimizarEnfeites, pasta)
	if okO then
		print(("[Mapa] enfeites mais leves: %d sem sombra, %d sem toque"):format(nS, nT))
	else
		warn("[Mapa] otimizar enfeites: " .. tostring(nS))
	end
	local okA, errA = pcall(animarMapa)
	if not okA then warn("[Mapa] animações do mapa: " .. tostring(errA)) end
	etapa(1, "Map ready!")
	Mapa.pronto = true
	Mapa.aoFicarPronto:Fire()
	print(("[Mapa] gerado em %.1fs"):format(os.clock() - t0))
end

-- DESEMPENHO: o mapa tem ~55 mil peças de enfeite (folhas, frutas, janelas, pintas...).
-- Peças pequenas não precisam fazer sombra (pesa no celular) e enfeites não precisam do
-- evento "encostou" (Touched). Peças com etiqueta (CollectionService) ou fora da lista ficam como estão,
-- porque podem ser moedas, lançadores, chão de desafio etc.
local ENFEITES = {}
for _, n in ipairs({
	"Casca", "Folha", "Folhas", "Tronco", "Raiz", "Tufo", "Fruta", "Janela", "Janelas", "Copa", "Espinho",
	"Pinta", "Listra", "Pingente", "Ameia", "Neve", "Coco", "Garra", "Anel", "Chapeu", "Ponta", "Braco",
	"Cilio", "Espiral", "Granulado", "Pixel", "Cristal", "Brilho", "Cadarco", "Flor", "Telhado", "Acucar",
	"Pupila", "Textura", "Pedrinha", "Musgo", "Cabelo", "Rebite", "Franja", "Toldo", "Estaca", "Boca",
	"Tampa", "Graveto", "Haste", "Bochecha", "Sobrancelha", "Dedao", "Mao", "Talo", "Orelha", "Dedo", "Dente",
	"Pedra", "PedraFlutuante", "Predio", "Faixa", "Luz",
}) do ENFEITES[n] = true end
local SOMBRA_MAX = 3 -- peças com todos os lados até 3 studs não fazem sombra
-- (enfeites da lista com até 2 studs também ficam sem colisão: ninguém sobe numa fruta)

function Mapa.otimizarEnfeites(raiz)
	local CS = game:GetService("CollectionService")
	local nSombra, nToque, i = 0, 0, 0
	for _, d in ipairs(raiz:GetDescendants()) do
		i += 1
		if i % 6000 == 0 then task.wait() end
		if d:IsA("BasePart") and d.Anchored and d.Name ~= "Bloco" and d.Name ~= "BlocoTopo" and #CS:GetTags(d) == 0 then
			local sz = d.Size
			if d.CastShadow and sz.X <= SOMBRA_MAX and sz.Y <= SOMBRA_MAX and sz.Z <= SOMBRA_MAX then
				d.CastShadow = false
				nSombra += 1
			end
			if ENFEITES[d.Name] then
				if d.CanTouch then
					d.CanTouch = false
					nToque += 1
				end
				-- enfeite bem pequeno (fruta, pinta, cílio...) não precisa de colisão
				if sz.X <= 2 and sz.Y <= 2 and sz.Z <= 2 then d.CanCollide = false end
			end
		end
	end
	return nSombra, nToque
end

-- Só para as prévias fora do Studio (tools/preview): gera algumas ilhas dentro de "pai"
function Mapa._previa(pai, ids)
	Blocos._reiniciar()
	pasta = Instance.new("Folder")
	pasta.Name = "Mapa"
	pasta.Parent = pai
	pastaChao = Instance.new("Folder")
	pastaChao.Name = "Chao"
	pastaChao.Parent = pasta
	for _, id in ipairs(ids) do
		local ilha = Ilhas.porId[id]
		if ilha.espacial then gerarEspaco(ilha) elseif ilha.flutuante then gerarCeu(ilha) else gerarIlha(ilha) end
		if id == "Prado" then extrasPrado() end
	end
	return Blocos.materializar(pastaChao), pasta
end

function Mapa.esperarPronto()
	if not Mapa.pronto then Mapa.aoFicarPronto.Event:Wait() end
end

-- ponto aleatório no chão de uma ilha (para monstros e baús)
function Mapa.pontoAleatorio(ilha, rMin, rMax)
	local rng = Random.new()
	for _ = 1, 12 do
		local x, z = pontoAnel(ilha, rng, rMin or 0.3, rMax or 0.85)
		local inicio = ilha.flutuante and (ilha.centro.Y + 60) or 300
		local y, mat = Mapa.chao(x, z, inicio)
		if y and mat ~= M.Water and y > (ilha.flutuante and ilha.centro.Y - 30 or 1.5) then
			return Vector3.new(x, y, z)
		end
	end
	return nil
end

return Mapa
