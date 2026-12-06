--[[
	Caprichados  (ReplicatedStorage.Shared.Caprichados)

	Modelos mais bonitos, no mesmo estilo de blocos do resto do jogo:
	  • Caprichados.ovo(pai, cf, cor, opts)        ovo gigante em camadas, com faixa em zigue-zague e pintinhas
	  • Caprichados.barracaOvo(pai, cf, cor, opts) barraca do ovo: pedestal com ninho, toldo listrado e ovinhos
	  • Caprichados.bau(pai, cf, opts)             baú com tábuas, cantoneiras, tampa arredondada e cadeado
	                                               (opts.dourado, opts.aberto, opts.escala)
	  • Caprichados.casa(pai, cf, rng, corParede)  3 tipos de casa: chalé, sobrado e cabana de troncos

	O cframe é sempre o ponto NO CHÃO; a frente é o -Z.

	Peças que se mexem juntas (ovo que flutua, tampa do baú) ficam SOLDADAS numa peça
	ancorada principal: mexer o CFrame dessa peça leva o resto junto.
]]

local C = {}

local V3 = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
local BRANCO = rgb(255, 255, 255)
local PRETO = rgb(25, 20, 30)
local OURO = rgb(255, 205, 50)
local OURO_ESC = rgb(205, 145, 30)
local FERRO = rgb(70, 72, 82)

local function tom(c, f)
	return f >= 0 and c:Lerp(BRANCO, f) or c:Lerp(Color3.new(0, 0, 0), -f)
end

local function modelo(pai, nome)
	local m = Instance.new("Model")
	m.Name = nome
	if pai then
		m.Parent = pai
	end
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

-- peça que vai junto com a peça principal (solta + soldada)
local function grudar(p, principal)
	p.Anchored = false
	p.CanCollide = false
	p.Massless = true
	local w = Instance.new("WeldConstraint")
	w.Part0 = principal
	w.Part1 = p
	w.Parent = p
	return p
end

local function cilindroDeitado(pai, comprimento, diametro, cf, cor, mat, nome)
	-- eixo do cilindro do Roblox é o X
	local p = bloco(pai, V3(comprimento, diametro, diametro), cf, cor, mat, nome)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function luz(p, cor, alcance, brilho)
	local l = Instance.new("PointLight")
	l.Color = cor
	l.Range = alcance or 12
	l.Brightness = brilho or 1.2
	l.Parent = p
	return l
end

---------------------------------------------------------------------
-- OVO GIGANTE
---------------------------------------------------------------------
-- raio do ovo na altura t (0 = base, 1 = topo): mais largo embaixo, pontudinho em cima
local function raioOvo(t)
	local base = math.sqrt(math.max(0, 1 - (2 * t - 1) ^ 2))
	return base * (1.08 - 0.32 * t)
end

-- opts: altura (padrão 7), corDetalhe, semEnfeite
-- Devolve o Model e a peça principal ("OvoGigante", ancorada; o resto vai soldado nela)
function C.ovo(pai, cf, cor, opts)
	opts = opts or {}
	local H = opts.altura or 7
	local R = H * 0.36
	local m = modelo(pai, opts.nome or "Ovo")
	cor = cor or rgb(255, 240, 210)
	local det = opts.corDetalhe or tom(cor, -0.12) -- faixa com a cor forte da ilha
	cor = tom(cor, 0.4) -- casca clarinha (cor pastel)
	local camadas = 15
	local h = H / camadas
	-- núcleo: peça principal invisível no meio (é ela que flutua/gira)
	local nucleo = bloco(m, V3(R * 1.2, H * 0.8, R * 1.2), cf * CFrame.new(0, H / 2, 0), cor, M.SmoothPlastic, "OvoGigante")
	nucleo.Transparency = 1
	nucleo.CanCollide = false
	local function add(tam, off, c, mat, nome)
		return grudar(bloco(m, tam, cf * CFrame.new(off), c, mat, nome or "Casca"), nucleo)
	end
	for i = 0, camadas - 1 do
		local t = (i + 0.5) / camadas
		local r = R * raioOvo(t)
		if r > 0.15 then
			local y = (i + 0.5) * h
			-- duas faixas com a cor da ilha; base um pouco mais escura
			local c = (i <= 1) and tom(cor, -0.08) or cor
			if i == 6 or i == 8 then
				c = det
			end
			-- "cruz" de 3 blocos deixa a camada redondinha vista de cima
			add(V3(2 * r, h, 2 * r * 0.62), V3(0, y, 0), c)
			add(V3(2 * r * 0.62, h, 2 * r), V3(0, y, 0), c)
			add(V3(2 * r * 0.86, h, 2 * r * 0.86), V3(0, y, 0), c)
		end
	end
	if not opts.semEnfeite then
		-- pintinhas coloridas nas 4 faces
		local pintas = { { 0.25, 0 }, { 0.32, 1.6 }, { 0.72, 0.8 }, { 0.78, 2.4 }, { 0.2, 3.3 }, { 0.68, 4.1 }, { 0.3, 4.9 }, { 0.8, 5.6 } }
		for idx, p in ipairs(pintas) do
			local t, a = p[1], p[2]
			local r = R * raioOvo(t)
			local d = r * 0.98
			local tam = (idx % 2 == 0) and 0.55 or 0.75
			grudar(bloco(m, V3(tam, tam, 0.25), cf * CFrame.new(0, t * H, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -d), det, M.SmoothPlastic, "Pinta"), nucleo)
		end
		-- estrelinha dourada em cima
		local topo = H + 0.15
		add(V3(0.5, 0.5, 0.5), V3(0, topo, 0), OURO, M.Neon, "Estrela")
		add(V3(1.3, 0.25, 0.25), V3(0, topo, 0), OURO, M.Neon, "Estrela")
		add(V3(0.25, 1.3, 0.25), V3(0, topo, 0), OURO, M.Neon, "Estrela")
	end
	m.PrimaryPart = nucleo
	return m, nucleo
end

---------------------------------------------------------------------
-- BARRACA DO OVO (pedestal com ninho + toldo + ovinhos de raridade)
---------------------------------------------------------------------
-- opts: corToldo. Devolve model, nucleoDoOvo, peçaDoPedestal
function C.barracaOvo(pai, cf, cor, opts)
	opts = opts or {}
	local m = modelo(pai, opts.nome or "BarracaOvo")
	local pedra = rgb(120, 118, 130)
	local pedraEsc = rgb(85, 82, 95)
	local madeira = rgb(140, 95, 55)
	local madeiraEsc = rgb(95, 62, 36)
	local toldo = opts.corToldo or tom(cor, -0.1)

	-- piso de pedras em xadrez
	for x = -2, 2 do
		for z = -2, 2 do
			if math.abs(x) + math.abs(z) <= 3 then
				local c = ((x + z) % 2 == 0) and pedra or tom(pedra, 0.12)
				bloco(m, V3(2.4, 0.4, 2.4), cf * CFrame.new(x * 2.4, 0.2, z * 2.4), c, M.Slate, "Piso")
			end
		end
	end
	-- pedestal octogonal em 2 degraus com friso dourado
	local ped = bloco(m, V3(6.4, 1.2, 4.2), cf * CFrame.new(0, 1, 0), pedraEsc, M.Slate, "Pedestal")
	bloco(m, V3(4.2, 1.2, 6.4), cf * CFrame.new(0, 1, 0), pedraEsc, M.Slate, "Pedestal")
	bloco(m, V3(5.6, 1.2, 5.6), cf * CFrame.new(0, 1, 0), pedraEsc, M.Slate, "Pedestal")
	bloco(m, V3(5, 0.9, 3.4), cf * CFrame.new(0, 2.05, 0), pedra, M.Slate, "Pedestal")
	bloco(m, V3(3.4, 0.9, 5), cf * CFrame.new(0, 2.05, 0), pedra, M.Slate, "Pedestal")
	bloco(m, V3(4.4, 0.9, 4.4), cf * CFrame.new(0, 2.05, 0), pedra, M.Slate, "Pedestal")
	bloco(m, V3(4.6, 0.2, 4.6), cf * CFrame.new(0, 2.55, 0), OURO, M.Metal, "Friso")
	-- cristais brilhando nos 4 cantos do pedestal
	for _, q in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		local c = bloco(m, V3(0.6, 1.4, 0.6), cf * CFrame.new(q[1] * 2.5, 2.2, q[2] * 2.5) * CFrame.Angles(0, math.rad(45), math.rad(12 * q[1])), cor, M.Neon, "Cristal")
		c.CanCollide = false
	end
	-- ninho de gravetos
	for k = 0, 13 do
		local a = k / 14 * math.pi * 2
		local r = 2.0
		bloco(m, V3(1.7, 0.45, 0.45), cf * CFrame.new(math.cos(a) * r, 2.85 + (k % 2) * 0.25, math.sin(a) * r) * CFrame.Angles(0, -a + math.pi / 2 + 0.3, (k % 3 - 1) * 0.15),
			(k % 2 == 0) and madeira or madeiraEsc, M.Wood, "Graveto")
	end
	bloco(m, V3(3.2, 0.35, 3.2), cf * CFrame.new(0, 2.75, 0), rgb(230, 200, 110), M.Grass, "Palha")

	-- ovo gigante
	local ovoM, nucleo = C.ovo(m, cf * CFrame.new(0, 2.9, 0), cor, { altura = 6.6, nome = "OvoGigante_Modelo" })

	-- toldo: 4 postes listrados + telhado em listras inclinadas
	local alturaPoste = 12.5
	for _, q in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		local x, z = q[1] * 5.4, q[2] * 5.4
		bloco(m, V3(0.8, alturaPoste, 0.8), cf * CFrame.new(x, alturaPoste / 2 + 0.4, z), madeira, M.Wood, "Poste")
		for k = 1, 3 do
			bloco(m, V3(0.85, 0.5, 0.85), cf * CFrame.new(x, k * 2.8, z), toldo, M.SmoothPlastic, "Faixa")
		end
		bloco(m, V3(1.2, 0.5, 1.2), cf * CFrame.new(x, 0.65, z), pedraEsc, M.Slate, "Sapata")
	end
	for i = -3, 3 do
		local c = (i % 2 == 0) and toldo or BRANCO
		for _, lado in ipairs({ -1, 1 }) do
			bloco(m, V3(1.7, 0.4, 6.6), cf * CFrame.new(i * 1.7, alturaPoste + 1.2, lado * 3.1) * CFrame.Angles(lado * 0.38, 0, 0), c, M.Fabric, "Toldo")
		end
		-- franjinha
		for _, lado in ipairs({ -1, 1 }) do
			bloco(m, V3(1.7, 0.8, 0.2), cf * CFrame.new(i * 1.7, alturaPoste - 0.4, lado * 6.2), c, M.Fabric, "Franja")
		end
	end
	bloco(m, V3(12.4, 0.5, 0.5), cf * CFrame.new(0, alturaPoste + 2.4, 0), madeiraEsc, M.Wood, "Cumeeira")
	-- placa de madeira com ovinho pintado
	local placa = bloco(m, V3(5, 1.8, 0.3), cf * CFrame.new(0, alturaPoste + 0.5, -6.45), madeira, M.Wood, "Placa")
	bloco(m, V3(5.3, 0.25, 0.4), placa.CFrame * CFrame.new(0, 1, 0), madeiraEsc, M.Wood, "Moldura")
	bloco(m, V3(5.3, 0.25, 0.4), placa.CFrame * CFrame.new(0, -1, 0), madeiraEsc, M.Wood, "Moldura")
	bloco(m, V3(0.8, 1.1, 0.1), placa.CFrame * CFrame.new(-1.6, 0, -0.18), cor, M.SmoothPlastic, "Desenho")
	bloco(m, V3(0.5, 0.25, 0.1), placa.CFrame * CFrame.new(-1.6, 0.1, -0.2), tom(cor, -0.35), M.SmoothPlastic, "Desenho")
	for k = 0, 2 do
		bloco(m, V3(0.5, 0.5, 0.1), placa.CFrame * CFrame.new(0 + k * 0.85, 0, -0.18), OURO, M.Neon, "Estrelinha")
	end

	-- mesinhas laterais com ovinhos de raridade (comum, raro, lendário)
	local ovinhos = { rgb(245, 240, 230), rgb(90, 170, 255), rgb(190, 110, 255), rgb(255, 200, 60) }
	for idx, lado in ipairs({ -1, 1 }) do
		local mesa = cf * CFrame.new(lado * 8.4, 0, -1)
		bloco(m, V3(3.2, 0.4, 2.4), mesa * CFrame.new(0, 2.4, 0), madeira, M.Wood, "Mesa")
		for _, q in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
			bloco(m, V3(0.35, 2.2, 0.35), mesa * CFrame.new(q[1] * 1.3, 1.1, q[2] * 0.9), madeiraEsc, M.Wood, "PeMesa")
		end
		for k = 0, 1 do
			local c = ovinhos[(idx - 1) * 2 + k + 1]
			C.ovo(m, mesa * CFrame.new((k - 0.5) * 1.4, 2.6, 0), c, { altura = 1.5, semEnfeite = true, nome = "Ovinho" })
		end
	end
	m.PrimaryPart = ped
	return m, nucleo, ovoM
end

---------------------------------------------------------------------
-- BAÚ
---------------------------------------------------------------------
-- opts: dourado, aberto, escala (padrão 1 = 4 x 3 studs), nome
-- Peças com nome: "Base" (PrimaryPart), "Tampa" (dobradiça ancorada; a tampa toda vai soldada nela),
-- "Fechadura". Para abrir: tampa.CFrame * CFrame.Angles(math.rad(105), 0, 0)
function C.bau(pai, cf, opts)
	opts = opts or {}
	local s = opts.escala or 1
	local m = modelo(pai, opts.nome or (opts.dourado and "BauDourado" or "Bau"))
	local dour = opts.dourado
	local mad = dour and rgb(255, 196, 55) or rgb(150, 95, 52)
	local madE = dour and rgb(225, 150, 30) or rgb(110, 68, 36)
	local met = dour and rgb(250, 250, 255) or rgb(255, 200, 70)
	local metE = dour and rgb(150, 220, 255) or OURO_ESC
	local matMad = dour and M.SmoothPlastic or M.WoodPlanks
	local W, D, Hb = 4 * s, 3 * s, 2.2 * s
	local function b(pai2, tam, off, cor, mat, nome)
		return bloco(pai2, tam, cf * CFrame.new(off), cor, mat, nome)
	end
	-- caixa
	local base = b(m, V3(W, Hb, D), V3(0, Hb / 2, 0), mad, matMad, "Base")
	-- tábuas (frisos escuros na horizontal)
	for _, y in ipairs({ 0.75, 1.5 }) do
		b(m, V3(W + 0.04, 0.1 * s, D + 0.04), V3(0, y * s, 0), madE, matMad, "Friso")
	end
	-- rodapé de metal e cantoneiras
	b(m, V3(W + 0.15, 0.3 * s, D + 0.15), V3(0, 0.15 * s, 0), FERRO, M.Metal, "Rodape")
	for _, q in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		b(m, V3(0.42 * s, Hb + 0.05, 0.42 * s), V3(q[1] * (W / 2 - 0.12 * s), Hb / 2, q[2] * (D / 2 - 0.12 * s)), met, M.Metal, "Cantoneira")
		b(m, V3(0.18 * s, 0.18 * s, 0.1 * s), V3(q[1] * (W / 2 - 0.12 * s), Hb * 0.8, q[2] * (D / 2 + 0.06 * s)), metE, M.Metal, "Rebite")
	end
	-- cintas verticais
	for _, x in ipairs({ -1.15, 1.15 }) do
		b(m, V3(0.4 * s, Hb + 0.02, D + 0.12), V3(x * s, Hb / 2, 0), met, M.Metal, "Cinta")
	end

	-- dobradiça (peça ancorada) no canto de trás, em cima
	local hingeCF = cf * CFrame.new(0, Hb, D / 2)
	-- aberto: já monta a tampa girada na dobradiça (antes de soldar)
	local giro = opts.aberto and (hingeCF * CFrame.Angles(math.rad(105), 0, 0) * hingeCF:Inverse()) or CFrame.new()
	local tampa = bloco(m, V3(W, 0.2 * s, 0.2 * s), giro * hingeCF, metE, M.Metal, "Tampa")
	tampa.Transparency = 1
	tampa.CanCollide = false
	local function lid(tam, off, cor, mat, nome) -- off relativo à base (como se fechado)
		return grudar(bloco(m, tam, giro * cf * CFrame.new(off), cor, mat, nome or "TampaParte"), tampa)
	end
	-- tampa arredondada em 3 degraus
	lid(V3(W + 0.1, 0.55 * s, D + 0.1), V3(0, Hb + 0.275 * s, 0), mad, matMad)
	lid(V3(W + 0.1, 0.45 * s, D * 0.8), V3(0, Hb + 0.775 * s, 0), mad, matMad)
	lid(V3(W + 0.1, 0.32 * s, D * 0.5), V3(0, Hb + 1.16 * s, 0), mad, matMad)
	lid(V3(W + 0.14, 0.12 * s, D + 0.14), V3(0, Hb + 0.075 * s, 0), FERRO, M.Metal, "TampaBorda")
	for _, x in ipairs({ -1.15, 1.15 }) do
		lid(V3(0.42 * s, 0.6 * s, D + 0.16), V3(x * s, Hb + 0.3 * s, 0), met, M.Metal, "TampaCinta")
		lid(V3(0.42 * s, 0.5 * s, D * 0.8 + 0.12), V3(x * s, Hb + 0.8 * s, 0), met, M.Metal, "TampaCinta")
		lid(V3(0.42 * s, 0.36 * s, D * 0.5 + 0.1), V3(x * s, Hb + 1.17 * s, 0), met, M.Metal, "TampaCinta")
	end
	for _, x in ipairs({ -1, 1 }) do -- tampinhas das laterais
		lid(V3(0.12 * s, 0.9 * s, D * 0.9), V3(x * (W / 2 + 0.06), Hb + 0.55 * s, 0), madE, matMad, "TampaLado")
	end
	-- fechadura: placa grande com buraco e (no dourado) uma gema
	local fech = b(m, V3(0.9 * s, 1.1 * s, 0.2 * s), V3(0, Hb - 0.1 * s, -D / 2 - 0.12 * s), met, M.Metal, "Fechadura")
	b(m, V3(0.22 * s, 0.4 * s, 0.05 * s), V3(0, Hb - 0.25 * s, -D / 2 - 0.24 * s), PRETO, M.SmoothPlastic, "Buraco")
	if dour then
		lid(V3(0.5 * s, 0.5 * s, 0.2 * s), V3(0, Hb + 0.85 * s, -D * 0.4 - 0.1), rgb(90, 220, 255), M.Neon, "Gema")
		-- coroinha em cima
		for k = -1, 1 do
			lid(V3(0.35 * s, (k == 0 and 0.7 or 0.5) * s, 0.35 * s), V3(k * 0.45 * s, Hb + 1.45 * s, 0), OURO, M.Neon, "Coroa")
		end
	end

	if opts.aberto then
		-- pilha de ouro e joias lá dentro
		local topo = Hb + 0.05
		b(m, V3(W - 0.5, 0.5 * s, D - 0.5), V3(0, topo, 0), OURO, M.Neon, "Ouro")
		b(m, V3(W * 0.6, 0.4 * s, D * 0.5), V3(0.2 * s, topo + 0.4 * s, 0), OURO, M.Metal, "Ouro")
		for k, joia in ipairs({ { -0.8, 0.5, rgb(255, 60, 90) }, { 0.9, 0.6, rgb(60, 200, 255) }, { 0.1, 0.8, rgb(130, 255, 120) } }) do
			bloco(m, V3(0.55 * s, 0.75 * s, 0.55 * s), cf * CFrame.new(joia[1] * s, topo + joia[2] * s, (k - 2) * 0.4 * s) * CFrame.Angles(0.3 * k, 0.6 * k, 0.2), joia[3], M.Neon, "Joia")
		end
	else
		-- brilho de ouro escapando pela fresta
		local fresta = b(m, V3(W - 0.6, 0.08 * s, D - 0.6), V3(0, Hb + 0.01, 0), OURO, M.Neon, "Fresta")
		fresta.CanCollide = false
	end
	m.PrimaryPart = base
	return m, base, tampa, fech
end

---------------------------------------------------------------------
-- CASAS
---------------------------------------------------------------------
local TELHADOS = { rgb(205, 70, 60), rgb(70, 115, 205), rgb(235, 145, 45), rgb(95, 160, 90), rgb(150, 85, 160) }
local PAREDES = { rgb(255, 232, 200), rgb(205, 230, 255), rgb(255, 212, 228), rgb(222, 252, 210), rgb(255, 245, 175) }
local FLORES = { rgb(255, 90, 120), rgb(255, 230, 80), rgb(150, 120, 255), rgb(255, 150, 60), rgb(250, 250, 250) }
local MAD = rgb(140, 95, 55)
local MAD_E = rgb(95, 62, 36)
local PEDRA = rgb(150, 150, 160)

-- janela com moldura, vidro aceso, cruz, venezianas e floreira (centro em cf, olhando para -Z)
local function janela(m, cf, w, h, rng, corVeneziana, semFloreira)
	bloco(m, V3(w + 0.6, h + 0.6, 0.3), cf, BRANCO, M.SmoothPlastic, "Moldura")
	local vidro = bloco(m, V3(w, h, 0.32), cf * CFrame.new(0, 0, -0.02), rgb(255, 232, 150), M.Neon, "Janela")
	vidro.Transparency = 0.15
	bloco(m, V3(0.22, h, 0.36), cf * CFrame.new(0, 0, -0.06), BRANCO, M.SmoothPlastic, "Cruz")
	bloco(m, V3(w, 0.22, 0.36), cf * CFrame.new(0, 0, -0.06), BRANCO, M.SmoothPlastic, "Cruz")
	bloco(m, V3(w + 1, 0.3, 0.7), cf * CFrame.new(0, -h / 2 - 0.35, -0.25), BRANCO, M.SmoothPlastic, "Peitoril")
	if corVeneziana then
		for _, x in ipairs({ -1, 1 }) do
			local v = bloco(m, V3(w * 0.45, h + 0.4, 0.2), cf * CFrame.new(x * (w / 2 + w * 0.26 + 0.3), 0, -0.05), corVeneziana, M.SmoothPlastic, "Veneziana")
			for k = -1, 1 do
				bloco(m, V3(w * 0.45, 0.12, 0.24), v.CFrame * CFrame.new(0, k * h * 0.28, -0.02), tom(corVeneziana, -0.2), M.SmoothPlastic, "Ripa")
			end
		end
	end
	if not semFloreira then
		bloco(m, V3(w + 0.6, 0.8, 0.8), cf * CFrame.new(0, -h / 2 - 0.9, -0.5), MAD, M.Wood, "Floreira")
		for k = -1, 1 do
			bloco(m, V3(0.55, 0.55, 0.55), cf * CFrame.new(k * w * 0.32, -h / 2 - 0.3, -0.5), FLORES[rng:NextInteger(1, #FLORES)], M.SmoothPlastic, "Flor")
			bloco(m, V3(0.35, 0.3, 0.35), cf * CFrame.new(k * w * 0.32 + 0.3, -h / 2 - 0.45, -0.55), rgb(90, 175, 80), M.Grass, "Folha")
		end
	end
end

-- porta com batente, almofadas, maçaneta, toldinho e lanterna (cf = base da porta, olhando -Z)
local function porta(m, cf, corPorta, corToldo)
	bloco(m, V3(4.6, 7.6, 0.3), cf * CFrame.new(0, 3.8, 0), BRANCO, M.SmoothPlastic, "Batente")
	bloco(m, V3(3.8, 7, 0.4), cf * CFrame.new(0, 3.5, -0.05), corPorta, M.Wood, "Porta")
	for _, y in ipairs({ 2, 5 }) do
		bloco(m, V3(2.6, 2, 0.5), cf * CFrame.new(0, y, -0.06), tom(corPorta, -0.15), M.Wood, "Almofada")
	end
	bloco(m, V3(0.45, 0.45, 0.4), cf * CFrame.new(1.25, 3.5, -0.35), OURO, M.Metal, "Macaneta")
	bloco(m, V3(1.2, 0.6, 0.15), cf * CFrame.new(0, 6.3, -0.3), OURO, M.Metal, "Numero")
	-- toldinho em 2 degraus
	bloco(m, V3(5.6, 0.4, 1.8), cf * CFrame.new(0, 8.0, -0.9), corToldo, M.SmoothPlastic, "Toldinho")
	bloco(m, V3(5.2, 0.4, 1.1), cf * CFrame.new(0, 8.4, -0.55), tom(corToldo, -0.12), M.SmoothPlastic, "Toldinho")
	-- lanterna na parede
	bloco(m, V3(0.3, 0.3, 0.8), cf * CFrame.new(-3, 5.6, -0.4), PRETO, M.Metal, "Braco")
	local l = bloco(m, V3(0.7, 0.9, 0.7), cf * CFrame.new(-3, 5.2, -0.85), rgb(255, 215, 130), M.Neon, "Lanterna")
	bloco(m, V3(0.9, 0.25, 0.9), cf * CFrame.new(-3, 5.75, -0.85), PRETO, M.Metal, "Chapeu")
	luz(l, rgb(255, 210, 140), 14, 1.2)
end

-- telhado de duas águas em degraus, com cumeeira e beiral (cf = base do telhado, cumeeira no eixo X)
local function telhado(m, cf, w, d, cor, degraus)
	degraus = degraus or 5
	local passo = (d + 2.4) / (2 * degraus + 1)
	for i = 0, degraus do
		local prof = d + 2.4 - i * 2 * passo
		local c = (i % 2 == 0) and cor or tom(cor, -0.12)
		bloco(m, V3(w + 2.4, 1.3, prof), cf * CFrame.new(0, 0.65 + i * 1.3, 0), c, M.SmoothPlastic, "Telhado")
		-- telhas: beiradinha mais escura em cada degrau
		for _, lado in ipairs({ -1, 1 }) do
			bloco(m, V3(w + 2.5, 0.35, 0.5), cf * CFrame.new(0, 0.2 + i * 1.3, lado * (prof / 2 - 0.2)), tom(cor, -0.28), M.SmoothPlastic, "Telha")
		end
	end
	bloco(m, V3(w + 2.8, 0.6, 1.2), cf * CFrame.new(0, (degraus + 1) * 1.3 + 0.3, 0), tom(cor, -0.3), M.SmoothPlastic, "Cumeeira")
	return (degraus + 1) * 1.3
end

local function chamine(m, cf, alt)
	bloco(m, V3(2.2, alt, 2.2), cf * CFrame.new(0, alt / 2, 0), rgb(165, 85, 65), M.Brick, "Chamine")
	local topo = bloco(m, V3(2.8, 0.6, 2.8), cf * CFrame.new(0, alt + 0.3, 0), rgb(120, 60, 50), M.Brick, "ChamineTopo")
	local fumaca = Instance.new("ParticleEmitter")
	fumaca.Rate = 1.5
	fumaca.Lifetime = NumberRange.new(3, 5)
	fumaca.Speed = NumberRange.new(2, 3)
	fumaca.Size = NumberSequence.new(1.2, 3.5)
	fumaca.Transparency = NumberSequence.new(0.4, 1)
	fumaca.Color = ColorSequence.new(rgb(220, 220, 225))
	fumaca.SpreadAngle = Vector2.new(8, 8)
	fumaca.Parent = topo
end

-- cerquinha baixa com arbustos (de x0 a x1, na linha z)
local function cerca(m, cf, x0, x1, rng)
	local n = math.floor((x1 - x0) / 2)
	for i = 0, n do
		local x = x0 + i * (x1 - x0) / n
		bloco(m, V3(0.45, 2.2, 0.45), cf * CFrame.new(x, 1.1, 0), BRANCO, M.Wood, "Estaca")
		bloco(m, V3(0.55, 0.3, 0.55), cf * CFrame.new(x, 2.3, 0), BRANCO, M.Wood, "PontaEstaca")
	end
	for _, y in ipairs({ 0.8, 1.7 }) do
		bloco(m, V3(x1 - x0, 0.3, 0.25), cf * CFrame.new((x0 + x1) / 2, y, 0), BRANCO, M.Wood, "Ripa")
	end
	for _ = 1, 2 do
		local x = x0 + rng:NextNumber() * (x1 - x0)
		bloco(m, V3(1.8, 1.4, 1.6), cf * CFrame.new(x, 0.7, 1.3), rgb(80, 165, 75), M.Grass, "Arbusto")
		bloco(m, V3(1.2, 0.8, 1.1), cf * CFrame.new(x + 0.3, 1.6, 1.3), rgb(105, 190, 90), M.Grass, "Arbusto")
		bloco(m, V3(0.4, 0.4, 0.4), cf * CFrame.new(x - 0.4, 1.5, 0.8), FLORES[rng:NextInteger(1, #FLORES)], M.SmoothPlastic, "Flor")
	end
end

local function caixaCorreio(m, cf)
	bloco(m, V3(0.4, 3, 0.4), cf * CFrame.new(0, 1.5, 0), MAD, M.Wood, "PostinhoCorreio")
	bloco(m, V3(1, 0.9, 1.6), cf * CFrame.new(0, 3.3, 0), rgb(60, 110, 210), M.Metal, "Correio")
	bloco(m, V3(0.15, 0.7, 0.3), cf * CFrame.new(0.55, 3.6, 0.3), rgb(230, 50, 50), M.Metal, "Bandeirinha")
end

-- base de pedra + caminho de pedrinhas até a porta
local function fundacao(m, cf, w, d, rng)
	bloco(m, V3(w + 1.2, 1, d + 1.2), cf * CFrame.new(0, 0.5, 0), PEDRA, M.Cobblestone, "Base")
	bloco(m, V3(w + 1.4, 0.3, d + 1.4), cf * CFrame.new(0, 1.05, 0), tom(PEDRA, -0.25), M.Slate, "Rodape")
	bloco(m, V3(5, 0.6, 1.6), cf * CFrame.new(0, 0.3, -d / 2 - 1.3), tom(PEDRA, -0.1), M.Slate, "Degrau")
	for k = 1, 3 do
		bloco(m, V3(2.2, 0.25, 1.6), cf * CFrame.new((rng:NextNumber() - 0.5) * 0.8, 0.12, -d / 2 - 2.6 - k * 2.1) * CFrame.Angles(0, rng:NextNumber() * 0.5, 0),
			tom(PEDRA, (k % 2) * 0.1), M.Slate, "Pedrinha")
	end
end

-- Chalé: 1 andar, vigas aparentes, venezianas, telhado de duas águas
local function chale(m, cf, rng, parede, telha)
	local w, d, h = 16, 14, 10
	fundacao(m, cf, w, d, rng)
	bloco(m, V3(w, h, d), cf * CFrame.new(0, h / 2 + 1, 0), parede, M.SmoothPlastic, "Parede")
	bloco(m, V3(w + 0.1, 1.2, d + 0.1), cf * CFrame.new(0, 1.6, 0), tom(parede, -0.18), M.SmoothPlastic, "Barrado")
	-- enxaimel: vigas nos cantos, no meio e uma faixa horizontal
	for _, x in ipairs({ -w / 2, w / 2 }) do
		for _, z in ipairs({ -d / 2, d / 2 }) do
			bloco(m, V3(1.2, h, 1.2), cf * CFrame.new(x, h / 2 + 1, z), MAD, M.Wood, "Viga")
		end
	end
	bloco(m, V3(w + 0.3, 0.7, d + 0.3), cf * CFrame.new(0, h + 0.7, 0), MAD_E, M.Wood, "VigaTopo")
	local veneziana = ({ rgb(70, 130, 90), rgb(60, 100, 170), rgb(170, 70, 60) })[rng:NextInteger(1, 3)]
	porta(m, cf * CFrame.new(0, 1, -d / 2 - 0.15), MAD_E, telha)
	for _, x in ipairs({ -5.2, 5.2 }) do
		janela(m, cf * CFrame.new(x, 6.8, -d / 2 - 0.15), 2.8, 3, rng, veneziana)
	end
	-- janela redonda (quadradinha) no lado
	janela(m, cf * CFrame.new(-w / 2 - 0.15, 7, 0) * CFrame.Angles(0, math.pi / 2, 0), 3, 3, rng, veneziana, true)
	janela(m, cf * CFrame.new(w / 2 + 0.15, 7, 0) * CFrame.Angles(0, -math.pi / 2, 0), 3, 3, rng, veneziana, true)
	local alt = telhado(m, cf * CFrame.new(0, h + 1, 0), w, d, telha, 5)
	chamine(m, cf * CFrame.new(w * 0.3, h + 2, d * 0.18), alt + 1)
	cerca(m, cf * CFrame.new(0, 0, -d / 2 - 3.5), -w / 2 - 1, -3.4, rng)
	cerca(m, cf * CFrame.new(0, 0, -d / 2 - 3.5), 3.4, w / 2 + 1, rng)
	caixaCorreio(m, cf * CFrame.new(4.6, 0, -d / 2 - 5.5))
end

-- Sobrado: 2 andares, sacada em cima da porta
local function sobrado(m, cf, rng, parede, telha)
	local w, d, h1, h2 = 15, 13, 9, 8
	fundacao(m, cf, w, d, rng)
	bloco(m, V3(w, h1, d), cf * CFrame.new(0, h1 / 2 + 1, 0), parede, M.SmoothPlastic, "Parede")
	-- 2º andar um pouco mais largo (em balanço), de tábuas
	local cor2 = tom(parede, -0.08)
	bloco(m, V3(w + 1, h2, d + 1), cf * CFrame.new(0, 1 + h1 + h2 / 2, 0), cor2, M.WoodPlanks, "Parede2")
	bloco(m, V3(w + 1.4, 0.8, d + 1.4), cf * CFrame.new(0, 1 + h1 + 0.2, 0), MAD_E, M.Wood, "Cinta")
	for _, x in ipairs({ -w / 2, w / 2 }) do
		for _, z in ipairs({ -d / 2, d / 2 }) do
			bloco(m, V3(1.1, h1, 1.1), cf * CFrame.new(x, h1 / 2 + 1, z), tom(parede, -0.25), M.SmoothPlastic, "Quina")
		end
	end
	porta(m, cf * CFrame.new(0, 1, -d / 2 - 0.15), rgb(150, 60, 50), telha)
	for _, x in ipairs({ -4.8, 4.8 }) do
		janela(m, cf * CFrame.new(x, 6, -d / 2 - 0.15), 2.6, 2.8, rng, nil)
		janela(m, cf * CFrame.new(x, 1 + h1 + h2 / 2 + 0.3, -d / 2 - 0.65), 2.6, 3, rng, rgb(255, 255, 255), true)
	end
	-- sacada
	local zS = -d / 2 - 2.2
	bloco(m, V3(6.5, 0.5, 3), cf * CFrame.new(0, 1 + h1 + 0.6, zS + 0.8), MAD, M.Wood, "Sacada")
	for k = -3, 3 do
		bloco(m, V3(0.3, 1.8, 0.3), cf * CFrame.new(k * 1.0, 1 + h1 + 1.75, zS - 0.5), BRANCO, M.Wood, "Grade")
	end
	bloco(m, V3(6.6, 0.3, 0.4), cf * CFrame.new(0, 1 + h1 + 2.7, zS - 0.5), BRANCO, M.Wood, "Corrimao")
	-- portinha da sacada
	bloco(m, V3(2.6, 4.4, 0.3), cf * CFrame.new(0, 1 + h1 + 3, -d / 2 - 0.65), rgb(255, 232, 150), M.Neon, "JanelaPorta").Transparency = 0.15
	bloco(m, V3(3.2, 5, 0.25), cf * CFrame.new(0, 1 + h1 + 3, -d / 2 - 0.6), BRANCO, M.SmoothPlastic, "Moldura")
	local alt = telhado(m, cf * CFrame.new(0, 1 + h1 + h2, 0), w + 1, d + 1, telha, 5)
	chamine(m, cf * CFrame.new(-w * 0.3, 1 + h1 + h2 + 1, d * 0.2), alt + 1)
	-- vasos na porta
	for _, x in ipairs({ -3.6, 3.6 }) do
		bloco(m, V3(1.4, 1.2, 1.4), cf * CFrame.new(x, 1.6, -d / 2 - 1.6), rgb(200, 110, 70), M.SmoothPlastic, "Vaso")
		bloco(m, V3(1.6, 1.6, 1.6), cf * CFrame.new(x, 2.9, -d / 2 - 1.6), rgb(80, 165, 75), M.Grass, "Planta")
		bloco(m, V3(0.5, 0.5, 0.5), cf * CFrame.new(x + 0.4, 3.6, -d / 2 - 2.2), FLORES[rng:NextInteger(1, #FLORES)], M.SmoothPlastic, "Flor")
	end
	cerca(m, cf * CFrame.new(0, 0, -d / 2 - 4.5), -w / 2 - 1, -3.2, rng)
	cerca(m, cf * CFrame.new(0, 0, -d / 2 - 4.5), 3.2, w / 2 + 1, rng)
end

-- Cabana de troncos com varanda
local function cabana(m, cf, rng, _, _)
	local telha = ({ rgb(110, 75, 45), rgb(85, 130, 75), rgb(150, 70, 55) })[rng:NextInteger(1, 3)]
	local w, d, h = 16, 12, 8.4
	fundacao(m, cf, w, d, rng)
	local tronco1, tronco2 = rgb(150, 100, 58), rgb(122, 80, 45)
	-- paredes de troncos deitados (frente/trás no X, lados no Z)
	local n = 7
	local dh = h / n
	for i = 0, n - 1 do
		local y = 1 + dh / 2 + i * dh
		local c = (i % 2 == 0) and tronco1 or tronco2
		for _, z in ipairs({ -d / 2, d / 2 }) do
			cilindroDeitado(m, w + 1.4, dh * 1.05, cf * CFrame.new(0, y, z), c, M.Wood, "Tronco")
		end
		for _, x in ipairs({ -w / 2, w / 2 }) do
			cilindroDeitado(m, d + 1.4, dh * 1.05, cf * CFrame.new(x, y, 0) * CFrame.Angles(0, math.pi / 2, 0), (i % 2 == 0) and tronco2 or tronco1, M.Wood, "Tronco")
		end
	end
	bloco(m, V3(w - 0.8, h, d - 0.8), cf * CFrame.new(0, 1 + h / 2, 0), tronco2, M.Wood, "Miolo")
	porta(m, cf * CFrame.new(-3, 1, -d / 2 - 0.4), MAD_E, rgb(120, 80, 45))
	janela(m, cf * CFrame.new(3.8, 5.6, -d / 2 - 0.45), 3.2, 2.6, rng, rgb(90, 130, 70))
	-- varanda de tábuas com 2 postes e telhadinho
	local zV = -d / 2 - 3
	bloco(m, V3(w + 1, 0.5, 5), cf * CFrame.new(0, 1.25, zV + 0.5), MAD, M.WoodPlanks, "Deck")
	for _, x in ipairs({ -w / 2, w / 2 }) do
		cilindroDeitado(m, 7.4, 0.9, cf * CFrame.new(x, 1.5 + 3.7, zV - 1.6) * CFrame.Angles(0, 0, math.pi / 2), tronco1, M.Wood, "PosteVaranda")
	end
	for k = 0, 3 do
		bloco(m, V3(w + 2, 0.45, 1.6), cf * CFrame.new(0, 8.9 + k * 0.32, zV - 1.6 + k * 1.5), (k % 2 == 0) and tom(telha, -0.05) or tom(telha, -0.18), M.WoodPlanks, "Telhadinho")
	end
	-- banco e barril
	bloco(m, V3(3, 0.4, 1), cf * CFrame.new(3.8, 2.6, zV + 0.8), MAD_E, M.Wood, "Banco")
	for _, x in ipairs({ 2.6, 5 }) do
		bloco(m, V3(0.35, 1.1, 0.8), cf * CFrame.new(x, 2, zV + 0.8), MAD_E, M.Wood, "PeBanco")
	end
	local barril = bloco(m, V3(1.8, 2.2, 1.8), cf * CFrame.new(-w / 2 + 1.4, 2.6, zV - 0.5), rgb(130, 85, 45), M.Wood, "Barril")
	barril.Shape = Enum.PartType.Cylinder
	barril.Size = V3(2.2, 1.8, 1.8)
	barril.CFrame = cf * CFrame.new(-w / 2 + 1.4, 2.6, zV - 0.5) * CFrame.Angles(0, 0, math.pi / 2)
	-- telhado + chaminé de pedra
	local alt = telhado(m, cf * CFrame.new(0, 1 + h, 0), w, d, telha, 4)
	bloco(m, V3(2.4, h + alt + 1.5, 2.2), cf * CFrame.new(w / 2 + 0.6, (h + alt + 1.5) / 2, 2.5), PEDRA, M.Cobblestone, "ChaminePedra")
	chamine(m, cf * CFrame.new(w / 2 + 0.6, h + alt + 1.5, 2.5), 0.8)
	-- lenha empilhada
	for i = 0, 2 do
		for j = 0, 2 - i do
			cilindroDeitado(m, 2.6, 0.8, cf * CFrame.new(w / 2 + 1.4, 1.4 + i * 0.7, -2 + j * 0.85 + i * 0.42) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, 0), (j % 2 == 0) and tronco1 or tronco2, M.Wood, "Lenha")
		end
	end
end

-- Casa sorteada entre chalé, sobrado e cabana (opts.tipo força um tipo)
function C.casa(pai, cf, rng, corParede, opts)
	rng = rng or Random.new()
	opts = opts or {}
	local m = modelo(pai, "Casa")
	local parede = corParede or PAREDES[rng:NextInteger(1, #PAREDES)]
	local telha = TELHADOS[rng:NextInteger(1, #TELHADOS)]
	local tipo = opts.tipo or ({ "chale", "sobrado", "cabana" })[rng:NextInteger(1, 3)]
	if tipo == "sobrado" then
		sobrado(m, cf, rng, parede, telha)
	elseif tipo == "cabana" then
		cabana(m, cf, rng, parede, telha)
	else
		chale(m, cf, rng, parede, telha)
	end
	m:SetAttribute("Tipo", tipo)
	return m
end

return C
