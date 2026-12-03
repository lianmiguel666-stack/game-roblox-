--[[
	Construcoes  (ReplicatedStorage.Shared.Construcoes)

	PRÉVIA: peças grandes (marcos) das 2 ilhas novas, feitas só de blocos.
	Cada função recebe (pai, cframe, rng) e devolve o Model. O cframe é o ponto no chão.

	Vale Brigadeiro (doces): bolo gigante, pirulitos, bengalas, jujubas, casas cupcake,
	rio de chocolate com ponte de wafer, donut, sorveteria.
	Baía Banguela (piratas): navio, farol, rocha caveira, cais, taverna, baús, canhões, palmeiras.

	Ainda não estão no mapa: quando o Lian aprovar, o Mapa.lua chama estas funções.
]]

local C = {}

local V3 = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
local BRANCO = rgb(255, 255, 255)
local OURO = rgb(255, 205, 50)

local function modelo(pai, nome)
	local m = Instance.new("Model")
	m.Name = nome
	m.Parent = pai
	return m
end

local function bloco(pai, tam, cf, cor, mat, nome)
	local p = Instance.new("Part")
	p.Name = nome or "Bloco"
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat or M.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = pai
	return p
end

local function bola(pai, d, cf, cor, mat, nome)
	local p = bloco(pai, V3(d, d, d), cf, cor, mat, nome)
	p.Shape = Enum.PartType.Ball
	return p
end

local function cilindro(pai, altura, diametro, cf, cor, mat, nome)
	-- cilindro em pé (no Roblox o eixo do cilindro é o X, então gira 90°)
	local p = bloco(pai, V3(altura, diametro, diametro), cf * CFrame.Angles(0, 0, math.pi / 2), cor, mat, nome)
	p.Shape = Enum.PartType.Cylinder
	return p
end

C.bloco, C.bola, C.cilindro = bloco, bola, cilindro

local CORES_DOCE = { rgb(255, 90, 140), rgb(255, 220, 70), rgb(90, 200, 255), rgb(130, 230, 110), rgb(190, 120, 255), rgb(255, 150, 60) }
C.CORES_DOCE = CORES_DOCE

---------------------------------------------------------------------
-- VALE BRIGADEIRO
---------------------------------------------------------------------

-- Bolo gigante de 3 andares com cobertura escorrendo, velas e cereja
function C.boloGigante(pai, cf, rng)
	local m = modelo(pai, "BoloGigante")
	local andares = {
		{ 60, 16, rgb(250, 225, 170), rgb(255, 150, 190) },
		{ 44, 14, rgb(120, 70, 45), rgb(255, 245, 250) },
		{ 28, 12, rgb(255, 170, 200), rgb(120, 70, 45) },
	}
	local y = 0
	for i, a in ipairs(andares) do
		local lado, alto, massa, cobertura = a[1], a[2], a[3], a[4]
		bloco(m, V3(lado, alto, lado), cf * CFrame.new(0, y + alto / 2, 0), massa, M.SmoothPlastic, "Andar")
		-- recheio
		bloco(m, V3(lado + 0.4, 1.2, lado + 0.4), cf * CFrame.new(0, y + alto * 0.45, 0), rgb(230, 60, 90), M.SmoothPlastic, "Recheio")
		-- cobertura no topo + gotas escorrendo
		bloco(m, V3(lado + 1, 2, lado + 1), cf * CFrame.new(0, y + alto + 0.5, 0), cobertura, M.SmoothPlastic, "Cobertura")
		for lado4 = 0, 3 do
			local rot = CFrame.Angles(0, lado4 * math.pi / 2, 0)
			local n = math.floor(lado / 6)
			for k = 0, n - 1 do
				local x = -lado / 2 + 3 + k * (lado - 6) / math.max(1, n - 1)
				local h = 2 + rng:NextNumber() * alto * 0.45
				bloco(m, V3(3, h, 1), cf * rot * CFrame.new(x, y + alto - h / 2 + 0.5, -lado / 2 - 0.5), cobertura, M.SmoothPlastic, "Gota")
			end
		end
		-- granulado no topo
		for _ = 1, lado * 0.8 do
			local px, pz = (rng:NextNumber() - 0.5) * lado, (rng:NextNumber() - 0.5) * lado
			bloco(m, V3(1.6, 0.5, 0.5), cf * CFrame.new(px, y + alto + 1.6, pz) * CFrame.Angles(0, rng:NextNumber() * 3, 0),
				CORES_DOCE[rng:NextInteger(1, #CORES_DOCE)], M.SmoothPlastic, "Granulado")
		end
		y += alto + 1.5
	end
	-- velas e cereja
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		local p = CFrame.new(math.cos(a) * 9, y, math.sin(a) * 9)
		bloco(m, V3(1.6, 7, 1.6), cf * p * CFrame.new(0, 3.5, 0), CORES_DOCE[i + 1], M.SmoothPlastic, "Vela")
		bloco(m, V3(1, 2, 1), cf * p * CFrame.new(0, 8, 0), rgb(255, 200, 60), M.Neon, "Chama")
	end
	bola(m, 9, cf * CFrame.new(0, y + 4, 0), rgb(220, 30, 50), M.SmoothPlastic, "Cereja")
	bloco(m, V3(0.8, 6, 0.8), cf * CFrame.new(1.5, y + 10, 0) * CFrame.Angles(0, 0, -0.35), rgb(80, 140, 50), M.SmoothPlastic, "Cabinho")
	-- escada de biscoito subindo o bolo
	for i = 0, 7 do
		bloco(m, V3(6, 1.2, 3), cf * CFrame.new(-18 + i * 2.2, 2 + i * 2.1, -32 - (i < 4 and 0 or 0)), rgb(210, 160, 90), M.SmoothPlastic, "Degrau")
	end
	return m
end

-- Pirulito-árvore (palito + disco em espiral)
function C.pirulito(pai, cf, rng, altura)
	local m = modelo(pai, "Pirulito")
	altura = altura or rng:NextNumber() * 8 + 10
	local cor = CORES_DOCE[rng:NextInteger(1, #CORES_DOCE)]
	bloco(m, V3(1, altura, 1), cf * CFrame.new(0, altura / 2, 0), BRANCO, M.SmoothPlastic, "Palito")
	local giro = CFrame.Angles(0, rng:NextNumber() * math.pi, 0)
	local d = rng:NextNumber() * 3 + 7
	local disco = bloco(m, V3(2, d, d), cf * CFrame.new(0, altura + d / 2 - 1, 0) * giro * CFrame.Angles(0, math.pi / 2, 0), cor, M.SmoothPlastic, "Disco")
	disco.Shape = Enum.PartType.Cylinder
	for i = 1, 3 do
		local anel = bloco(m, V3(2.1, d * (1 - i * 0.25), d * (1 - i * 0.25)), disco.CFrame, (i % 2 == 1) and BRANCO or cor, M.SmoothPlastic, "Espiral")
		anel.Shape = Enum.PartType.Cylinder
	end
	return m
end

-- Bengala de doce (listrada) — em par vira um arco de entrada
function C.bengala(pai, cf, altura)
	local m = modelo(pai, "Bengala")
	altura = altura or 16
	local n = math.floor(altura / 2)
	for i = 0, n - 1 do
		bloco(m, V3(2, 2, 2), cf * CFrame.new(0, 1 + i * 2, 0), (i % 2 == 0) and rgb(230, 30, 50) or BRANCO, M.SmoothPlastic, "Listra")
	end
	-- curva
	local top = n * 2
	for i, p in ipairs({ { 0, 1.2 }, { 1.6, 2 }, { 3.4, 1.6 }, { 4.6, 0.2 }, { 4.8, -1.6 } }) do
		bloco(m, V3(2, 2, 2), cf * CFrame.new(p[1], top + p[2], 0) * CFrame.Angles(0, 0, -i * 0.5), (i % 2 == 1) and rgb(230, 30, 50) or BRANCO, M.SmoothPlastic, "Curva")
	end
	return m
end

function C.arcoBengalas(pai, cf)
	local m = modelo(pai, "ArcoBengalas")
	C.bengala(m, cf * CFrame.new(-8, 0, 0), 18)
	C.bengala(m, cf * CFrame.new(8, 0, 0) * CFrame.Angles(0, math.pi, 0), 18)
	bloco(m, V3(14, 3.5, 1), cf * CFrame.new(0, 21.5, 0), rgb(255, 120, 180), M.SmoothPlastic, "Placa")
	bloco(m, V3(12, 2, 1.1), cf * CFrame.new(0, 21.5, 0), rgb(255, 245, 250), M.SmoothPlastic, "Letreiro")
	return m
end

-- Jujuba (bala de goma)
function C.jujuba(pai, cf, rng, tamanho)
	local m = modelo(pai, "Jujuba")
	local t = tamanho or (rng:NextNumber() * 3 + 3)
	local cor = CORES_DOCE[rng:NextInteger(1, #CORES_DOCE)]
	bloco(m, V3(t, t * 0.55, t), cf * CFrame.new(0, t * 0.27, 0), cor, M.Glass, "Base").Transparency = 0.15
	bloco(m, V3(t * 0.7, t * 0.35, t * 0.7), cf * CFrame.new(0, t * 0.7, 0), cor, M.Glass, "Topo").Transparency = 0.15
	bloco(m, V3(t * 0.35, t * 0.2, t * 0.35), cf * CFrame.new(0, t * 0.95, 0), cor, M.Glass, "Ponta").Transparency = 0.15
	for _ = 1, 4 do
		bloco(m, V3(0.4, 0.4, 0.4), cf * CFrame.new((rng:NextNumber() - 0.5) * t * 0.8, t * 0.56, (rng:NextNumber() - 0.5) * t * 0.8), BRANCO, M.SmoothPlastic, "Acucar")
	end
	return m
end

-- Casinha cupcake (forminha listrada, cobertura de telhado, porta e janela)
function C.casaCupcake(pai, cf, rng, corCobertura)
	local m = modelo(pai, "CasaCupcake")
	local forma = CORES_DOCE[rng:NextInteger(1, #CORES_DOCE)]
	corCobertura = corCobertura or ({ rgb(255, 245, 250), rgb(255, 170, 210), rgb(140, 80, 50), rgb(190, 230, 255) })[rng:NextInteger(1, 4)]
	-- forminha (base afunilando)
	for i = 0, 3 do
		local lado = 14 + i * 0.8
		bloco(m, V3(lado, 2.5, lado), cf * CFrame.new(0, 1.25 + i * 2.5, 0), (i % 2 == 0) and forma or forma:Lerp(BRANCO, 0.35), M.SmoothPlastic, "Forminha")
	end
	-- cobertura em degraus
	for i, lado in ipairs({ 18.5, 16, 12.5, 8 }) do
		bloco(m, V3(lado, 3, lado), cf * CFrame.new(0, 10 + (i - 1) * 2.7 + 1.5, 0), corCobertura, M.SmoothPlastic, "Cobertura")
	end
	bola(m, 4, cf * CFrame.new(0, 22.5, 0), rgb(220, 30, 50), M.SmoothPlastic, "Cereja")
	-- porta, janela e chaminé de vela
	bloco(m, V3(4, 6.5, 0.6), cf * CFrame.new(0, 3.25, -8), rgb(120, 70, 45), M.Wood, "Porta")
	bloco(m, V3(0.6, 0.6, 0.4), cf * CFrame.new(1.2, 3.3, -8.4), OURO, M.Metal, "Macaneta")
	for _, x in ipairs({ -4.6, 4.6 }) do
		bloco(m, V3(2.8, 2.8, 0.4), cf * CFrame.new(x, 6, -8.1), rgb(255, 240, 170), M.Neon, "Janela")
		bloco(m, V3(3.4, 0.5, 0.6), cf * CFrame.new(x, 4.4, -8.2), BRANCO, M.SmoothPlastic, "Peitoril")
	end
	for _ = 1, 22 do
		local a = rng:NextNumber() * math.pi * 2
		local r = rng:NextNumber() * 7
		bloco(m, V3(1.4, 0.45, 0.45), cf * CFrame.new(math.cos(a) * r, 11.6 + rng:NextNumber() * 9, math.sin(a) * r) * CFrame.Angles(0, a, 0),
			CORES_DOCE[rng:NextInteger(1, #CORES_DOCE)], M.SmoothPlastic, "Granulado")
	end
	return m
end

-- Rio de chocolate (faixa) com ponte de wafer
function C.ponteWafer(pai, cf, comprimento)
	local m = modelo(pai, "PonteWafer")
	comprimento = comprimento or 24
	for i = 0, math.floor(comprimento / 3) - 1 do
		bloco(m, V3(10, 1.2, 2.6), cf * CFrame.new(0, 2.5 + math.sin(i / (comprimento / 3 - 1) * math.pi) * 2, -comprimento / 2 + 1.5 + i * 3),
			(i % 2 == 0) and rgb(230, 185, 110) or rgb(205, 155, 85), M.SmoothPlastic, "Wafer")
	end
	for _, x in ipairs({ -5.5, 5.5 }) do
		for i = 0, 4 do
			local z = -comprimento / 2 + i * comprimento / 4
			bloco(m, V3(1, 4, 1), cf * CFrame.new(x, 4, z), (i % 2 == 0) and rgb(230, 30, 50) or BRANCO, M.SmoothPlastic, "Poste")
		end
	end
	return m
end

-- Donut gigante em pé (decoração/portal)
function C.donut(pai, cf, raio)
	local m = modelo(pai, "Donut")
	raio = raio or 9
	local n = 16
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		local p = cf * CFrame.new(math.cos(a) * raio, raio + 1 + math.sin(a) * raio, 0) * CFrame.Angles(0, 0, a)
		bloco(m, V3(4.5, 4.5, 6), p, rgb(225, 170, 100), M.SmoothPlastic, "Massa")
		bloco(m, V3(4.6, 4.6, 1), p * CFrame.new(0, 0, -3), rgb(255, 130, 190), M.SmoothPlastic, "Cobertura")
		if i % 2 == 0 then
			bloco(m, V3(1.4, 0.5, 0.4), p * CFrame.new(0.5, 0.8, -3.6), CORES_DOCE[(i % #CORES_DOCE) + 1], M.SmoothPlastic, "Granulado")
		end
	end
	return m
end

-- Sorveteria (barraca com casquinha gigante no teto)
function C.sorveteria(pai, cf)
	local m = modelo(pai, "Sorveteria")
	bloco(m, V3(14, 6, 7), cf * CFrame.new(0, 3, 0), rgb(255, 245, 250), M.SmoothPlastic, "Balcao")
	for i = 0, 6 do
		bloco(m, V3(2, 6.1, 7.1), cf * CFrame.new(-6 + i * 2, 3, 0), (i % 2 == 0) and rgb(255, 150, 200) or BRANCO, M.SmoothPlastic, "Listra")
	end
	for _, x in ipairs({ -6.5, 6.5 }) do bloco(m, V3(1, 9, 1), cf * CFrame.new(x, 10.5, 2.5), BRANCO, M.SmoothPlastic, "Coluna") end
	bloco(m, V3(16, 1.2, 9), cf * CFrame.new(0, 15.5, 0.5), rgb(120, 200, 255), M.SmoothPlastic, "Toldo")
	-- casquinha gigante
	for i = 0, 4 do
		bloco(m, V3(5 - i * 0.9, 2, 5 - i * 0.9), cf * CFrame.new(0, 26 - i * 2, 0.5), rgb(220, 160, 80), M.SmoothPlastic, "Casquinha")
	end
	bola(m, 7, cf * CFrame.new(0, 29.5, 0.5), rgb(255, 160, 200), M.SmoothPlastic, "Bola")
	bola(m, 6, cf * CFrame.new(0, 34, 0.5), rgb(130, 75, 45), M.SmoothPlastic, "Bola")
	bola(m, 2.2, cf * CFrame.new(0, 37.5, 0.5), rgb(220, 30, 50), M.SmoothPlastic, "Cereja")
	bloco(m, V3(1, 3, 1), cf * CFrame.new(0, 18, 0.5), rgb(220, 160, 80), M.SmoothPlastic, "Suporte")
	-- potes de sorvete no balcão
	for i, cor in ipairs({ rgb(255, 160, 200), rgb(130, 75, 45), rgb(255, 245, 200), rgb(140, 230, 160) }) do
		bloco(m, V3(2, 1.2, 2), cf * CFrame.new(-5.4 + i * 2.2, 6.6, -1.5), cor, M.SmoothPlastic, "Pote")
	end
	return m
end

---------------------------------------------------------------------
-- BAÍA BANGUELA
---------------------------------------------------------------------
local MAD = rgb(140, 90, 50)
local MAD_ESC = rgb(95, 60, 35)
local VELA = rgb(245, 238, 215)

-- Navio pirata (casco em degraus, 2 mastros, velas, bandeira, canhões)
function C.navio(pai, cf)
	local m = modelo(pai, "NavioPirata")
	local L = 70
	-- casco: camadas que afinam para baixo
	for i, a in ipairs({ { 22, 3, 0 }, { 20, 3, 2 }, { 16, 3, 5 } }) do
		local largura, alto, enc = a[1], a[2], a[3]
		bloco(m, V3(largura, alto, L - enc * 2), cf * CFrame.new(0, 7 - (i - 1) * 3, 0), (i == 1) and MAD or MAD_ESC, M.Wood, "Casco")
	end
	bloco(m, V3(22.4, 1, L + 0.4), cf * CFrame.new(0, 8.8, 0), rgb(40, 30, 25), M.Wood, "Faixa")
	-- proa (frente, -Z) e popa alta
	for i = 0, 3 do
		bloco(m, V3(18 - i * 4, 6, 4), cf * CFrame.new(0, 6.5 + i * 0.3, -L / 2 - 2 - i * 3.5), MAD, M.Wood, "Proa")
	end
	bloco(m, V3(1.2, 1.2, 14), cf * CFrame.new(0, 11, -L / 2 - 12) * CFrame.Angles(0.35, 0, 0), MAD_ESC, M.Wood, "Gurupés")
	bloco(m, V3(22, 9, 16), cf * CFrame.new(0, 13, L / 2 - 8), MAD, M.Wood, "Popa")
	bloco(m, V3(22.6, 1.2, 16.6), cf * CFrame.new(0, 17.8, L / 2 - 8), rgb(40, 30, 25), M.Wood, "Borda")
	for _, x in ipairs({ -5, 0, 5 }) do
		bloco(m, V3(3, 3, 0.5), cf * CFrame.new(x, 13, L / 2 + 0.1), rgb(255, 220, 120), M.Neon, "Janela")
	end
	-- convés
	bloco(m, V3(21, 0.6, L - 2), cf * CFrame.new(0, 8.8, 0), rgb(185, 135, 80), M.WoodPlanks, "Conves")
	-- amurada
	for _, x in ipairs({ -10.6, 10.6 }) do
		bloco(m, V3(1, 2.5, L - 18), cf * CFrame.new(x, 10.4, -8), MAD_ESC, M.Wood, "Amurada")
	end
	-- mastros e velas
	for i, z in ipairs({ -14, 10 }) do
		local alt = (i == 1) and 46 or 40
		bloco(m, V3(2, alt, 2), cf * CFrame.new(0, 9 + alt / 2, z), MAD_ESC, M.Wood, "Mastro")
		for j, v in ipairs({ { 28, 12, 0.62 }, { 22, 10, 0.86 } }) do
			local y = 9 + alt * v[3]
			bloco(m, V3(v[1] + 2, 1, 1), cf * CFrame.new(0, y + v[2] / 2 + 0.5, z), MAD_ESC, M.Wood, "Verga")
			local vela = bloco(m, V3(v[1], v[2], 1), cf * CFrame.new(0, y, z - 1.2) * CFrame.Angles(-0.08, 0, 0), VELA, M.Fabric, "Vela")
			if j == 1 then
				-- caveira na vela grande
				bloco(m, V3(6, 5, 0.3), vela.CFrame * CFrame.new(0, 0.5, -0.6), rgb(30, 25, 30), M.Fabric, "Caveira")
				bloco(m, V3(1.4, 1.4, 0.3), vela.CFrame * CFrame.new(-1.3, 1, -0.75), VELA, M.Fabric, "Olho")
				bloco(m, V3(1.4, 1.4, 0.3), vela.CFrame * CFrame.new(1.3, 1, -0.75), VELA, M.Fabric, "Olho")
				bloco(m, V3(9, 1, 0.3), vela.CFrame * CFrame.new(0, -3.4, -0.6) * CFrame.Angles(0, 0, 0.6), rgb(30, 25, 30), M.Fabric, "Osso")
				bloco(m, V3(9, 1, 0.3), vela.CFrame * CFrame.new(0, -3.4, -0.6) * CFrame.Angles(0, 0, -0.6), rgb(30, 25, 30), M.Fabric, "Osso")
			end
		end
		-- cesto da gávea
		bloco(m, V3(5, 2, 5), cf * CFrame.new(0, 9 + alt - 4, z), MAD, M.Wood, "Gavea")
	end
	-- bandeira
	bloco(m, V3(0.3, 4, 7), cf * CFrame.new(0, 9 + 46 + 1.5, -14 - 3.6), rgb(30, 25, 30), M.Fabric, "Bandeira")
	bloco(m, V3(0.4, 1.6, 1.6), cf * CFrame.new(0, 9 + 46 + 2, -14 - 4.5), BRANCO, M.Fabric, "Caveirinha")
	-- canhões nas laterais
	for _, x in ipairs({ -11.3, 11.3 }) do
		for k = 0, 3 do
			bloco(m, V3(1.5, 2.5, 2.5), cf * CFrame.new(x, 5.2, -18 + k * 9), rgb(30, 25, 30), M.SmoothPlastic, "Portinhola")
			local c = bloco(m, V3(3, 1.4, 1.4), cf * CFrame.new(x + (x > 0 and 1.4 or -1.4), 5.2, -18 + k * 9), rgb(50, 50, 60), M.Metal, "Canhao")
			c.Shape = Enum.PartType.Cylinder
		end
	end
	-- leme
	bloco(m, V3(0.6, 5, 5), cf * CFrame.new(0, 21, L / 2 - 12), MAD_ESC, M.Wood, "Leme")
	return m
end

-- Farol listrado com luz no topo
function C.farol(pai, cf)
	local m = modelo(pai, "Farol")
	bloco(m, V3(16, 3, 16), cf * CFrame.new(0, 1.5, 0), rgb(130, 130, 140), M.Slate, "Base")
	for i = 0, 7 do
		local lado = 11 - i * 0.6
		bloco(m, V3(lado, 5, lado), cf * CFrame.new(0, 5.5 + i * 5, 0), (i % 2 == 0) and rgb(230, 50, 50) or BRANCO, M.SmoothPlastic, "Torre")
	end
	local topo = 3 + 8 * 5
	bloco(m, V3(10, 1, 10), cf * CFrame.new(0, topo + 0.5, 0), rgb(40, 40, 50), M.Metal, "Varanda")
	local luz = bloco(m, V3(5, 5, 5), cf * CFrame.new(0, topo + 3.5, 0), rgb(255, 245, 170), M.Neon, "Luz")
	local pl = Instance.new("PointLight")
	pl.Range = 40
	pl.Brightness = 2
	pl.Color = luz.Color
	pl.Parent = luz
	for _, p in ipairs({ { -2.8, -2.8 }, { 2.8, -2.8 }, { -2.8, 2.8 }, { 2.8, 2.8 } }) do
		bloco(m, V3(0.6, 5, 0.6), cf * CFrame.new(p[1], topo + 3.5, p[2]), rgb(40, 40, 50), M.Metal, "Grade")
	end
	bloco(m, V3(7, 3, 7), cf * CFrame.new(0, topo + 7.5, 0), rgb(230, 50, 50), M.SmoothPlastic, "Teto")
	bloco(m, V3(4, 2, 4), cf * CFrame.new(0, topo + 10, 0), rgb(230, 50, 50), M.SmoothPlastic, "Teto")
	bloco(m, V3(3, 6, 0.6), cf * CFrame.new(0, 6, -5.6), MAD_ESC, M.Wood, "Porta")
	return m
end

-- Rocha em forma de caveira (marco da ilha)
function C.rochaCaveira(pai, cf)
	local m = modelo(pai, "RochaCaveira")
	local pedra = rgb(150, 150, 158)
	local esc = rgb(25, 25, 30)
	bloco(m, V3(30, 22, 26), cf * CFrame.new(0, 19, 0), pedra, M.Slate, "Cranio")
	bloco(m, V3(26, 6, 24), cf * CFrame.new(0, 32, 1), pedra, M.Slate, "Topo")
	bloco(m, V3(20, 8, 20), cf * CFrame.new(0, 4, -1), pedra, M.Slate, "Queixo")
	-- olhos (buracos escuros) e nariz
	for _, x in ipairs({ -7, 7 }) do
		bloco(m, V3(8, 8, 1), cf * CFrame.new(x, 22, -13.2), esc, M.Slate, "Olho")
		bloco(m, V3(5, 5, 1), cf * CFrame.new(x, 22, -13.4), rgb(255, 200, 60), M.Neon, "BrilhoOlho").Transparency = 0.6
	end
	bloco(m, V3(4, 5, 1), cf * CFrame.new(0, 14, -13.2), esc, M.Slate, "Nariz")
	-- dentes
	for i = -3, 3 do
		bloco(m, V3(2.2, 4, 2), cf * CFrame.new(i * 2.6, 6.5, -11.5), rgb(235, 230, 215), M.Slate, "Dente")
	end
	-- boca é uma caverna (entrada)
	bloco(m, V3(16, 5, 1), cf * CFrame.new(0, 10, -13.2), esc, M.Slate, "Caverna")
	-- musgo
	bloco(m, V3(12, 1.5, 10), cf * CFrame.new(-6, 35.5, 3), rgb(80, 150, 70), M.Grass, "Musgo")
	bloco(m, V3(8, 1.5, 8), cf * CFrame.new(7, 35.5, -4), rgb(80, 150, 70), M.Grass, "Musgo")
	return m
end

-- Cais de madeira
function C.cais(pai, cf, comprimento)
	local m = modelo(pai, "Cais")
	comprimento = comprimento or 40
	for i = 0, math.floor(comprimento / 2.5) - 1 do
		bloco(m, V3(10, 0.8, 2.3), cf * CFrame.new(0, 3, -i * 2.5), (i % 2 == 0) and rgb(170, 120, 70) or rgb(150, 100, 60), M.WoodPlanks, "Tabua")
	end
	for i = 0, math.floor(comprimento / 10) do
		for _, x in ipairs({ -4.6, 4.6 }) do
			bloco(m, V3(1.4, 8, 1.4), cf * CFrame.new(x, 0, -i * 10), MAD_ESC, M.Wood, "Estaca")
		end
	end
	-- barris e corda
	bloco(m, V3(2.4, 3, 2.4), cf * CFrame.new(3, 5, -comprimento + 4), MAD, M.Wood, "Barril").Shape = Enum.PartType.Cylinder
	bloco(m, V3(2.4, 3, 2.4), cf * CFrame.new(3, 5, -comprimento + 7), MAD, M.Wood, "Barril")
	return m
end

-- Taverna de madeira com placa
function C.taverna(pai, cf)
	local m = modelo(pai, "Taverna")
	bloco(m, V3(24, 12, 18), cf * CFrame.new(0, 6, 0), MAD, M.WoodPlanks, "Paredes")
	for _, x in ipairs({ -12, 12 }) do
		for _, z in ipairs({ -9, 9 }) do
			bloco(m, V3(1.6, 12.4, 1.6), cf * CFrame.new(x, 6.2, z), MAD_ESC, M.Wood, "Pilar")
		end
	end
	-- telhado em degraus
	for i = 0, 4 do
		bloco(m, V3(27 - i * 5, 1.6, 21), cf * CFrame.new(0, 12.8 + i * 1.6, 0), (i % 2 == 0) and rgb(170, 60, 45) or rgb(150, 50, 40), M.SmoothPlastic, "Telhado")
	end
	bloco(m, V3(5, 8, 0.6), cf * CFrame.new(0, 4, -9.2), MAD_ESC, M.Wood, "Porta")
	for _, x in ipairs({ -7.5, 7.5 }) do
		bloco(m, V3(4, 3.4, 0.5), cf * CFrame.new(x, 7, -9.1), rgb(255, 210, 120), M.Neon, "Janela")
	end
	-- placa pendurada com caneca
	bloco(m, V3(0.6, 0.6, 5), cf * CFrame.new(-12.5, 10, -11), MAD_ESC, M.Wood, "Braco")
	bloco(m, V3(0.4, 4, 5), cf * CFrame.new(-12.5, 7.6, -12.5), rgb(60, 40, 30), M.Wood, "Placa")
	bloco(m, V3(0.5, 2, 1.6), cf * CFrame.new(-12.8, 7.6, -12.5), OURO, M.Metal, "Caneca")
	bloco(m, V3(0.6, 0.7, 1.7), cf * CFrame.new(-12.85, 8.7, -12.5), BRANCO, M.SmoothPlastic, "Espuma")
	return m
end

-- Baú de tesouro aberto com moedas
function C.bau(pai, cf, rng)
	local m = modelo(pai, "Bau")
	bloco(m, V3(6, 3.4, 4), cf * CFrame.new(0, 1.7, 0), MAD, M.Wood, "Caixa")
	for _, x in ipairs({ -2.2, 2.2 }) do
		bloco(m, V3(0.5, 3.5, 4.1), cf * CFrame.new(x, 1.75, 0), OURO, M.Metal, "Faixa")
	end
	bloco(m, V3(6, 1.6, 4), cf * CFrame.new(0, 4.4, 2.6) * CFrame.Angles(1.1, 0, 0), MAD_ESC, M.Wood, "Tampa")
	bloco(m, V3(5.4, 1, 3.4), cf * CFrame.new(0, 3.4, 0), OURO, M.Neon, "Ouro")
	for _ = 1, 10 do
		bloco(m, V3(1, 0.25, 1), cf * CFrame.new((rng:NextNumber() - 0.5) * 9, 0.15, -2.5 - rng:NextNumber() * 3) * CFrame.Angles(0, rng:NextNumber() * 3, 0), OURO, M.Metal, "Moeda")
	end
	bloco(m, V3(1, 1.4, 1), cf * CFrame.new(-0.8, 4, -0.5) * CFrame.Angles(0, 0.5, 0.3), rgb(255, 60, 90), M.Neon, "Joia")
	bloco(m, V3(1, 1.4, 1), cf * CFrame.new(1.2, 4, 0.3) * CFrame.Angles(0, 0.2, -0.3), rgb(60, 200, 255), M.Neon, "Joia")
	return m
end

-- Canhão de costa
function C.canhao(pai, cf)
	local m = modelo(pai, "Canhao")
	bloco(m, V3(4, 2, 5), cf * CFrame.new(0, 1.6, 0), MAD, M.Wood, "Carreta")
	for _, x in ipairs({ -2.2, 2.2 }) do
		for _, z in ipairs({ -1.6, 1.6 }) do
			bloco(m, V3(0.6, 2.2, 2.2), cf * CFrame.new(x, 1.1, z), MAD_ESC, M.Wood, "Roda").Shape = Enum.PartType.Cylinder
		end
	end
	local cano = bloco(m, V3(7, 2.2, 2.2), cf * CFrame.new(0, 3.4, -1) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, -0.15), rgb(45, 45, 55), M.Metal, "Cano")
	cano.Shape = Enum.PartType.Cylinder
	for i = 0, 2 do
		bola(m, 1.4, cf * CFrame.new(2.6 + (i % 2) * 1.2, 0.7 + math.floor(i / 2) * 1.1, 2), rgb(35, 35, 40), M.Metal, "Bala")
	end
	return m
end

-- Palmeira (tronco curvado em blocos + folhas)
function C.palmeira(pai, cf, rng)
	local m = modelo(pai, "Palmeira")
	local n = rng:NextInteger(6, 9)
	local curva = rng:NextNumber() * 0.12 + 0.04
	local p = cf * CFrame.Angles(0, rng:NextNumber() * math.pi * 2, 0)
	for i = 0, n - 1 do
		bloco(m, V3(2.2, 2.4, 2.2), p * CFrame.new(0, 1.2, 0), (i % 2 == 0) and rgb(150, 105, 60) or rgb(125, 85, 50), M.Wood, "Tronco")
		p = p * CFrame.new(0, 2.3, 0) * CFrame.Angles(curva, 0, 0)
	end
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		bloco(m, V3(2.4, 0.6, 9), p * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.3, -4.2) * CFrame.Angles(-0.35, 0, 0), rgb(60, 170, 70), M.Grass, "Folha")
		bloco(m, V3(1.6, 0.5, 4), p * CFrame.Angles(0, a + 0.5, 0) * CFrame.new(0, 0.8, -2) * CFrame.Angles(-0.1, 0, 0), rgb(90, 200, 90), M.Grass, "Folha")
	end
	for i = 0, 2 do
		bola(m, 1.4, p * CFrame.new(math.cos(i * 2) * 1, -0.8, math.sin(i * 2) * 1), rgb(120, 80, 40), M.SmoothPlastic, "Coco")
	end
	return m
end

return C
