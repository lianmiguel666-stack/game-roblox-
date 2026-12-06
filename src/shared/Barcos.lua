--[[
	Barcos  (ReplicatedStorage.Shared.Barcos)

	Monta o barco do jogador em estilo de blocos: casco em degraus com faixa pintada,
	proa em escada com figura na frente, convés de tábuas, popa alta com janelinhas e
	lanternas, mastro com cesto da gávea, vela listrada com emblema, vela da frente,
	timão de verdade, canhõezinhos, barris, caixotes e boia salva-vidas.

	Cada ilha tem as cores dela (Barcos.TEMAS). O VIP é dourado com vela roxa.

	Barcos.construir(cf, opts) -> model, banco
	  opts.vip       = true  -> barco dourado
	  opts.tema      = id da ilha (ex.: "Praia") para as cores
	  opts.ancorado  = true  -> peças ancoradas (barco parado de enfeite no porto)

	O servidor (Servicos/Transporte.lua) coloca a física por cima (Controle, Velocidade,
	Direcao). O cliente precisa das peças "Casco" (raiz) e "Leme" (VehicleSeat).
	A frente do barco é -Z.
]]

local Barcos = {}

local V3 = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material

local OURO = rgb(255, 205, 50)
local BRANCO = rgb(255, 255, 255)
local FERRO = rgb(45, 45, 55)
local MADEIRA = rgb(150, 100, 60)
local MADEIRA_CLARA = rgb(195, 145, 90)
local MADEIRA_ESC = rgb(100, 65, 40)

-- casco = cor pintada do casco, faixa = listra da borda, vela/vela2 = listras da vela, emblema = desenho na vela
Barcos.TEMAS = {
	Prado    = { casco = rgb(70, 140, 70), faixa = rgb(255, 220, 90), vela = rgb(250, 245, 230), vela2 = rgb(120, 200, 90), emblema = rgb(255, 210, 70) },
	Praia    = { casco = rgb(40, 140, 210), faixa = BRANCO, vela = rgb(255, 250, 240), vela2 = rgb(255, 120, 90), emblema = rgb(255, 200, 60) },
	Floresta = { casco = rgb(90, 70, 45), faixa = rgb(90, 170, 70), vela = rgb(235, 225, 190), vela2 = rgb(60, 120, 60), emblema = rgb(120, 200, 90) },
	Pantano  = { casco = rgb(70, 90, 60), faixa = rgb(170, 200, 80), vela = rgb(200, 210, 170), vela2 = rgb(110, 130, 80), emblema = rgb(180, 230, 90) },
	Deserto  = { casco = rgb(200, 140, 70), faixa = rgb(80, 160, 220), vela = rgb(250, 235, 200), vela2 = rgb(230, 170, 80), emblema = rgb(80, 160, 220) },
	Vulcao   = { casco = rgb(60, 45, 45), faixa = rgb(255, 110, 40), vela = rgb(70, 50, 50), vela2 = rgb(220, 70, 40), emblema = rgb(255, 160, 40) },
	Gelo     = { casco = rgb(230, 240, 250), faixa = rgb(90, 170, 240), vela = rgb(245, 250, 255), vela2 = rgb(150, 210, 255), emblema = rgb(90, 170, 240) },
	Cidade   = { casco = rgb(60, 70, 90), faixa = rgb(255, 200, 40), vela = rgb(240, 240, 245), vela2 = rgb(255, 200, 40), emblema = rgb(255, 80, 80) },
	Ceu      = { casco = rgb(250, 250, 255), faixa = rgb(255, 170, 210), vela = rgb(255, 255, 255), vela2 = rgb(170, 210, 255), emblema = rgb(255, 210, 90) },
	Abismo   = { casco = rgb(40, 30, 60), faixa = rgb(120, 255, 230), vela = rgb(50, 40, 75), vela2 = rgb(130, 80, 220), emblema = rgb(120, 255, 230) },
	Lua      = { casco = rgb(200, 200, 215), faixa = rgb(255, 220, 110), vela = rgb(240, 240, 250), vela2 = rgb(255, 220, 110), emblema = rgb(170, 130, 255) },
	Nebulosa = { casco = rgb(60, 30, 90), faixa = rgb(255, 120, 230), vela = rgb(90, 50, 140), vela2 = rgb(80, 230, 255), emblema = rgb(255, 120, 230) },
	Pirata   = { casco = rgb(110, 70, 40), faixa = rgb(30, 25, 30), vela = rgb(245, 238, 215), vela2 = rgb(30, 25, 30), emblema = rgb(30, 25, 30) },
	Doce     = { casco = rgb(255, 150, 190), faixa = BRANCO, vela = rgb(255, 250, 250), vela2 = rgb(120, 210, 255), emblema = rgb(255, 90, 140) },
}
Barcos.VIP = { casco = rgb(255, 200, 60), faixa = rgb(150, 60, 220), vela = rgb(150, 60, 220), vela2 = rgb(255, 215, 80), emblema = OURO }
Barcos.PADRAO = { casco = rgb(170, 60, 50), faixa = BRANCO, vela = rgb(250, 245, 235), vela2 = rgb(220, 60, 60), emblema = OURO }

local function escurecer(c, f) return c:Lerp(Color3.new(0, 0, 0), f or 0.25) end

function Barcos.construir(cf, opts)
	opts = opts or {}
	local T = opts.vip and Barcos.VIP or Barcos.TEMAS[opts.tema or ""] or Barcos.PADRAO
	local ancorado = opts.ancorado == true

	local m = Instance.new("Model")
	m.Name = "Barco"

	local raiz = Instance.new("Part")
	raiz.Name = "Casco"
	raiz.Size = V3(10, 2, 20)
	raiz.CFrame = cf
	raiz.Color = escurecer(T.casco, 0.35)
	raiz.Material = M.WoodPlanks
	raiz.Anchored = ancorado
	raiz.CustomPhysicalProperties = PhysicalProperties.new(0.3, 0.3, 0, 1, 1)
	raiz.Parent = m
	m.PrimaryPart = raiz

	local function prender(p, colide)
		p.Anchored = ancorado
		p.Massless = true
		p.CanCollide = colide == true
		if not colide then p.CanQuery = false end
		p.CastShadow = true
		p.Parent = m
		if not ancorado then
			local w = Instance.new("WeldConstraint")
			w.Part0 = raiz
			w.Part1 = p
			w.Parent = p
		end
		return p
	end
	-- b(tamanho, posição, cor, material, nome, colide, rotação)
	local function b(tam, off, cor, mat, nome, colide, rot)
		local p = Instance.new("Part")
		p.Size = tam
		p.CFrame = cf * CFrame.new(off) * (rot or CFrame.identity)
		p.Color = cor
		p.Material = mat or M.SmoothPlastic
		p.Name = nome or "Parte"
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		return prender(p, colide)
	end

	------------------------------------------------------------------
	-- CASCO: duas faixas em degrau (a de cima mais larga), listra na borda
	------------------------------------------------------------------
	for _, lado in ipairs({ -1, 1 }) do
		b(V3(1, 1.6, 20), V3(lado * 4.6, 0.2, 0), T.casco, M.WoodPlanks, "CascoBaixo", true)
		b(V3(1, 1.6, 20.6), V3(lado * 5.1, 1.8, 0), T.casco, M.WoodPlanks, "CascoCima", true)
		b(V3(0.12, 0.35, 20.2), V3(lado * 5.12, -0.35, 0), BRANCO, M.SmoothPlastic, "LinhaDagua")
		b(V3(1.4, 0.45, 21.2), V3(lado * 5.2, 2.8, -0.1), T.faixa, M.Wood, "Amurada", true)
		-- bolinhas de rebite na faixa de cima
		for k = -3, 3 do
			b(V3(0.1, 0.35, 0.35), V3(lado * 5.66, 1.8, k * 2.8), escurecer(T.casco, 0.35), M.Metal, "Rebite")
		end
	end
	------------------------------------------------------------------
	-- PROA em escada (cada degrau mais estreito e mais alto)
	------------------------------------------------------------------
	local degraus = { { 9, 3.2, -11 }, { 7, 3.5, -12.8 }, { 4.8, 3.8, -14.4 }, { 2.6, 4.1, -15.8 } }
	for i, d in ipairs(degraus) do
		b(V3(d[1], d[2], 2), V3(0, 0.9 + (d[2] - 3.2) / 2, d[3]), T.casco, M.WoodPlanks, "Proa", true)
		b(V3(d[1] + 0.3, 0.45, 2.1), V3(0, 0.9 + d[2] - 1.4 + (i - 1) * 0.15, d[3]), T.faixa, M.Wood, "ProaFaixa")
		b(V3(d[1] * 0.85, 0.2, 1.8), V3(0, 0.9 + d[2] - 1.85 + (i - 1) * 0.15, d[3]), MADEIRA_CLARA, M.WoodPlanks, "ConvesProa", true)
	end
	-- gurupés e figura de proa (cabecinha dourada de monstro)
	b(V3(0.5, 0.5, 5), V3(0, 3.6, -18), MADEIRA_ESC, M.Wood, "Gurupes", false, CFrame.Angles(0.3, 0, 0))
	b(V3(1.4, 1.4, 1.4), V3(0, 2.2, -17.2), opts.vip and OURO or T.emblema, M.Metal, "FiguraProa")
	for _, lado in ipairs({ -1, 1 }) do
		b(V3(0.35, 0.35, 0.12), V3(lado * 0.35, 2.4, -17.95), FERRO, M.SmoothPlastic, "OlhoFigura")
	end
	------------------------------------------------------------------
	-- CONVÉS: tábuas em dois tons
	------------------------------------------------------------------
	for k = -4, 4 do
		b(V3(1, 0.2, 19.4), V3(k * 1.02, 1.1, -0.2), (k % 2 == 0) and MADEIRA_CLARA or MADEIRA, M.WoodPlanks, "Tabua", true)
	end
	------------------------------------------------------------------
	-- POPA alta: tombadilho, parede com janelas e lanternas
	------------------------------------------------------------------
	b(V3(10.4, 1, 2.6), V3(0, 2.1, 8.9), MADEIRA, M.WoodPlanks, "Tombadilho", true)
	b(V3(10.6, 4.2, 1), V3(0, 2.7, 10.5), T.casco, M.WoodPlanks, "Popa", true)
	b(V3(11, 0.5, 1.3), V3(0, 4.95, 10.5), T.faixa, M.Wood, "PopaBorda")
	for _, x in ipairs({ -2.6, 0, 2.6 }) do
		b(V3(1.4, 1.2, 0.2), V3(x, 2.6, 11.05), rgb(255, 220, 120), M.Neon, "Janela")
		b(V3(1.6, 0.2, 0.25), V3(x, 3.3, 11.05), escurecer(T.casco, 0.4), M.Wood, "JanelaMoldura")
	end
	for _, x in ipairs({ -4.6, 4.6 }) do
		b(V3(0.35, 2.4, 0.35), V3(x, 6.3, 10.5), MADEIRA_ESC, M.Wood, "PosteLanterna")
		local lan = b(V3(0.8, 0.9, 0.8), V3(x, 7.8, 10.5), rgb(255, 210, 110), M.Neon, "Lanterna")
		b(V3(1, 0.25, 1), V3(x, 8.35, 10.5), FERRO, M.Metal, "LanternaTampa")
		local luz = Instance.new("PointLight")
		luz.Color = rgb(255, 200, 120)
		luz.Range = 14
		luz.Brightness = 1.2
		luz.Parent = lan
	end
	------------------------------------------------------------------
	-- MASTRO, cesto da gávea, vergas e velas
	------------------------------------------------------------------
	local zM = -2.5
	b(V3(0.9, 17, 0.9), V3(0, 9.5, zM), MADEIRA_ESC, M.Wood, "Mastro")
	b(V3(9.4, 0.5, 0.5), V3(0, 15.4, zM + 0.1), MADEIRA_ESC, M.Wood, "Verga")
	b(V3(8.4, 0.5, 0.5), V3(0, 5.6, zM + 0.1), MADEIRA_ESC, M.Wood, "Verga")
	-- cesto
	b(V3(2.6, 0.4, 2.6), V3(0, 16.6, zM), MADEIRA, M.WoodPlanks, "Gavea")
	for _, p in ipairs({ { 1.15, 0 }, { -1.15, 0 }, { 0, 1.15 }, { 0, -1.15 } }) do
		local largo = (p[1] == 0) and V3(2.6, 0.9, 0.3) or V3(0.3, 0.9, 2.6)
		b(largo, V3(p[1], 17.25, zM + p[2]), T.faixa, M.Wood, "GaveaBorda")
	end
	-- vela grande: 3 faixas listradas, a do meio estufada pra frente
	local listras = { { 14.1, 0.05 }, { 11.6, -0.35 }, { 9.1, -0.55 }, { 6.8, -0.3 } }
	for i, l in ipairs(listras) do
		local largura = 8.4 - math.abs(i - 2.5) * 0.4
		b(V3(largura, 2.5, 0.3), V3(0, l[1], zM - 0.6 + l[2]), (i % 2 == 1) and T.vela or T.vela2, M.Fabric, "Vela")
	end
	-- emblema na vela: estrela de 2 quadrados girados com miolo branco
	local zE = zM - 1.3
	b(V3(2.4, 2.4, 0.15), V3(0, 10.4, zE), T.emblema, M.SmoothPlastic, "Emblema", false, CFrame.Angles(0, 0, math.pi / 4))
	b(V3(2.4, 2.4, 0.15), V3(0, 10.4, zE - 0.02), T.emblema, M.SmoothPlastic, "Emblema")
	b(V3(1.1, 1.1, 0.16), V3(0, 10.4, zE - 0.05), opts.vip and rgb(150, 60, 220) or BRANCO, M.SmoothPlastic, "EmblemaMiolo")
	if opts.vip then
		-- coroinha dourada em cima do emblema
		for k = -1, 1 do
			b(V3(0.45, 0.8 - math.abs(k) * 0.2, 0.16), V3(k * 0.6, 12.2 - math.abs(k) * 0.1, zE - 0.05), OURO, M.Neon, "Coroa")
		end
	end
	-- vela da frente (triângulo em degraus, do mastro até o gurupés)
	for k = 0, 4 do
		local alto = 9 - k * 1.8
		b(V3(0.2, alto, 1.3), V3(0, 2.4 + alto / 2 + k * 0.35, zM - 2 - k * 1.3), (k % 2 == 0) and T.vela or T.vela2, M.Fabric, "VelaFrente")
	end
	-- cordas (fininhas) do topo do mastro até a proa e a popa
	local topoM = cf * CFrame.new(0, 17.8, zM)
	for _, alvo in ipairs({ V3(0, 3.8, -16.5), V3(4.8, 3, 7), V3(-4.8, 3, 7) }) do
		local a = topoM.Position
		local c = (cf * CFrame.new(alvo)).Position
		local corda = Instance.new("Part")
		corda.Name = "Corda"
		corda.Size = V3(0.12, 0.12, (c - a).Magnitude)
		corda.CFrame = CFrame.lookAt((a + c) / 2, c)
		corda.Color = rgb(200, 180, 140)
		corda.Material = M.Fabric
		prender(corda, false)
	end
	-- bandeira no topo
	b(V3(0.2, 1.4, 2.6), V3(0, 18.6, zM + 1.4), T.vela2, M.Fabric, "Bandeira")
	b(V3(0.22, 0.45, 2.62), V3(0, 18.6, zM + 1.4), T.faixa, M.Fabric, "BandeiraListra")
	------------------------------------------------------------------
	-- LEME (banco do piloto) e TIMÃO
	------------------------------------------------------------------
	local banco = Instance.new("VehicleSeat")
	banco.Name = "Leme"
	banco.HeadsUpDisplay = false
	banco.MaxSpeed = 0
	banco.Size = V3(3, 1, 3)
	banco.CFrame = cf * CFrame.new(0, 1.5, 6)
	banco.Color = MADEIRA_ESC
	banco.Material = M.Wood
	banco.TopSurface = Enum.SurfaceType.Smooth
	prender(banco, true)
	b(V3(0.6, 2.2, 0.6), V3(0, 2.3, 3.7), MADEIRA_ESC, M.Wood, "TimaoPe")
	local centro = V3(0, 3.8, 3.5)
	b(V3(0.7, 0.7, 0.5), centro, OURO, M.Metal, "Timao")
	for k = 0, 3 do
		b(V3(0.22, 3.0, 0.22), centro, MADEIRA, M.Wood, "TimaoRaio", false, CFrame.Angles(0, 0, k * math.pi / 4))
	end
	for k = 0, 7 do
		local a = k * math.pi / 4
		b(V3(0.55, 0.32, 0.3), centro + V3(math.cos(a) * 1.15, math.sin(a) * 1.15, 0), MADEIRA_CLARA, M.Wood, "TimaoAro", false, CFrame.Angles(0, 0, a + math.pi / 2))
		b(V3(0.3, 0.3, 0.3), centro + V3(math.cos(a) * 1.65, math.sin(a) * 1.65, 0), MADEIRA_ESC, M.Wood, "TimaoPino")
	end
	------------------------------------------------------------------
	-- ENFEITES DO CONVÉS: canhõezinhos, barris, caixotes, boia, âncora
	------------------------------------------------------------------
	for _, lado in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -6, 1 }) do
			b(V3(1.4, 0.8, 1.6), V3(lado * 3.9, 1.6, z), MADEIRA_ESC, M.Wood, "Carreta")
			b(V3(2.2, 0.75, 0.75), V3(lado * 4.9, 2.3, z), FERRO, M.Metal, "Canhao")
			b(V3(0.3, 0.95, 0.95), V3(lado * 6.0, 2.3, z), escurecer(FERRO, 0.3), M.Metal, "CanhaoBoca")
		end
		-- boia salva-vidas pendurada do lado de fora
		local zB = 5.5
		for k = 0, 3 do
			local a = k * math.pi / 2
			b(V3(0.3, 0.55, 1.4), V3(lado * 5.85, 1.8 + math.sin(a) * 0.8, zB + math.cos(a) * 0.8), (k % 2 == 0) and rgb(240, 60, 50) or BRANCO, M.SmoothPlastic, "Boia",
				false, CFrame.Angles(a, 0, 0))
		end
	end
	b(V3(1.3, 1.7, 1.3), V3(3.4, 2.05, -8.6), MADEIRA, M.Wood, "Barril")
	b(V3(1.4, 0.2, 1.4), V3(3.4, 2.55, -8.6), FERRO, M.Metal, "BarrilAro")
	b(V3(1.4, 0.2, 1.4), V3(3.4, 1.55, -8.6), FERRO, M.Metal, "BarrilAro")
	b(V3(1.6, 1.6, 1.6), V3(-3.3, 2, -8.4), MADEIRA_CLARA, M.WoodPlanks, "Caixote")
	b(V3(1.1, 1.1, 1.1), V3(-3.1, 3.35, -8.2), MADEIRA, M.WoodPlanks, "Caixote", false, CFrame.Angles(0, 0.4, 0))
	-- âncora presa na lateral da proa
	b(V3(0.25, 1.8, 0.4), V3(-4.6, 1.6, -9.3), FERRO, M.Metal, "Ancora")
	b(V3(0.25, 0.35, 1.6), V3(-4.6, 0.8, -9.3), FERRO, M.Metal, "Ancora")
	b(V3(0.25, 0.5, 0.5), V3(-4.6, 2.6, -9.3), FERRO, M.Metal, "AncoraArgola", false, CFrame.Angles(math.pi / 4, 0, 0))

	m:SetAttribute("Tema", opts.vip and "VIP" or (opts.tema or "Padrao"))
	return m, banco
end

return Barcos
