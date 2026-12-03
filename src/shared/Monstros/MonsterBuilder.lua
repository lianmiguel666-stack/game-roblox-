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

function CORPOS.bipede(ctx)
	local legH = 1.4
	local corpo, cw, ch, cd = corpoBase(ctx, V3(3, 3, 2.2), legH)
	local hw, hh, hd = math.max(cw * 0.95, 2.8), 2.8, math.max(cd, 2.6)
	membro(ctx, "Cabeca", corpo, V3(hw, hh, hd), ctx.cores.corpo, ctx.C(0, ch / 2, 0), ctx.C(0, -hh / 2, 0))
	local armH = ch * 0.8
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		membro(ctx, "Braco" .. suf, corpo, V3(0.9, armH, 0.9), ctx.cores.corpo,
			ctx.C(lado * (cw / 2 + 0.45), ch / 2 - 0.35, 0), ctx.C(0, armH / 2 - 0.35, 0))
		membro(ctx, "Perna" .. suf, corpo, V3(1.1, legH, 1.2), escurecer(ctx.cores.corpo),
			ctx.C(lado * cw / 4, -ch / 2, 0), ctx.C(0, legH / 2, 0))
	end
	ctx.add("Corpo", V3(cw * 0.6, ch * 0.55, 0.1), ctx.cores.detalhe, V3(0, -ch * 0.1, -cd / 2 - 0.05), nil, nil, "Barriga")
	return "Cabeca"
end

function CORPOS.objeto(ctx)
	local legH = 1.2
	local corpo, cw, ch, cd = corpoBase(ctx, V3(3, 3, 2), legH)
	local th = math.max(0.5, ch * 0.18)
	membro(ctx, "Cabeca", corpo, V3(cw * 1.04, th, cd * 1.04), ctx.cores.detalhe, ctx.C(0, ch / 2, 0), ctx.C(0, -th / 2, 0))
	local armH = ch * 0.7
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		membro(ctx, "Braco" .. suf, corpo, V3(0.45, armH, 0.45), ESCURO,
			ctx.C(lado * (cw / 2 + 0.25), ch * 0.15, 0), ctx.C(0, armH / 2 - 0.2, 0))
		ctx.add("Braco" .. suf, V3(0.7, 0.7, 0.7), BRANCO, V3(0, -armH / 2, 0), nil, nil, "Luva")
		membro(ctx, "Perna" .. suf, corpo, V3(0.5, legH, 0.5), ESCURO,
			ctx.C(lado * cw / 4, -ch / 2, 0), ctx.C(0, legH / 2, 0))
		ctx.add("Perna" .. suf, V3(0.9, 0.4, 1.2), ctx.cores.detalhe, V3(0, -legH / 2 + 0.2, -0.2), nil, nil, "Sapato")
	end
	return "Corpo"
end

function CORPOS.blob(ctx)
	local legH = 0.7
	local corpo, cw, ch, cd = corpoBase(ctx, V3(3.6, 2.4, 3.2), legH)
	local hh = ch * 0.8
	membro(ctx, "Cabeca", corpo, V3(cw * 0.85, hh, cd * 0.85), ctx.cores.corpo, ctx.C(0, ch / 2, 0), ctx.C(0, -hh / 2, 0))
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		membro(ctx, "Braco" .. suf, corpo, V3(0.8, 1.1, 0.8), ctx.cores.corpo,
			ctx.C(lado * (cw / 2 + 0.4), 0.2, 0), ctx.C(0, 0.4, 0))
		membro(ctx, "Perna" .. suf, corpo, V3(1.2, legH, 1.3), escurecer(ctx.cores.corpo),
			ctx.C(lado * cw / 4, -ch / 2, 0), ctx.C(0, legH / 2, 0))
	end
	return "Cabeca"
end

function CORPOS.quadrupede(ctx)
	local legH = 1.6
	local corpo, cw, ch, cd = corpoBase(ctx, V3(2.8, 2.2, 4.2), legH)
	local hw, hh, hd = math.max(cw * 0.95, 2.4), 2.4, 2.4
	membro(ctx, "Cabeca", corpo, V3(hw, hh, hd), ctx.cores.corpo,
		ctx.C(0, ch * 0.3, -cd / 2), ctx.C(0, -hh * 0.2, hd * 0.35))
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		local cor = escurecer(ctx.cores.corpo, 0.15)
		membro(ctx, "Braco" .. suf, corpo, V3(1, legH, 1), cor,
			ctx.C(lado * (cw / 2 - 0.5), -ch / 2, -cd / 2 + 0.6), ctx.C(0, legH / 2, 0))
		membro(ctx, "Perna" .. suf, corpo, V3(1, legH, 1), cor,
			ctx.C(lado * (cw / 2 - 0.5), -ch / 2, cd / 2 - 0.6), ctx.C(0, legH / 2, 0))
	end
	return "Cabeca"
end

function CORPOS.voador(ctx)
	local legH = 0.9
	local corpo, cw, ch, cd = corpoBase(ctx, V3(2.4, 2.2, 2.4), legH)
	local hh = 2.4
	membro(ctx, "Cabeca", corpo, V3(math.max(cw, 2.6), hh, math.max(cd, 2.4)), ctx.cores.corpo,
		ctx.C(0, ch / 2, 0), ctx.C(0, -hh / 2, 0))
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		membro(ctx, "Asa" .. suf, corpo, V3(3, 0.3, 2), ctx.cores.detalhe,
			ctx.C(lado * cw / 2, ch * 0.2, 0.2), ctx.C(-lado * 1.5, 0, 0))
		ctx.add("Asa" .. suf, V3(1, 0.32, 1.2), escurecer(ctx.cores.detalhe), V3(lado * 1, 0, 0.5), nil, nil, "Pena")
		membro(ctx, "Perna" .. suf, corpo, V3(0.5, legH, 0.5), ctx.cores.extra,
			ctx.C(lado * cw / 4, -ch / 2, 0), ctx.C(0, legH / 2, 0))
		ctx.add("Perna" .. suf, V3(0.8, 0.25, 1), ctx.cores.extra, V3(0, -legH / 2 + 0.12, -0.2), nil, nil, "Pe")
	end
	ctx.add("Corpo", V3(cw * 0.6, ch * 0.6, 0.1), ctx.cores.detalhe, V3(0, -ch * 0.05, -cd / 2 - 0.05), nil, nil, "Barriga")
	return "Cabeca"
end

function CORPOS.peixe(ctx)
	local corpo, cw, ch, cd = corpoBase(ctx, V3(2.4, 2.4, 4), 0.4)
	membro(ctx, "Cabeca", corpo, V3(math.max(cw, 2.4) * 1.05, ch * 1.05, 2.2), ctx.cores.corpo,
		ctx.C(0, 0, -cd / 2), ctx.C(0, 0, 1.1))
	membro(ctx, "Cauda", corpo, V3(0.4, ch * 0.9, 1.8), ctx.cores.detalhe, ctx.C(0, 0.1, cd / 2), ctx.C(0, 0, -0.9))
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		membro(ctx, "Braco" .. suf, corpo, V3(1.4, 0.25, 1), ctx.cores.detalhe,
			ctx.C(lado * cw / 2, -ch * 0.25, -cd * 0.15), ctx.C(-lado * 0.7, 0, 0))
	end
	ctx.add("Corpo", V3(cw * 1.02, ch * 0.35, cd * 0.9), ctx.cores.detalhe, V3(0, -ch * 0.33, 0), nil, nil, "Barriga")
	return "Cabeca"
end

---------------------------------------------------------------------
-- ROSTO
---------------------------------------------------------------------
local function fazerRosto(ctx, nomeParte, tipo)
	local d = ctx.dim(nomeParte)
	local fw, fh = d.X, d.Y
	local z = -d.Z / 2
	local olho = math.clamp(math.min(fw, fh) * 0.34, 0.5, 1.4)
	local ex, ey = math.max(fw * 0.22, olho * 0.65), fh * 0.12
	ctx.rosto = { parte = nomeParte, ex = ex, ey = ey, olho = olho, z = z, fw = fw, fh = fh }

	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		local tam = olho * ((tipo == "doido" and lado == 1) and 1.3 or 1)
		ctx.add(nomeParte, V3(tam, tam * 1.1, 0.12), BRANCO, V3(lado * ex, ey, z - 0.06), nil, nil, "Olho" .. suf)
		local px, py = lado * ex - lado * tam * 0.12, ey - tam * 0.1
		if tipo == "doido" then py = ey + (lado == 1 and tam * 0.15 or -tam * 0.2) end
		ctx.add(nomeParte, V3(tam * 0.5, tam * 0.55, 0.08), ESCURO, V3(px, py, z - 0.14), nil, nil, "Pupila" .. suf)
		ctx.add(nomeParte, V3(tam * 0.18, tam * 0.18, 0.05), BRANCO, V3(px + tam * 0.1, py + tam * 0.14, z - 0.19), nil, nil, "Brilho")
		if tipo == "sono" then
			ctx.add(nomeParte, V3(tam * 1.08, tam * 0.62, 0.06), escurecer(ctx.cores.corpo, 0.1),
				V3(lado * ex, ey + tam * 0.3, z - 0.22), nil, nil, "Palpebra" .. suf)
		elseif tipo == "bravo" then
			ctx.add(nomeParte, V3(tam * 1.1, tam * 0.22, 0.1), ESCURO, V3(lado * ex, ey + tam * 0.75, z - 0.1),
				CFrame.Angles(0, 0, lado * 0.35), nil, "Sobrancelha" .. suf)
		elseif tipo == "serio" then
			ctx.add(nomeParte, V3(tam * 1.1, tam * 0.2, 0.1), ESCURO, V3(lado * ex, ey + tam * 0.7, z - 0.1), nil, nil, "Sobrancelha" .. suf)
		end
	end

	local my = -fh * 0.2
	if tipo == "feliz" then
		ctx.add(nomeParte, V3(fw * 0.28, fh * 0.07, 0.1), ESCURO, V3(0, my, z - 0.05), nil, nil, "Boca")
		for _, lado in ipairs({ -1, 1 }) do
			ctx.add(nomeParte, V3(fh * 0.07, fh * 0.07, 0.1), ESCURO, V3(lado * fw * 0.16, my + fh * 0.05, z - 0.05), nil, nil, "Boca")
		end
		ctx.add(nomeParte, V3(fw * 0.12, fh * 0.05, 0.08), ROSA, V3(0, my - fh * 0.04, z - 0.06), nil, nil, "Lingua")
	elseif tipo == "bravo" then
		ctx.add(nomeParte, V3(fw * 0.3, fh * 0.07, 0.1), ESCURO, V3(0, my, z - 0.05), nil, nil, "Boca")
		for _, lado in ipairs({ -1, 1 }) do
			ctx.add(nomeParte, V3(fw * 0.05, fh * 0.06, 0.06), BRANCO, V3(lado * fw * 0.09, my + fh * 0.005, z - 0.11), nil, nil, "Dente")
		end
	elseif tipo == "sono" then
		ctx.add(nomeParte, V3(fw * 0.1, fh * 0.08, 0.1), ESCURO, V3(0, my, z - 0.05), nil, nil, "Boca")
	elseif tipo == "doido" then
		ctx.add(nomeParte, V3(fw * 0.3, fh * 0.17, 0.1), ESCURO, V3(0, my - fh * 0.02, z - 0.05), nil, nil, "Boca")
		ctx.add(nomeParte, V3(fw * 0.15, fh * 0.07, 0.06), ROSA, V3(fw * 0.04, my - fh * 0.07, z - 0.1), nil, nil, "Lingua")
		ctx.add(nomeParte, V3(fw * 0.06, fh * 0.06, 0.06), BRANCO, V3(-fw * 0.08, my + fh * 0.04, z - 0.1), nil, nil, "Dente")
	else -- serio
		ctx.add(nomeParte, V3(fw * 0.22, fh * 0.05, 0.1), ESCURO, V3(0, my, z - 0.05), nil, nil, "Boca")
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

Builder.ENFEITES = E

---------------------------------------------------------------------
-- CONSTRUÇÃO
---------------------------------------------------------------------
-- spec: tabela com forma, cores, corpo?, rosto?, acessorios, estagio2?, estagio3?, escala?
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
	local parteRosto = CORPOS[forma](ctx)
	fazerRosto(ctx, parteRosto, spec.rosto or "feliz")

	local lista = {}
	for _, a in ipairs(spec.acessorios or {}) do table.insert(lista, a) end
	if estagio >= 2 then for _, a in ipairs(spec.estagio2 or {}) do table.insert(lista, a) end end
	if estagio >= 3 then for _, a in ipairs(spec.estagio3 or {}) do table.insert(lista, a) end end
	for _, nome in ipairs(lista) do
		local f = E[nome]
		if f then
			local ok, err = pcall(f, ctx)
			if not ok then warn("[MonsterBuilder] Enfeite '" .. nome .. "' falhou: " .. tostring(err)) end
		else
			warn("[MonsterBuilder] Enfeite desconhecido: " .. tostring(nome))
		end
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

return Builder
