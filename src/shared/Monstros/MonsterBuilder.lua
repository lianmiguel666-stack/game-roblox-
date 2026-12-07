--[[
	MonsterBuilder  (ReplicatedStorage.Shared.Monstros.MonsterBuilder)

	Monta os monstros com blocos (estilo quadrado), 100% em código.

		local Builder = require(ReplicatedStorage.Shared.Monstros).Builder
		local modelo = Builder.build("Torradinho", 2, CFrame.new(0, 5, 0), {
			brilhante = false,   -- versão shiny (cores trocadas + brilhos)
			escala = 1,          -- multiplica o tamanho (além do estágio)
			pai = workspace,     -- onde colocar (padrão: workspace). Use false para não colocar em lugar nenhum
			ancorado = true,     -- Raiz ancorada (padrão true)
			semAura = false,     -- desliga a aura dos Lendários+
		})

	O cframe é a posição NO CHÃO (os pés ficam nesse ponto). A frente do monstro é o -Z do cframe.

	Estrutura do modelo (para animações):
		Model (PrimaryPart = Raiz)
		├─ Raiz       (invisível, ancorada)  ── Motor6D "Corpo"
		├─ Corpo                             ── Motor6D "Cabeca", "BracoE", "BracoD", "PernaE", "PernaD",
		│                                       "AsaE", "AsaD", "Cauda" (quando existirem)
		├─ Cabeca, BracoE, BracoD, PernaE, PernaD, AsaE, AsaD, Cauda
		├─ OlhoE, OlhoD, PupilaE, PupilaD    (soldados no rosto; dá para piscar mexendo no tamanho)
		└─ Enfeite...                         (soldados com WeldConstraint na parte em que estão)
	Os Motor6D ficam dentro da parte "pai" (ex.: Corpo.Cabeca é o Motor6D da cabeça).
	Peças por forma:
		bipede/objeto/blob/quadrupede: Corpo, Cabeca, BracoE, BracoD, PernaE, PernaD
		  (no quadrúpede, BracoE/BracoD são as patas da frente)
		voador: Corpo, Cabeca, AsaE, AsaD, PernaE, PernaD
		peixe:  Corpo, Cabeca, BracoE, BracoD (nadadeiras), Cauda
	Atributos do Model: MonstroId, Estagio, Raridade, Elemento, Locomocao, Forma, Brilhante, Tamanho (altura em studs)
]]

local Data = require(script.Parent.MonsterData)
local DetalhesElemento = require(script.Parent.DetalhesElemento)

local Builder = {}

local V3 = Vector3.new
local rgb = Color3.fromRGB
local BRANCO = rgb(255, 255, 255)
local ESCURO = rgb(25, 20, 35)
local ROSA = rgb(255, 120, 150)
local OURO = rgb(255, 205, 50)
local MADEIRA = rgb(200, 160, 100)

Builder.PARTES_CAPTURA = {
	bipede = { "Cabeca", "Corpo", "BracoE", "BracoD", "PernaE", "PernaD" },
	quadrupede = { "Cabeca", "Corpo", "BracoE", "BracoD", "PernaE", "PernaD" },
	blob = { "Cabeca", "Corpo", "BracoE", "BracoD", "PernaE", "PernaD" },
	voador = { "Cabeca", "Corpo", "AsaE", "AsaD", "PernaE", "PernaD" },
	peixe = { "Cabeca", "Corpo", "BracoE", "BracoD", "Cauda" },
	objeto = { "Cabeca", "Corpo", "BracoE", "BracoD", "PernaE", "PernaD" },
}

local function escurecer(c, f)
	return c:Lerp(Color3.new(0, 0, 0), f or 0.25)
end

local function clarear(c, f)
	return c:Lerp(BRANCO, f or 0.3)
end

local function trocarCor(c)
	local h, sat, v = c:ToHSV()
	return Color3.fromHSV((h + 0.45) % 1, math.min(1, sat + 0.15), math.min(1, v + 0.1))
end

local function novaParte(model, nome, tamanho, cor, material)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tamanho
	p.Color = cor
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = true -- para o mouse conseguir clicar
	p.Massless = true
	p.Parent = model
	return p
end

local function juntar(nome, pai, filho, c0, c1)
	c1 = c1 or CFrame.identity
	filho.CFrame = pai.CFrame * c0 * c1:Inverse()
	local m = Instance.new("Motor6D")
	m.Name = nome
	m.Part0 = pai
	m.Part1 = filho
	m.C0 = c0
	m.C1 = c1
	m.Parent = pai
	return m
end

---------------------------------------------------------------------
-- CORPOS
-- Cada função recebe ctx e cria as peças principais. Medidas em "unidades"
-- (multiplicadas por ctx.s). Retorna o nome da parte onde vai o rosto.
---------------------------------------------------------------------
local CORPOS = {}

local function corpoBase(ctx, padrao, alturaPerna)
	local c = ctx.spec.corpo or padrao
	if ctx.var then c = c * ctx.var.corpo end
	ctx.alturaPerna = alturaPerna
	local corpo = ctx.parte("Corpo", c, ctx.cores.corpo)
	juntar("Corpo", ctx.raiz, corpo, ctx.C(0, alturaPerna + c.Y / 2, 0))
	return corpo, c.X, c.Y, c.Z
end

local function membro(ctx, nome, pai, tamanho, cor, c0, c1)
	local p = ctx.parte(nome, tamanho, cor)
	juntar(nome, pai, p, c0, c1)
	return p
end

-- Mão e pé em tom diferente deixam o bloco com "cara de boneco"
local function mao(ctx, nomeBraco, cor)
	local d = ctx.dim(nomeBraco)
	ctx.add(nomeBraco, V3(d.X * 1.12, math.min(0.6, d.Y * 0.3), d.Z * 1.12), cor, V3(0, -d.Y / 2 + math.min(0.3, d.Y * 0.15), 0), nil, nil, "Mao")
end

local function pe(ctx, nomePerna, cor, frente)
	local d = ctx.dim(nomePerna)
	ctx.add(nomePerna, V3(d.X * 1.15, 0.45, d.Z * 1.25 + (frente or 0.3)), cor,
		V3(0, -d.Y / 2 + 0.22, -(frente or 0.3) / 2), nil, nil, "Pe")
end

function CORPOS.bipede(ctx)
	local legH = 1.1
	local corpo, cw, ch, cd = corpoBase(ctx, V3(2.6, 2.4, 2), legH)
	-- cabeça grande (estilo chibi)
	local hw, hh, hd = math.max(cw * 1.25, 3.2), math.max(3, ch * 0.9), math.max(cd * 1.3, 2.8)
	local km = ctx.cabecaMult or 1
	hw, hh, hd = hw * km, hh * km, hd * km
	membro(ctx, "Cabeca", corpo, V3(hw, hh, hd), ctx.cores.corpo, ctx.C(0, ch / 2, 0), ctx.C(0, -hh / 2, 0))
	local armH = ch * 0.8 * (ctx.bracoMult and (0.9 + ctx.bracoMult * 0.15) or 1)
	local bw = 0.85 * (ctx.bracoMult or 1)
	local escuro = escurecer(ctx.cores.corpo, 0.3)
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		membro(ctx, "Braco" .. suf, corpo, V3(bw, armH, bw), ctx.cores.corpo,
			ctx.C(lado * (cw / 2 + bw / 2), ch / 2 - 0.3, 0), ctx.C(0, armH / 2 - 0.3, 0))
		mao(ctx, "Braco" .. suf, clarear(ctx.cores.corpo, 0.2))
		membro(ctx, "Perna" .. suf, corpo, V3(1, legH, 1.05), escurecer(ctx.cores.corpo, 0.15),
			ctx.C(lado * cw / 4, -ch / 2, 0), ctx.C(0, legH / 2, 0))
		pe(ctx, "Perna" .. suf, escuro)
	end
	ctx.add("Corpo", V3(cw * 0.62, ch * 0.6, 0.1), ctx.cores.detalhe, V3(0, -ch * 0.08, -cd / 2 - 0.05), nil, nil, "Barriga")
	ctx.add("Corpo", V3(cw * 0.4, ch * 0.38, 0.1), clarear(ctx.cores.detalhe, 0.25), V3(0, -ch * 0.12, -cd / 2 - 0.09), nil, nil, "Barriga")
	return "Cabeca"
end

function CORPOS.objeto(ctx)
	local legH = 1.2
	local corpo, cw, ch, cd = corpoBase(ctx, V3(3, 3, 2), legH)
	local th = math.max(0.5, ch * 0.18)
	membro(ctx, "Cabeca", corpo, V3(cw * 1.06, th, cd * 1.06), ctx.cores.detalhe, ctx.C(0, ch / 2, 0), ctx.C(0, -th / 2, 0))
	local armH = ch * 0.7
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		membro(ctx, "Braco" .. suf, corpo, V3(0.45, armH, 0.45), ESCURO,
			ctx.C(lado * (cw / 2 + 0.25), ch * 0.15, 0), ctx.C(0, armH / 2 - 0.2, 0))
		ctx.add("Braco" .. suf, V3(0.8, 0.8, 0.8), BRANCO, V3(0, -armH / 2, 0), nil, nil, "Luva")
		ctx.add("Braco" .. suf, V3(0.85, 0.2, 0.85), rgb(220, 220, 230), V3(0, -armH / 2 + 0.45, 0), nil, nil, "Punho")
		membro(ctx, "Perna" .. suf, corpo, V3(0.5, legH, 0.5), ESCURO,
			ctx.C(lado * cw / 4, -ch / 2, 0), ctx.C(0, legH / 2, 0))
		ctx.add("Perna" .. suf, V3(1, 0.45, 1.35), ctx.cores.detalhe, V3(0, -legH / 2 + 0.22, -0.25), nil, nil, "Sapato")
		ctx.add("Perna" .. suf, V3(1.02, 0.12, 0.5), BRANCO, V3(0, -legH / 2 + 0.06, -0.72), nil, nil, "Sola")
	end
	return "Corpo"
end

function CORPOS.blob(ctx)
	local legH = 0.7
	local corpo, cw, ch, cd = corpoBase(ctx, V3(3.6, 2.4, 3.2), legH)
	local hh = ch * 0.85
	membro(ctx, "Cabeca", corpo, V3(cw * 0.88, hh, cd * 0.88), ctx.cores.corpo, ctx.C(0, ch / 2, 0), ctx.C(0, -hh / 2, 0))
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		local bm = ctx.bracoMult or 1
		membro(ctx, "Braco" .. suf, corpo, V3(0.8 * bm, 1.1 * bm, 0.8 * bm), ctx.cores.corpo,
			ctx.C(lado * (cw / 2 + 0.4 * bm), 0.2, 0), ctx.C(0, 0.4, 0))
		mao(ctx, "Braco" .. suf, clarear(ctx.cores.corpo, 0.2))
		membro(ctx, "Perna" .. suf, corpo, V3(1.2, legH, 1.3), escurecer(ctx.cores.corpo, 0.2),
			ctx.C(lado * cw / 4, -ch / 2, 0), ctx.C(0, legH / 2, 0))
		for i = -1, 1 do -- dedinhos
			ctx.add("Perna" .. suf, V3(0.3, 0.3, 0.3), escurecer(ctx.cores.corpo, 0.35), V3(i * 0.38, -legH / 2 + 0.15, -0.75), nil, nil, "Dedo")
		end
	end
	ctx.add("Corpo", V3(cw * 0.6, ch * 0.55, 0.1), clarear(ctx.cores.corpo, 0.25), V3(0, -ch * 0.12, -cd / 2 - 0.05), nil, nil, "Barriga")
	return "Cabeca"
end

function CORPOS.quadrupede(ctx)
	local legH = 1.5
	local corpo, cw, ch, cd = corpoBase(ctx, V3(2.8, 2.2, 4.2), legH)
	local hw, hh, hd = math.max(cw * 1.1, 2.8), 2.7, 2.6
	membro(ctx, "Cabeca", corpo, V3(hw, hh, hd), ctx.cores.corpo,
		ctx.C(0, ch * 0.35, -cd / 2), ctx.C(0, -hh * 0.25, hd * 0.3))
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		local cor = escurecer(ctx.cores.corpo, 0.12)
		for _, n in ipairs({ "Braco", "Perna" }) do
			local z = n == "Braco" and (-cd / 2 + 0.6) or (cd / 2 - 0.6)
			membro(ctx, n .. suf, corpo, V3(1, legH, 1), cor, ctx.C(lado * (cw / 2 - 0.5), -ch / 2, z), ctx.C(0, legH / 2, 0))
			ctx.add(n .. suf, V3(1.1, 0.4, 1.15), escurecer(ctx.cores.corpo, 0.4), V3(0, -legH / 2 + 0.2, -0.05), nil, nil, "Casco")
		end
	end
	-- focinho
	local d = ctx.dim("Cabeca")
	ctx.add("Cabeca", V3(d.X * 0.55, d.Y * 0.3, 0.5), clarear(ctx.cores.corpo, 0.25), V3(0, -d.Y * 0.3, -d.Z / 2 - 0.2), nil, nil, "Focinho")
	ctx.add("Corpo", V3(cw * 0.8, 0.12, cd * 0.7), clarear(ctx.cores.corpo, 0.2), V3(0, -ch / 2 - 0.02, 0), nil, nil, "Barriga")
	return "Cabeca"
end

function CORPOS.voador(ctx)
	local legH = 0.9
	local corpo, cw, ch, cd = corpoBase(ctx, V3(2.4, 2.2, 2.4), legH)
	local km = ctx.cabecaMult or 1
	local hh = 2.8 * km
	membro(ctx, "Cabeca", corpo, V3(math.max(cw * 1.2, 3) * km, hh, math.max(cd * 1.15, 2.8) * km), ctx.cores.corpo,
		ctx.C(0, ch / 2, 0), ctx.C(0, -hh / 2, 0))
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		membro(ctx, "Asa" .. suf, corpo, V3(3, 0.3, 2), ctx.cores.detalhe,
			ctx.C(lado * cw / 2, ch * 0.2, 0.2), ctx.C(-lado * 1.5, 0, 0))
		-- penas em degrau
		for i = 0, 2 do
			ctx.add("Asa" .. suf, V3(0.8, 0.32, 0.6 + i * 0.25), (i % 2 == 0) and escurecer(ctx.cores.detalhe, 0.15) or clarear(ctx.cores.detalhe, 0.15),
				V3(lado * (0.3 + i * 0.85), 0, 1 + i * 0.12), nil, nil, "Pena")
		end
		membro(ctx, "Perna" .. suf, corpo, V3(0.5, legH, 0.5), ctx.cores.extra,
			ctx.C(lado * cw / 4, -ch / 2, 0), ctx.C(0, legH / 2, 0))
		ctx.add("Perna" .. suf, V3(0.9, 0.25, 1.1), ctx.cores.extra, V3(0, -legH / 2 + 0.12, -0.25), nil, nil, "Pe")
	end
	ctx.add("Corpo", V3(cw * 0.65, ch * 0.65, 0.1), clarear(ctx.cores.detalhe, 0.15), V3(0, -ch * 0.05, -cd / 2 - 0.05), nil, nil, "Barriga")
	ctx.add("Corpo", V3(0.4, 0.3, 1.2), ctx.cores.detalhe, V3(0, 0, cd / 2 + 0.5), CFrame.Angles(0.4, 0, 0), nil, "Rabo")
	return "Cabeca"
end

function CORPOS.peixe(ctx)
	local corpo, cw, ch, cd = corpoBase(ctx, V3(2.4, 2.4, 4), 0.4)
	membro(ctx, "Cabeca", corpo, V3(math.max(cw, 2.4) * 1.12, ch * 1.12, 2.4), ctx.cores.corpo,
		ctx.C(0, 0, -cd / 2), ctx.C(0, 0, 1.2))
	membro(ctx, "Cauda", corpo, V3(0.4, ch * 0.9, 1.8), ctx.cores.detalhe, ctx.C(0, 0.1, cd / 2), ctx.C(0, 0, -0.9))
	ctx.add("Cauda", V3(0.42, ch * 1.2, 0.6), escurecer(ctx.cores.detalhe, 0.15), V3(0, 0, 0.9), nil, nil, "PontaCauda")
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		membro(ctx, "Braco" .. suf, corpo, V3(1.4, 0.25, 1), ctx.cores.detalhe,
			ctx.C(lado * cw / 2, -ch * 0.25, -cd * 0.15), ctx.C(-lado * 0.7, 0, 0))
	end
	ctx.add("Corpo", V3(cw * 1.02, ch * 0.35, cd * 0.9), clarear(ctx.cores.detalhe, 0.1), V3(0, -ch * 0.33, 0), nil, nil, "Barriga")
	for i = -1, 1 do -- escamas
		ctx.add("Corpo", V3(cw * 1.03, 0.15, 0.35), escurecer(ctx.cores.corpo, 0.15), V3(0, ch * 0.15, i * cd * 0.25), nil, nil, "Escama")
	end
	return "Cabeca"
end

---------------------------------------------------------------------
-- ROSTO
-- Olho = branco + íris colorida + pupila + 2 brilhos. Tudo que começa com
-- "Olho"/"Pupila" encolhe quando o monstro pisca (MonsterAnimator).
---------------------------------------------------------------------
local function fazerRosto(ctx, nomeParte, tipo)
	local d = ctx.dim(nomeParte)
	local fw, fh = d.X, d.Y
	local z = -d.Z / 2
	local olho = math.clamp(math.min(fw, fh) * 0.36, 0.55, 1.5)
	local ex, ey = math.max(fw * 0.23, olho * 0.68), fh * 0.1
	ctx.rosto = { parte = nomeParte, ex = ex, ey = ey, olho = olho, z = z, fw = fw, fh = fh }
	local corIris = ctx.corOlho

	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		local tam = olho * ((tipo == "doido" and lado == 1) and 1.25 or 1)
		ctx.add(nomeParte, V3(tam, tam * 1.15, 0.12), BRANCO, V3(lado * ex, ey, z - 0.06), nil, nil, "Olho" .. suf)
		-- olhando um pouquinho para dentro e para baixo (fica fofo)
		local px, py = lado * ex - lado * tam * 0.1, ey - tam * 0.08
		if tipo == "doido" then py = ey + (lado == 1 and tam * 0.15 or -tam * 0.18) end
		if tipo == "sono" then py = ey - tam * 0.2 end
		ctx.add(nomeParte, V3(tam * 0.72, tam * 0.8, 0.06), corIris, V3(px, py, z - 0.14), nil, nil, "PupilaCor" .. suf)
		ctx.add(nomeParte, V3(tam * 0.4, tam * 0.48, 0.05), ESCURO, V3(px, py - tam * 0.04, z - 0.18), nil, nil, "Pupila" .. suf)
		ctx.add(nomeParte, V3(tam * 0.22, tam * 0.22, 0.04), BRANCO, V3(px + lado * 0 + tam * 0.12, py + tam * 0.16, z - 0.22), nil, nil, "PupilaBrilho")
		ctx.add(nomeParte, V3(tam * 0.11, tam * 0.11, 0.04), BRANCO, V3(px - tam * 0.14, py - tam * 0.18, z - 0.22), nil, nil, "PupilaBrilho")
		if tipo == "sono" then
			ctx.add(nomeParte, V3(tam * 1.1, tam * 0.62, 0.06), escurecer(ctx.cores.corpo, 0.1),
				V3(lado * ex, ey + tam * 0.3, z - 0.25), nil, nil, "Palpebra" .. suf)
			ctx.add(nomeParte, V3(tam * 1.12, tam * 0.08, 0.07), ESCURO, V3(lado * ex, ey + tam * 0.0, z - 0.26), nil, nil, "Cilio")
		elseif tipo == "bravo" then
			ctx.add(nomeParte, V3(tam * 1.15, tam * 0.24, 0.1), ESCURO, V3(lado * ex, ey + tam * 0.78, z - 0.1),
				CFrame.Angles(0, 0, lado * 0.35), nil, "Sobrancelha" .. suf)
		elseif tipo == "serio" then
			ctx.add(nomeParte, V3(tam * 1.15, tam * 0.2, 0.1), ESCURO, V3(lado * ex, ey + tam * 0.72, z - 0.1), nil, nil, "Sobrancelha" .. suf)
		else
			-- cílios: linha escura em cima do olho + pontinha para fora
			ctx.add(nomeParte, V3(tam * 1.08, tam * 0.1, 0.13), ESCURO, V3(lado * ex, ey + tam * 0.6, z - 0.06), nil, nil, "Cilio")
			ctx.add(nomeParte, V3(tam * 0.2, tam * 0.1, 0.13), ESCURO, V3(lado * (ex + tam * 0.58), ey + tam * 0.66, z - 0.06),
				CFrame.Angles(0, 0, lado * 0.5), nil, "Cilio")
		end
		if tipo ~= "bravo" and tipo ~= "serio" then
			local b = ctx.add(nomeParte, V3(math.min(tam * 0.55, fw * 0.16), tam * 0.22, 0.04), ROSA,
				V3(lado * (ex + tam * 0.22), ey - tam * 0.78, z - 0.02), nil, nil, "Bochecha")
			b.Transparency = 0.2
		end
	end

	local my = -fh * 0.22
	if tipo == "feliz" then
		-- sorriso em degrau
		ctx.add(nomeParte, V3(fw * 0.22, fh * 0.07, 0.1), ESCURO, V3(0, my, z - 0.05), nil, nil, "Boca")
		for _, lado in ipairs({ -1, 1 }) do
			ctx.add(nomeParte, V3(fh * 0.07, fh * 0.07, 0.1), ESCURO, V3(lado * (fw * 0.11 + fh * 0.035), my + fh * 0.05, z - 0.05), nil, nil, "Boca")
		end
		ctx.add(nomeParte, V3(fw * 0.1, fh * 0.045, 0.08), ROSA, V3(0, my - fh * 0.03, z - 0.07), nil, nil, "Lingua")
	elseif tipo == "bravo" then
		ctx.add(nomeParte, V3(fw * 0.32, fh * 0.09, 0.1), ESCURO, V3(0, my, z - 0.05), nil, nil, "Boca")
		for _, lado in ipairs({ -1, 1 }) do
			ctx.add(nomeParte, V3(fw * 0.06, fh * 0.07, 0.06), BRANCO, V3(lado * fw * 0.1, my + fh * 0.01, z - 0.11), nil, nil, "Dente")
			ctx.add(nomeParte, V3(fw * 0.05, fh * 0.05, 0.06), BRANCO, V3(lado * fw * 0.02, my - fh * 0.015, z - 0.11), nil, nil, "Dente")
		end
	elseif tipo == "sono" then
		ctx.add(nomeParte, V3(fw * 0.1, fh * 0.08, 0.1), ESCURO, V3(0, my, z - 0.05), nil, nil, "Boca")
		ctx.add(nomeParte, V3(fw * 0.05, fh * 0.12, 0.05), rgb(150, 210, 255), V3(fw * 0.08, my - fh * 0.08, z - 0.06), nil, nil, "Baba")
	elseif tipo == "doido" then
		ctx.add(nomeParte, V3(fw * 0.3, fh * 0.17, 0.1), ESCURO, V3(0, my - fh * 0.02, z - 0.05), nil, nil, "Boca")
		ctx.add(nomeParte, V3(fw * 0.15, fh * 0.08, 0.06), ROSA, V3(fw * 0.04, my - fh * 0.08, z - 0.1), nil, nil, "Lingua")
		ctx.add(nomeParte, V3(fw * 0.06, fh * 0.06, 0.06), BRANCO, V3(-fw * 0.08, my + fh * 0.045, z - 0.1), nil, nil, "Dente")
		ctx.add(nomeParte, V3(fw * 0.06, fh * 0.06, 0.06), BRANCO, V3(fw * 0.06, my + fh * 0.045, z - 0.1), nil, nil, "Dente")
	else -- serio
		ctx.add(nomeParte, V3(fw * 0.22, fh * 0.05, 0.1), ESCURO, V3(0, my, z - 0.05), nil, nil, "Boca")
	end
end

---------------------------------------------------------------------
-- ACABAMENTO: borda clara em cima e escura embaixo (efeito "voxel"),
-- e detalhes que aparecem ao evoluir (listras no estágio 2, ombreiras e emblema no 3)
---------------------------------------------------------------------
local function bordas(ctx, nome)
	local p = ctx.partes[nome]
	if not p then return end
	local d = ctx.dim(nome)
	if d.Y < 1 then return end
	local base = p.Color
	ctx.add(nome, V3(d.X + 0.06, 0.18, d.Z + 0.06), clarear(base, 0.18), V3(0, d.Y / 2 - 0.08, 0), nil, nil, "BordaClara")
	ctx.add(nome, V3(d.X + 0.06, 0.18, d.Z + 0.06), escurecer(base, 0.18), V3(0, -d.Y / 2 + 0.08, 0), nil, nil, "BordaEscura")
end

-- Leva 3 de detalhes: dedos, narinas, reflexo de brinquedo, textura em pixels e cinto da raridade
local function detalhesFinos(ctx)
	local forma = ctx.spec.forma
	local rng = ctx.rng

	-- dedos nas mãos (bípede e blob) e dedões nos pés (bípede)
	if forma == "bipede" or forma == "blob" then
		for _, n in ipairs({ "BracoE", "BracoD" }) do
			local d = ctx.dim(n)
			if d then
				for i = -1, 1 do
					ctx.add(n, V3(d.X * 0.24, 0.28, 0.24), clarear(ctx.cores.corpo, 0.2), V3(i * d.X * 0.32, -d.Y / 2 - 0.1, -d.Z * 0.3), nil, nil, "Dedo")
				end
			end
		end
	end
	if forma == "bipede" then
		for _, n in ipairs({ "PernaE", "PernaD" }) do
			local d = ctx.dim(n)
			if d then
				for i = -1, 1, 2 do
					ctx.add(n, V3(d.X * 0.32, 0.3, 0.2), escurecer(ctx.cores.corpo, 0.45), V3(i * d.X * 0.28, -d.Y / 2 + 0.15, -d.Z / 2 - 0.42), nil, nil, "Dedao")
				end
			end
		end
	end

	-- narinas no focinho dos quadrúpedes
	if forma == "quadrupede" and ctx.partes.Cabeca then
		local d = ctx.dim("Cabeca")
		for _, lado in ipairs({ -1, 1 }) do
			ctx.add("Cabeca", V3(0.2, 0.15, 0.06), ESCURO, V3(lado * d.X * 0.1, -d.Y * 0.27, -d.Z / 2 - 0.47), nil, nil, "Narina")
		end
	end

	-- reflexo de brinquedo de plástico no canto de cima do rosto
	local r = ctx.rosto
	if r then
		local a = ctx.add(r.parte, V3(r.fw * 0.12, r.fh * 0.05, 0.04), BRANCO, V3(-r.fw * 0.36, r.fh * 0.36, r.z - 0.02), nil, nil, "Reflexo")
		local b = ctx.add(r.parte, V3(r.fw * 0.05, r.fh * 0.05, 0.04), BRANCO, V3(-r.fw * 0.43, r.fh * 0.28, r.z - 0.02), nil, nil, "Reflexo")
		a.Transparency, b.Transparency = 0.35, 0.35
	end

	-- textura em pixels nas laterais (tons um pouco mais claros e mais escuros)
	for _, n in ipairs({ "Corpo", "Cabeca" }) do
		local p = ctx.partes[n]
		local d = ctx.dim(n)
		if p and d and d.Y >= 1.2 then
			for _, lado in ipairs({ -1, 1 }) do
				for i = 1, (n == "Corpo") and 3 or 2 do
					local tam = 0.3 + rng:NextNumber() * 0.15
					local cor = (i % 2 == 0) and clarear(p.Color, 0.1) or escurecer(p.Color, 0.1)
					ctx.add(n, V3(0.05, tam, tam), cor,
						V3(lado * (d.X / 2 + 0.02), (rng:NextNumber() - 0.5) * d.Y * 0.55, (rng:NextNumber() - 0.5) * d.Z * 0.6), nil, nil, "Textura")
				end
			end
		end
	end

	-- cinto na cor da raridade (Raro pra cima) com fivela; chefes usam dourado
	local corCinto, tier = nil, 0
	local rar = ctx.spec.raridade and Data.RARIDADES[ctx.spec.raridade]
	if rar then
		tier = table.find(Data.ORDEM_RARIDADE, ctx.spec.raridade) or 0
		if tier >= 3 then corCinto = (ctx.spec.raridade == "Secreto") and rgb(240, 240, 255) or rar.cor end
	elseif ctx.spec.estagioVisual then
		corCinto, tier = OURO, 5
	end
	if corCinto and (forma == "bipede" or forma == "blob" or forma == "voador") then
		local d = ctx.dim("Corpo")
		ctx.add("Corpo", V3(d.X + 0.1, 0.16, d.Z + 0.1), corCinto, V3(0, -d.Y / 2 + 0.3, 0), nil,
			tier >= 5 and Enum.Material.Neon or nil, "Cinto")
		ctx.add("Corpo", V3(0.4, 0.3, 0.08), escurecer(corCinto, 0.25), V3(0, -d.Y / 2 + 0.3, -d.Z / 2 - 0.09), nil, Enum.Material.Metal, "Fivela")
	end
end

local function acabamento(ctx, estagio)
	bordas(ctx, "Cabeca")
	bordas(ctx, "Corpo")
	detalhesFinos(ctx)
	local d = ctx.dim("Corpo")
	if estagio >= 2 then
		for _, lado in ipairs({ -1, 1 }) do
			for i = 0, 1 do
				ctx.add("Corpo", V3(0.08, 0.22, d.Z * 0.6), ctx.cores.detalhe,
					V3(lado * (d.X / 2 + 0.04), d.Y * (0.15 - i * 0.22), 0), nil, nil, "Listra")
			end
		end
	end
	if estagio >= 3 then
		for _, n in ipairs({ "BracoE", "BracoD" }) do
			local b = ctx.dim(n)
			if b and b.Y > 0.6 then
				ctx.add(n, V3(b.X * 1.3, 0.35, b.Z * 1.3), ctx.cores.extra, V3(0, b.Y / 2 - 0.1, 0), nil, Enum.Material.Metal, "Ombreira")
			end
		end
		ctx.add("Corpo", V3(0.7, 0.7, 0.1), ctx.corElemento, V3(0, d.Y * 0.15, d.Z / 2 + 0.06), CFrame.Angles(0, 0, math.pi / 4), Enum.Material.Neon, "Emblema")
	end
end

---------------------------------------------------------------------
-- TRAÇOS DE MONSTRO: cada monstro sorteia (sempre igual pelo id) um conjunto
-- de traços para ficar com cara mais forte e diferente dos outros:
-- garras, presas, olhos de fenda/brilhantes, terceiro olho, espinhos nas costas,
-- testa brava, cicatriz e peitoral. Quanto maior o estágio, mais forte fica.
---------------------------------------------------------------------
local function hashId(id)
	local h = 7
	for i = 1, #id do h = (h * 31 + string.byte(id, i)) % 1000003 end
	return h
end
Builder.hashId = hashId

-- traços escolhidos para um id (bits do hash)
function Builder.tracos(id)
	local h = hashId(id or "x")
	local function bit(n) return math.floor(h / (2 ^ n)) % 2 == 1 end
	return {
		presas = bit(1) or bit(2),
		fenda = bit(3) and not bit(4),
		terceiroOlho = bit(5) and bit(6) and bit(7),
		espinhos = bit(8) or bit(9),
		testa = bit(10),
		cicatriz = bit(11) and bit(12),
		garras = true,
		chifres = bit(13) or bit(14),
		cabeca = 0.9 + (math.floor(h / 1357) % 16) / 100,  -- 0.90 a 1.05
		braco = 0.95 + (math.floor(h / 977) % 26) / 100,   -- 0.95 a 1.20
		largura = 0.85 + (h % 41) / 100,          -- 0.85 a 1.25
		altura = 0.88 + (math.floor(h / 41) % 33) / 100, -- 0.88 a 1.20
	}
end

local function garra(ctx, pai, pos, tam, cor)
	-- garra = base + ponta menor inclinada para frente
	ctx.add(pai, V3(tam, tam * 1.1, tam), cor, pos, CFrame.Angles(-0.5, 0, 0), nil, "Garra")
	ctx.add(pai, V3(tam * 0.55, tam * 0.9, tam * 0.55), clarear(cor, 0.25), pos + V3(0, -tam * 0.55, -tam * 0.45), CFrame.Angles(-0.9, 0, 0), nil, "Garra")
end

local function tracosMonstro(ctx, estagio)
	local spec = ctx.spec
	local t = ctx.tracos
	local forma = spec.forma
	local forca = estagio -- 1, 2, 3
	local corGarra = rgb(245, 240, 225)
	local r = ctx.rosto

	-- GARRAS nas mãos e nos pés
	if t.garras and forma ~= "peixe" and forma ~= "objeto" then
		local tam = 0.22 + forca * 0.07
		for _, n in ipairs({ "BracoE", "BracoD" }) do
			local d = ctx.dim(n)
			if d and forma ~= "voador" then
				for i = -1, 1, (forca >= 2) and 1 or 2 do
					garra(ctx, n, V3(i * d.X * 0.32, -d.Y / 2 - 0.15, -d.Z * 0.42), tam, corGarra)
				end
			end
		end
		for _, n in ipairs({ "PernaE", "PernaD" }) do
			local d = ctx.dim(n)
			if d then
				for i = -1, 1, 2 do
					garra(ctx, n, V3(i * d.X * 0.3, -d.Y / 2 + tam * 0.4, -d.Z / 2 - 0.35 - tam * 0.3), tam, corGarra)
				end
			end
		end
	end

	if r then
		local fw, fh, z = r.fw, r.fh, r.z
		local my = -fh * 0.22
		-- PRESAS saindo da boca (todo estágio 3 tem)
		if t.presas or forca >= 3 then
			local pw = math.max(0.18, fw * 0.06) * (0.8 + forca * 0.2)
			for _, lado in ipairs({ -1, 1 }) do
				ctx.add(r.parte, V3(pw, pw * 1.6, 0.12), corGarra, V3(lado * fw * 0.12, my - pw * 0.6, z - 0.12), nil, nil, "Presa")
				ctx.add(r.parte, V3(pw * 0.55, pw * 0.8, 0.12), corGarra, V3(lado * fw * 0.12, my - pw * 1.6, z - 0.12), nil, nil, "Presa")
			end
		end
		-- OLHOS de fenda (pupila fininha em pé) ou brilhantes no estágio 3
		if t.fenda then
			for _, suf in ipairs({ "E", "D" }) do
				local pup = nil
				for _, filho in ipairs(ctx.model:GetChildren()) do
					if filho.Name == "Pupila" .. suf then pup = filho end
				end
				if pup then pup.Size = V3(pup.Size.X * 0.4, pup.Size.Y * 1.25, pup.Size.Z) end
			end
		end
		if forca >= 3 then
			for _, filho in ipairs(ctx.model:GetChildren()) do
				if string.sub(filho.Name, 1, 9) == "PupilaCor" then filho.Material = Enum.Material.Neon end
			end
		end
		-- TESTA BRAVA (sobrancelhona) a partir do estágio 2, ou sempre se sorteado
		if t.testa or forca >= 2 then
			for _, lado in ipairs({ -1, 1 }) do
				ctx.add(r.parte, V3(r.olho * 1.25, r.olho * 0.28, 0.16), escurecer(ctx.cores.corpo, 0.45),
					V3(lado * r.ex, r.ey + r.olho * 0.85, z - 0.12), CFrame.Angles(0, 0, lado * 0.28), nil, "Testa")
			end
		end
		-- TERCEIRO OLHO na testa
		if t.terceiroOlho and fh > 2 then
			local tam = r.olho * 0.7
			ctx.add(r.parte, V3(tam, tam * 1.15, 0.12), BRANCO, V3(0, r.ey + r.olho * 1.15, z - 0.06), nil, nil, "OlhoTerceiro")
			ctx.add(r.parte, V3(tam * 0.65, tam * 0.75, 0.06), ctx.corOlho, V3(0, r.ey + r.olho * 1.1, z - 0.14), nil, (forca >= 3) and Enum.Material.Neon or nil, "PupilaTerceiro")
			ctx.add(r.parte, V3(tam * 0.3, tam * 0.45, 0.05), ESCURO, V3(0, r.ey + r.olho * 1.1, z - 0.18), nil, nil, "PupilaTerceiro")
		end
		-- CICATRIZ em X na bochecha
		if t.cicatriz then
			for _, a in ipairs({ 0.7, -0.7 }) do
				ctx.add(r.parte, V3(fw * 0.16, 0.1, 0.05), escurecer(ctx.cores.corpo, 0.35), V3(fw * 0.32, my + fh * 0.12, z - 0.04), CFrame.Angles(0, 0, a), nil, "Cicatriz")
			end
		end
	end

	-- ESPINHOS nas costas (crescem com o estágio)
	if t.espinhos then
		local d = ctx.dim("Corpo")
		local n = 2 + forca
		local cor = escurecer(ctx.cores.detalhe, 0.15)
		for i = 1, n do
			local alto = 0.45 + forca * 0.2 + ((i % 2 == 0) and 0.2 or 0)
			if forma == "quadrupede" or forma == "peixe" then
				ctx.add("Corpo", V3(0.45, alto, 0.6), cor, V3(0, d.Y / 2 + alto / 2 - 0.05, -d.Z * 0.4 + (i - 1) * d.Z * 0.8 / math.max(1, n - 1)), CFrame.Angles(0.35, 0, 0), nil, "Espinho")
			else
				ctx.add("Corpo", V3(0.55, 0.55, alto), cor, V3(0, d.Y * 0.4 - (i - 1) * d.Y * 0.8 / math.max(1, n - 1), d.Z / 2 + alto / 2 - 0.05), CFrame.Angles(-0.35, 0, 0), nil, "Espinho")
			end
		end
	end

	-- CHIFRES nas laterais da cabeça (estágio 2+), curvando para cima
	local trocaChifres = ctx.detalhesElemento and DetalhesElemento.TROCA_CHIFRES[spec.elemento or ""]
	if t.chifres and forca >= 2 and ctx.partes.Cabeca and forma ~= "objeto" and not trocaChifres then
		local d = ctx.dim("Cabeca")
		local cor = rgb(250, 240, 215):Lerp(ctx.cores.detalhe, 0.25)
		local tam = 0.35 + forca * 0.12
		for _, lado in ipairs({ -1, 1 }) do
			local base = V3(lado * (d.X / 2 + tam * 0.4), d.Y * 0.25, 0)
			ctx.add("Cabeca", V3(tam * 1.6, tam, tam), cor, base, CFrame.Angles(0, 0, lado * 0.3), nil, "Chifre")
			ctx.add("Cabeca", V3(tam * 0.8, tam * 1.5, tam * 0.8), cor, base + V3(lado * tam * 0.8, tam * 0.9, 0), CFrame.Angles(0, 0, -lado * 0.25), nil, "Chifre")
			ctx.add("Cabeca", V3(tam * 0.45, tam * 0.9, tam * 0.45), clarear(cor, 0.2), base + V3(lado * tam * 0.6, tam * 2, 0), CFrame.Angles(0, 0, -lado * 0.5), nil, "Chifre")
		end
	end
	-- ESPIGÕES nas ombreiras do estágio 3
	if forca >= 3 then
		for _, n in ipairs({ "BracoE", "BracoD" }) do
			local b = ctx.dim(n)
			if b and b.Y > 0.6 and forma ~= "voador" then
				for i = -1, 1, 2 do
					ctx.add(n, V3(0.3, 0.7, 0.3), rgb(230, 230, 240), V3(i * b.X * 0.3, b.Y / 2 + 0.35, 0), CFrame.Angles(0, 0, i * -0.3), Enum.Material.Metal, "Espigao")
				end
			end
		end
	end

	-- PEITORAL forte no estágio 2+ (bípede)
	if forca >= 2 and forma == "bipede" then
		local d = ctx.dim("Corpo")
		for _, lado in ipairs({ -1, 1 }) do
			ctx.add("Corpo", V3(d.X * 0.36, d.Y * 0.22, 0.12), escurecer(ctx.cores.corpo, 0.12), V3(lado * d.X * 0.2, d.Y * 0.3, -d.Z / 2 - 0.08), nil, nil, "Peitoral")
		end
	end
end

---------------------------------------------------------------------
-- AURA / BRILHO
---------------------------------------------------------------------
local function aura(ctx, cor, intensidade, textura)
	local corpo = ctx.partes.Corpo
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Aura"
	pe.Color = ColorSequence.new(cor)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 * ctx.s), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0.2, 1)
	pe.Rate = 10 * (intensidade or 1)
	pe.Lifetime = NumberRange.new(0.8, 1.5)
	pe.Speed = NumberRange.new(1 * ctx.s, 2.5 * ctx.s)
	pe.SpreadAngle = Vector2.new(180, 180)
	if textura then pe.Texture = textura end
	pe.Parent = corpo
	local luz = Instance.new("PointLight")
	luz.Name = "LuzAura"
	luz.Color = cor
	luz.Range = 7 * ctx.s
	luz.Brightness = 1.2 * (intensidade or 1)
	luz.Parent = corpo
	return pe
end

---------------------------------------------------------------------
-- ENFEITES
-- ctx.add(pai, tamanho, cor, posição, rotação?, material?, nome?)  (tudo em unidades)
-- ctx.dim(parte) -> tamanho da parte em unidades
---------------------------------------------------------------------
local E = {}

local function topo(ctx) local d = ctx.dim("Cabeca"); return d, d.Y / 2 end

local function emVolta(ctx, pai, n, tam, cor, material, nome)
	local d = ctx.dim(pai)
	local rng = ctx.rng
	for _ = 1, n do
		local face = rng:NextInteger(1, 4)
		local x, y, z = (rng:NextNumber() - 0.5) * d.X * 0.8, (rng:NextNumber() - 0.5) * d.Y * 0.8, (rng:NextNumber() - 0.5) * d.Z * 0.8
		if face == 1 then x = -d.X / 2 elseif face == 2 then x = d.X / 2 elseif face == 3 then z = d.Z / 2 else y = d.Y / 2 end
		ctx.add(pai, V3(tam, tam, tam), cor, V3(x, y, z), CFrame.Angles(0, rng:NextNumber() * 1.5, 0), material, nome)
	end
end

function E.antena(ctx)
	local _, t = topo(ctx)
	ctx.add("Cabeca", V3(0.2, 1.2, 0.2), ESCURO, V3(0, t + 0.6, 0))
	ctx.add("Cabeca", V3(0.6, 0.6, 0.6), ctx.cores.extra, V3(0, t + 1.4, 0), nil, Enum.Material.Neon, "PontaAntena")
end

local AURAS = {
	aura_fogo = rgb(255, 120, 30), aura_gelo = rgb(150, 230, 255), aura_sombra = rgb(150, 60, 255),
	aura_ouro = rgb(255, 215, 60), aura_eletrica = rgb(255, 240, 80),
}
for nome, cor in pairs(AURAS) do
	E[nome] = function(ctx) aura(ctx, cor, 1.5) end
end

function E.aureola(ctx)
	local d, t = topo(ctx)
	local w = d.X * 0.6
	for _, p in ipairs({ { 0, -w / 2, w, 0.2 }, { 0, w / 2, w, 0.2 }, { -w / 2, 0, 0.2, w }, { w / 2, 0, 0.2, w } }) do
		ctx.add("Cabeca", V3(p[3], 0.15, p[4]), rgb(255, 245, 160), V3(p[1], t + 1, p[2]), nil, Enum.Material.Neon, "Aureola")
	end
end

function E.barbatana(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(0.4, 1.6, 1.6), ctx.cores.corpo, V3(0, d.Y / 2 + 0.5, 0.2), CFrame.Angles(-0.5, 0, 0), nil, "Barbatana")
end

function E.bau(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(1.6, 1.6, 1.4), ctx.cores.extra, V3(0, 0.3, d.Z / 2 + 0.7), nil, nil, "Bau")
	ctx.add("Corpo", V3(1.0, 0.3, 0.05), BRANCO, V3(0, 0.6, d.Z / 2 + 1.42))
end

function E.bico(ctx)
	local d = ctx.dim("Cabeca")
	ctx.add("Cabeca", V3(0.9, 0.5, 0.9), ctx.cores.extra, V3(0, -d.Y * 0.12, -d.Z / 2 - 0.45), nil, nil, "Bico")
	ctx.add("Cabeca", V3(0.7, 0.3, 0.6), escurecer(ctx.cores.extra), V3(0, -d.Y * 0.12 - 0.35, -d.Z / 2 - 0.35))
end

function E.bigode(ctx)
	local r = ctx.rosto
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add(r.parte, V3(r.fw * 0.22, r.fh * 0.07, 0.15), rgb(50, 35, 25), V3(lado * r.fw * 0.12, -r.fh * 0.1, r.z - 0.1),
			CFrame.Angles(0, 0, -lado * 0.25), nil, "Bigode")
	end
end

function E.bocal(ctx)
	local d = ctx.dim("Corpo")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Corpo", V3(0.6, 0.7, 0.7), ctx.cores.detalhe, V3(lado * (d.X / 2 + 0.3), d.Y * 0.15, 0), nil, nil, "Bocal")
	end
end

function E.bolhas(ctx)
	local d = ctx.dim("Corpo")
	for i = 1, 4 do
		local tam = 0.3 + (i % 2) * 0.25
		ctx.add("Corpo", V3(tam, tam, tam), ctx.cores.detalhe, V3((i - 2.5) * d.X * 0.2, d.Y / 2 + 0.3 + i * 0.35, (i % 2 - 0.5) * 0.6),
			nil, Enum.Material.Neon, "Bolha")
	end
end

function E.bone(ctx)
	local d, t = topo(ctx)
	ctx.add("Cabeca", V3(d.X * 1.04, 0.6, d.Z * 1.04), ctx.cores.extra, V3(0, t + 0.2, 0), nil, nil, "Bone")
	ctx.add("Cabeca", V3(d.X * 0.8, 0.15, 1.2), ctx.cores.extra, V3(0, t - 0.05, -d.Z / 2 - 0.5), nil, nil, "Aba")
end

function E.botas(ctx)
	for _, n in ipairs({ "PernaE", "PernaD", "BracoE", "BracoD" }) do
		local d = ctx.dim(n)
		if d and (n:sub(1, 5) == "Perna" or ctx.spec.forma == "quadrupede") then
			ctx.add(n, V3(d.X * 1.3, 0.7, d.Z * 1.5), ctx.cores.extra, V3(0, -d.Y / 2 + 0.35, -0.15), nil, nil, "Bota")
		end
	end
end

function E.cachecol(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(d.X * 1.08, 0.55, d.Z * 1.08), ctx.cores.extra, V3(0, d.Y / 2 - 0.25, 0), nil, Enum.Material.Fabric, "Cachecol")
	ctx.add("Corpo", V3(0.6, 1.3, 0.2), ctx.cores.extra, V3(d.X * 0.2, d.Y / 2 - 0.9, -d.Z / 2 - 0.12), nil, Enum.Material.Fabric, "Cachecol")
end

local function cobertura(ctx, cor)
	local d, t = topo(ctx)
	ctx.add("Cabeca", V3(d.X * 1.04, 0.35, d.Z * 1.04), cor, V3(0, t - 0.1, 0), nil, nil, "Calda")
	for i, x in ipairs({ -0.3, 0.05, 0.32 }) do
		ctx.add("Cabeca", V3(0.4, 0.5 + i * 0.25, 0.15), cor, V3(x * d.X, t - 0.3 - i * 0.12, -d.Z / 2 - 0.05), nil, nil, "Pingo")
	end
end
function E.calda(ctx) cobertura(ctx, ctx.cores.detalhe) end
function E.cobertura(ctx) cobertura(ctx, ctx.cores.extra) end

function E.capa(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(d.X * 1.1, d.Y * 1.2, 0.2), ctx.cores.extra, V3(0, -d.Y * 0.1, d.Z / 2 + 0.15), nil, Enum.Material.Fabric, "Capa")
	ctx.add("Corpo", V3(d.X * 1.15, 0.4, d.Z * 0.5), ctx.cores.extra, V3(0, d.Y / 2 - 0.1, d.Z * 0.3), nil, Enum.Material.Fabric, "Gola")
end

function E.capacete(ctx)
	local d, t = topo(ctx)
	ctx.add("Cabeca", V3(d.X * 1.08, d.Y * 0.45, d.Z * 1.08), ctx.cores.extra, V3(0, t - d.Y * 0.15, 0), nil, nil, "Capacete")
	ctx.add("Cabeca", V3(d.X * 1.1, 0.2, d.Z * 0.2), BRANCO, V3(0, t + 0.05, 0), nil, nil, "Faixa")
end

function E.cartola(ctx)
	local d, t = topo(ctx)
	ctx.add("Cabeca", V3(d.X, 0.2, d.Z), ESCURO, V3(0, t + 0.1, 0), nil, nil, "Cartola")
	ctx.add("Cabeca", V3(d.X * 0.6, 1.6, d.Z * 0.6), ESCURO, V3(0, t + 1, 0), nil, nil, "Cartola")
	ctx.add("Cabeca", V3(d.X * 0.62, 0.3, d.Z * 0.62), rgb(200, 30, 40), V3(0, t + 0.4, 0), nil, nil, "Fita")
end

function E.casca(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(d.X * 0.9, 2.2, 2.2), ctx.cores.detalhe, V3(0, d.Y / 2 + 1, 0.4), nil, nil, "Casca")
	ctx.add("Corpo", V3(d.X * 0.92, 1.2, 1.2), escurecer(ctx.cores.detalhe), V3(0, d.Y / 2 + 1, 0.4), nil, nil, "Espiral")
	ctx.add("Corpo", V3(d.X * 0.94, 0.5, 0.5), clarear(ctx.cores.detalhe), V3(0, d.Y / 2 + 1, 0.4), nil, nil, "Espiral")
end

local function criarCauda(ctx, comprimento)
	if ctx.partes.Cauda then return ctx.partes.Cauda end
	local d = ctx.dim("Corpo")
	local cauda = ctx.parte("Cauda", V3(0.6, 0.6, comprimento), ctx.cores.corpo)
	juntar("Cauda", ctx.partes.Corpo, cauda, ctx.C(0, -d.Y * 0.1, d.Z / 2), ctx.C(0, 0, -comprimento / 2) * CFrame.Angles(0.5, 0, 0))
	return cauda
end

function E.cauda(ctx)
	local ja = ctx.partes.Cauda ~= nil
	criarCauda(ctx, 2)
	local d = ctx.dim("Cauda")
	if not ja then
		ctx.add("Cauda", V3(0.8, 0.8, 0.8), ctx.cores.detalhe, V3(0, 0, d.Z / 2), nil, nil, "PontaCauda")
	end
end

function E.cauda_ferrao(ctx)
	criarCauda(ctx, 2.4)
	local d = ctx.dim("Cauda")
	ctx.add("Cauda", V3(0.6, 1.6, 0.6), ctx.cores.corpo, V3(0, 0.7, d.Z / 2), nil, nil, "Segmento")
	ctx.add("Cauda", V3(0.5, 0.5, 1), ctx.cores.detalhe, V3(0, 1.5, d.Z / 2 - 0.4), CFrame.Angles(0.4, 0, 0), Enum.Material.Neon, "Ferrao")
end

function E.celular(ctx)
	local d = ctx.dim("BracoD")
	if not d then return end
	ctx.add("BracoD", V3(0.7, 1.1, 0.15), ESCURO, V3(0, -d.Y / 2, -0.5), nil, nil, "Celular")
	ctx.add("BracoD", V3(0.55, 0.9, 0.05), rgb(120, 200, 255), V3(0, -d.Y / 2, -0.6), nil, Enum.Material.Neon, "Tela")
end

function E.cenoura(ctx)
	local r = ctx.rosto
	ctx.add(r.parte, V3(0.45, 0.45, 1.3), ctx.cores.detalhe, V3(0, -r.fh * 0.02, r.z - 0.6), nil, nil, "Nariz")
end

function E.cereja(ctx)
	local _, t = topo(ctx)
	ctx.add("Cabeca", V3(0.9, 0.9, 0.9), ctx.cores.extra, V3(0, t + 0.6, 0), nil, nil, "Cereja")
	ctx.add("Cabeca", V3(0.15, 0.8, 0.15), rgb(70, 140, 50), V3(0.15, t + 1.3, 0), CFrame.Angles(0, 0, -0.3), nil, "Cabinho")
end

function E.chamas(ctx)
	local d, t = topo(ctx)
	local cores = { rgb(255, 120, 30), rgb(255, 230, 90), rgb(255, 120, 30) }
	for i, x in ipairs({ -0.3, 0, 0.3 }) do
		local h = (i == 2) and 1.8 or 1.2
		ctx.add("Cabeca", V3(0.7, h, 0.7), cores[i], V3(x * d.X, t + h / 2, 0), CFrame.Angles(0, 0.3 * i, 0), Enum.Material.Neon, "Chama")
	end
	local fogo = Instance.new("Fire")
	fogo.Size = 3 * ctx.s
	fogo.Heat = 6
	fogo.Parent = ctx.partes.Cabeca
end

function E.chapeu_bruxa(ctx)
	local d, t = topo(ctx)
	ctx.add("Cabeca", V3(d.X * 1.3, 0.2, d.Z * 1.3), ctx.cores.extra, V3(0, t + 0.1, 0), nil, nil, "ChapeuBruxa")
	for i = 1, 3 do
		local f = 1 - i * 0.22
		ctx.add("Cabeca", V3(d.X * 0.7 * f, 0.7, d.Z * 0.7 * f), ctx.cores.extra, V3(-0.15 * i, t + 0.1 + i * 0.6, 0.1 * i), nil, nil, "ChapeuBruxa")
	end
end

function E.chapeu_chef(ctx)
	local d, t = topo(ctx)
	ctx.add("Cabeca", V3(d.X * 0.85, 0.6, d.Z * 0.85), BRANCO, V3(0, t + 0.3, 0), nil, Enum.Material.Fabric, "ChapeuChef")
	ctx.add("Cabeca", V3(d.X * 1.1, 1.2, d.Z * 1.1), BRANCO, V3(0, t + 1.1, 0), nil, Enum.Material.Fabric, "ChapeuChef")
end

function E.chapeu_cogumelo(ctx)
	local d, t = topo(ctx)
	ctx.add("Cabeca", V3(d.X * 1.7, 1.4, d.Z * 1.7), ctx.cores.detalhe, V3(0, t + 0.6, 0), nil, nil, "Chapeu")
	for _, p in ipairs({ { -0.4, -0.3 }, { 0.35, 0.2 }, { 0, 0.5 }, { 0.5, -0.45 } }) do
		ctx.add("Cabeca", V3(0.7, 0.12, 0.7), BRANCO, V3(p[1] * d.X, t + 1.32, p[2] * d.Z), nil, nil, "Pinta")
	end
	ctx.add("Cabeca", V3(0.7, 0.7, 0.12), BRANCO, V3(-d.X * 0.4, t + 0.6, -d.Z * 0.85 - 0.02), nil, nil, "Pinta")
	ctx.add("Cabeca", V3(0.7, 0.7, 0.12), BRANCO, V3(d.X * 0.45, t + 0.7, -d.Z * 0.85 - 0.02), nil, nil, "Pinta")
end

local COURO = rgb(130, 80, 40)
function E.chapeu_couro(ctx)
	local d, t = topo(ctx)
	ctx.add("Cabeca", V3(d.X * 1.5, 0.2, d.Z * 1.4), COURO, V3(0, t + 0.1, 0), nil, nil, "Chapeu")
	ctx.add("Cabeca", V3(d.X * 0.8, 0.9, d.Z * 0.7), COURO, V3(0, t + 0.6, 0), nil, nil, "Chapeu")
	ctx.add("Cabeca", V3(d.X * 0.82, 0.2, d.Z * 0.72), escurecer(COURO, 0.4), V3(0, t + 0.3, 0), nil, nil, "Fita")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.2, 0.6, d.Z * 1.4), COURO, V3(lado * d.X * 0.75, t + 0.3, 0), CFrame.Angles(0, 0, lado * 0.4), nil, "Aba")
	end
end

function E.chapeu_pirata(ctx)
	local d, t = topo(ctx)
	ctx.add("Cabeca", V3(d.X * 1.4, 0.3, d.Z * 0.8), ESCURO, V3(0, t + 0.15, 0), nil, nil, "ChapeuPirata")
	ctx.add("Cabeca", V3(d.X * 0.9, 0.9, d.Z * 0.6), ESCURO, V3(0, t + 0.7, 0), nil, nil, "ChapeuPirata")
	ctx.add("Cabeca", V3(0.5, 0.5, 0.05), BRANCO, V3(0, t + 0.7, -d.Z * 0.3 - 0.03), nil, nil, "Caveira")
	ctx.add("Cabeca", V3(d.X * 1.42, 0.1, d.Z * 0.82), OURO, V3(0, t + 0.31, 0), nil, nil, "Borda")
end

function E.chiado(ctx)
	emVolta(ctx, "Corpo", 8, 0.35, rgb(220, 220, 230), Enum.Material.Neon, "Chiado")
	local pe = aura(ctx, rgb(200, 200, 220), 0.8)
	pe.Rate = 20
end

function E.chifres(ctx)
	local d, t = topo(ctx)
	local cor = rgb(240, 230, 200)
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.5, 1.3, 0.5), cor, V3(lado * d.X * 0.35, t + 0.5, 0), CFrame.Angles(0, 0, -lado * 0.4), nil, "Chifre")
		ctx.add("Cabeca", V3(0.35, 0.6, 0.35), cor, V3(lado * (d.X * 0.35 + 0.45), t + 1.2, 0), CFrame.Angles(0, 0, -lado * 0.8), nil, "Chifre")
	end
end

function E.chinelos(ctx)
	for _, n in ipairs({ "BracoE", "BracoD" }) do
		local d = ctx.dim(n)
		if d then
			ctx.add(n, V3(1, 0.15, 1.6), ctx.cores.extra, V3(0, -d.Y / 2 - 0.1, 0), nil, nil, "Chinelo")
			ctx.add(n, V3(0.15, 0.3, 0.6), BRANCO, V3(0, -d.Y / 2 + 0.05, -0.3), nil, nil, "Tira")
		end
	end
end

function E.cocos(ctx)
	local _, t = topo(ctx)
	for _, p in ipairs({ { -0.5, 0 }, { 0.5, 0.1 }, { 0, -0.5 } }) do
		ctx.add("Cabeca", V3(0.8, 0.8, 0.8), rgb(110, 70, 40), V3(p[1], t + 0.2, p[2]), nil, nil, "Coco")
	end
end

function E.controle(ctx)
	local d = ctx.dim("BracoD")
	if not d then return end
	ctx.add("BracoD", V3(1.4, 0.4, 0.8), ESCURO, V3(-0.4, -d.Y / 2, -0.5), nil, nil, "Controle")
	ctx.add("BracoD", V3(0.2, 0.1, 0.2), rgb(255, 60, 60), V3(-0.1, -d.Y / 2 + 0.25, -0.5), nil, Enum.Material.Neon, "Botao")
	ctx.add("BracoD", V3(0.2, 0.1, 0.2), rgb(60, 255, 90), V3(-0.4, -d.Y / 2 + 0.25, -0.6), nil, Enum.Material.Neon, "Botao")
end

function E.copa_gigante(ctx)
	local d, t = topo(ctx)
	local cor = ctx.cores.extra
	ctx.add("Cabeca", V3(d.X * 2, 2, d.Z * 2), cor, V3(0, t + 1, 0), nil, Enum.Material.Grass, "Copa")
	ctx.add("Cabeca", V3(d.X * 1.4, 1.2, d.Z * 1.4), clarear(cor, 0.15), V3(0.3, t + 2.5, -0.2), nil, Enum.Material.Grass, "Copa")
	ctx.add("Cabeca", V3(1, 1, 1), clarear(cor, 0.25), V3(-d.X * 0.8, t + 1.6, -d.Z * 0.8), nil, Enum.Material.Grass, "Copa")
end

function E.corcova(ctx)
	local d = ctx.dim("Corpo")
	for _, z in ipairs({ -0.2, 0.2 }) do
		ctx.add("Corpo", V3(1.5, 1.1, 1.4), ctx.cores.corpo, V3(0, d.Y / 2 + 0.5, z * d.Z), nil, nil, "Corcova")
	end
end

function E.coroa(ctx)
	local d, t = topo(ctx)
	local w, p = d.X * 0.75, d.Z * 0.75
	ctx.add("Cabeca", V3(w, 0.5, p), OURO, V3(0, t + 0.25, 0), nil, Enum.Material.Metal, "Coroa")
	for _, c in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 }, { 0, -1 } }) do
		ctx.add("Cabeca", V3(0.35, 0.6, 0.35), OURO, V3(c[1] * (w / 2 - 0.17), t + 0.8, c[2] * (p / 2 - 0.17)), nil, Enum.Material.Metal, "Coroa")
	end
	ctx.add("Cabeca", V3(0.4, 0.4, 0.1), rgb(255, 50, 90), V3(0, t + 0.25, -p / 2 - 0.05), nil, Enum.Material.Neon, "Joia")
end

function E.coroa_farao(ctx)
	local d, t = topo(ctx)
	local azul = ctx.cores.detalhe
	ctx.add("Cabeca", V3(d.X * 1.12, 0.6, d.Z * 1.1), OURO, V3(0, t + 0.1, 0), nil, Enum.Material.Metal, "Nemes")
	for _, lado in ipairs({ -1, 1 }) do
		for i = 0, 3 do
			ctx.add("Cabeca", V3(0.5, 0.4, d.Z * 0.6), (i % 2 == 0) and OURO or azul,
				V3(lado * (d.X / 2 + 0.25), t - 0.4 - i * 0.4, 0), nil, nil, "Nemes")
		end
	end
	ctx.add("Cabeca", V3(0.4, 0.8, 0.3), OURO, V3(0, t + 0.6, -d.Z / 2 - 0.1), nil, Enum.Material.Metal, "Cobra")
end

function E.crista(ctx)
	local _, t = topo(ctx)
	for i, z in ipairs({ -0.6, 0, 0.6 }) do
		ctx.add("Cabeca", V3(0.3, 0.8 + i * 0.25, 0.55), (i % 2 == 0) and ctx.cores.detalhe or ctx.cores.extra,
			V3(0, t + 0.4 + i * 0.12, z), CFrame.Angles(0.3, 0, 0), Enum.Material.Neon, "Crista")
	end
end

function E.cristais(ctx)
	local d, t = topo(ctx)
	for i, x in ipairs({ -0.3, 0, 0.3 }) do
		local h = (i == 2) and 2 or 1.3
		local p = ctx.add("Cabeca", V3(0.6, h, 0.6), ctx.cores.detalhe, V3(x * d.X, t + h / 2 - 0.1, 0),
			CFrame.Angles(0, 0.78, x * 0.6), Enum.Material.Neon, "Cristal")
		p.Transparency = 0.15
	end
end

function E.cubos_orbita(ctx)
	local d = ctx.dim("Corpo")
	local r = math.max(d.X, d.Z) * 0.8 + 0.8
	for i = 1, 3 do
		local a = i * math.pi * 2 / 3
		ctx.add("Corpo", V3(0.7, 0.7, 0.7), (i % 2 == 0) and ctx.cores.detalhe or ctx.cores.extra,
			V3(math.cos(a) * r, d.Y * 0.3, math.sin(a) * r), CFrame.Angles(0.6, a, 0.6), Enum.Material.Neon, "Orbita")
	end
end

function E.dentes(ctx)
	local r = ctx.rosto
	for i = -2, 2 do
		ctx.add(r.parte, V3(r.fw * 0.06, r.fh * 0.08, 0.1), BRANCO, V3(i * r.fw * 0.08, -r.fh * 0.17, r.z - 0.12), nil, nil, "Dente")
	end
end

function E.espinhos(ctx)
	for _, n in ipairs({ "Corpo", "Cabeca" }) do
		local d = ctx.dim(n)
		for _, lado in ipairs({ -1, 1 }) do
			for i = -1, 1 do
				ctx.add(n, V3(0.4, 0.15, 0.15), ctx.cores.detalhe, V3(lado * (d.X / 2 + 0.15), i * d.Y * 0.28, (i % 2) * 0.3), nil, nil, "Espinho")
			end
		end
	end
end

function E.estrela_xerife(ctx)
	local d = ctx.dim("Corpo")
	for _, a in ipairs({ 0, math.pi / 4 }) do
		ctx.add("Corpo", V3(0.7, 0.7, 0.1), OURO, V3(-d.X * 0.25, d.Y * 0.15, -d.Z / 2 - 0.06), CFrame.Angles(0, 0, a), Enum.Material.Metal, "Estrela")
	end
end

function E.faixa_ninja(ctx)
	local d = ctx.dim("Cabeca")
	ctx.add("Cabeca", V3(d.X * 1.03, 0.45, d.Z * 1.03), ctx.cores.extra, V3(0, d.Y * 0.28, 0), nil, Enum.Material.Fabric, "Faixa")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.3, 0.2, 1.2), ctx.cores.extra, V3(lado * 0.2, d.Y * 0.2, d.Z / 2 + 0.55), CFrame.Angles(0.4, lado * 0.3, 0), Enum.Material.Fabric, "Faixa")
	end
end

function E.faixas(ctx)
	for _, n in ipairs({ "Corpo", "Cabeca", "BracoE", "BracoD" }) do
		local d = ctx.dim(n)
		if d then
			for i = -1, 1 do
				ctx.add(n, V3(d.X * 1.03, 0.18, d.Z * 1.03), rgb(215, 205, 180), V3(0, i * d.Y * 0.3, 0),
					CFrame.Angles(0, 0, i * 0.08), Enum.Material.Fabric, "Faixa")
			end
		end
	end
end

function E.flor(ctx)
	local d, t = topo(ctx)
	local x = d.X * 0.3
	local cor = rgb(255, 120, 180)
	ctx.add("Cabeca", V3(0.45, 0.45, 0.45), rgb(255, 230, 60), V3(x, t + 0.35, 0), nil, nil, "Flor")
	for _, o in ipairs({ { 0.4, 0 }, { -0.4, 0 }, { 0, 0.4 }, { 0, -0.4 } }) do
		ctx.add("Cabeca", V3(0.4, 0.3, 0.4), cor, V3(x + o[1], t + 0.3, o[2]), nil, nil, "Petala")
	end
end

function E.fofo(ctx)
	local d = ctx.dim("Corpo")
	for _, p in ipairs({ { -0.5, 0.1, 0 }, { 0.5, 0, 0.1 }, { 0, 0.5, 0 }, { -0.25, 0.45, 0.3 }, { 0.3, 0.4, -0.2 } }) do
		ctx.add("Corpo", V3(1.5, 1.4, 1.5), ctx.cores.corpo, V3(p[1] * d.X, p[2] * d.Y, p[3] * d.Z), nil, nil, "Fofo")
	end
end

function E.folhas(ctx)
	local _, t = topo(ctx)
	local cor = ctx.cores.extra
	ctx.add("Cabeca", V3(0.6, 1.6, 0.6), cor, V3(0, t + 0.8, 0), nil, nil, "Folha")
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		ctx.add("Cabeca", V3(0.5, 1.4, 1), clarear(cor, (i % 2) * 0.15), V3(math.cos(a) * 0.5, t + 0.6, math.sin(a) * 0.5),
			CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, 0.6), nil, "Folha")
	end
end

function E.fones(ctx)
	local d, t = topo(ctx)
	ctx.add("Cabeca", V3(d.X * 1.12, 0.3, 0.5), ESCURO, V3(0, t + 0.15, 0), nil, nil, "Fone")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.45, 1.1, 1.1), ESCURO, V3(lado * (d.X / 2 + 0.22), d.Y * 0.1, 0), nil, nil, "Fone")
		ctx.add("Cabeca", V3(0.1, 0.6, 0.6), ctx.cores.extra, V3(lado * (d.X / 2 + 0.48), d.Y * 0.1, 0), nil, Enum.Material.Neon, "LuzFone")
	end
end

function E.fumaca(ctx)
	local _, t = topo(ctx)
	ctx.add("Cabeca", V3(0.8, 0.8, 0.8), rgb(120, 120, 125), V3(0.4, t + 1, 0), nil, nil, "Fumaca")
	ctx.add("Cabeca", V3(0.6, 0.6, 0.6), rgb(160, 160, 165), V3(-0.2, t + 1.8, 0.2), nil, nil, "Fumaca")
	local s = Instance.new("Smoke")
	s.Color = rgb(150, 150, 150)
	s.Size = 2 * ctx.s
	s.RiseVelocity = 3
	s.Opacity = 0.15
	s.Parent = ctx.partes.Cabeca
end

function E.gosma(ctx)
	local d = ctx.dim("Corpo")
	for i, x in ipairs({ -0.35, -0.1, 0.15, 0.38 }) do
		ctx.add("Corpo", V3(0.45, 0.6 + (i % 2) * 0.5, 0.15), ctx.cores.detalhe, V3(x * d.X, d.Y / 2 - 0.3 - (i % 2) * 0.25, -d.Z / 2 - 0.06),
			nil, Enum.Material.Neon, "Gosma")
	end
	ctx.add("Corpo", V3(d.X * 1.02, 0.3, d.Z * 1.02), ctx.cores.detalhe, V3(0, d.Y / 2 - 0.1, 0), nil, Enum.Material.Neon, "Gosma")
end

function E.gotas(ctx)
	emVolta(ctx, "Corpo", 6, 0.35, rgb(90, 180, 255), Enum.Material.Glass, "Gota")
end

function E.gravata(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(0.45, 0.4, 0.15), ctx.cores.extra, V3(0, d.Y / 2 - 0.3, -d.Z / 2 - 0.12), nil, nil, "Gravata")
	ctx.add("Corpo", V3(0.55, d.Y * 0.45, 0.12), ctx.cores.extra, V3(0, d.Y / 2 - 0.5 - d.Y * 0.22, -d.Z / 2 - 0.11), nil, nil, "Gravata")
end

function E.grelha(ctx)
	local d, t = topo(ctx)
	for i = -2, 2 do
		ctx.add("Cabeca", V3(d.X * 0.95, 0.1, 0.12), rgb(90, 90, 95), V3(0, t + 0.05, i * d.Z * 0.18), nil, Enum.Material.Metal, "Grelha")
	end
	for i, x in ipairs({ -0.25, 0.05, 0.3 }) do
		ctx.add("Cabeca", V3(0.4, 0.4, d.Z * 0.7), (i == 2) and rgb(150, 60, 40) or rgb(180, 80, 50), V3(x * d.X, t + 0.3, 0), nil, nil, "Linguica")
	end
end

function E.janelas(ctx)
	local d = ctx.dim("Corpo")
	local n = math.max(2, math.floor(d.Z / 1.4))
	for _, lado in ipairs({ -1, 1 }) do
		for i = 1, n do
			local z = -d.Z / 2 + (i - 0.5) * d.Z / n
			ctx.add("Corpo", V3(0.1, d.Y * 0.35, d.Z / n * 0.7), ctx.cores.extra, V3(lado * (d.X / 2 + 0.05), d.Y * 0.15, z), nil, Enum.Material.Glass, "Janela")
		end
	end
end

function E.lanterna(ctx)
	local d, t = topo(ctx)
	ctx.add("Cabeca", V3(0.2, 1.6, 0.2), escurecer(ctx.cores.corpo), V3(0, t + 0.7, -d.Z * 0.2), CFrame.Angles(-0.4, 0, 0), nil, "Haste")
	local bola = ctx.add("Cabeca", V3(0.7, 0.7, 0.7), ctx.cores.extra, V3(0, t + 1.4, -d.Z * 0.2 - 0.7), nil, Enum.Material.Neon, "Lanterna")
	local luz = Instance.new("PointLight")
	luz.Color = ctx.cores.extra
	luz.Range = 10 * ctx.s
	luz.Brightness = 2
	luz.Parent = bola
end

function E.lencol(ctx)
	local d = ctx.dim("Corpo")
	local p = ctx.add("Corpo", V3(d.X * 1.15, d.Y * 0.5, d.Z * 1.15), BRANCO, V3(0, -d.Y * 0.35, 0), nil, Enum.Material.Fabric, "Lencol")
	p.Transparency = 0.45
	for i = -1, 1 do
		local f = ctx.add("Corpo", V3(d.X * 0.3, 0.6, d.Z * 1.1), BRANCO, V3(i * d.X * 0.36, -d.Y * 0.6 - 0.3 - (i % 2) * 0.2, 0), nil, Enum.Material.Fabric, "Lencol")
		f.Transparency = 0.45
	end
end

function E.letreiro(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(d.X * 0.8, 0.6, 0.12), ESCURO, V3(0, d.Y / 2 - 0.4, -d.Z / 2 - 0.08), nil, nil, "Letreiro")
	for i = -2, 2 do
		ctx.add("Corpo", V3(0.25, 0.35, 0.05), rgb(255, 160, 30), V3(i * 0.35, d.Y / 2 - 0.4, -d.Z / 2 - 0.16), nil, Enum.Material.Neon, "Letra")
	end
end

function E.luzes_rgb(ctx)
	local d = ctx.dim("Corpo")
	local cores = { rgb(255, 50, 80), rgb(60, 255, 120), rgb(60, 140, 255) }
	for i, y in ipairs({ 0.35, 0, -0.35 }) do
		ctx.add("Corpo", V3(d.X * 1.02, 0.12, d.Z * 1.02), cores[i], V3(0, y * d.Y, 0), nil, Enum.Material.Neon, "LuzRGB")
	end
end

function E.maleta(ctx)
	local d = ctx.dim("BracoD") or ctx.dim("PernaD")
	local pai = ctx.partes.BracoD and "BracoD" or "PernaD"
	ctx.add(pai, V3(0.4, 1, 1.4), rgb(110, 70, 40), V3(0.2, -d.Y / 2 - 0.5, 0), nil, nil, "Maleta")
	ctx.add(pai, V3(0.15, 0.3, 0.6), OURO, V3(0.2, -d.Y / 2 + 0.05, 0), nil, Enum.Material.Metal, "Alca")
end

function E.manchas(ctx)
	local rng = ctx.rng
	for _, n in ipairs({ "Corpo", "Cabeca" }) do
		local d = ctx.dim(n)
		for _, lado in ipairs({ -1, 1 }) do
			local tam = 0.6 + rng:NextNumber() * 0.6
			ctx.add(n, V3(0.08, tam, tam * 1.2), ctx.cores.detalhe,
				V3(lado * (d.X / 2 + 0.03), (rng:NextNumber() - 0.5) * d.Y * 0.5, (rng:NextNumber() - 0.5) * d.Z * 0.5), nil, nil, "Mancha")
		end
	end
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(1, 0.08, 1.2), ctx.cores.detalhe, V3(d.X * 0.15, d.Y / 2 + 0.03, d.Z * 0.1), nil, nil, "Mancha")
end

function E.manteiga(ctx)
	local _, t = topo(ctx)
	ctx.add("Cabeca", V3(1.3, 0.4, 1.3), rgb(255, 235, 120), V3(0.2, t + 0.2, 0), CFrame.Angles(0, 0.3, 0), nil, "Manteiga")
	ctx.add("Cabeca", V3(0.3, 0.6, 0.1), rgb(255, 235, 120), V3(0.5, t - 0.2, -ctx.dim("Cabeca").Z / 2 - 0.05), nil, nil, "Pingo")
end

function E.marmita(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(1.8, 1, 1.3), rgb(200, 205, 215), V3(0, d.Y * 0.1, d.Z / 2 + 0.65), nil, Enum.Material.Metal, "Marmita")
	ctx.add("Corpo", V3(1.9, 0.15, 1.4), escurecer(rgb(200, 205, 215), 0.2), V3(0, d.Y * 0.1 + 0.5, d.Z / 2 + 0.65), nil, Enum.Material.Metal, "Tampa")
end

function E.migalhas(ctx)
	emVolta(ctx, "Corpo", 7, 0.22, ctx.cores.detalhe, nil, "Migalha")
end

function E.oculos(ctx)
	local r = ctx.rosto
	local tam = r.olho * 1.25
	for _, lado in ipairs({ -1, 1 }) do
		local lente = ctx.add(r.parte, V3(tam, tam * 0.8, 0.08), ESCURO, V3(lado * r.ex, r.ey, r.z - 0.3), nil, Enum.Material.Glass, "Oculos")
		lente.Transparency = 0.05
	end
	ctx.add(r.parte, V3(r.ex * 2, 0.12, 0.08), ESCURO, V3(0, r.ey + tam * 0.25, r.z - 0.3), nil, nil, "Oculos")
end

function E.olho_topo(ctx)
	local d, t = topo(ctx)
	ctx.add("Cabeca", V3(1.3, 1.3, 1.3), BRANCO, V3(0, t + 0.65, 0), nil, nil, "OlhoTopo")
	ctx.add("Cabeca", V3(0.6, 0.7, 0.1), ctx.cores.extra, V3(0, t + 0.65, -0.7), nil, Enum.Material.Neon, "PupilaTopo")
	ctx.add("Cabeca", V3(1.5, 0.2, 1.5), ctx.cores.detalhe, V3(0, t + 1.35, 0), nil, nil, "Palpebra")
end

function E.orelhas_gato(ctx)
	local d, t = topo(ctx)
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.8, 0.9, 0.35), ctx.cores.corpo, V3(lado * d.X * 0.3, t + 0.4, 0), CFrame.Angles(0, 0, -lado * 0.25), nil, "Orelha")
		ctx.add("Cabeca", V3(0.45, 0.55, 0.1), ctx.cores.detalhe, V3(lado * d.X * 0.3, t + 0.35, -0.22), CFrame.Angles(0, 0, -lado * 0.25), nil, "Orelha")
	end
end

function E.palito(ctx)
	local _, t = topo(ctx)
	ctx.add("Cabeca", V3(0.5, 1.4, 0.25), MADEIRA, V3(0, t + 0.6, 0), nil, Enum.Material.Wood, "Palito")
end

function E.pincas(ctx)
	local bipede = ctx.spec.forma == "bipede"
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		local pai, pos
		if bipede and ctx.partes["Braco" .. suf] then
			pai = "Braco" .. suf
			pos = V3(0, -ctx.dim(pai).Y / 2 - 0.4, -0.2)
		else
			pai = "Corpo"
			local d = ctx.dim("Corpo")
			pos = V3(lado * (d.X / 2 + 0.4), 0, -d.Z / 2 - 0.5)
		end
		local cor = escurecer(ctx.cores.corpo, 0.1)
		ctx.add(pai, V3(1.2, 0.8, 1.4), cor, pos, nil, nil, "Pinca")
		ctx.add(pai, V3(0.5, 0.5, 0.9), cor, pos + V3(0, 0.6, -0.3), CFrame.Angles(0.4, 0, 0), nil, "Pinca")
	end
end

function E.pipocas(ctx)
	emVolta(ctx, "Corpo", 8, 0.45, rgb(255, 250, 220), nil, "Pipoca")
	emVolta(ctx, "Cabeca", 4, 0.4, rgb(255, 230, 130), nil, "Pipoca")
end

function E.pixels(ctx)
	local cores = { ctx.cores.detalhe, ctx.cores.extra, BRANCO }
	local d = ctx.dim("Corpo")
	local rng = ctx.rng
	for i = 1, 7 do
		local a = rng:NextNumber() * math.pi * 2
		local r = math.max(d.X, d.Z) * 0.7 + rng:NextNumber()
		ctx.add("Corpo", V3(0.4, 0.4, 0.4), cores[(i % 3) + 1], V3(math.cos(a) * r, (rng:NextNumber() - 0.3) * d.Y * 1.5, math.sin(a) * r),
			nil, Enum.Material.Neon, "Pixel")
	end
end

function E.porta_geladeira(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(d.X * 0.85, d.Y * 0.85, 0.12), clarear(ctx.cores.detalhe, 0.1), V3(0, 0, -d.Z / 2 - 0.06), nil, nil, "Porta")
	ctx.add("Corpo", V3(0.15, d.Y * 0.35, 0.2), rgb(170, 170, 180), V3(d.X * 0.32, 0, -d.Z / 2 - 0.2), nil, Enum.Material.Metal, "Puxador")
end

function E.presas_mamute(ctx)
	local r = ctx.rosto
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add(r.parte, V3(0.4, 0.4, 1.8), rgb(255, 250, 235), V3(lado * r.fw * 0.3, -r.fh * 0.3, r.z - 0.7), CFrame.Angles(0.5, 0, 0), nil, "Presa")
	end
	ctx.add(r.parte, V3(0.8, 1.8, 0.8), ctx.cores.corpo, V3(0, -r.fh * 0.35, r.z - 0.4), nil, nil, "Tromba")
end

function E.rabisco(ctx)
	for _, n in ipairs({ "Corpo", "AsaE", "AsaD" }) do
		local d = ctx.dim(n)
		if d then
			for i = -1, 1 do
				ctx.add(n, V3(d.X * 0.6, 0.06, 0.1), ctx.cores.detalhe, V3(0, d.Y / 2 + 0.01, i * d.Z * 0.25),
					CFrame.Angles(0, i * 0.3, 0), nil, "Rabisco")
			end
		end
	end
end

function E.rachaduras(ctx)
	for _, n in ipairs({ "Corpo", "Cabeca" }) do
		local d = ctx.dim(n)
		for _, lado in ipairs({ -1, 1 }) do
			ctx.add(n, V3(0.06, d.Y * 0.6, 0.15), ctx.cores.detalhe, V3(lado * (d.X / 2 + 0.02), 0, lado * 0.3),
				CFrame.Angles(lado * 0.4, 0, 0), Enum.Material.Neon, "Rachadura")
		end
	end
end

function E.raios(ctx)
	local d = ctx.dim("Corpo")
	for i, x in ipairs({ -0.3, 0, 0.3 }) do
		ctx.add("Corpo", V3(0.2, 1, 0.2), rgb(255, 240, 60), V3(x * d.X, -d.Y / 2 - 0.6, 0), CFrame.Angles(0, 0, (i % 2 == 0) and 0.5 or -0.5),
			Enum.Material.Neon, "Raio")
	end
end

function E.rodas(ctx)
	local d = ctx.dim("Corpo")
	local n = d.Z > 4 and 3 or 2
	for _, lado in ipairs({ -1, 1 }) do
		for i = 1, n do
			local z = -d.Z / 2 + (i - 0.5) * d.Z / n
			ctx.add("Corpo", V3(0.5, 1.2, 1.2), ESCURO, V3(lado * (d.X / 2), -d.Y / 2, z), nil, nil, "Roda")
			ctx.add("Corpo", V3(0.55, 0.5, 0.5), rgb(180, 180, 190), V3(lado * (d.X / 2), -d.Y / 2, z), nil, Enum.Material.Metal, "Calota")
		end
	end
end

function E.sanfona(ctx)
	local d = ctx.dim("Corpo")
	for i = -3, 3 do
		ctx.add("Corpo", V3(0.28, 1.3, 0.9), (i % 2 == 0) and ctx.cores.extra or BRANCO,
			V3(i * 0.3, -d.Y * 0.05, -d.Z / 2 - 0.5), nil, nil, "Sanfona")
	end
end

function E.skate(ctx)
	local d = ctx.dim("Corpo")
	local y = -d.Y / 2 - ctx.alturaPerna - 0.15
	local comprimento = math.max(d.Z * 1.3, 3)
	ctx.add("Corpo", V3(d.X * 1.1, 0.25, comprimento), ctx.cores.extra, V3(0, y, 0), nil, nil, "Skate")
	for _, z in ipairs({ -1, 1 }) do
		ctx.add("Corpo", V3(d.X * 0.9, 0.35, 0.35), ESCURO, V3(0, y - 0.3, z * comprimento * 0.35), nil, nil, "RodinhaSkate")
	end
end

function E.talo(ctx)
	local _, t = topo(ctx)
	ctx.add("Cabeca", V3(0.5, 0.9, 0.5), ctx.cores.extra, V3(0, t + 0.4, 0), CFrame.Angles(0, 0, 0.3), nil, "Talo")
	ctx.add("Cabeca", V3(0.9, 0.15, 0.5), ctx.cores.extra, V3(0.4, t + 0.2, 0), CFrame.Angles(0, 0, -0.2), nil, "Folha")
end

function E.tampa(ctx)
	local d, t = topo(ctx)
	ctx.add("Cabeca", V3(d.X * 0.5, 0.5, d.Z * 0.5), ctx.cores.detalhe, V3(0, t + 0.25, 0), nil, nil, "Tampa")
	ctx.add("Cabeca", V3(0.4, 0.3, 0.4), ctx.cores.detalhe, V3(0, t + 0.65, 0), nil, nil, "Tampa")
end

function E.tapa_olho(ctx)
	local r = ctx.rosto
	ctx.add(r.parte, V3(r.olho * 1.2, r.olho * 1.2, 0.1), ESCURO, V3(r.ex, r.ey, r.z - 0.25), nil, nil, "TapaOlho")
	ctx.add(r.parte, V3(r.fw * 1.02, 0.15, ctx.dim(r.parte).Z * 1.02), ESCURO, V3(0, r.ey + r.olho * 0.3, 0), CFrame.Angles(0, 0, -0.25), nil, "Tira")
end

function E.tela_peito(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(d.X * 0.5, d.Y * 0.35, 0.1), ctx.cores.extra, V3(0, 0, -d.Z / 2 - 0.12), nil, Enum.Material.Neon, "Tela")
end

function E.tela_rosto(ctx)
	local r = ctx.rosto
	ctx.add(r.parte, V3(r.fw * 0.85, r.fh * 0.75, 0.04), ctx.cores.detalhe, V3(0, 0, r.z - 0.02), nil, Enum.Material.Neon, "Tela")
end

function E.tentaculos(ctx)
	local d = ctx.dim("Corpo")
	for i = 0, 5 do
		local a = i * math.pi / 3
		local x, z = math.cos(a) * d.X * 0.35, math.sin(a) * d.Z * 0.35
		ctx.add("Corpo", V3(0.55, 1.4, 0.55), ctx.cores.corpo, V3(x, -d.Y / 2 - 0.5, z), CFrame.Angles(math.sin(a) * 0.3, 0, -math.cos(a) * 0.3), nil, "Tentaculo")
		ctx.add("Corpo", V3(0.45, 0.4, 0.45), ctx.cores.detalhe, V3(x * 1.25, -d.Y / 2 - 1.2, z * 1.25), nil, nil, "Ventosa")
	end
end

function E.travesseiro(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(1.8, 0.7, 1.2), rgb(200, 220, 255), V3(0, d.Y * 0.1, d.Z / 2 + 0.6), CFrame.Angles(0, 0, 0.2), Enum.Material.Fabric, "Travesseiro")
end

function E.turbina(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(1.1, 1.1, 1.8), rgb(150, 155, 165), V3(0, d.Y * 0.1, d.Z / 2 + 0.9), nil, Enum.Material.Metal, "Turbina")
	local bocal = ctx.add("Corpo", V3(0.8, 0.8, 0.1), rgb(80, 200, 255), V3(0, d.Y * 0.1, d.Z / 2 + 1.82), nil, Enum.Material.Neon, "Jato")
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(rgb(80, 200, 255))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new(0.4 * ctx.s, 0)
	pe.Lifetime = NumberRange.new(0.2, 0.4)
	pe.Rate = 30
	pe.Speed = NumberRange.new(6, 9)
	pe.EmissionDirection = Enum.NormalId.Back
	pe.Parent = bocal
end

function E.xicara(ctx)
	local d = ctx.dim("Corpo")
	local y = d.Y / 2 + 0.6
	ctx.add("Corpo", V3(1.4, 1.2, 1.4), BRANCO, V3(0, y, 0.2), nil, nil, "Xicara")
	ctx.add("Corpo", V3(1.2, 0.1, 1.2), ctx.cores.extra, V3(0, y + 0.6, 0.2), nil, nil, "Cafe")
	ctx.add("Corpo", V3(0.25, 0.7, 0.6), BRANCO, V3(0.8, y, 0.2), nil, nil, "Asa")
	local f = Instance.new("Smoke")
	f.Size = 0.6 * ctx.s
	f.Opacity = 0.1
	f.RiseVelocity = 2
	f.Color = BRANCO
	f.Parent = ctx.partes.Corpo
end

---------------------------------------------------------------------
-- ENFEITES DA LEVA 2 (inclui os espaciais)
---------------------------------------------------------------------
function E.aletas(ctx)
	local d = ctx.dim("Corpo")
	for i = 0, 3 do
		local a = i * math.pi / 2
		ctx.add("Corpo", V3(0.2, 1.4, 1.2), ctx.cores.detalhe, V3(math.cos(a) * (d.X / 2 + 0.3), -d.Y / 2 + 0.5, math.sin(a) * (d.Z / 2 + 0.3)),
			CFrame.Angles(0, -a, 0), nil, "Aleta")
	end
end

function E.anel_planeta(ctx)
	local d = ctx.dim("Corpo")
	local r = math.max(d.X, d.Z) * 0.75 + 0.6
	for i = 0, 11 do
		local a = i * math.pi / 6
		local p = ctx.add("Corpo", V3(0.9, 0.18, 0.5), (i % 2 == 0) and ctx.cores.extra or clarear(ctx.cores.extra, 0.3),
			V3(math.cos(a) * r, 0, math.sin(a) * r), CFrame.Angles(0, -a + math.pi / 2, 0.25), nil, "Anel")
		p.Transparency = 0.1
	end
end

function E.antenas_et(ctx)
	local d, t = topo(ctx)
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.18, 1.4, 0.18), ctx.cores.corpo, V3(lado * d.X * 0.25, t + 0.65, 0), CFrame.Angles(0, 0, -lado * 0.3), nil, "Antena")
		ctx.add("Cabeca", V3(0.5, 0.5, 0.5), ctx.cores.extra, V3(lado * (d.X * 0.25 + 0.4), t + 1.35, 0), nil, Enum.Material.Neon, "PontaAntena")
	end
end

function E.bandeira(ctx)
	local d = ctx.dim("BracoD")
	if not d then return end
	ctx.add("BracoD", V3(0.15, 3, 0.15), rgb(200, 200, 210), V3(0, -d.Y / 2 + 1, -0.4), nil, Enum.Material.Metal, "Mastro")
	ctx.add("BracoD", V3(0.08, 0.9, 1.4), ctx.cores.extra, V3(0, -d.Y / 2 + 2.1, -1.1), nil, Enum.Material.Fabric, "Bandeira")
end

function E.barbante(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(0.5, 0.4, 0.5), escurecer(ctx.cores.corpo, 0.2), V3(0, -d.Y / 2 - 0.2, 0), nil, nil, "No")
	for i = 1, 4 do
		ctx.add("Corpo", V3(0.08, 0.6, 0.08), BRANCO, V3((i % 2) * 0.15, -d.Y / 2 - 0.4 - i * 0.55, 0), nil, nil, "Barbante")
	end
end

function E.batata_frita(ctx)
	local d = ctx.dim("BracoD") or ctx.dim("Corpo")
	local pai = ctx.partes.BracoD and "BracoD" or "Corpo"
	local y = pai == "BracoD" and (-d.Y / 2) or 0
	ctx.add(pai, V3(0.9, 0.9, 0.7), rgb(220, 40, 40), V3(0.3, y, -0.6), nil, nil, "Caixinha")
	for i = -1, 1 do
		ctx.add(pai, V3(0.18, 0.9, 0.18), rgb(255, 210, 80), V3(0.3 + i * 0.22, y + 0.6, -0.6), CFrame.Angles(0, 0, i * 0.15), nil, "Batata")
	end
end

function E.bico_foguete(ctx)
	local d, t = topo(ctx)
	for i = 1, 3 do
		local f = 1 - i * 0.25
		ctx.add("Cabeca", V3(d.X * f, 0.6, d.Z * f), ctx.cores.detalhe, V3(0, t + i * 0.55 - 0.25, 0), nil, nil, "Bico")
	end
end

function E.canhao(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(0.9, 0.9, 1.2), ctx.cores.extra, V3(0, d.Y / 2 + 0.45, 0.2), nil, Enum.Material.Metal, "Torre")
	ctx.add("Corpo", V3(0.4, 0.4, 2), escurecer(ctx.cores.extra, 0.2), V3(0, d.Y / 2 + 0.55, -1), nil, Enum.Material.Metal, "Cano")
end

function E.capacete_espacial(ctx)
	local d = ctx.dim("Cabeca")
	local p = ctx.add("Cabeca", V3(d.X * 1.2, d.Y * 1.15, d.Z * 1.2), rgb(190, 230, 255), V3(0, d.Y * 0.05, 0), nil, Enum.Material.Glass, "Capacete")
	p.Transparency = 0.7
	ctx.add("Cabeca", V3(d.X * 1.25, 0.35, d.Z * 1.25), rgb(230, 230, 235), V3(0, -d.Y / 2 - 0.05, 0), nil, Enum.Material.Metal, "Gola")
end

function E.carapaca(ctx)
	local d = ctx.dim("Corpo")
	for i = -2, 2 do
		ctx.add("Corpo", V3(d.X * 1.08, d.Y * 0.5 + 0.2, 0.7), (i % 2 == 0) and ctx.cores.detalhe or escurecer(ctx.cores.detalhe, 0.15),
			V3(0, d.Y * 0.3, i * d.Z * 0.18), nil, nil, "Carapaca")
	end
end

function E.confete(ctx)
	local cores = { rgb(255, 80, 120), rgb(80, 200, 255), rgb(255, 230, 60), rgb(120, 255, 120) }
	local d = ctx.dim("Corpo")
	local rng = ctx.rng
	for i = 1, 10 do
		local a = rng:NextNumber() * math.pi * 2
		local r = math.max(d.X, d.Z) * 0.6 + rng:NextNumber() * 0.8
		ctx.add("Corpo", V3(0.25, 0.05, 0.15), cores[(i % 4) + 1], V3(math.cos(a) * r, (rng:NextNumber() - 0.5) * d.Y * 1.6, math.sin(a) * r),
			CFrame.Angles(rng:NextNumber() * 3, rng:NextNumber() * 3, 0), nil, "Confete")
	end
end

function E.crateras(ctx)
	local rng = ctx.rng
	for _, n in ipairs({ "Corpo", "Cabeca" }) do
		local d = ctx.dim(n)
		if d and d.Y >= 1 then
			for _, lado in ipairs({ -1, 1 }) do
				local tam = 0.5 + rng:NextNumber() * 0.5
				local pos = V3(lado * (d.X / 2 + 0.02), (rng:NextNumber() - 0.5) * d.Y * 0.5, (rng:NextNumber() - 0.5) * d.Z * 0.5)
				ctx.add(n, V3(0.06, tam, tam), escurecer(ctx.cores.corpo, 0.25), pos, nil, nil, "Cratera")
				ctx.add(n, V3(0.08, tam * 0.5, tam * 0.5), escurecer(ctx.cores.corpo, 0.4), pos, nil, nil, "Cratera")
			end
			ctx.add(n, V3(0.7, 0.06, 0.7), escurecer(ctx.cores.corpo, 0.25), V3(-d.X * 0.2, d.Y / 2 + 0.02, d.Z * 0.15), nil, nil, "Cratera")
		end
	end
end

function E.crista_galo(ctx)
	local _, t = topo(ctx)
	for i, z in ipairs({ -0.5, 0, 0.5 }) do
		ctx.add("Cabeca", V3(0.35, 0.6 + (i == 2 and 0.4 or 0.15), 0.5), rgb(230, 30, 40), V3(0, t + 0.35 + (i == 2 and 0.15 or 0), z), nil, nil, "Crista")
	end
	local r = ctx.rosto
	ctx.add(r.parte, V3(0.35, 0.5, 0.2), rgb(230, 30, 40), V3(0, -r.fh * 0.35, r.z - 0.5), nil, nil, "Barbela")
end

function E.cupula_ovni(ctx)
	local d = ctx.dim("Corpo")
	local p = ctx.add("Corpo", V3(d.X * 0.55, 1.4, d.Z * 0.55), rgb(160, 230, 255), V3(0, d.Y / 2 + 0.6, 0), nil, Enum.Material.Glass, "Cupula")
	p.Transparency = 0.5
	ctx.add("Corpo", V3(d.X * 1.3, 0.3, d.Z * 1.3), escurecer(ctx.cores.corpo, 0.15), V3(0, 0, 0), nil, Enum.Material.Metal, "Disco")
end

function E.estrelas(ctx)
	local d = ctx.dim("Corpo")
	local r = math.max(d.X, d.Z) * 0.7 + 1.2
	for i = 0, 4 do
		local a = i * math.pi * 2 / 5
		local pos = V3(math.cos(a) * r, d.Y * 0.4 + (i % 2) * 0.8, math.sin(a) * r)
		for _, rot in ipairs({ 0, math.pi / 4 }) do
			ctx.add("Corpo", V3(0.45, 0.45, 0.1), rgb(255, 240, 140), pos, CFrame.Angles(0, -a, rot), Enum.Material.Neon, "Estrela")
		end
	end
end

function E.janela_foguete(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(1.1, 1.1, 0.12), rgb(200, 200, 210), V3(0, d.Y * 0.3, d.Z / 2 + 0.06), nil, Enum.Material.Metal, "Janela")
	ctx.add("Corpo", V3(0.8, 0.8, 0.14), ctx.cores.extra, V3(0, d.Y * 0.3, d.Z / 2 + 0.08), nil, Enum.Material.Glass, "Vidro")
end

function E.luzes_ovni(ctx)
	local d = ctx.dim("Corpo")
	local r = d.X * 0.62
	local cores = { rgb(255, 80, 80), rgb(80, 255, 120), rgb(80, 160, 255), rgb(255, 230, 60) }
	for i = 0, 7 do
		local a = i * math.pi / 4
		ctx.add("Corpo", V3(0.35, 0.35, 0.35), cores[(i % 4) + 1], V3(math.cos(a) * r, -0.1, math.sin(a) * r), nil, Enum.Material.Neon, "LuzOvni")
	end
end

function E.luzes_semaforo(ctx)
	local d = ctx.dim("Corpo")
	local cores = { rgb(255, 50, 50), rgb(255, 210, 40), rgb(60, 255, 120) }
	for i, y in ipairs({ 0.33, 0, -0.33 }) do
		for _, lado in ipairs({ -1, 1 }) do -- luzes nas laterais (a frente é o rosto)
			ctx.add("Corpo", V3(0.12, 0.9, 0.9), cores[i], V3(lado * (d.X / 2 + 0.06), y * d.Y, 0), nil, Enum.Material.Neon, "Luz")
			ctx.add("Corpo", V3(0.4, 0.15, 1.1), ESCURO, V3(lado * (d.X / 2 + 0.2), y * d.Y + 0.55, 0), nil, nil, "Pala")
		end
	end
end

function E.microfone(ctx)
	local d = ctx.dim("BracoD")
	local pai = d and "BracoD" or "Corpo"
	d = d or ctx.dim("Corpo")
	local y = pai == "BracoD" and (-d.Y / 2) or 0
	local x = pai == "BracoD" and 0 or (d.X / 2 + 0.3)
	ctx.add(pai, V3(0.25, 0.9, 0.25), ESCURO, V3(x, y, -0.45), CFrame.Angles(-0.4, 0, 0), nil, "Microfone")
	ctx.add(pai, V3(0.5, 0.5, 0.5), rgb(190, 190, 200), V3(x, y + 0.5, -0.65), nil, Enum.Material.Metal, "Microfone")
end

function E.mochila_jato(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(d.X * 0.8, d.Y * 0.7, 0.7), rgb(220, 220, 228), V3(0, d.Y * 0.05, d.Z / 2 + 0.35), nil, Enum.Material.Metal, "Mochila")
	for _, lado in ipairs({ -1, 1 }) do
		local b = ctx.add("Corpo", V3(0.5, 0.3, 0.5), rgb(255, 150, 40), V3(lado * d.X * 0.22, -d.Y * 0.35, d.Z / 2 + 0.45), nil, Enum.Material.Neon, "Jato")
		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(rgb(255, 160, 50))
		pe.LightEmission = 1
		pe.Size = NumberSequence.new(0.3 * ctx.s, 0)
		pe.Lifetime = NumberRange.new(0.2, 0.4)
		pe.Rate = 20
		pe.Speed = NumberRange.new(4, 6)
		pe.EmissionDirection = Enum.NormalId.Bottom
		pe.Parent = b
	end
end

function E.orelhas_urso(ctx)
	local d, t = topo(ctx)
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.8, 0.7, 0.5), ctx.cores.corpo, V3(lado * d.X * 0.35, t + 0.3, 0.1), nil, nil, "Orelha")
		ctx.add("Cabeca", V3(0.45, 0.4, 0.1), ctx.cores.detalhe, V3(lado * d.X * 0.35, t + 0.3, -0.18), nil, nil, "Orelha")
	end
end

function E.paineis_solares(ctx)
	local d = ctx.dim("Corpo")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Corpo", V3(0.8, 0.2, 0.2), rgb(180, 180, 190), V3(lado * (d.X / 2 + 0.4), 0, 0), nil, Enum.Material.Metal, "Haste")
		ctx.add("Corpo", V3(2.6, 0.1, 1.8), ctx.cores.detalhe, V3(lado * (d.X / 2 + 2.1), 0, 0), nil, Enum.Material.Glass, "Painel")
		for i = -1, 1 do
			ctx.add("Corpo", V3(0.06, 0.12, 1.82), rgb(200, 200, 210), V3(lado * (d.X / 2 + 2.1) + i * 0.85, 0, 0), nil, Enum.Material.Metal, "Grade")
		end
	end
end

function E.pantufas(ctx)
	for _, n in ipairs({ "BracoE", "BracoD", "PernaE", "PernaD" }) do
		local d = ctx.dim(n)
		if d then
			ctx.add(n, V3(d.X * 1.4, 0.55, d.Z * 1.6), ctx.cores.detalhe, V3(0, -d.Y / 2 + 0.25, -0.15), nil, Enum.Material.Fabric, "Pantufa")
			ctx.add(n, V3(0.25, 0.25, 0.1), BRANCO, V3(0, -d.Y / 2 + 0.4, -d.Z * 0.8 - 0.2), nil, nil, "Pompom")
		end
	end
end

function E.pintas(ctx)
	local d = ctx.dim("Corpo")
	for _, p in ipairs({ { -0.25, -0.2 }, { 0.25, -0.25 }, { -0.2, 0.2 }, { 0.22, 0.25 }, { 0, 0 } }) do
		ctx.add("Corpo", V3(0.7, 0.08, 0.7), ctx.cores.detalhe, V3(p[1] * d.X, d.Y / 2 + 0.03, p[2] * d.Z), nil, nil, "Pinta")
	end
	ctx.add("Corpo", V3(0.12, 0.1, d.Z * 0.95), ctx.cores.detalhe, V3(0, d.Y / 2 + 0.04, 0), nil, nil, "Risca")
end

function E.pontas_estrela(ctx)
	local d = ctx.dim("Corpo")
	for i = 0, 4 do
		local a = i * math.pi * 2 / 5 + math.pi / 2
		ctx.add("Corpo", V3(0.9, 0.9, d.Z * 0.7), ctx.cores.corpo, V3(math.cos(a) * (d.X / 2 + 0.3), math.sin(a) * (d.Y / 2 + 0.3), 0),
			CFrame.Angles(0, 0, a + math.pi / 4), nil, "Ponta")
	end
end

function E.propulsor(ctx)
	local d = ctx.dim("Corpo")
	local bocal = ctx.add("Corpo", V3(d.X * 0.6, 0.5, d.Z * 0.6), rgb(90, 90, 100), V3(0, -d.Y / 2 - 0.25, 0), nil, Enum.Material.Metal, "Propulsor")
	local f = Instance.new("Fire")
	f.Size = 3 * ctx.s
	f.Heat = -8
	f.Color = rgb(255, 140, 40)
	f.SecondaryColor = rgb(255, 240, 150)
	f.Parent = bocal
end

function E.raio_trator(ctx)
	local d = ctx.dim("Corpo")
	local p = ctx.add("Corpo", V3(d.X * 0.5, 4, d.Z * 0.5), rgb(150, 255, 170), V3(0, -d.Y / 2 - 2, 0), nil, Enum.Material.Neon, "RaioTrator")
	p.Transparency = 0.75
	p.CanQuery = false
end

function E.rastro(ctx)
	local d = ctx.dim("Corpo")
	for i = 1, 4 do
		local p = ctx.add("Corpo", V3(d.X * (1 - i * 0.18), d.Y * (1 - i * 0.18), 0.8), (i % 2 == 0) and ctx.cores.extra or ctx.cores.detalhe,
			V3(0, 0, d.Z / 2 + 0.2 + i * 0.85), nil, Enum.Material.Neon, "Rastro")
		p.Transparency = 0.15 + i * 0.15
	end
end

function E.sinos(ctx)
	local d = ctx.dim("Corpo")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Corpo", V3(0.7, 0.6, 0.7), OURO, V3(lado * d.X * 0.3, d.Y / 2 + 0.3, 0), nil, Enum.Material.Metal, "Sino")
		ctx.add("Corpo", V3(0.2, 0.3, 0.2), escurecer(OURO, 0.3), V3(lado * d.X * 0.3, d.Y / 2 + 0.75, 0), nil, nil, "Sino")
	end
end

function E.tostado(ctx)
	for _, n in ipairs({ "Corpo", "Cabeca" }) do
		local d = ctx.dim(n)
		ctx.add(n, V3(d.X * 1.02, 0.4, d.Z * 1.02), ctx.cores.detalhe, V3(0, -d.Y / 2 + 0.2, 0), nil, nil, "Tostado")
	end
	local d, t = topo(ctx)
	ctx.add("Cabeca", V3(d.X * 1.02, 0.25, d.Z * 1.02), ctx.cores.detalhe, V3(0, t - 0.12, 0), nil, nil, "Tostado")
end

function E.touca(ctx)
	local d, t = topo(ctx)
	ctx.add("Cabeca", V3(d.X * 1.06, 0.8, d.Z * 1.06), ctx.cores.detalhe, V3(0, t + 0.1, 0), nil, Enum.Material.Fabric, "Touca")
	ctx.add("Cabeca", V3(d.X * 0.7, 0.6, d.Z * 0.6), ctx.cores.detalhe, V3(0.3, t + 0.7, 0.4), CFrame.Angles(0.3, 0, -0.4), Enum.Material.Fabric, "Touca")
	ctx.add("Cabeca", V3(0.6, 0.6, 0.6), ctx.cores.extra, V3(0.8, t + 0.9, 0.9), nil, Enum.Material.Fabric, "Pompom")
end

Builder.ENFEITES = E

---------------------------------------------------------------------
-- ARTICULAÇÕES (joelho, cotovelo e cauda em 2 partes)
-- Depois que o monstro está pronto, cada perna/braço comprido é cortado no meio:
-- a parte de baixo vira "CanelaE"/"AntebracoE" presa por um Motor6D "JoelhoE"/"CotoveloE".
-- Pés, mãos e enfeites da metade de baixo passam a seguir a parte de baixo.
-- O MonsterAnimator dobra essas juntas sozinho (andar, pular, atacar).
---------------------------------------------------------------------
local function motorDe(model, parte)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part1 == parte then return d end
	end
	return nil
end

local EIXOS = { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis }
local function comp(v, i) return i == 1 and v.X or (i == 2 and v.Y or v.Z) end

-- corta a parte em 2 no eixo onde fica a junta dela. Devolve a parte de baixo (ou nil)
local function cortar(ctx, nome, nomeBaixo, nomeJunta, fracao)
	local model = ctx.model
	local p = ctx.partes[nome]
	if not p then return nil end
	local mot = motorDe(model, p)
	if not mot then return nil end
	local tam = p.Size
	local junta = mot.C1.Position -- onde a parte se prende, no espaço dela
	-- eixo do membro: aquele em que a junta está mais perto da ponta
	local eixo, melhor = 2, -1
	for i = 1, 3 do
		local m = math.abs(comp(junta, i)) / math.max(comp(tam, i) / 2, 1e-3)
		if m > melhor and comp(tam, i) >= math.max(tam.X, tam.Y, tam.Z) * 0.6 then eixo, melhor = i, m end
	end
	local L = comp(tam, eixo)
	local sinal = comp(junta, eixo) >= 0 and 1 or -1
	local perto, longe = sinal * L / 2, -sinal * L / 2
	local k = comp(junta, eixo) + (longe - comp(junta, eixo)) * (fracao or 0.5) -- ponto do joelho
	local du = (k + perto) / 2 -- novo centro da parte de cima
	local cl = (k + longe) / 2 -- centro da parte de baixo
	local ax = EIXOS[eixo]
	local cfVelho = p.CFrame
	local soldas = {}
	for _, d in ipairs(model:GetDescendants()) do
		if (d:IsA("WeldConstraint") or d:IsA("Weld")) and (d.Part0 == p or d.Part1 == p) then
			table.insert(soldas, d)
		end
	end
	local function tamEixo(v) return Vector3.new(eixo == 1 and v or tam.X, eixo == 2 and v or tam.Y, eixo == 3 and v or tam.Z) end
	-- parte de cima
	p.Size = tamEixo(math.abs(perto - k))
	p.CFrame = cfVelho * CFrame.new(ax * du)
	mot.C1 = CFrame.new(-ax * du) * mot.C1
	-- parte de baixo
	local baixo = novaParte(model, nomeBaixo, tamEixo(math.abs(k - longe)), p.Color, p.Material)
	baixo.Size = Vector3.new(baixo.Size.X * (eixo == 1 and 1 or 0.94), baixo.Size.Y * (eixo == 2 and 1 or 0.94), baixo.Size.Z * (eixo == 3 and 1 or 0.94))
	baixo.CFrame = cfVelho * CFrame.new(ax * cl)
	local j = Instance.new("Motor6D")
	j.Name = nomeJunta
	j.Part0 = p
	j.Part1 = baixo
	j.C0 = CFrame.new(ax * (k - du))
	j.C1 = CFrame.new(ax * (k - cl))
	j.Parent = p
	-- bolinha da junta (fica bonitinho e esconde a emenda quando dobra)
	local raio = math.min(comp(tam, eixo == 1 and 2 or 1), comp(tam, eixo == 3 and 2 or 3)) * 0.98
	local bol = novaParte(model, "Junta", Vector3.new(raio, raio, raio), p.Color:Lerp(Color3.new(0, 0, 0), 0.08), p.Material)
	bol.CFrame = cfVelho * CFrame.new(ax * k)
	local wb = Instance.new("Weld")
	wb.Part0 = baixo
	wb.Part1 = bol
	wb.C0 = baixo.CFrame:Inverse() * bol.CFrame
	wb.Parent = bol
	-- soldas: o que está na metade de baixo passa para a parte de baixo.
	-- Troca WeldConstraint por Weld com posição fixa (não depende de quando a solda "acorda").
	for _, w in ipairs(soldas) do
		local outro = (w.Part0 == p) and w.Part1 or w.Part0
		if outro and outro ~= baixo then
			local lp = cfVelho:PointToObjectSpace(outro.Position)
			local alvo = ((comp(lp, eixo) - k) * sinal < 0) and baixo or p
			local nw = Instance.new("Weld")
			nw.Part0 = alvo
			nw.Part1 = outro
			nw.C0 = alvo.CFrame:Inverse() * outro.CFrame
			nw.Parent = outro
			w:Destroy()
		end
	end
	-- motores que saem desta parte (ex.: cauda presa na perna) continuam no mesmo lugar
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part0 == p and d ~= j then
			d.C0 = CFrame.new(-ax * du) * d.C0
		end
	end
	ctx.partes[nomeBaixo] = baixo
	return baixo
end

local function articular(ctx, forma)
	local s = ctx.s
	for _, suf in ipairs({ "E", "D" }) do
		local perna = ctx.partes["Perna" .. suf]
		if perna and forma ~= "peixe" and perna.Size.Y >= 0.85 * s then
			cortar(ctx, "Perna" .. suf, "Canela" .. suf, "Joelho" .. suf, 0.5)
		end
		local braco = ctx.partes["Braco" .. suf]
		if braco and forma ~= "peixe" and math.max(braco.Size.X, braco.Size.Y, braco.Size.Z) >= 1.0 * s then
			cortar(ctx, "Braco" .. suf, "Antebraco" .. suf, "Cotovelo" .. suf, 0.45)
		end
		local asa = ctx.partes["Asa" .. suf]
		if asa and asa.Size.X >= 2 * s then
			cortar(ctx, "Asa" .. suf, "PontaAsa" .. suf, "Dobra" .. suf, 0.5)
		end
	end
	local cauda = ctx.partes.Cauda
	if cauda and math.max(cauda.Size.X, cauda.Size.Y, cauda.Size.Z) >= 1.4 * s then
		local c2 = cortar(ctx, "Cauda", "Cauda2", "CaudaJunta2", 0.5)
		if c2 and math.max(c2.Size.X, c2.Size.Y, c2.Size.Z) >= 1.4 * s then
			cortar(ctx, "Cauda2", "Cauda3", "CaudaJunta3", 0.5)
		end
	end
end
Builder.articular = articular

---------------------------------------------------------------------
-- CONSTRUÇÃO
---------------------------------------------------------------------
-- spec: tabela com forma, cores, corpo?, rosto?, acessorios, estagio2?, estagio3?, escala?
---------------------------------------------------------------------
-- BELEZA (leva 4): cada monstro sorteia pelo id um padrão de pelagem
-- (manchas, listras de tigre, pintinhas ou dorso escuro), um topete na
-- cabeça e um brilho de "plástico" no topo. Fica cada um mais diferente e bonito.
---------------------------------------------------------------------
local CABECA_OCUPADA = { "chapeu", "coroa", "cartola", "capacete", "bone", "touca", "tampa", "crista", "copa", "cupula",
	"lencol", "cogumelo", "folhas", "talo", "broto", "cereja", "velas", "pirulito", "juba", "orelhas", "antena", "aureola",
	"chamas", "cobertura", "calda", "fones", "olho_topo", "chifre", "bico_foguete", "flor", "cocos", "grelha", "xicara",
	"bocal", "janelas", "tela", "letreiro", "pipocas", "raios", "faixa", "bandana", "nuvem", "manteiga", "tostado" }
local PELAGEM_PROPRIA = { "manchas", "pintas", "pixels", "granulado", "cobertura", "carapaca", "casca", "crateras", "rachaduras" }

local function temAlgum(lista, padroes)
	for _, a in ipairs(lista) do
		for _, pd in ipairs(padroes) do
			if string.find(a, pd, 1, true) then return true end
		end
	end
	return false
end

local function mancha(ctx, pai, tam, cor, pos, eixo)
	-- mancha = 2 retângulos sobrepostos (fica com borda "pixelada")
	local fino = 0.06
	local function v(a, b) return eixo == 1 and V3(fino, a, b) or (eixo == 2 and V3(a, fino, b) or V3(a, b, fino)) end
	ctx.add(pai, v(tam, tam * 0.65), cor, pos, nil, nil, "Mancha")
	ctx.add(pai, v(tam * 0.6, tam * 1.05), cor, pos, nil, nil, "Mancha")
end

local function beleza(ctx, lista)
	local forma = ctx.spec.forma
	if forma == "objeto" then return end
	local h = hashId((ctx.spec.id or ctx.spec.nomeModelo or "x") .. "*")
	local rng = Random.new(h)
	local corpo = ctx.partes.Corpo
	local d = ctx.dim("Corpo")
	local base = ctx.cores.corpo
	local escura = escurecer(base, 0.28)
	if ctx.cores.detalhe ~= base then escura = escurecer(ctx.cores.detalhe, 0.12) end
	local deitado = (forma == "quadrupede" or forma == "peixe")

	-- 1) padrão de pelagem
	local padrao = h % 5 -- 0 nada, 1 manchas, 2 listras, 3 pintinhas, 4 dorso
	if temAlgum(lista, PELAGEM_PROPRIA) then padrao = 0 end
	if padrao == 4 and not deitado then padrao = 2 end
	if corpo and d then
		if padrao == 1 then
			for i = 1, 4 do
				local tam = math.min(d.Y, d.Z) * (0.28 + rng:NextNumber() * 0.15)
				if i <= 2 then
					local lado = (i == 1) and -1 or 1
					mancha(ctx, "Corpo", tam, escura, V3(lado * (d.X / 2 + 0.03), (rng:NextNumber() - 0.3) * d.Y * 0.4, (rng:NextNumber() - 0.5) * d.Z * 0.5), 1)
				elseif deitado then
					mancha(ctx, "Corpo", tam, escura, V3((rng:NextNumber() - 0.5) * d.X * 0.4, d.Y / 2 + 0.03, (i == 3 and -1 or 1) * d.Z * 0.22), 2)
				else
					mancha(ctx, "Corpo", tam, escura, V3((i == 3 and -1 or 1) * d.X * 0.2, (rng:NextNumber() - 0.4) * d.Y * 0.4, d.Z / 2 + 0.03), 3)
				end
			end
			local c = ctx.dim("Cabeca")
			if c and c.Y > 1.5 then
				mancha(ctx, "Cabeca", math.min(c.X, c.Z) * 0.3, escura, V3(c.X * 0.22, c.Y / 2 + 0.03, c.Z * 0.1), 2)
			end
		elseif padrao == 2 then
			local n = 3
			for i = 1, n do
				local f = (i - (n + 1) / 2) / n
				if deitado then
					local z = f * d.Z * 0.8
					ctx.add("Corpo", V3(d.X * 0.55, 0.06, 0.26), escura, V3(0, d.Y / 2 + 0.03, z), nil, nil, "Listra")
					for _, lado in ipairs({ -1, 1 }) do
						ctx.add("Corpo", V3(0.06, d.Y * 0.42, 0.26), escura, V3(lado * (d.X / 2 + 0.03), d.Y * 0.25, z + lado * 0.05), nil, nil, "Listra")
						ctx.add("Corpo", V3(0.06, d.Y * 0.18, 0.14), escura, V3(lado * (d.X / 2 + 0.03), d.Y * 0.0, z + 0.08), nil, nil, "Listra")
					end
				else
					local y = f * d.Y * 0.75 + d.Y * 0.05
					ctx.add("Corpo", V3(d.X * 0.5, 0.22, 0.06), escura, V3(0, y, d.Z / 2 + 0.03), nil, nil, "Listra")
					for _, lado in ipairs({ -1, 1 }) do
						ctx.add("Corpo", V3(0.06, 0.22, d.Z * 0.42), escura, V3(lado * (d.X / 2 + 0.03), y, d.Z * 0.28), nil, nil, "Listra")
						ctx.add("Corpo", V3(0.06, 0.14, d.Z * 0.2), escura, V3(lado * (d.X / 2 + 0.03), y - 0.12, d.Z * 0.02), nil, nil, "Listra")
					end
				end
			end
			local c = ctx.dim("Cabeca")
			if c and c.Y > 1.5 then
				for _, x in ipairs({ -0.22, 0, 0.22 }) do
					ctx.add("Cabeca", V3(0.24, 0.06, c.Z * (x == 0 and 0.42 or 0.3)), escura, V3(x * c.X, c.Y / 2 + 0.03, -c.Z * 0.18), nil, nil, "Listra")
				end
			end
		elseif padrao == 3 then
			local clara = clarear(base, 0.45)
			for i = 1, 9 do
				local tam = 0.22 + rng:NextNumber() * 0.16
				local onde = i % 3
				local pos, sz
				if onde == 0 then
					pos, sz = V3((rng:NextNumber() - 0.5) * d.X * 0.7, d.Y / 2 + 0.03, (rng:NextNumber() - 0.5) * d.Z * 0.7), V3(tam, 0.06, tam)
				elseif deitado or onde == 1 then
					local lado = (i % 2 == 0) and 1 or -1
					pos, sz = V3(lado * (d.X / 2 + 0.03), (rng:NextNumber() - 0.2) * d.Y * 0.5, (rng:NextNumber() - 0.5) * d.Z * 0.7), V3(0.06, tam, tam)
				else
					pos, sz = V3((rng:NextNumber() - 0.5) * d.X * 0.7, (rng:NextNumber() - 0.4) * d.Y * 0.6, d.Z / 2 + 0.03), V3(tam, tam, 0.06)
				end
				ctx.add("Corpo", sz, clara, pos, nil, nil, "Pinta")
			end
		elseif padrao == 4 then
			-- dorso escuro com borda em degraus
			ctx.add("Corpo", V3(d.X * 0.7, 0.08, d.Z * 0.92), escura, V3(0, d.Y / 2 + 0.04, 0), nil, nil, "Dorso")
			for _, lado in ipairs({ -1, 1 }) do
				for i = 0, 3 do
					local z = (i - 1.5) * d.Z * 0.24
					local alto = d.Y * ((i % 2 == 0) and 0.3 or 0.2)
					ctx.add("Corpo", V3(0.06, alto, d.Z * 0.22), escura, V3(lado * (d.X / 2 + 0.03), d.Y / 2 - alto / 2, z), nil, nil, "Dorso")
				end
			end
		end
	end

	-- 2) topete (3 bloquinhos) quando a cabeça está livre
	local c = ctx.dim("Cabeca")
	local bit = math.floor(h / 7) % 3 ~= 0
	if c and c.Y > 1.5 and bit and not temAlgum(lista, CABECA_OCUPADA) and forma ~= "peixe" then
		local cor = (math.floor(h / 11) % 2 == 0) and escurecer(base, 0.12) or ctx.cores.detalhe
		local t = c.Y / 2
		ctx.add("Cabeca", V3(0.55, 0.75, 0.55), cor, V3(0, t + 0.3, -c.Z * 0.12), CFrame.Angles(-0.25, 0, 0), nil, "Topete")
		ctx.add("Cabeca", V3(0.4, 0.5, 0.4), clarear(cor, 0.12), V3(-0.4, t + 0.18, -c.Z * 0.05), CFrame.Angles(0, 0, 0.45), nil, "Topete")
		ctx.add("Cabeca", V3(0.4, 0.55, 0.4), escurecer(cor, 0.1), V3(0.38, t + 0.2, -c.Z * 0.02), CFrame.Angles(-0.1, 0, -0.5), nil, "Topete")
	end

	-- 3) brilho de plástico no canto de cima da cabeça
	if c and c.Y >= 1 then
		local b = ctx.add("Cabeca", V3(c.X * 0.42, 0.06, c.Z * 0.18), BRANCO, V3(-c.X * 0.2, c.Y / 2 + 0.035, -c.Z * 0.34), nil, nil, "BrilhoTopo")
		if b then b.Transparency = 0.55 end
		local b2 = ctx.add("Cabeca", V3(c.X * 0.12, 0.06, c.Z * 0.18), BRANCO, V3(c.X * 0.08, c.Y / 2 + 0.035, -c.Z * 0.34), nil, nil, "BrilhoTopo")
		if b2 then b2.Transparency = 0.55 end
	end
end
Builder._beleza = beleza

function Builder.buildSpec(spec, estagio, cframe, opts)
	opts = opts or {}
	estagio = math.clamp(estagio or 1, 1, 3)
	local s = Data.ESCALA_ESTAGIO[estagio] * (spec.escala or 1) * (opts.escala or 1)

	local cores = {
		corpo = spec.cores.corpo,
		detalhe = spec.cores.detalhe or spec.cores.corpo,
		extra = spec.cores.extra or spec.cores.detalhe or spec.cores.corpo,
	}
	if opts.brilhante then
		cores.corpo = trocarCor(cores.corpo)
		cores.detalhe = trocarCor(cores.detalhe)
		cores.extra = trocarCor(cores.extra)
	end

	local model = Instance.new("Model")
	model.Name = spec.nomeModelo or spec.id or "Monstro"

	local raiz = novaParte(model, "Raiz", V3(1, 1, 1) * s, BRANCO)
	raiz.Transparency = 1
	raiz.CanQuery = false
	raiz.Anchored = opts.ancorado ~= false
	raiz.Massless = false
	raiz.CFrame = cframe
	model.PrimaryPart = raiz

	local ctx = {
		spec = spec,
		s = s,
		cores = cores,
		model = model,
		raiz = raiz,
		partes = {},
		rng = Random.new(opts.semente or 7),
		alturaPerna = 0,
	}
	function ctx.C(x, y, z) return CFrame.new(x * s, y * s, z * s) end
	function ctx.parte(nome, tamanhoUnid, cor, material)
		local p = novaParte(model, nome, tamanhoUnid * s, cor, material)
		ctx.partes[nome] = p
		return p
	end
	function ctx.dim(nome)
		local p = ctx.partes[nome]
		return p and (p.Size / s) or nil
	end
	function ctx.add(pai, tamanho, cor, pos, rot, material, nome)
		local paiP = ctx.partes[pai]
		if not paiP then return nil end
		local p = novaParte(model, nome or "Enfeite", tamanho * s, cor, material)
		p.CFrame = paiP.CFrame * CFrame.new(pos * s) * (rot or CFrame.identity)
		local w = Instance.new("WeldConstraint")
		w.Part0 = paiP
		w.Part1 = p
		w.Parent = p
		return p
	end

	local forma = CORPOS[spec.forma] and spec.forma or "bipede"
	local elem = spec.elemento and Data.ELEMENTOS[spec.elemento]
	ctx.corElemento = elem and elem.cor or cores.extra
	-- íris: cor própria do monstro, ou a do elemento (escurecida para contrastar com o branco)
	ctx.corOlho = spec.corOlho or escurecer(ctx.corElemento, 0.35)
	if opts.tracos ~= false then
		ctx.tracos = Builder.tracos(spec.id or spec.nomeModelo or "x")
		if not spec.corpo then
			ctx.var = { corpo = V3(ctx.tracos.largura, ctx.tracos.altura, 1 + (ctx.tracos.largura - 1) * 0.5) }
		end
		-- quanto mais evoluído, cabeça proporcionalmente menor e braços mais grossos (mais forte)
		local ev = (spec.estagioVisual or estagio) - 1
		ctx.cabecaMult = (1 - 0.07 * ev) * ctx.tracos.cabeca
		ctx.bracoMult = (1 + 0.22 * ev) * ctx.tracos.braco
	end
	ctx.detalhesElemento = opts.detalhesElemento ~= false
	local parteRosto = CORPOS[forma](ctx)
	fazerRosto(ctx, parteRosto, spec.rosto or "feliz")
	acabamento(ctx, spec.estagioVisual or estagio)
	if ctx.tracos then tracosMonstro(ctx, spec.estagioVisual or estagio) end

	local lista = {}
	for _, a in ipairs(spec.acessorios or {}) do table.insert(lista, a) end
	if estagio >= 2 then for _, a in ipairs(spec.estagio2 or {}) do table.insert(lista, a) end end
	if estagio >= 3 then for _, a in ipairs(spec.estagio3 or {}) do table.insert(lista, a) end end
	if opts.beleza ~= false then
		local okB, errB = pcall(beleza, ctx, lista)
		if not okB then warn("[MonsterBuilder] beleza: " .. tostring(errB)) end
	end
	for _, nome in ipairs(lista) do
		local f = E[nome]
		if f then
			local ok, err = pcall(f, ctx)
			if not ok then warn("[MonsterBuilder] Enfeite '" .. nome .. "' falhou: " .. tostring(err)) end
		else
			warn("[MonsterBuilder] Enfeite desconhecido: " .. tostring(nome))
		end
	end

	-- detalhes do elemento ao evoluir (barbatanas, chamas, penas, cristais...)
	if ctx.detalhesElemento then
		local okD, errD = pcall(DetalhesElemento.aplicar, ctx, spec.estagioVisual or estagio)
		if not okD then warn("[MonsterBuilder] detalhes do elemento: " .. tostring(errD)) end
	end

	-- aura das raridades altas
	local rar = spec.raridade and Data.RARIDADES[spec.raridade]
	if rar and not opts.semAura then
		local tier = table.find(Data.ORDEM_RARIDADE, spec.raridade) or 1
		if tier >= 5 then
			local cor = rar.cor
			if spec.raridade == "Secreto" then cor = rgb(255, 255, 255) end
			aura(ctx, cor, tier - 4)
		end
	end
	if estagio == 3 and spec.elemento and Data.ELEMENTOS[spec.elemento] then
		local luz = Instance.new("PointLight")
		luz.Name = "LuzEstagio"
		luz.Color = Data.ELEMENTOS[spec.elemento].cor
		luz.Range = 6 * s
		luz.Brightness = 0.8
		luz.Parent = ctx.partes.Cabeca or ctx.partes.Corpo
	end
	if opts.brilhante then
		local brilho = Instance.new("Sparkles")
		brilho.SparkleColor = clarear(cores.corpo, 0.5)
		brilho.Parent = ctx.partes.Corpo
	end

	if opts.articulado ~= false then
		local okA, errA = pcall(articular, ctx, forma)
		if not okA then warn("[MonsterBuilder] articulações: " .. tostring(errA)) end
	end
	model:SetAttribute("Articulado", opts.articulado ~= false)

	model:SetAttribute("Estagio", estagio)
	model:SetAttribute("Forma", forma)
	model:SetAttribute("Brilhante", opts.brilhante == true)
	if spec.locomocao then model:SetAttribute("Locomocao", spec.locomocao) end
	if spec.raridade then model:SetAttribute("Raridade", spec.raridade) end
	if spec.elemento then model:SetAttribute("Elemento", spec.elemento) end

	local pai = opts.pai
	if pai == nil then pai = opts.parent end
	if pai == nil then pai = workspace end
	if pai then model.Parent = pai end

	local _, tamanho = model:GetBoundingBox()
	model:SetAttribute("Tamanho", math.floor(tamanho.Y * 10 + 0.5) / 10)
	model:SetAttribute("Escala", s)

	return model, ctx.partes
end

-- Monta um monstro da lista pelo id.
function Builder.build(id, estagio, cframe, opts)
	local spec = Data.LISTA_POR_ID and Data.LISTA_POR_ID[id]
	if not spec then
		for _, m in ipairs(Data.LISTA) do
			if m.id == id then spec = m break end
		end
	end
	assert(spec, "Monstro inexistente: " .. tostring(id))
	estagio = math.clamp(estagio or 1, 1, 3)
	local copia = table.clone(spec)
	copia.nomeModelo = spec.nomes[estagio]
	local model, partes = Builder.buildSpec(copia, estagio, cframe or CFrame.new(), opts)
	model:SetAttribute("MonstroId", id)
	return model, partes
end

-- enfeites novos das ilhas Doce e Pirata
require(script.Parent.MonstrosNovos).registrarEnfeites(Builder)
-- enfeites da leva extra (coelho, juba, nuvem, borboleta...)
require(script.Parent.MonstrosExtras).registrarEnfeites(Builder)
-- enfeites das feras (mandíbula de tubarão, asas de penas, juba de fogo...)
require(script.Parent.MonstrosFeras).registrarEnfeites(Builder)

return Builder
