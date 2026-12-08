-- Estruturas.lua — construções grandes de cada ilha, parkours novos, segredos escondidos,
-- a Zona dos Ovos do Prado (comprar e chocar em lugares separados) e o Pé de Feijão até o Céu.
-- O Mapa.lua chama estas funções enquanto gera cada ilha (antes da decoração, para as
-- árvores não nascerem dentro das construções). Tudo é feito de blocos, no estilo do jogo.
--
-- Outros serviços leem:
--   Estruturas.pontos[nome]  = Vector3   (para onde a seta das missões aponta)
--   Estruturas.segredos[id]  = { id, ilha, nome, pos }
--   Estruturas.zonaOvos      = { compra = Vector3, chocadeira = Vector3 }

local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Ilhas = require(Shared.Ilhas)
local Caprichados = require(Shared.Caprichados)

local E = {}
E.pontos = {}
E.segredos = {}
E.listaSegredos = {}
E.zonaOvos = nil

local M = Enum.Material
local rgb = Color3.fromRGB
local V3 = Vector3.new
local PI = math.pi
local ctx -- ajudantes do Mapa (bloco, placa, vox...)

local OURO = rgb(255, 205, 60)
local BRANCO = rgb(250, 248, 245)
local MADEIRA = rgb(140, 95, 55)
local MADEIRA_ESC = rgb(95, 62, 36)
local PEDRA = rgb(150, 150, 160)
local PEDRA_ESC = rgb(90, 90, 100)

function E.configurar(c)
	ctx = c
end

---------------------------------------------------------------------
-- AJUDANTES
---------------------------------------------------------------------
local function B(pai, sx, sy, sz, cf, cor, mat, nome)
	return ctx.bloco(pai, V3(sx, sy, sz), cf, cor, mat or M.SmoothPlastic, nome)
end
-- bloco de chão (onde se anda): vai para a pasta do chão, assim o raio dos monstros e baús acha
local function piso(sx, sy, sz, cf, cor, mat, nome)
	return ctx.bloco(ctx.pastaChao(), V3(sx, sy, sz), cf, cor, mat or M.SmoothPlastic, nome or "PisoEstrutura")
end
local function modelo(pai, nome)
	local m = Instance.new("Model")
	m.Name = nome
	m.Parent = pai
	return m
end
local function bola(pai, d, cf, cor, mat, nome)
	local p = B(pai, d, d, d, cf, cor, mat, nome)
	p.Shape = Enum.PartType.Ball
	return p
end
local function semColisao(p)
	p.CanCollide = false
	return p
end

-- aplaina um círculo do chão (antes da decoração) e protege a área
local function aplainar(ilha, x, z, r, topo)
	if ilha.flutuante then return end
	local mat = Enum.Material[ilha.chao] or M.Grass
	ctx.vox:FillCylinder(CFrame.new(x, topo - 10, z), 20, r, mat)
	ctx.vox:FillCylinder(CFrame.new(x, topo + 60, z), 120, r, M.Air)
	ctx.reservar(x, z, r)
end

-- diferença entre dois ângulos (0..pi)
local function difAng(a, b)
	local d = (a - b) % (2 * PI)
	if d > PI then d = 2 * PI - d end
	return d
end

-- direções que já têm coisa (em graus): no Prado a Zona dos Ovos, o Pé de Feijão, o lançador e o foguete
local USADOS_EXTRA = { Prado = { 52, 72, 96, 306, 280, 215, 180 } }

-- escolhe direções livres da ilha (longe da arena, parkour, castelo, lago, montanha e porto)
local function angulosLivres(ilha, quantos)
	local a0 = ilha._anguloArena or 0
	local _, dir = Ilhas.porto(ilha)
	local aPorto = math.atan2(dir.Z, dir.X)
	local usados = { a0, a0 + PI / 2, a0 + PI / 4, a0 - PI / 2, a0 + PI, aPorto }
	for _, g in ipairs(USADOS_EXTRA[ilha.id] or {}) do table.insert(usados, math.rad(g)) end
	local escolhidos = {}
	for _ = 1, quantos do
		local melhor, melhorNota = 0, -1
		for g = 0, 355, 5 do
			local a = math.rad(g)
			local nota = 99
			for _, u in ipairs(usados) do nota = math.min(nota, difAng(a, u)) end
			if nota > melhorNota then melhor, melhorNota = a, nota end
		end
		table.insert(escolhidos, melhor)
		table.insert(usados, melhor)
	end
	return escolhidos
end

local function pontoNa(ilha, ang, frac, topo)
	local c = ilha.centro
	return V3(c.X + math.cos(ang) * ilha.raio * frac, topo, c.Z + math.sin(ang) * ilha.raio * frac)
end

-- olhando para o meio da ilha
local function viradoPraca(ilha, pos)
	return CFrame.lookAt(pos, V3(ilha.centro.X, pos.Y, ilha.centro.Z))
end

---------------------------------------------------------------------
-- SEGREDOS (relíquias escondidas; o serviço Missoes dá o prêmio)
---------------------------------------------------------------------
local FORMAS_RELIQUIA = { "Crown", "Star", "Crystal", "Idol", "Golden Egg", "Shell", "Key", "Cup" }

function E.reliquia(pai, pos, ilha, nome)
	local n = #E.listaSegredos + 1
	local id = ilha.id .. "_" .. n
	local forma = FORMAS_RELIQUIA[(n - 1) % #FORMAS_RELIQUIA + 1]
	local m = modelo(pai, "Segredo_" .. id)
	local cor = ilha.cor:Lerp(OURO, 0.6)
	local base = B(m, 2.2, 0.6, 2.2, CFrame.new(pos + V3(0, 0.3, 0)), PEDRA_ESC, M.Slate, "BaseReliquia")
	semColisao(base)
	local joia = B(m, 1.6, 1.6, 1.6, CFrame.new(pos + V3(0, 1.8, 0)) * CFrame.Angles(PI / 4, PI / 4, 0), cor, M.Neon, "Reliquia")
	semColisao(joia)
	CollectionService:AddTag(joia, "Girar")
	ctx.luz(joia, cor, 10, 1.4)
	ctx.particulas(joia, { Rate = 6, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(1, 2), Size = NumberSequence.new(0.4, 0),
		LightEmission = 1, Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(cor) })
	-- área de toque (invisível) um pouco maior que a joia
	local toque = B(m, 5, 5, 5, CFrame.new(pos + V3(0, 2, 0)), cor, M.SmoothPlastic, "ToqueSegredo")
	toque.Transparency = 1
	toque.CanCollide = false
	toque.CanQuery = false
	toque:SetAttribute("Id", id)
	toque:SetAttribute("Ilha", ilha.id)
	toque:SetAttribute("Nome", nome or ("Hidden " .. forma))
	CollectionService:AddTag(toque, "Segredo")
	local info = { id = id, ilha = ilha.id, nome = nome or forma, pos = pos, modelo = m }
	E.segredos[id] = info
	table.insert(E.listaSegredos, info)
	return m
end

-- relíquia enterrada: um X no chão; quebre os blocos com o Pincel (tecla G) para achar
local function enterrado(pai, ilha, x, z)
	local B8 = 8
	local cx = math.floor(x / B8) * B8 + B8 / 2
	local cz = math.floor(z / B8) * B8 + B8 / 2
	local y = ctx.chao(cx, cz)
	if not y or y < 4 then return end
	local m = modelo(pai, "TesouroEnterrado")
	-- X de madeira em cima do bloco
	for _, ang in ipairs({ PI / 4, -PI / 4 }) do
		semColisao(B(m, 7, 0.3, 1.2, CFrame.new(cx, y + 0.2, cz) * CFrame.Angles(0, ang, 0), rgb(200, 40, 40), M.WoodPlanks, "MarcaX"))
	end
	-- plaquinha com dica
	local placa = B(m, 3, 2, 0.3, CFrame.new(cx + 5, y + 2.2, cz), MADEIRA, M.WoodPlanks, "PlacaTesouro")
	B(m, 0.3, 2.2, 0.3, CFrame.new(cx + 5, y + 1.1, cz), MADEIRA_ESC, M.Wood)
	ctx.placa(placa, "❌ Dig here! (Brush + G)", rgb(255, 230, 160), UDim2.fromOffset(200, 34), V3(0, 2, 0), 40)
	-- relíquia 2 blocos para baixo (fica dentro do chão até cavar)
	E.reliquia(pai, V3(cx, y - 8, cz), ilha, "Buried treasure")
end

-- salinha com uma parede falsa (atravessa!) e a relíquia dentro
local function salaSecreta(pai, ilha, cf, corParede, matParede)
	local m = modelo(pai, "SalaSecreta")
	local L, A = 12, 9
	piso(L, 1, L, cf * CFrame.new(0, 0.5, 0), PEDRA_ESC, M.Slate, "PisoSala")
	for i, w in ipairs({ { 0, -L / 2 }, { 0, L / 2 }, { -L / 2, 0 }, { L / 2, 0 } }) do
		local largo = (i <= 2) and L or 1
		local fundo = (i <= 2) and 1 or L
		local parede = B(m, largo, A, fundo, cf * CFrame.new(w[1], A / 2 + 1, w[2]), corParede, matParede or M.Brick, "Parede")
		if i == 2 then
			-- esta é a parede falsa: parece igual, mas dá para atravessar
			parede.Name = "ParedeFalsa"
			parede.CanCollide = false
			parede.Color = corParede:Lerp(Color3.new(0, 0, 0), 0.08)
		end
	end
	B(m, L + 2, 1.2, L + 2, cf * CFrame.new(0, A + 1.6, 0), corParede:Lerp(Color3.new(0, 0, 0), 0.25), matParede or M.Brick, "Teto")
	-- rachadura de dica
	semColisao(B(m, 0.2, 3, 0.15, cf * CFrame.new(1.5, 4, L / 2 + 0.55) * CFrame.Angles(0, 0, 0.4), rgb(30, 25, 25), M.SmoothPlastic, "Rachadura"))
	semColisao(B(m, 0.2, 2, 0.15, cf * CFrame.new(2.3, 2.4, L / 2 + 0.55) * CFrame.Angles(0, 0, -0.5), rgb(30, 25, 25), M.SmoothPlastic, "Rachadura"))
	E.reliquia(m, (cf * CFrame.new(0, 1, 0)).Position, ilha, "Secret room")
	return m
end

---------------------------------------------------------------------
-- MIRANTE: torre alta com escada por fora, deque com grade, telhado e bandeira.
-- No topo do telhado (pulando pelos degraus do telhado) tem uma relíquia.
---------------------------------------------------------------------
local ESTILO_MIRANTE = {
	Prado = { PEDRA, rgb(220, 80, 60), M.Cobblestone },
	Praia = { rgb(240, 225, 190), rgb(60, 180, 230), M.Sandstone },
	Floresta = { MADEIRA, rgb(70, 140, 60), M.WoodPlanks },
	Pantano = { rgb(90, 85, 60), rgb(140, 90, 200), M.Wood },
	Deserto = { rgb(220, 180, 120), rgb(200, 80, 50), M.Sandstone },
	Vulcao = { rgb(55, 45, 45), rgb(255, 120, 30), M.Basalt },
	Gelo = { rgb(210, 235, 250), rgb(90, 170, 240), M.Ice },
	Cidade = { rgb(80, 85, 100), rgb(0, 230, 200), M.Metal },
	Abismo = { rgb(50, 35, 70), rgb(180, 80, 255), M.Slate },
	Pirata = { rgb(120, 85, 55), rgb(200, 40, 40), M.WoodPlanks },
	Doce = { rgb(250, 230, 210), rgb(255, 120, 180), M.Salt },
}

function E.mirante(pai, ilha, base)
	local est = ESTILO_MIRANTE[ilha.id] or { PEDRA, ilha.cor, M.Cobblestone }
	local corT, corTelhado, mat = est[1], est[2], est[3]
	local m = modelo(pai, "Mirante")
	local H = 54
	local NUCLEO = 12
	-- base e núcleo
	piso(22, 2, 22, CFrame.new(base + V3(0, 1, 0)), PEDRA_ESC, M.Slate, "BaseMirante")
	B(m, NUCLEO, H, NUCLEO, CFrame.new(base + V3(0, H / 2 + 2, 0)), corT, mat, "Torre")
	-- faixas e janelinhas
	for y = 12, H - 4, 12 do
		B(m, NUCLEO + 1, 1.2, NUCLEO + 1, CFrame.new(base + V3(0, y, 0)), corTelhado, M.SmoothPlastic, "Faixa")
		for i = 0, 3 do
			local a = i * PI / 2
			local j = B(m, 2.5, 3.5, 0.4, CFrame.new(base + V3(0, y + 4, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, NUCLEO / 2 + 0.1), rgb(255, 230, 140), M.Neon, "Janela")
			semColisao(j)
		end
	end
	-- escada em volta do núcleo (sobe 2 por degrau, 20 degraus por volta)
	local R = NUCLEO / 2 + 3
	local lado = R * 2
	local per = lado * 4
	local passo = per / 20
	local n = math.floor(H / 2)
	for i = 0, n - 1 do
		local s = (i * passo) % per
		local lado4 = math.floor(s / lado)
		local t = s - lado4 * lado - R
		local ox, oz
		if lado4 == 0 then ox, oz = t, -R
		elseif lado4 == 1 then ox, oz = R, t
		elseif lado4 == 2 then ox, oz = -t, R
		else ox, oz = -R, -t end
		local d = piso(passo + 0.6, 1, 5, CFrame.new(base + V3(ox, 2.5 + i * 2, oz)) * CFrame.Angles(0, -lado4 * PI / 2, 0), (i % 2 == 0) and corTelhado or corT, M.WoodPlanks, "DegrauMirante")
		d.Name = "DegrauMirante"
	end
	-- deque do topo com grade
	local yTopo = base.Y + H + 2
	local centroTopo = V3(base.X, yTopo, base.Z)
	piso(24, 1.2, 24, CFrame.new(centroTopo + V3(0, 0.6, 0)), MADEIRA, M.WoodPlanks, "DequeMirante")
	for i = 0, 3 do
		local a = i * PI / 2
		local cfL = CFrame.new(centroTopo) * CFrame.Angles(0, a, 0)
		-- grade com um vão (onde a escada chega)
		if i ~= 0 then
			B(m, 24, 3, 0.6, cfL * CFrame.new(0, 2.7, 11.7), MADEIRA_ESC, M.Wood, "Grade")
		else
			B(m, 9, 3, 0.6, cfL * CFrame.new(-7.5, 2.7, 11.7), MADEIRA_ESC, M.Wood, "Grade")
			B(m, 9, 3, 0.6, cfL * CFrame.new(7.5, 2.7, 11.7), MADEIRA_ESC, M.Wood, "Grade")
		end
		B(m, 1.6, 10, 1.6, cfL * CFrame.new(11, 6, 11), corT, mat, "Pilar")
	end
	-- telhado em degraus (dá para subir pulando)
	for k = 0, 4 do
		local s = 26 - k * 5
		piso(s, 2, s, CFrame.new(centroTopo + V3(0, 11.5 + k * 2.4, 0)), corTelhado:Lerp(Color3.new(0, 0, 0), k * 0.05), M.SmoothPlastic, "TelhadoMirante")
	end
	local topoTelhado = centroTopo + V3(0, 11.5 + 4 * 2.4 + 1, 0)
	-- bandeira
	B(m, 0.5, 12, 0.5, CFrame.new(topoTelhado + V3(1.5, 6, 1.5)), MADEIRA_ESC, M.Wood)
	local band = B(m, 5, 3, 0.3, CFrame.new(topoTelhado + V3(4, 10.5, 1.5)), ilha.cor, M.Fabric, "Bandeira")
	semColisao(band)
	-- placa e luz
	local placa = B(m, 8, 3, 0.5, CFrame.new(base + V3(0, 5, -(R + 5))), MADEIRA, M.WoodPlanks, "PlacaMirante")
	B(m, 0.6, 5, 0.6, CFrame.new(base + V3(0, 2.5, -(R + 5))), MADEIRA_ESC, M.Wood)
	ctx.placa(placa, "🔭 Lookout — climb up to see the whole island!", rgb(255, 240, 180), UDim2.fromOffset(300, 44), V3(0, 3, 0), 140)
	ctx.luz(band, rgb(255, 230, 160), 24, 1.5)
	E.reliquia(m, topoTelhado + V3(-1.5, 0, -1.5), ilha, "Lookout top")
	E.pontos["mirante_" .. ilha.id] = centroTopo
	return m
end

---------------------------------------------------------------------
-- MARCOS: uma construção grande e diferente em cada ilha
---------------------------------------------------------------------
local MARCOS = {}

-- Prado: moinho de vento gigante
function MARCOS.Prado(pai, ilha, cf)
	local m = modelo(pai, "MoinhoGigante")
	piso(26, 2, 26, cf * CFrame.new(0, 1, 0), PEDRA, M.Cobblestone, "BaseMoinho")
	for k = 0, 5 do
		local s = 18 - k * 1.6
		B(m, s, 7, s, cf * CFrame.new(0, 5.5 + k * 7, 0), (k % 2 == 0) and BRANCO or rgb(240, 230, 210), M.Plaster, "Torre")
	end
	-- telhado
	for k = 0, 3 do
		B(m, 12 - k * 3, 2.5, 12 - k * 3, cf * CFrame.new(0, 47 + k * 2.5, 0), rgb(200, 70, 50), M.SmoothPlastic, "Telhado")
	end
	-- porta e janelas
	B(m, 5, 8, 0.6, cf * CFrame.new(0, 6, -9.2), MADEIRA_ESC, M.WoodPlanks, "Porta")
	for _, y in ipairs({ 20, 32 }) do
		semColisao(B(m, 3, 3, 0.5, cf * CFrame.new(0, y, -(8.6 - y * 0.05)), rgb(120, 200, 255), M.Glass, "Janela"))
	end
	-- pás (paradas num ângulo bonito)
	local eixo = cf * CFrame.new(0, 40, -9)
	B(m, 2.5, 2.5, 4, eixo, MADEIRA_ESC, M.Wood, "Eixo")
	for i = 0, 3 do
		local giro = eixo * CFrame.Angles(0, 0, i * PI / 2 + 0.35) * CFrame.new(0, 13, -1.5)
		B(m, 1, 26, 0.6, giro, MADEIRA, M.Wood, "Pa")
		B(m, 5, 20, 0.3, giro * CFrame.new(3, 2, 0), BRANCO, M.Fabric, "Vela")
	end
	-- sacos de farinha e cerca
	for i = 1, 4 do
		B(m, 2.4, 2.4, 2.4, cf * CFrame.new(10 - i * 1.2, 3.2, -11 + i * 0.7), rgb(235, 225, 200), M.Fabric, "Saco")
	end
	return m, cf * CFrame.new(0, 0, 24)
end

-- Praia: roda-gigante colorida
function MARCOS.Praia(pai, ilha, cf)
	local m = modelo(pai, "RodaGigante")
	piso(34, 2, 18, cf * CFrame.new(0, 1, 0), rgb(240, 225, 190), M.WoodPlanks, "BaseRoda")
	local centro = cf * CFrame.new(0, 30, 0)
	for _, x in ipairs({ -5, 5 }) do
		for _, s in ipairs({ -1, 1 }) do
			B(m, 1.6, 34, 1.6, cf * CFrame.new(x, 16, 0) * CFrame.Angles(0, 0, s * 0.45) * CFrame.new(0, 0, 0), BRANCO, M.Metal, "Suporte")
		end
	end
	local cores = { rgb(255, 80, 80), rgb(255, 180, 40), rgb(255, 240, 70), rgb(80, 210, 100), rgb(60, 170, 255), rgb(190, 100, 255) }
	local N = 12
	for i = 0, N - 1 do
		local a = i / N * 2 * PI
		-- raio
		B(m, 0.6, 24, 0.6, centro * CFrame.Angles(a, 0, 0) * CFrame.new(0, 12, 0), BRANCO, M.Metal, "Raio")
		-- aro
		B(m, 0.8, 0.8, 13, centro * CFrame.Angles(a + PI / N, 0, 0) * CFrame.new(0, 23.6, 0), cores[i % #cores + 1], M.Neon, "Aro")
		-- cabine
		local pos = (centro * CFrame.Angles(a, 0, 0) * CFrame.new(0, 24, 0)).Position
		local cab = CFrame.new(pos) * (cf - cf.Position) * CFrame.new(0, -3, 0)
		B(m, 4, 3.2, 4, cab, cores[i % #cores + 1], M.SmoothPlastic, "Cabine")
		B(m, 4.6, 0.6, 4.6, cab * CFrame.new(0, 2.2, 0), BRANCO, M.SmoothPlastic, "TetoCabine")
	end
	local eixo = B(m, 12, 3, 3, centro, OURO, M.Metal, "Eixo")
	ctx.luz(eixo, rgb(255, 220, 150), 40, 2)
	-- quiosque de picolé
	B(m, 6, 4, 4, cf * CFrame.new(13, 4, 4), rgb(60, 180, 230), M.SmoothPlastic, "Quiosque")
	for i = -1, 1 do
		B(m, 2.2, 0.4, 5, cf * CFrame.new(13 + i * 2, 8, 4) * CFrame.Angles(0.2, 0, 0), (i == 0) and BRANCO or rgb(255, 90, 120), M.Fabric, "Toldo")
	end
	return m, cf * CFrame.new(0, 0, 22)
end

-- Floresta: casa na árvore gigante com plataformas e pontes
function MARCOS.Floresta(pai, ilha, cf)
	local m = modelo(pai, "CasaNaArvore")
	local tronco = rgb(110, 75, 45)
	B(m, 12, 50, 12, cf * CFrame.new(0, 25, 0), tronco, M.Wood, "TroncoGigante")
	for i = 0, 3 do
		B(m, 4, 6, 6, cf * CFrame.Angles(0, i * PI / 2, 0) * CFrame.new(0, 3, 8), tronco, M.Wood, "Raiz")
	end
	-- plataformas em volta, subindo (escada de tábuas)
	for i = 0, 15 do
		local a = i * 0.7
		local y = 4 + i * 3
		piso(5, 0.8, 5, cf * CFrame.new(math.cos(a) * 9, y, math.sin(a) * 9) * CFrame.Angles(0, -a, 0), MADEIRA, M.WoodPlanks, "TabuaArvore")
	end
	-- casa lá em cima
	local cfCasa = cf * CFrame.new(0, 52, 0)
	piso(26, 1.2, 26, cfCasa, MADEIRA, M.WoodPlanks, "PisoCasaArvore")
	for i = 0, 3 do
		local a = i * PI / 2
		local cfp = cfCasa * CFrame.Angles(0, a, 0)
		if i == 0 then
			B(m, 6, 8, 1, cfp * CFrame.new(-7, 4.6, 8), MADEIRA_ESC, M.WoodPlanks, "Parede")
			B(m, 6, 8, 1, cfp * CFrame.new(7, 4.6, 8), MADEIRA_ESC, M.WoodPlanks, "Parede")
		else
			B(m, 20, 8, 1, cfp * CFrame.new(0, 4.6, 8), MADEIRA_ESC, M.WoodPlanks, "Parede")
		end
	end
	for k = 0, 3 do
		B(m, 22 - k * 5, 2.5, 22 - k * 5, cfCasa * CFrame.new(0, 9.6 + k * 2.5, 0), rgb(70, 140, 60), M.Grass, "TelhadoFolha")
	end
	-- copa por cima
	for i = 1, 7 do
		local a = i / 7 * 2 * PI
		B(m, 14, 9, 14, cfCasa * CFrame.new(math.cos(a) * 14, 14, math.sin(a) * 14), rgb(60, 150, 60), M.LeafyGrass, "Copa")
	end
	-- lanternas
	for i = 0, 3 do
		local a = i * PI / 2 + PI / 4
		local l = B(m, 1.2, 1.6, 1.2, cfCasa * CFrame.new(math.cos(a) * 12, -2, math.sin(a) * 12), rgb(255, 210, 120), M.Neon, "Lanterna")
		ctx.luz(l, l.Color, 14, 1.2)
	end
	return m, cf * CFrame.new(0, 0, 22)
end

-- Pântano: cabana da bruxa em palafitas com caldeirão
function MARCOS.Pantano(pai, ilha, cf)
	local m = modelo(pai, "CabanaBruxa")
	for _, x in ipairs({ -8, 8 }) do
		for _, z in ipairs({ -8, 8 }) do
			B(m, 1.6, 12, 1.6, cf * CFrame.new(x, 6, z) * CFrame.Angles(0, 0, x * 0.005), MADEIRA_ESC, M.Wood, "Palafita")
		end
	end
	local cfC = cf * CFrame.new(0, 12, 0)
	piso(20, 1, 20, cfC, rgb(90, 75, 50), M.WoodPlanks, "PisoCabana")
	-- escada até a porta
	for i = 1, 6 do
		piso(5, 0.8, 2.4, cf * CFrame.new(0, 12 - i * 2, -10 - i * 2.2), MADEIRA, M.WoodPlanks, "DegrauCabana")
	end
	B(m, 16, 10, 16, cfC * CFrame.new(0, 5.5, 0) * CFrame.Angles(0, 0.08, 0.04), rgb(80, 95, 60), M.Wood, "Cabana")
	-- telhado torto em ponta
	for k = 0, 4 do
		B(m, 19 - k * 4, 3, 19 - k * 4, cfC * CFrame.new(k * 0.6, 12 + k * 3, 0) * CFrame.Angles(0, 0.2 * k, 0.05 * k), rgb(110, 60, 160), M.SmoothPlastic, "Telhado")
	end
	B(m, 4, 7, 0.6, cfC * CFrame.new(0, 4, -8.2), rgb(50, 35, 25), M.WoodPlanks, "Porta")
	for _, x in ipairs({ -5, 5 }) do
		local j = semColisao(B(m, 3, 3, 0.4, cfC * CFrame.new(x, 6, -8.3), rgb(150, 255, 120), M.Neon, "Janela"))
		ctx.luz(j, j.Color, 12, 1)
	end
	-- caldeirão borbulhando no chão
	local cfCal = cf * CFrame.new(14, 0, -6)
	B(m, 6, 4, 6, cfCal * CFrame.new(0, 2.5, 0), rgb(40, 40, 45), M.Metal, "Caldeirao")
	local poc = B(m, 5, 0.5, 5, cfCal * CFrame.new(0, 4.6, 0), rgb(120, 255, 90), M.Neon, "Pocao")
	ctx.particulas(poc, { Rate = 10, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(2, 4), Size = NumberSequence.new(1, 0),
		Color = ColorSequence.new(rgb(150, 255, 120)), LightEmission = 0.8, SpreadAngle = Vector2.new(20, 20) })
	ctx.luz(poc, poc.Color, 18, 2)
	return m, cf * CFrame.new(0, 0, 22)
end

-- Deserto: esfinge-gato de blocos
function MARCOS.Deserto(pai, ilha, cf)
	local m = modelo(pai, "EsfingeGato")
	local areia = rgb(225, 185, 120)
	local esc = rgb(190, 145, 85)
	piso(40, 2, 30, cf * CFrame.new(0, 1, 0), esc, M.Sandstone, "BaseEsfinge")
	-- corpo deitado
	B(m, 16, 12, 26, cf * CFrame.new(0, 8, 4), areia, M.Sandstone, "Corpo")
	-- patas da frente
	for _, x in ipairs({ -5, 5 }) do
		B(m, 5, 4, 14, cf * CFrame.new(x, 4, -14), areia, M.Sandstone, "Pata")
	end
	-- cabeça com orelhas e coroa
	local cab = cf * CFrame.new(0, 20, -6)
	B(m, 12, 11, 11, cab, areia, M.Sandstone, "Cabeca")
	for _, x in ipairs({ -4, 4 }) do
		B(m, 3, 5, 3, cab * CFrame.new(x, 7, 0) * CFrame.Angles(0, PI / 4, 0), areia, M.Sandstone, "Orelha")
		semColisao(B(m, 2.2, 1.6, 0.4, cab * CFrame.new(x * 0.6, 1, -5.6), rgb(60, 200, 220), M.Neon, "Olho"))
	end
	B(m, 2, 1.4, 1, cab * CFrame.new(0, -1.5, -5.8), rgb(230, 120, 130), M.SmoothPlastic, "Nariz")
	for _, x in ipairs({ -1, 1 }) do
		for k = -1, 1 do
			semColisao(B(m, 5, 0.3, 0.3, cab * CFrame.new(x * 6, -2 + k * 0.8, -5.6) * CFrame.Angles(0, 0, x * k * 0.2), rgb(80, 60, 40), M.SmoothPlastic, "Bigode"))
		end
	end
	-- faixas de faraó
	for k = 0, 3 do
		B(m, 12.6, 1, 11.6, cab * CFrame.new(0, 2 - k * 2.4, 0.4), (k % 2 == 0) and rgb(40, 90, 200) or OURO, M.SmoothPlastic, "Faixa")
	end
	-- rabo
	for k = 0, 5 do
		B(m, 2.4, 2.4, 4, cf * CFrame.new(6 + k * 0.4, 3 + k * 1.6, 18 + k * 2), areia, M.Sandstone, "Rabo")
	end
	-- obeliscos
	for _, x in ipairs({ -17, 17 }) do
		B(m, 4, 22, 4, cf * CFrame.new(x, 13, -16), esc, M.Sandstone, "Obelisco")
		B(m, 2.4, 2.4, 2.4, cf * CFrame.new(x, 25, -16) * CFrame.Angles(0, PI / 4, 0), OURO, M.Neon, "PontaObelisco")
	end
	return m, cf * CFrame.new(0, 0, 26)
end

-- Vulcão: forja gigante com bigorna e cascata de lava
function MARCOS.Vulcao(pai, ilha, cf)
	local m = modelo(pai, "ForjaGigante")
	local basalto = rgb(55, 45, 45)
	piso(34, 2, 26, cf * CFrame.new(0, 1, 0), rgb(40, 35, 35), M.Basalt, "BaseForja")
	-- fornalha
	B(m, 16, 16, 12, cf * CFrame.new(-6, 10, 4), basalto, M.Basalt, "Fornalha")
	local boca = semColisao(B(m, 8, 6, 0.6, cf * CFrame.new(-6, 6, -2.2), rgb(255, 120, 30), M.Neon, "BocaFogo"))
	ctx.luz(boca, rgb(255, 140, 40), 30, 3)
	ctx.particulas(boca, { Rate = 15, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(3, 6), Size = NumberSequence.new(1.2, 0),
		Color = ColorSequence.new(rgb(255, 220, 80), rgb(255, 60, 20)), LightEmission = 1, SpreadAngle = Vector2.new(25, 25) })
	-- chaminé com fumaça
	B(m, 5, 20, 5, cf * CFrame.new(-10, 26, 7), basalto, M.Basalt, "Chamine")
	local topoCham = B(m, 6, 1, 6, cf * CFrame.new(-10, 36.5, 7), rgb(255, 100, 30), M.Neon, "BocaChamine")
	ctx.particulas(topoCham, { Rate = 6, Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(4, 7), Size = NumberSequence.new(3, 7),
		Color = ColorSequence.new(rgb(80, 80, 80)), Transparency = NumberSequence.new(0.3, 1), EmissionDirection = Enum.NormalId.Top })
	-- bigorna gigante
	local cfB = cf * CFrame.new(10, 0, -4)
	B(m, 6, 4, 4, cfB * CFrame.new(0, 4, 0), rgb(70, 70, 80), M.Metal, "BigornaPe")
	B(m, 12, 3, 5, cfB * CFrame.new(0, 7.5, 0), rgb(90, 90, 100), M.Metal, "Bigorna")
	B(m, 4, 2, 3, cfB * CFrame.new(-7, 7.8, 0), rgb(90, 90, 100), M.Metal, "BicoBigorna")
	-- martelo encostado
	B(m, 1, 12, 1, cfB * CFrame.new(5, 6, 4) * CFrame.Angles(0, 0, 0.3), MADEIRA_ESC, M.Wood, "CaboMartelo")
	B(m, 5, 3, 3, cfB * CFrame.new(6.8, 11.5, 4) * CFrame.Angles(0, 0, 0.3), rgb(60, 60, 70), M.Metal, "Martelo")
	-- cascata de lava
	local cas = semColisao(B(m, 4, 14, 1, cf * CFrame.new(4, 9, 8.8), rgb(255, 110, 20), M.Neon, "CascataLava"))
	ctx.luz(cas, rgb(255, 120, 30), 24, 2)
	semColisao(B(m, 10, 0.6, 6, cf * CFrame.new(4, 2.4, 12), rgb(255, 90, 10), M.Neon, "PocaLava"))
	return m, cf * CFrame.new(0, 0, 24)
end

-- Geleira: palácio de gelo com torres pontudas
function MARCOS.Gelo(pai, ilha, cf)
	local m = modelo(pai, "PalacioGelo")
	local gelo = rgb(200, 235, 255)
	local azul = rgb(110, 190, 245)
	piso(36, 2, 30, cf * CFrame.new(0, 1, 0), rgb(220, 240, 255), M.Glacier, "BasePalacio")
	B(m, 24, 14, 18, cf * CFrame.new(0, 9, 2), gelo, M.Ice, "Salao")
	semColisao(B(m, 6, 9, 0.6, cf * CFrame.new(0, 6.5, -7.2), azul, M.Glass, "Porta"))
	for _, p in ipairs({ { -13, -8, 30 }, { 13, -8, 30 }, { -13, 12, 24 }, { 13, 12, 24 }, { 0, 4, 38 } }) do
		local h = p[3]
		B(m, 6, h, 6, cf * CFrame.new(p[1], h / 2 + 2, p[2]), gelo, M.Ice, "TorreGelo")
		for k = 0, 3 do
			B(m, 5 - k * 1.2, 3, 5 - k * 1.2, cf * CFrame.new(p[1], h + 3.5 + k * 3, p[2]), azul, M.Glass, "PontaGelo")
		end
		local cristal = B(m, 1.6, 1.6, 1.6, cf * CFrame.new(p[1], h + 16, p[2]) * CFrame.Angles(PI / 4, 0, PI / 4), rgb(180, 240, 255), M.Neon, "CristalTopo")
		ctx.luz(cristal, cristal.Color, 18, 1.5)
	end
	-- escadaria de gelo na frente
	for i = 1, 4 do
		piso(14, 1, 3, cf * CFrame.new(0, 2 + i * 0.0 + (5 - i) * 0.8, -8 - i * 3), rgb(220, 245, 255), M.Glacier, "DegrauGelo")
	end
	return m, cf * CFrame.new(0, 0, 24)
end

-- Cidade: torre de TV com antena e letreiro neon
function MARCOS.Cidade(pai, ilha, cf)
	local m = modelo(pai, "TorreTV")
	local cinza = rgb(80, 85, 100)
	piso(24, 2, 24, cf * CFrame.new(0, 1, 0), rgb(60, 60, 70), M.Concrete, "BaseTorre")
	for k = 0, 5 do
		local s = 16 - k * 1.8
		B(m, s, 12, s, cf * CFrame.new(0, 8 + k * 12, 0), cinza, M.Metal, "Andar")
		B(m, s + 0.4, 0.8, s + 0.4, cf * CFrame.new(0, 14 + k * 12, 0), rgb(0, 230, 200), M.Neon, "FaixaNeon")
	end
	-- disco de observação
	B(m, 18, 3, 18, cf * CFrame.new(0, 78, 0), rgb(200, 205, 215), M.Metal, "Disco")
	semColisao(B(m, 18.4, 1, 18.4, cf * CFrame.new(0, 78, 0), rgb(255, 60, 160), M.Neon, "DiscoLuz"))
	B(m, 1.2, 30, 1.2, cf * CFrame.new(0, 95, 0), rgb(220, 220, 230), M.Metal, "Antena")
	local pisca = B(m, 2, 2, 2, cf * CFrame.new(0, 111, 0), rgb(255, 40, 40), M.Neon, "Pisca")
	ctx.luz(pisca, pisca.Color, 40, 3)
	-- letreiro
	local letreiro = B(m, 20, 5, 0.6, cf * CFrame.new(0, 24, -8.5), rgb(30, 20, 50), M.SmoothPlastic, "Letreiro")
	ctx.placa(letreiro, "📺 HONK TV", rgb(0, 255, 210), UDim2.fromOffset(280, 60), V3(0, 0, -0.5), 250)
	return m, cf * CFrame.new(0, 0, 22)
end

-- Abismo: torre do bug (torta, com cubos flutuando)
function MARCOS.Abismo(pai, ilha, cf)
	local m = modelo(pai, "TorreDoBug")
	local roxo = rgb(70, 40, 100)
	piso(26, 2, 26, cf * CFrame.new(0, 1, 0), rgb(40, 30, 55), M.Slate, "BaseBug")
	for k = 0, 8 do
		local torto = CFrame.Angles(0, k * 0.25, (k % 2 == 0 and 1 or -1) * 0.04 * k)
		B(m, 12 - k * 0.6, 6, 12 - k * 0.6, cf * CFrame.new(k * 0.7, 5 + k * 6, 0) * torto, (k % 3 == 0) and rgb(180, 80, 255) or roxo, (k % 3 == 0) and M.Neon or M.Slate, "Andar")
	end
	local rng = Random.new(66)
	for _ = 1, 18 do
		local p = cf * CFrame.new(rng:NextNumber(-20, 20), rng:NextNumber(10, 60), rng:NextNumber(-20, 20)) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
		local s = rng:NextNumber(1.5, 4)
		local c = semColisao(B(m, s, s, s, p, (rng:NextNumber() < 0.5) and rgb(0, 255, 120) or rgb(255, 60, 200), M.Neon, "Glitch"))
		CollectionService:AddTag(c, "Flutuar")
	end
	local erro = B(m, 14, 4, 0.6, cf * CFrame.new(0, 14, -7), rgb(20, 0, 30), M.SmoothPlastic, "PlacaErro")
	ctx.placa(erro, "⚠️ ERROR 404: TOWER NOT FOUND", rgb(0, 255, 120), UDim2.fromOffset(320, 50), V3(0, 0, -0.5), 180)
	return m, cf * CFrame.new(0, 0, 22)
end

-- Baía Banguela: forte pirata com canhões
function MARCOS.Pirata(pai, ilha, cf)
	local m = modelo(pai, "FortePirata")
	local pedra = rgb(130, 115, 95)
	piso(34, 2, 34, cf * CFrame.new(0, 1, 0), rgb(110, 95, 75), M.Cobblestone, "PatioForte")
	for i = 0, 3 do
		local a = i * PI / 2
		local cfl = cf * CFrame.Angles(0, a, 0)
		if i == 0 then
			B(m, 12, 9, 3, cfl * CFrame.new(-11, 6.5, -15.5), pedra, M.Cobblestone, "Muralha")
			B(m, 12, 9, 3, cfl * CFrame.new(11, 6.5, -15.5), pedra, M.Cobblestone, "Muralha")
			B(m, 10, 3, 3, cfl * CFrame.new(0, 9.5, -15.5), pedra, M.Cobblestone, "ArcoPortao")
		else
			B(m, 34, 9, 3, cfl * CFrame.new(0, 6.5, -15.5), pedra, M.Cobblestone, "Muralha")
		end
		-- ameias
		for k = -3, 3 do
			B(m, 2.5, 2, 3, cfl * CFrame.new(k * 5, 12, -15.5), pedra, M.Cobblestone, "Ameia")
		end
		-- torre no canto
		B(m, 8, 18, 8, cfl * CFrame.new(16, 10, -16), pedra, M.Cobblestone, "TorreCanto")
		-- canhão
		local can = cfl * CFrame.new(16, 19.5, -16) * CFrame.Angles(0, PI / 4, 0)
		B(m, 3, 1.4, 3, can, MADEIRA_ESC, M.Wood, "Carreta")
		local tubo = B(m, 1.8, 1.8, 6, can * CFrame.new(0, 1.4, -2) * CFrame.Angles(0.15, 0, 0), rgb(40, 40, 45), M.Metal, "Canhao")
		tubo.Shape = Enum.PartType.Block
	end
	-- mastro com bandeira caveira
	B(m, 1, 30, 1, cf * CFrame.new(0, 17, 6), MADEIRA_ESC, M.Wood, "Mastro")
	local band = semColisao(B(m, 8, 5, 0.3, cf * CFrame.new(4.5, 29, 6), rgb(20, 20, 25), M.Fabric, "BandeiraPirata"))
	ctx.placa(band, "☠️", Color3.new(1, 1, 1), UDim2.fromOffset(60, 60), V3(0, 0, 0), 150)
	-- baús e barris no pátio
	for i = 1, 5 do
		B(m, 2.6, 3.2, 2.6, cf * CFrame.new(-10 + i * 2.8, 3.6, 10), rgb(130, 80, 40), M.Wood, "Barril")
	end
	return m, cf * CFrame.new(0, 0, 28)
end

-- Vale Brigadeiro: fábrica de doces com chaminés listradas
function MARCOS.Doce(pai, ilha, cf)
	local m = modelo(pai, "FabricaDoces")
	local rosa = rgb(255, 150, 190)
	local creme = rgb(255, 240, 220)
	piso(36, 2, 26, cf * CFrame.new(0, 1, 0), rgb(150, 95, 60), M.Salt, "BaseFabrica")
	B(m, 30, 14, 18, cf * CFrame.new(0, 9, 2), creme, M.SmoothPlastic, "Predio")
	-- telhado de glacê pingando
	B(m, 32, 2, 20, cf * CFrame.new(0, 17, 2), rosa, M.SmoothPlastic, "Glace")
	for i = -7, 7 do
		B(m, 1.6, 1.5 + (i % 3), 1.6, cf * CFrame.new(i * 2, 15.5 - (i % 3) * 0.5, -8), rosa, M.SmoothPlastic, "Pingo")
	end
	-- chaminés listradas soltando fumaça colorida
	for k, x in ipairs({ -10, 0, 10 }) do
		for s = 0, 5 do
			B(m, 4, 2.5, 4, cf * CFrame.new(x, 19.5 + s * 2.5, 6), (s % 2 == 0) and rgb(255, 80, 120) or BRANCO, M.SmoothPlastic, "Chamine")
		end
		local boca = B(m, 4.4, 0.6, 4.4, cf * CFrame.new(x, 34, 6), rgb(255, 220, 90), M.Neon, "BocaChamine")
		local cores = { rgb(255, 150, 200), rgb(150, 230, 255), rgb(200, 255, 150) }
		ctx.particulas(boca, { Rate = 5, Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(3, 6), Size = NumberSequence.new(2, 5),
			Color = ColorSequence.new(cores[k]), Transparency = NumberSequence.new(0.2, 1), EmissionDirection = Enum.NormalId.Top })
	end
	-- pirulito gigante de letreiro
	B(m, 1.2, 20, 1.2, cf * CFrame.new(17, 12, -6), BRANCO, M.SmoothPlastic, "Palito")
	local pir = B(m, 9, 9, 1.6, cf * CFrame.new(17, 24, -6), rgb(255, 90, 150), M.SmoothPlastic, "Pirulito")
	ctx.placa(pir, "🍭 FACTORY", Color3.new(1, 1, 1), UDim2.fromOffset(180, 50), V3(0, 0, -1), 160)
	-- portão de wafer
	B(m, 8, 9, 0.6, cf * CFrame.new(0, 6.5, -7.2), rgb(200, 140, 70), M.WoodPlanks, "Portao")
	return m, cf * CFrame.new(0, 0, 24)
end

---------------------------------------------------------------------
-- PARKOUR EM LINHA (desafio): plataformas que sobem e mudam de jeito.
-- Embaixo pode ter "chão proibido" (lava, gosma...) que leva de volta ao começo.
---------------------------------------------------------------------
local ESTILO_OBBY = {
	Floresta = { nome = "Treetop Run", cor = rgb(120, 200, 80), cor2 = MADEIRA, mat = M.LeafyGrass, proibido = nil },
	Pantano = { nome = "Lily Pad Hop", cor = rgb(90, 200, 90), cor2 = rgb(250, 160, 220), mat = M.Grass, proibido = { rgb(120, 255, 90), "Goo" } },
	Vulcao = { nome = "Lava Crossing", cor = rgb(60, 50, 50), cor2 = rgb(255, 140, 40), mat = M.Basalt, proibido = { rgb(255, 90, 10), "Lava" } },
	Gelo = { nome = "Frozen Slide", cor = rgb(190, 235, 255), cor2 = rgb(120, 200, 255), mat = M.Ice, proibido = { rgb(40, 120, 200), "Icy water" } },
	Cidade = { nome = "Rooftop Race", cor = rgb(90, 95, 110), cor2 = rgb(0, 230, 200), mat = M.Metal, proibido = nil },
	Abismo = { nome = "Glitch Blocks", cor = rgb(170, 80, 255), cor2 = rgb(0, 255, 140), mat = M.Neon, proibido = { rgb(20, 0, 30), "Void" } },
	Doce = { nome = "Lollipop Hop", cor = rgb(255, 120, 180), cor2 = rgb(130, 220, 255), mat = M.SmoothPlastic, proibido = { rgb(120, 70, 40), "Chocolate" } },
	Pirata = { nome = "Captain's Masts", cor = MADEIRA, cor2 = rgb(200, 40, 40), mat = M.WoodPlanks, proibido = nil },
	Deserto = { nome = "Pharaoh's Pillars", cor = rgb(220, 180, 120), cor2 = OURO, mat = M.Sandstone, proibido = { rgb(255, 230, 150), "Quicksand" } },
	Ceu = { nome = "Cloud Jump", cor = rgb(255, 255, 255), cor2 = rgb(255, 180, 230), mat = M.SmoothPlastic, proibido = nil },
}

function E.obby(pai, ilha, inicio, dirAng, topo)
	local est = ESTILO_OBBY[ilha.id]
	if not est then return end
	local m = modelo(pai, "Desafio_" .. ilha.id)
	local rng = Random.new(500 + ilha.indice * 13)
	local dir = V3(math.cos(dirAng), 0, math.sin(dirAng))
	local lado = V3(-dir.Z, 0, dir.X)
	local N = 22
	local pos = inicio + V3(0, 1, 0)
	-- plataforma de começo
	local cfIni = CFrame.lookAt(pos, pos + dir)
	piso(12, 1, 12, cfIni, est.cor2, est.mat, "InicioDesafio")
	local placa = B(m, 10, 4, 0.5, cfIni * CFrame.new(0, 4, 6), MADEIRA, M.WoodPlanks, "PlacaDesafio")
	ctx.placa(placa, "🏃 CHALLENGE: " .. est.nome, rgb(255, 240, 150), UDim2.fromOffset(300, 46), V3(0, 3, 0), 160)
	local checkpoint = B(m, 10, 0.3, 10, cfIni * CFrame.new(0, 0.7, 0), est.cor2, M.Neon, "InicioCheck")
	checkpoint.CanCollide = false
	checkpoint.Transparency = 0.5
	E.pontos["obby_" .. ilha.id] = pos
	local voltar = pos + V3(0, 3, 0)
	local altura = 0
	local ultimo = pos
	local curva = 0
	for i = 1, N do
		curva = curva + rng:NextNumber(-0.35, 0.35)
		local avance = dir * rng:NextNumber(8, 11) + lado * math.sin(curva) * 5
		altura = math.min(altura + rng:NextNumber(0.5, 2.6), 34)
		local p = V3(ultimo.X, pos.Y + altura, ultimo.Z) + avance
		local tipo = i % 5
		local cor = (i % 2 == 0) and est.cor or est.cor2
		local peca
		if tipo == 0 then
			-- viga fina
			peca = piso(2, 1, 9, CFrame.lookAt(p, p + avance), cor, est.mat, "Viga")
		elseif tipo == 3 then
			-- coluna redonda
			peca = ctx.cilindro(ctx.pastaChao(), 1.4, 2.6, CFrame.new(p), cor, est.mat)
			peca.Name = "ColunaDesafio"
		else
			local s = rng:NextNumber(4, 6)
			peca = piso(s, 1, s, CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), cor, est.mat, "PlataformaDesafio")
		end
		-- pilar de apoio até o chão (fica bonito e mostra o caminho)
		if not ilha.flutuante and i % 2 == 1 then
			local h = p.Y - topo
			if h > 3 then B(m, 1, h, 1, CFrame.new(p - V3(0, h / 2 + 0.5, 0)), est.cor2:Lerp(Color3.new(0, 0, 0), 0.3), M.Wood, "Apoio") end
		end
		if i % 4 == 0 then ctx.moeda(m, p + V3(0, 3, 0), ilha, 1.5) end
		ultimo = p
	end
	-- chegada
	local fim = ultimo + dir * 9 + V3(0, 1, 0)
	local cfFim = CFrame.lookAt(fim, fim + dir)
	piso(14, 1, 14, cfFim, est.cor2, est.mat, "FimDesafio")
	local taca = B(m, 3, 3, 3, cfFim * CFrame.new(0, 3, 0), OURO, M.Neon, "TacaDesafio")
	taca.CanCollide = false
	CollectionService:AddTag(taca, "Girar")
	ctx.luz(taca, OURO, 24, 2)
	ctx.placa(taca, "🏆 Challenge finish!", rgb(255, 230, 120), UDim2.fromOffset(220, 40), V3(0, 3, 0), 120)
	local toque = B(m, 12, 8, 12, cfFim * CFrame.new(0, 4, 0), OURO, M.SmoothPlastic, "FimObby")
	toque.Transparency = 1
	toque.CanCollide = false
	toque.CanQuery = false
	toque:SetAttribute("Ilha", ilha.id)
	toque:SetAttribute("Nome", est.nome)
	CollectionService:AddTag(toque, "FimObby")
	-- chão proibido embaixo (volta para o começo, não mata)
	if est.proibido and not ilha.flutuante then
		local meio = (pos + fim) / 2
		local comp = (fim - pos).Magnitude + 16
		local poca = B(m, 26, 1, comp, CFrame.lookAt(V3(meio.X, topo + 0.7, meio.Z), V3(fim.X, topo + 0.7, fim.Z)), est.proibido[1], M.Neon, "ChaoProibido")
		poca.Transparency = 0.15
		poca.CanCollide = false
		poca:SetAttribute("Voltar", voltar)
		poca:SetAttribute("Nome", est.proibido[2])
		CollectionService:AddTag(poca, "ChaoProibido")
		ctx.luz(poca, est.proibido[1], 30, 1.2)
	end
	return m, fim
end

---------------------------------------------------------------------
-- ILHA COMUM: chamado pelo Mapa para cada ilha de chão
---------------------------------------------------------------------
function E.ilha(pai, ilha, rng, topo)
	local livres = angulosLivres(ilha, 3)
	-- guarda as direções usadas (a Torre dos Desafios do Prado procura outra livre depois)
	USADOS_EXTRA[ilha.id] = USADOS_EXTRA[ilha.id] or {}
	for _, a in ipairs(livres) do table.insert(USADOS_EXTRA[ilha.id], math.deg(a)) end
	-- marco grande (uma construção diferente em cada ilha) + sala secreta atrás dele
	local fazer = MARCOS[ilha.id]
	if fazer then
		local p = pontoNa(ilha, livres[1], 0.42, topo)
		aplainar(ilha, p.X, p.Z, 34, topo)
		local ok, err = pcall(function()
			local _, cfAtras = fazer(pai, ilha, viradoPraca(ilha, p))
			local est = ESTILO_MIRANTE[ilha.id] or { PEDRA, ilha.cor, M.Brick }
			if cfAtras then
				local pa = cfAtras.Position
				aplainar(ilha, pa.X, pa.Z, 10, topo)
				salaSecreta(pai, ilha, cfAtras, est[1], est[3])
			end
		end)
		if not ok then warn("[Estruturas] marco " .. ilha.id .. ": " .. tostring(err)) end
		E.pontos["marco_" .. ilha.id] = p
	end
	-- mirante (torre de onde se vê a ilha toda)
	local pm = pontoNa(ilha, livres[2], 0.66, topo)
	aplainar(ilha, pm.X, pm.Z, 18, topo)
	local okM, errM = pcall(E.mirante, pai, ilha, pm)
	if not okM then warn("[Estruturas] mirante " .. ilha.id .. ": " .. tostring(errM)) end
	-- desafio de parkour (algumas ilhas)
	if ESTILO_OBBY[ilha.id] then
		local a = livres[3]
		local ini = pontoNa(ilha, a, 0.2, topo)
		-- o desafio vai de perto da praça para fora, de lado
		local dirAng = a + 0.35
		local p0 = ini + V3(math.cos(a) * 45, 0, math.sin(a) * 45)
		for k = 0, 9 do
			local q = p0 + V3(math.cos(dirAng), 0, math.sin(dirAng)) * (k * 24)
			aplainar(ilha, q.X, q.Z, 14, topo)
		end
		local okO, errO = pcall(E.obby, pai, ilha, p0, dirAng, topo)
		if not okO then warn("[Estruturas] desafio " .. ilha.id .. ": " .. tostring(errO)) end
	end
	-- tesouro enterrado num cantinho
	local aT = livres[2] + PI * 0.18
	local pt = pontoNa(ilha, aT, 0.5, topo)
	pcall(enterrado, pai, ilha, pt.X, pt.Z)
end

---------------------------------------------------------------------
-- CÉU DE ALGODÃO: templo maior, parkour de nuvens, cerca de nuvem e 2 segredos
---------------------------------------------------------------------
function E.ceu(pai, ilha, rng, rBase)
	E.raioChaoCeu = rBase
	local c = ilha.centro
	local topo = c.Y
	-- cerquinha de nuvem na beira (menos gente caindo); deixa vãos nas pontes e no Pé de Feijão
	local vaos = {}
	for i = 1, 5 do table.insert(vaos, i / 5 * PI * 2 + 0.3) end
	local pf = E.lugarFeijao()
	table.insert(vaos, math.atan2(pf.Z - c.Z, pf.X - c.X))
	for g = 0, 359, 6 do
		local a = math.rad(g)
		local livre = true
		for _, v in ipairs(vaos) do
			if difAng(a, v) < 0.12 then livre = false break end
		end
		if livre then
			local p = c + V3(math.cos(a) * (rBase - 3), 1.5, math.sin(a) * (rBase - 3))
			local nuvem = B(pai, 7, 3, 7, CFrame.new(p) * CFrame.Angles(0, -a, 0), rgb(255, 255, 255), M.SmoothPlastic, "CercaNuvem")
			nuvem.Transparency = 0.15
		end
	end
	-- templo dos ventos (grande, com colunas e escadaria)
	local aT = (ilha._anguloArena or 0) + PI * 0.6
	local pT = c + V3(math.cos(aT) * rBase * 0.55, 0, math.sin(aT) * rBase * 0.55)
	local cf = viradoPraca(ilha, pT)
	local m = modelo(pai, "TemploDosVentos")
	for k = 0, 2 do
		piso(40 - k * 6, 2, 40 - k * 6, cf * CFrame.new(0, 1 + k * 2, 0), BRANCO, M.Marble, "BaseTemplo")
	end
	for i = 0, 11 do
		local a = i / 12 * 2 * PI
		local cp = cf * CFrame.new(math.cos(a) * 13, 0, math.sin(a) * 13)
		B(m, 2.6, 20, 2.6, cp * CFrame.new(0, 16, 0), BRANCO, M.Marble, "Coluna")
		B(m, 3.6, 1.2, 3.6, cp * CFrame.new(0, 26.6, 0), OURO, M.Metal, "Capitel")
	end
	piso(32, 2, 32, cf * CFrame.new(0, 28, 0), BRANCO, M.Marble, "TetoTemplo")
	for k = 1, 3 do
		piso(30 - k * 7, 2.4, 30 - k * 7, cf * CFrame.new(0, 28 + k * 2.4, 0), OURO, M.Metal, "CupulaTemplo")
	end
	local orbe = bola(m, 6, cf * CFrame.new(0, 14, 0), rgb(170, 230, 255), M.Neon, "OrbeVento")
	orbe.CanCollide = false
	CollectionService:AddTag(orbe, "Flutuar")
	ctx.luz(orbe, orbe.Color, 40, 2.5)
	ctx.particulas(orbe, { Rate = 12, Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(3, 5), Size = NumberSequence.new(0.8, 0),
		LightEmission = 1, Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(rgb(200, 240, 255)), SpreadAngle = Vector2.new(180, 180) })
	-- escada até o teto do templo (o segredo fica lá em cima da cúpula)
	for i = 0, 11 do
		piso(5, 1, 4, cf * CFrame.new(18, 5 + i * 2.1, -14 + i * 2.6), BRANCO, M.Marble, "DegrauTemplo")
	end
	E.reliquia(m, (cf * CFrame.new(0, 28 + 3 * 2.4 + 1.2, 0)).Position, ilha, "Temple top")
	ctx.reservar(pT.X, pT.Z, 24)
	E.pontos["marco_Ceu"] = pT
	-- parkour de nuvens até uma nuvem alta
	local aO = (ilha._anguloArena or 0) - PI * 0.55
	local ini = c + V3(math.cos(aO) * rBase * 0.45, 0, math.sin(aO) * rBase * 0.45)
	pcall(E.obby, pai, ilha, ini, aO - 0.5, topo)
	-- nuvem escondida embaixo da beira (pule da cerca com cuidado!)
	local aS = (ilha._anguloArena or 0) + PI
	local pS = c + V3(math.cos(aS) * (rBase + 16), -26, math.sin(aS) * (rBase + 16))
	local nuvemSecreta = piso(16, 3, 16, CFrame.new(pS), rgb(255, 245, 255), M.SmoothPlastic, "NuvemSecreta")
	nuvemSecreta.Transparency = 0.1
	E.reliquia(pai, pS + V3(0, 1.5, 0), ilha, "Hidden cloud")
	-- escadinha de nuvem para voltar
	for k = 1, 6 do
		local q = pS + V3(-math.cos(aS) * k * 3.2, k * 4.4, -math.sin(aS) * k * 3.2)
		piso(5, 1.2, 5, CFrame.new(q), rgb(255, 250, 255), M.SmoothPlastic, "DegrauNuvem").Transparency = 0.1
	end
	-- placa de dica no Céu
	local dica = B(pai, 8, 3, 0.5, CFrame.new(c + V3(14, 4, -16)), MADEIRA, M.WoodPlanks, "PlacaDicaCeu")
	ctx.placa(dica, "☁️ Fell? A cloud brings you back!", rgb(220, 245, 255), UDim2.fromOffset(280, 40), V3(0, 3, 0), 90)
end

---------------------------------------------------------------------
-- ILHAS DO ESPAÇO: observatório + segredo
---------------------------------------------------------------------
function E.espaco(pai, ilha, rng, rBase)
	local c = ilha.centro
	local aO = (ilha._anguloArena or 0) + PI * 0.75
	local p = c + V3(math.cos(aO) * rBase * 0.5, 0, math.sin(aO) * rBase * 0.5)
	local cf = viradoPraca(ilha, p)
	local m = modelo(pai, "Observatorio")
	piso(26, 2, 26, cf * CFrame.new(0, 1, 0), rgb(200, 205, 215), M.Metal, "BaseObservatorio")
	B(m, 18, 12, 18, cf * CFrame.new(0, 8, 0), rgb(230, 230, 240), M.Metal, "PredioObs")
	local cup = bola(m, 18, cf * CFrame.new(0, 14, 0), rgb(200, 210, 230), M.Metal, "CupulaObs")
	cup.CanCollide = true
	B(m, 3, 3, 16, cf * CFrame.new(0, 20, -6) * CFrame.Angles(0.6, 0, 0), rgb(60, 60, 80), M.Metal, "Telescopio")
	local lente = semColisao(B(m, 3.4, 3.4, 0.5, cf * CFrame.new(0, 24.6, -12.4) * CFrame.Angles(0.6, 0, 0), rgb(120, 220, 255), M.Neon, "Lente"))
	ctx.luz(lente, lente.Color, 20, 2)
	-- escada até o topo da cúpula, onde fica o segredo
	for i = 0, 9 do
		piso(4, 1, 4, cf * CFrame.new(-12, 2 + i * 2.4, 10 - i * 2.6), rgb(200, 205, 215), M.Metal, "DegrauObs")
	end
	E.reliquia(m, (cf * CFrame.new(0, 23.5, 0)).Position, ilha, "Observatory top")
	ctx.reservar(p.X, p.Z, 20)
	E.pontos["marco_" .. ilha.id] = p
end

---------------------------------------------------------------------
-- PRADO: Zona dos Ovos (comprar e chocar separados) e Pé de Feijão até o Céu
---------------------------------------------------------------------
local function tenda(pai, cf, cor, nome)
	local m = modelo(pai, nome)
	piso(30, 1, 30, cf * CFrame.new(0, 0.5, 0), PEDRA, M.Cobblestone, "PisoZona")
	for _, x in ipairs({ -13, 13 }) do
		for _, z in ipairs({ -13, 13 }) do
			B(m, 1.4, 14, 1.4, cf * CFrame.new(x, 7.5, z), MADEIRA_ESC, M.Wood, "Pilar")
		end
	end
	-- telhado de lona listrado em pirâmide
	for k = 0, 4 do
		local s = 32 - k * 6.5
		for i = 0, 7 do
			local faixa = B(m, s / 8, 1.6, s, cf * CFrame.new(-s / 2 + (i + 0.5) * s / 8, 15 + k * 1.6, 0), (i % 2 == 0) and cor or BRANCO, M.Fabric, "Lona")
			faixa.CanCollide = k == 0
		end
	end
	local bola2 = bola(m, 3, cf * CFrame.new(0, 24, 0), OURO, M.Neon, "PontaTenda")
	ctx.luz(bola2, OURO, 30, 1.5)
	return m
end

function E.prado(pai, ilha, topo)
	local c = ilha.centro
	-- ARCO de entrada da Zona dos Ovos
	local function ponto(graus, d)
		local a = math.rad(graus)
		local x, z = c.X + math.cos(a) * d, c.Z + math.sin(a) * d
		local y = ctx.chao(x, z) or topo
		return V3(x, math.max(y, topo), z)
	end
	E.pontos.foguete = ponto(215, 100)
	-- caminho de pedras saindo da praça
	for d = 50, 150, 6 do
		local q = ponto(72, d)
		ctx.vox:FillBlock(CFrame.lookAt(V3(q.X, topo - 1.2, q.Z), V3(c.X, topo - 1.2, c.Z)), V3(9, 3, 7), M.Cobblestone)
	end
	local pArco = ponto(72, 70)
	local cfArco = CFrame.lookAt(V3(pArco.X, topo, pArco.Z), V3(c.X, topo, c.Z))
	local mArco = modelo(pai, "ArcoZonaOvos")
	for _, x in ipairs({ -7, 7 }) do
		B(mArco, 2.4, 14, 2.4, cfArco * CFrame.new(x, 7, 0), rgb(255, 240, 200), M.SmoothPlastic, "PilarArco")
		local ovinho = B(mArco, 3, 4, 3, cfArco * CFrame.new(x, 16, 0), rgb(255, 200, 80), M.Neon, "OvoArco")
		ovinho.Shape = Enum.PartType.Ball
	end
	local viga = B(mArco, 18, 3, 2.6, cfArco * CFrame.new(0, 13.5, 0), rgb(255, 170, 60), M.SmoothPlastic, "VigaArco")
	ctx.placa(viga, "🥚 EGG ZONE", Color3.new(1, 1, 1), UDim2.fromOffset(300, 54), V3(0, 3.4, 0), 200)

	-- MERCADO DE OVOS (só comprar) — à esquerda do caminho
	local pM = ponto(52, 130)
	ctx.vox:FillCylinder(CFrame.new(pM.X, topo - 10, pM.Z), 20, 26, M.Grass)
	ctx.vox:FillCylinder(CFrame.new(pM.X, topo + 30, pM.Z), 60, 26, M.Air)
	pM = V3(pM.X, topo, pM.Z)
	ctx.reservar(pM.X, pM.Z, 24)
	local cfM = viradoPraca(ilha, pM)
	local mercado = tenda(pai, cfM, rgb(255, 170, 40), "MercadoDeOvos")
	local balcao = B(mercado, 16, 4, 4, cfM * CFrame.new(0, 3, -4), MADEIRA, M.WoodPlanks, "BalcaoOvos")
	ctx.placa(balcao, "🛒 EGG MARKET — buy and save", rgb(255, 230, 140), UDim2.fromOffset(360, 46), V3(0, 13, 0), 160)
	local ppM = ctx.prompt(balcao, "MercadoOvos", "Egg Market", "Buy eggs")
	ppM.MaxActivationDistance = 16
	pcall(ctx.npc, mercado, cfM * CFrame.new(0, 1, 0) * CFrame.Angles(0, PI, 0), "Mr. Gem")
	-- prateleiras com um ovo de cada ilha
	for i, il in ipairs(Ilhas.lista) do
		local col = (i - 1) % 7
		local lin = math.floor((i - 1) / 7)
		local cfO = cfM * CFrame.new(-10.5 + col * 3.5, 2 + lin * 4.5, 9)
		B(mercado, 3, 0.6, 3, cfO, MADEIRA_ESC, M.Wood, "Prateleira")
		local ovo = B(mercado, 2, 2.6, 2, cfO * CFrame.new(0, 1.6, 0), il.cor:Lerp(Color3.new(1, 1, 1), 0.2), M.SmoothPlastic, "OvoVitrine")
		ovo.Shape = Enum.PartType.Ball
		ovo.CanCollide = false
	end
	B(mercado, 26, 9, 1, cfM * CFrame.new(0, 4.5, 10.8), MADEIRA_ESC, M.WoodPlanks, "FundoPrateleira")

	-- CHOCADEIRA (só chocar) — longe do mercado, do outro lado do caminho
	local pC = ponto(96, 150)
	ctx.vox:FillCylinder(CFrame.new(pC.X, topo - 10, pC.Z), 20, 28, M.Grass)
	ctx.vox:FillCylinder(CFrame.new(pC.X, topo + 30, pC.Z), 60, 28, M.Air)
	pC = V3(pC.X, topo, pC.Z)
	ctx.reservar(pC.X, pC.Z, 26)
	local cfC = viradoPraca(ilha, pC)
	local estufa = modelo(pai, "Chocadeira")
	piso(34, 1, 34, cfC * CFrame.new(0, 0.5, 0), rgb(230, 210, 170), M.WoodPlanks, "PisoChocadeira")
	-- estufa de vidro: armação + vidro
	for _, x in ipairs({ -16, 16 }) do
		for _, z in ipairs({ -16, 16 }) do
			B(estufa, 1.2, 12, 1.2, cfC * CFrame.new(x, 6.5, z), BRANCO, M.Metal, "Armacao")
		end
	end
	for i = 0, 3 do
		local cfl = cfC * CFrame.Angles(0, i * PI / 2, 0)
		if i ~= 0 then
			local v = B(estufa, 32, 11, 0.4, cfl * CFrame.new(0, 6.5, 16), rgb(200, 240, 255), M.Glass, "Vidro")
			v.Transparency = 0.6
		end
	end
	for k = 0, 3 do
		local v = B(estufa, 34 - k * 8, 1, 34 - k * 8, cfC * CFrame.new(0, 13 + k * 1.6, 0), rgb(200, 240, 255), M.Glass, "TetoVidro")
		v.Transparency = 0.55
	end
	local placaC = B(estufa, 14, 3, 0.6, cfC * CFrame.new(0, 14, -16.6), rgb(255, 250, 230), M.WoodPlanks, "PlacaChocadeira")
	ctx.placa(placaC, "🐣 INCUBATOR — put your eggs here", rgb(255, 240, 180), UDim2.fromOffset(360, 46), V3(0, 3, 0), 160)
	-- 3 ninhos com lâmpada de calor
	local ninhos = {}
	for i = 1, 3 do
		local cfN = cfC * CFrame.new((i - 2) * 10, 0, 4)
		local nm = modelo(estufa, "Ninho" .. i)
		B(nm, 7, 2.2, 7, cfN * CFrame.new(0, 2, 0), rgb(170, 120, 60), M.Wood, "Base")
		for k = 0, 7 do
			local a = k / 8 * 2 * PI
			B(nm, 2.4, 1.2, 1.2, cfN * CFrame.new(math.cos(a) * 3, 3.4, math.sin(a) * 3) * CFrame.Angles(0, -a, 0), rgb(200, 160, 80), M.Grass, "Palha")
		end
		local ovo = B(nm, 3, 3.8, 3, cfN * CFrame.new(0, 5, 0), rgb(255, 245, 225), M.SmoothPlastic, "OvoNinho")
		ovo.Shape = Enum.PartType.Ball
		ovo.CanCollide = false
		ovo:SetAttribute("Slot", i)
		CollectionService:AddTag(ovo, "OvoChocadeira")
		-- lâmpada
		B(nm, 0.5, 6, 0.5, cfN * CFrame.new(3.6, 6, 3.6), rgb(80, 80, 90), M.Metal, "HasteLampada")
		local lamp = B(nm, 2.6, 1.4, 2.6, cfN * CFrame.new(2.2, 9.2, 2.2), rgb(255, 150, 60), M.Neon, "Lampada")
		ctx.luz(lamp, rgb(255, 160, 80), 14, 1.8)
		local pp = ctx.prompt(nm.Base, "Chocadeira", "Nest " .. i, "Use nest", { Slot = i })
		pp.MaxActivationDistance = 12
		ninhos[i] = (cfN * CFrame.new(0, 5, 0)).Position
	end
	pcall(ctx.npc, estufa, cfC * CFrame.new(-12, 1, -8) * CFrame.Angles(0, PI * 0.8, 0), "Granny Hatch")
	E.zonaOvos = { compra = pM, chocadeira = pC, ninhos = ninhos }
	E.pontos.mercadoOvos = pM
	E.pontos.chocadeira = pC

	-- PÉ DE FEIJÃO GIGANTE: escada (dá para escalar) até o Céu de Algodão
	E.peDeFeijao(pai, ilha, topo)

	-- TORRE DOS DESAFIOS (masmorra de andares)
	local okT, errT = pcall(E.torreDesafios, pai, ilha, topo)
	if not okT then warn("[Estruturas] torre dos desafios: " .. tostring(errT)) end
end

---------------------------------------------------------------------
-- TORRE DOS DESAFIOS: o jogador sobe andar por andar lutando com a equipe
-- (o serviço Torre.lua faz as batalhas; aqui é só a construção e o prompt "Torre")
---------------------------------------------------------------------
local CORES_ANDAR = { rgb(120, 200, 110), rgb(90, 170, 255), rgb(190, 110, 255), rgb(255, 170, 60), rgb(255, 80, 90) }
function E.torreDesafios(pai, ilha, topo)
	-- lugar escolhido olhando o Prado de cima: área vazia entre a estrada do porto e as árvores,
	-- longe da Zona dos Ovos, da vila, do foguete e do lançador
	local ang = math.rad(335)
	local c = ilha.centro
	local dist = 115
	local x, z = c.X + math.cos(ang) * dist, c.Z + math.sin(ang) * dist
	aplainar(ilha, x, z, 26, topo)
	local base = V3(x, topo, z)
	local cf = viradoPraca(ilha, base)
	-- pátio de batalha na frente do portão (plano, sem árvores)
	local pPatio = (cf * CFrame.new(0, 0, -42)).Position
	aplainar(ilha, pPatio.X, pPatio.Z, 24, topo)
	local m = modelo(pai, "TorreDesafios")
	-- calçada em volta
	piso(36, 1, 36, cf * CFrame.new(0, 0.5, 0), PEDRA, M.Cobblestone, "PisoTorre")
	-- 5 andares, cada um menor e de uma cor (a cor mostra a dificuldade)
	local y = 1
	for i = 1, 5 do
		local lado = 24 - (i - 1) * 3
		local alt = 9
		local cfA = cf * CFrame.new(0, y + alt / 2, 0)
		B(m, lado, alt, lado, cfA, i % 2 == 1 and PEDRA or PEDRA_ESC, M.Brick, "Andar" .. i)
		-- faixa colorida e ameias
		local cor = CORES_ANDAR[i]
		B(m, lado + 0.6, 1, lado + 0.6, cf * CFrame.new(0, y + alt - 0.5, 0), cor, M.Neon, "FaixaAndar")
		for k = -1, 1, 2 do
			for _, eixo in ipairs({ "x", "z" }) do
				for j = -2, 2 do
					local px = eixo == "x" and j * (lado / 5) or k * (lado / 2)
					local pz = eixo == "x" and k * (lado / 2) or j * (lado / 5)
					B(m, 1.6, 1.4, 1.6, cf * CFrame.new(px, y + alt + 0.7, pz), i % 2 == 1 and PEDRA_ESC or PEDRA, M.Brick, "Ameia")
				end
			end
		end
		-- janelas brilhando nos 4 lados
		for q = 0, 3 do
			local cfL = cf * CFrame.Angles(0, q * PI / 2, 0)
			for _, jx in ipairs({ -lado / 4, lado / 4 }) do
				B(m, 1.8, 3, 0.4, cfL * CFrame.new(jx, y + alt / 2, -lado / 2 - 0.1), cor:Lerp(BRANCO, 0.3), M.Neon, "Janela")
			end
		end
		-- número do andar na frente
		local placaN = B(m, 3, 3, 0.4, cf * CFrame.new(0, y + alt / 2 + 1.5, -lado / 2 - 0.3), cor, M.SmoothPlastic, "NumeroAndar")
		ctx.placa(placaN, tostring(i * 10), BRANCO, UDim2.fromOffset(80, 60), V3(0, 0, -0.6), 120)
		y += alt + 1.4
	end
	-- cristal no topo
	local cristal = B(m, 4, 6, 4, cf * CFrame.new(0, y + 4, 0) * CFrame.Angles(0, PI / 4, 0), rgb(255, 90, 120), M.Neon, "CristalTorre")
	semColisao(cristal)
	CollectionService:AddTag(cristal, "Girar")
	ctx.luz(cristal, rgb(255, 110, 140), 40, 2.5)
	ctx.particulas(cristal, { Rate = 10, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(2, 4), Size = NumberSequence.new(0.8, 0),
		LightEmission = 1, Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(rgb(255, 150, 180)) })
	-- portão com bandeiras
	local cfP = cf * CFrame.new(0, 0, -12.5)
	B(m, 8, 10, 1.2, cfP * CFrame.new(0, 6, 0), MADEIRA_ESC, M.WoodPlanks, "Portao")
	for _, px in ipairs({ -2, 2 }) do
		B(m, 0.3, 9, 1.4, cfP * CFrame.new(px, 5.5, 0), rgb(70, 70, 80), M.Metal, "Ferragem")
	end
	B(m, 0.8, 0.8, 0.4, cfP * CFrame.new(1, 5, -0.7), OURO, M.Metal, "Argola")
	B(m, 9.5, 1.4, 1.6, cfP * CFrame.new(0, 11.5, 0), OURO, M.Metal, "ArcoPortao")
	for _, sx in ipairs({ -6.5, 6.5 }) do
		B(m, 0.4, 14, 0.4, cfP * CFrame.new(sx, 8, -2), MADEIRA_ESC, M.Wood, "MastroBandeira")
		B(m, 0.2, 4, 3, cfP * CFrame.new(sx, 12.5, -3.5), rgb(220, 50, 60), M.Fabric, "Bandeira")
		local tocha = B(m, 0.8, 0.8, 0.8, cfP * CFrame.new(sx * 0.75, 7, -0.9), rgb(255, 170, 60), M.Neon, "Tocha")
		ctx.luz(tocha, rgb(255, 170, 70), 14, 1.6)
	end
	local placaT = B(m, 12, 2.4, 0.5, cfP * CFrame.new(0, 13.4, -0.4), MADEIRA, M.WoodPlanks, "PlacaTorre")
	ctx.placa(placaT, "🗼 TRIAL TOWER — how high can you climb?", rgb(255, 220, 120), UDim2.fromOffset(440, 50), V3(0, 3.2, 0), 220)
	-- guardião e prompt
	local cfG = cfP * CFrame.new(5, 1, -4) * CFrame.Angles(0, PI, 0)
	pcall(ctx.npc, m, cfG, "Tower Keeper")
	local pp = ctx.prompt(m.Portao, "Torre", "Trial Tower", "Enter the tower")
	pp.MaxActivationDistance = 16
	E.pontos.torre = base
	-- origem da batalha: o monstro inimigo fica do lado da torre (aparece atrás dele na câmera)
	E.torre = { base = base, cf = cf, arena = CFrame.new(pPatio) * (cf - cf.Position) * CFrame.Angles(0, PI, 0) }
	return m
end

-- lugar do pé de feijão: numa ilhota no mar entre o Prado e o Céu, embaixo da beira do Céu
-- (fora da grade de blocos do Prado). Um píer de madeira liga a praia do Prado até a ilhota.
local DIST_FEIJAO_CEU = 345
function E.lugarFeijao()
	local prado, ceu = Ilhas.porId.Prado, Ilhas.porId.Ceu
	local d = V3(ceu.centro.X - prado.centro.X, 0, ceu.centro.Z - prado.centro.Z)
	local dir = d.Unit
	local p = V3(ceu.centro.X, 0, ceu.centro.Z) - dir * DIST_FEIJAO_CEU
	return p, dir
end

function E.peDeFeijao(pai, ilha, topo)
	local ceu = Ilhas.porId.Ceu
	local base, dir = E.lugarFeijao()
	local m = modelo(pai, "PeDeFeijao")
	-- ilhota de grama (peças, não blocos) e o píer até a praia do Prado
	local Y = 3
	local ilhota = ctx.cilindro(ctx.pastaChao(), 3, 22, CFrame.new(base.X, Y - 1.5, base.Z), rgb(110, 200, 90), M.Grass)
	ilhota.Name = "IlhotaFeijao"
	local areia = ctx.cilindro(m, 6, 25, CFrame.new(base.X, Y - 4.5, base.Z), rgb(240, 220, 160), M.Sand)
	areia.Name = "AreiaIlhota"
	local c = ilha.centro
	local ini = V3(c.X, 0, c.Z) + dir * (ilha.raio * 0.92)
	local fim = base - dir * 20
	local comp = (fim - ini).Magnitude
	local meio = (ini + fim) / 2
	local cfPier = CFrame.lookAt(V3(meio.X, Y, meio.Z), V3(fim.X, Y, fim.Z))
	piso(10, 1, comp, cfPier * CFrame.new(0, -0.5, 0), MADEIRA, M.WoodPlanks, "PierFeijao")
	for z = -comp / 2, comp / 2, 12 do
		for _, x in ipairs({ -4.5, 4.5 }) do
			B(m, 1.2, 10, 1.2, cfPier * CFrame.new(x, -5, z), MADEIRA_ESC, M.Wood, "EstacaPier")
			B(m, 0.5, 3, 0.5, cfPier * CFrame.new(x, 1.5, z), MADEIRA_ESC, M.Wood, "PostePier")
		end
	end
	for _, x in ipairs({ -4.5, 4.5 }) do
		B(m, 0.4, 0.4, comp, cfPier * CFrame.new(x, 2.8, 0), MADEIRA, M.Wood, "CorrimaoPier")
	end
	local placaPier = B(m, 10, 3.5, 0.5, cfPier * CFrame.new(0, 5, -comp / 2 + 1), MADEIRA, M.WoodPlanks, "PlacaPier")
	ctx.placa(placaPier, "🌱 To the Beanstalk → Sky", rgb(200, 255, 170), UDim2.fromOffset(300, 44), V3(0, 3, 0), 200)
	base = V3(base.X, Y, base.Z)
	local verde = rgb(70, 170, 60)
	local verdeEsc = rgb(45, 120, 40)
	local alturaTotal = ceu.centro.Y - Y + 6
	-- caule em gomos levemente tortos
	local gomos = math.ceil(alturaTotal / 20)
	for k = 0, gomos - 1 do
		local off = V3(math.sin(k * 0.6) * 1.5, 0, math.cos(k * 0.5) * 1.5)
		B(m, 7, 20.5, 7, CFrame.new(base + off + V3(0, 10 + k * 20, 0)) * CFrame.Angles(0, k * 0.3, 0), (k % 2 == 0) and verde or verdeEsc, M.Grass, "Caule")
	end
	-- escada de escalar (TrussPart) colada no caule: o jeito fácil de subir
	local h = alturaTotal
	local pedacos = math.ceil(h / 200)
	for k = 0, pedacos - 1 do
		local hk = math.min(200, h - k * 200)
		local t = Instance.new("TrussPart")
		t.Name = "EscadaFeijao"
		t.Anchored = true
		t.Size = V3(2, hk, 2)
		t.CFrame = CFrame.new(base + V3(0, k * 200 + hk / 2 + 0.5, -5))
		t.Color = rgb(120, 200, 80)
		t.Material = M.Grass
		t.Parent = ctx.pastaChao()
	end
	-- folhas em espiral (parkour opcional com moedas) e folhas de descanso
	local nFolhas = math.floor(alturaTotal / 5)
	for i = 1, nFolhas do
		local a = i * 0.55
		local y = i * 5
		local p = base + V3(math.cos(a) * 9, y, math.sin(a) * 9)
		local folha = piso(6, 0.8, 4.5, CFrame.new(p) * CFrame.Angles(0, -a, 0.08), (i % 2 == 0) and verde or rgb(110, 210, 80), M.Grass, "FolhaFeijao")
		folha.Name = "FolhaFeijao"
		if i % 6 == 0 then ctx.moeda(m, p + V3(0, 3, 0), ilha, 1.2 + i / nFolhas * 2) end
		if i % 20 == 0 then
			-- folha grande de descanso, com placa de altura
			local d = piso(12, 1, 12, CFrame.new(base + V3(math.cos(a) * 11, y - 0.2, math.sin(a) * 11)), verde, M.Grass, "FolhaDescanso")
			ctx.placa(d, ("☁️ %d%% of the way"):format(math.floor(y / alturaTotal * 100)), Color3.new(1, 1, 1), UDim2.fromOffset(160, 34), V3(0, 4, 0), 60)
		end
	end
	-- no topo: plataforma + ponte de nuvem até a beira do Céu
	local topoP = base + V3(0, alturaTotal - 6, 0)
	piso(16, 2, 16, CFrame.new(topoP), verde, M.Grass, "TopoFeijao")
	local cc = V3(ceu.centro.X, ceu.centro.Y, ceu.centro.Z)
	local dirCeu = (V3(cc.X, 0, cc.Z) - V3(topoP.X, 0, topoP.Z))
	local dist = dirCeu.Magnitude
	dirCeu = dirCeu.Unit
	local rBaseCeu = E.raioChaoCeu or (ceu.raio * 0.7)
	local comp = math.max(8, dist - rBaseCeu + 14)
	local ini = V3(topoP.X, cc.Y - 0.5, topoP.Z)
	local meio = ini + dirCeu * (comp / 2)
	local ponte = piso(10, 1.4, comp, CFrame.lookAt(meio, meio + dirCeu), rgb(255, 255, 255), M.SmoothPlastic, "PonteNuvem")
	ponte.Transparency = 0.05
	-- placa na base
	local placa = B(m, 12, 4, 0.6, CFrame.new(base + V3(0, 5, -12)), MADEIRA, M.WoodPlanks, "PlacaFeijao")
	B(m, 0.6, 5, 0.6, CFrame.new(base + V3(0, 2.5, -12)), MADEIRA_ESC, M.Wood)
	ctx.placa(placa, "🌱 BEANSTALK — climb the ladder to the Sky!", rgb(200, 255, 170), UDim2.fromOffset(360, 46), V3(0, 3, 0), 200)
	E.pontos.peDeFeijao = base
end

return E
