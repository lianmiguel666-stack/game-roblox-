--[[
	Castelos  (ReplicatedStorage.Shared.Castelos)

	Castelos de blocos, um por ilha, com o tema da ilha (cor da pedra, do telhado e da bandeira).
		local Castelos = require(ReplicatedStorage.Shared.Castelos)
		local modelo, info = Castelos.construir(pai, cframe, "Prado")
	O cframe é o meio do castelo NO CHÃO; o portão fica virado para a frente do cframe (-Z).
	info.topo   = posição em cima da torre central (onde aparece o Baú do Castelo)
	info.raio   = raio aproximado (para aplainar o chão e proteger os blocos)

	Dá para entrar pelo portão, subir a escada até a muralha, andar por cima dela
	e subir a escada em volta da torre central até o topo.
]]

local Castelos = {}

local V3 = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material

-- pedra, pedra escura, telhado, bandeira, material da pedra, material do telhado, nome
Castelos.TEMAS = {
	Prado = { rgb(175, 175, 185), rgb(120, 120, 135), rgb(210, 60, 55), rgb(255, 205, 60), M.Cobblestone, M.Slate, "Castelo do Rei Queijo" },
	Praia = { rgb(235, 210, 150), rgb(200, 165, 105), rgb(60, 160, 240), rgb(255, 120, 80), M.Sandstone, M.SmoothPlastic, "Castelo de Areia Gigante" },
	Floresta = { rgb(120, 135, 105), rgb(80, 95, 70), rgb(55, 130, 60), rgb(240, 220, 90), M.Cobblestone, M.Grass, "Fortaleza da Copa" },
	Pantano = { rgb(95, 100, 80), rgb(60, 65, 50), rgb(130, 70, 170), rgb(150, 240, 90), M.Slate, M.Slate, "Castelo da Bruxa Lodo" },
	Deserto = { rgb(225, 180, 110), rgb(185, 140, 80), rgb(255, 200, 60), rgb(70, 160, 230), M.Sandstone, M.Metal, "Palácio das Dunas" },
	Vulcao = { rgb(70, 60, 60), rgb(40, 35, 35), rgb(255, 100, 30), rgb(255, 210, 60), M.Basalt, M.Neon, "Forte Brasa" },
	Gelo = { rgb(200, 235, 255), rgb(150, 200, 235), rgb(250, 250, 255), rgb(90, 170, 255), M.Glacier, M.Snow, "Castelo de Gelo" },
	Cidade = { rgb(110, 115, 135), rgb(70, 72, 90), rgb(0, 230, 220), rgb(255, 60, 200), M.Concrete, M.Neon, "Torre Neon" },
	Ceu = { rgb(250, 248, 240), rgb(220, 215, 205), rgb(255, 205, 60), rgb(120, 200, 255), M.Marble, M.Neon, "Castelo nas Nuvens" },
	Abismo = { rgb(60, 50, 75), rgb(35, 28, 45), rgb(150, 60, 255), rgb(200, 120, 255), M.Slate, M.Neon, "Cidadela Sombria" },
	Pirata = { rgb(150, 140, 125), rgb(105, 75, 50), rgb(40, 35, 40), rgb(230, 40, 50), M.Cobblestone, M.WoodPlanks, "Forte Caveira" },
	Doce = { rgb(205, 140, 80), rgb(150, 95, 55), rgb(255, 130, 180), rgb(130, 230, 200), M.SmoothPlastic, M.SmoothPlastic, "Castelo de Biscoito" },
}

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

local function tocha(pai, cf)
	bloco(pai, V3(0.8, 2.4, 0.8), cf, rgb(90, 60, 35), M.Wood, "Tocha")
	local fogo = bloco(pai, V3(1, 1, 1), cf * CFrame.new(0, 1.7, 0) * CFrame.Angles(0.5, 0.6, 0), rgb(255, 150, 40), M.Neon, "Fogo")
	fogo.CanCollide = false
	local l = Instance.new("PointLight")
	l.Color = rgb(255, 170, 80)
	l.Range = 18
	l.Brightness = 1.6
	l.Parent = fogo
end

-- ameias: os "dentinhos" em cima das muralhas e torres
local function ameias(pai, cf, comprimento, cor, mat)
	local n = math.floor(comprimento / 4)
	for i = 0, n - 1 do
		local x = -comprimento / 2 + 2 + i * 4
		if i % 2 == 0 then
			bloco(pai, V3(2, 2, 1.2), cf * CFrame.new(x, 1, 0), cor, mat, "Ameia")
		end
	end
end

local function bandeira(pai, cf, cor, alt)
	bloco(pai, V3(0.4, alt, 0.4), cf * CFrame.new(0, alt / 2, 0), rgb(90, 70, 50), M.Wood, "Mastro")
	local b = bloco(pai, V3(0.2, 2.6, 4), cf * CFrame.new(0, alt - 1.6, 2.1), cor, M.Fabric, "Bandeira")
	b.CanCollide = false
	return b
end

-- telhado em degraus (pirâmide de blocos)
local function telhado(pai, cf, lado, cor, mat, degraus)
	for i = 0, degraus - 1 do
		local l = lado * (1 - i / degraus)
		local cor2 = (i % 2 == 0) and cor or cor:Lerp(Color3.new(0, 0, 0), 0.15)
		bloco(pai, V3(l, 2, l), cf * CFrame.new(0, 1 + i * 2, 0), cor2, mat, "Telhado")
	end
	return cf * CFrame.new(0, degraus * 2, 0)
end

local function torre(pai, cf, lado, altura, t)
	local pedra, escura, telha, band, matP, matT = t[1], t[2], t[3], t[4], t[5], t[6]
	local m = modelo(pai, "Torre")
	bloco(m, V3(lado, altura, lado), cf * CFrame.new(0, altura / 2, 0), pedra, matP, "Corpo")
	-- faixas e janelinhas
	for y = 6, altura - 4, 7 do
		bloco(m, V3(lado + 0.4, 1, lado + 0.4), cf * CFrame.new(0, y, 0), escura, matP, "Faixa")
		for _, r in ipairs({ 0, math.pi / 2, math.pi, -math.pi / 2 }) do
			bloco(m, V3(1.6, 2.6, 0.4), cf * CFrame.Angles(0, r, 0) * CFrame.new(0, y + 2.2, -lado / 2 - 0.1), rgb(30, 25, 40), M.SmoothPlastic, "Janela")
		end
	end
	-- coroa com ameias
	local topo = cf * CFrame.new(0, altura, 0)
	bloco(m, V3(lado + 2, 1.2, lado + 2), topo * CFrame.new(0, 0.6, 0), escura, matP, "Coroa")
	for _, r in ipairs({ 0, math.pi / 2, math.pi, -math.pi / 2 }) do
		ameias(m, topo * CFrame.Angles(0, r, 0) * CFrame.new(0, 1.2, -(lado + 2) / 2 + 0.6), lado + 2, pedra, matP)
	end
	local ponta = telhado(m, topo * CFrame.new(0, 1.2, 0), lado - 2, telha, matT, 4)
	bandeira(m, ponta, band, 7)
	return m
end

function Castelos.construir(pai, cf, temaId, opts)
	opts = opts or {}
	local t = Castelos.TEMAS[temaId] or Castelos.TEMAS.Prado
	local pedra, escura, telha, band, matP, matT, nome = t[1], t[2], t[3], t[4], t[5], t[6], t[7]
	local m = modelo(pai, "Castelo_" .. temaId)
	m:SetAttribute("Nome", nome)
	local L = 60 -- lado do pátio
	local H = 16 -- altura da muralha
	local E = 4 -- espessura da muralha (dá para andar em cima)
	local TL, TH = 12, 26 -- torres dos cantos

	-- piso do pátio
	bloco(m, V3(L, 1, L), cf * CFrame.new(0, 0.5, 0), escura, matP, "Patio")
	bloco(m, V3(12, 1.05, L * 0.55), cf * CFrame.new(0, 0.55, -L * 0.2), pedra, matP, "Caminho")

	-- muralhas (a da frente tem o portão)
	local lados = { { 0, "Frente" }, { math.pi / 2, "Esquerda" }, { math.pi, "Fundo" }, { -math.pi / 2, "Direita" } }
	for _, ld in ipairs(lados) do
		local r = ld[1]
		local base = cf * CFrame.Angles(0, r, 0) * CFrame.new(0, 0, -L / 2 + E / 2)
		local comp = L - TL -- entre as torres
		if ld[2] == "Frente" then
			local vao = 12
			local pedaco = (comp - vao) / 2
			for _, s in ipairs({ -1, 1 }) do
				bloco(m, V3(pedaco, H, E), base * CFrame.new(s * (vao / 2 + pedaco / 2), H / 2, 0), pedra, matP, "Muralha")
			end
			-- arco por cima do portão
			bloco(m, V3(vao, H - 12, E), base * CFrame.new(0, 12 + (H - 12) / 2, 0), pedra, matP, "Arco")
			bloco(m, V3(vao + 2, 1.2, E + 0.6), base * CFrame.new(0, 12.6, 0), escura, matP, "Verga")
			-- grade levantada (enfeite, não bloqueia)
			for i = -2, 2 do
				local g = bloco(m, V3(0.5, 3, 0.5), base * CFrame.new(i * 2.3, 10.5, -E / 2 + 0.4), rgb(60, 60, 70), M.Metal, "Grade")
				g.CanCollide = false
			end
			-- ponte levadiça abaixada
			bloco(m, V3(vao - 1, 0.8, 14), base * CFrame.new(0, 0.4, -E / 2 - 7), rgb(130, 85, 50), M.WoodPlanks, "PonteLevadica")
			for _, s in ipairs({ -1, 1 }) do
				local c = bloco(m, V3(0.3, 0.3, 15), base * CFrame.new(s * 5, 7, -E / 2 - 6) * CFrame.Angles(math.rad(-28), 0, 0), rgb(70, 70, 80), M.Metal, "Corrente")
				c.CanCollide = false
				tocha(m, base * CFrame.new(s * 8.5, 7, -E / 2 - 0.8))
			end
			-- placa com o nome
			local placa = bloco(m, V3(14, 3, 0.6), base * CFrame.new(0, H + 3.5, -E / 2 - 0.4), escura, matP, "PlacaCastelo")
			placa:SetAttribute("Texto", nome)
		else
			bloco(m, V3(comp, H, E), base * CFrame.new(0, H / 2, 0), pedra, matP, "Muralha")
		end
		-- faixa de pedra escura e ameias
		bloco(m, V3(comp, 1, E + 0.4), base * CFrame.new(0, H - 3, 0), escura, matP, "Faixa")
		ameias(m, base * CFrame.new(0, H, -E / 2 + 0.6), comp, pedra, matP) -- só do lado de fora: por dentro fica livre para andar
		-- estandartes para fora
		if ld[2] ~= "Frente" then
			for _, s in ipairs({ -1, 1 }) do
				local e = bloco(m, V3(4, 7, 0.3), base * CFrame.new(s * comp / 4, H - 6.5, -E / 2 - 0.25), band, M.Fabric, "Estandarte")
				e.CanCollide = false
				bloco(m, V3(1.2, 1.2, 0.35), e.CFrame * CFrame.new(0, 0.8, -0.05), telha, M.SmoothPlastic, "Emblema").CanCollide = false
			end
		end
	end

	-- torres dos cantos
	for _, c in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		torre(m, cf * CFrame.new(c[1] * (L / 2 - TL / 2), 0, c[2] * (L / 2 - TL / 2)), TL, TH, t)
	end

	-- escada do pátio até a muralha (encostada na muralha da esquerda, por dentro)
	local degraus = 13
	local sobe = H / degraus
	for i = 1, degraus do
		local z = 16 - i * 2.2
		bloco(m, V3(4, i * sobe, 2.2), cf * CFrame.new(-L / 2 + E + 2, i * sobe / 2, z), pedra, matP, "Degrau")
	end

	-- torre central (o "castelo" de verdade)
	local KL, KH = 22, 34
	local kcf = cf * CFrame.new(0, 0, 8)
	bloco(m, V3(KL, KH, KL), kcf * CFrame.new(0, KH / 2, 0), pedra, matP, "TorreCentral")
	for y = 7, KH - 5, 8 do
		bloco(m, V3(KL + 0.6, 1.2, KL + 0.6), kcf * CFrame.new(0, y, 0), escura, matP, "Faixa")
		for _, r in ipairs({ 0, math.pi / 2, math.pi, -math.pi / 2 }) do
			for _, x in ipairs({ -5, 5 }) do
				local j = bloco(m, V3(2.2, 3.4, 0.4), kcf * CFrame.Angles(0, r, 0) * CFrame.new(x, y + 2.8, -KL / 2 - 0.1), rgb(255, 210, 120), M.Neon, "Janela")
				j.Transparency = 0.25
			end
		end
	end
	-- porta grande da torre central (enfeite)
	bloco(m, V3(7, 10, 0.6), kcf * CFrame.new(0, 5, -KL / 2 - 0.2), rgb(110, 70, 40), M.WoodPlanks, "Porta")
	bloco(m, V3(8, 1, 0.8), kcf * CFrame.new(0, 10.4, -KL / 2 - 0.3), escura, matP, "VergaPorta")
	-- escada em volta da torre central até o topo
	local sobeT = 1.2
	local passos = math.floor(KH / sobeT)
	local ladoEsc = KL + 4
	local ordem = { math.pi / 2, 0, -math.pi / 2, math.pi } -- sobe girando em volta da torre, sem pular
	for i = 1, passos do
		local d = (i - 1) * 2.6 -- anda 2.6 studs por degrau
		local lado = math.floor(d / ladoEsc) % 4
		local ao = d % ladoEsc - ladoEsc / 2
		bloco(m, V3(3.2, 0.8, 3.4), kcf * CFrame.Angles(0, ordem[lado + 1], 0) * CFrame.new(ao, i * sobeT, -KL / 2 - 1.7), escura, matP, "DegrauTorre")
	end
	-- topo da torre central: plataforma com ameias, mastro e telhado pequeno no meio
	local topo = kcf * CFrame.new(0, KH, 0)
	bloco(m, V3(KL + 3, 1.2, KL + 3), topo * CFrame.new(0, 0.6, 0), escura, matP, "TopoTorre")
	for _, r in ipairs({ 0, math.pi / 2, math.pi }) do -- o lado +X fica aberto: é onde a escada chega
		ameias(m, topo * CFrame.Angles(0, r, 0) * CFrame.new(0, 1.2, -(KL + 3) / 2 + 0.6), KL + 3, pedra, matP)
	end
	local miniTopo = topo * CFrame.new(-KL / 4, 1.2, KL / 4)
	bloco(m, V3(8, 6, 8), miniTopo * CFrame.new(0, 3, 0), pedra, matP, "Torrinha")
	local ponta = telhado(m, miniTopo * CFrame.new(0, 6, 0), 9, telha, matT, 4)
	local b = bandeira(m, ponta, band, 10)
	b.Size = V3(0.2, 3.4, 6)
	b.CFrame = ponta * CFrame.new(0, 8, 3.1)
	-- tochas no pátio
	for _, p in ipairs({ { -10, -16 }, { 10, -16 }, { -14, 2 }, { 14, 2 } }) do
		tocha(m, cf * CFrame.new(p[1], 2.2, p[2]))
	end

	local info = {
		topo = (topo * CFrame.new(KL / 4, 1.2, -KL / 4)).Position,
		raio = L * 0.75,
		nome = nome,
		placa = m:FindFirstChild("PlacaCastelo", true),
	}
	return m, info
end

return Castelos
