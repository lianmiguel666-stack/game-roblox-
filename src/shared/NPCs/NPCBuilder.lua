--[[
	NPCBuilder  (ReplicatedStorage.Shared.NPCs.NPCBuilder)

	Monta NPCs quadradões (treinadores, vendedores, barqueiro...) com blocos, 100% em código.
	Mesmo estilo dos monstros: cabeça grande, rosto com olhos de brilho, bordas e detalhes.

		local NPCs = require(ReplicatedStorage.Shared.NPCs)
		local modelo, partes = NPCs.build("CapitaBolacha", CFrame.new(0, 5, 0), { pai = workspace })

	O cframe é o ponto NO CHÃO (os pés ficam ali). A frente do NPC é o -Z do cframe.

	Estrutura (dá para animar igual aos monstros):
		Model (PrimaryPart = Raiz)
		├─ Raiz (invisível, ancorada) ── Motor6D "Corpo"
		├─ Corpo ── Motor6D "Cabeca", "BracoE", "BracoD", "PernaE", "PernaD"
		└─ enfeites soldados (WeldConstraint) na parte em que estão
]]

local Builder = {}

local V3 = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
local BRANCO = rgb(255, 255, 255)
local ESCURO = rgb(30, 25, 35)
local OURO = rgb(255, 205, 50)

local function escurecer(c, f) return c:Lerp(Color3.new(0, 0, 0), f or 0.25) end
local function clarear(c, f) return c:Lerp(BRANCO, f or 0.3) end

local function novaParte(model, nome, tamanho, cor, material)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tamanho
	p.Color = cor
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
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
-- MEDIDAS (studs)
---------------------------------------------------------------------
local PERNA = V3(1, 2, 1)
local TORSO = V3(2, 2, 1.1)
local BRACO = V3(0.9, 2, 0.9)
local CABECA = V3(2.3, 2.1, 2.1)

---------------------------------------------------------------------
-- ROSTO
---------------------------------------------------------------------
local function rosto(ctx)
	local d = ctx.dim("Cabeca")
	local z = -d.Z / 2 - 0.03
	local s = ctx.spec
	local corOlho = s.olhos or rgb(80, 50, 30)
	local tipo = s.rosto or "feliz"
	for _, lado in ipairs({ -1, 1 }) do
		local x = lado * 0.5
		local alturaOlho = (tipo == "sono") and 0.22 or 0.55
		ctx.add("Cabeca", V3(0.5, alturaOlho, 0.06), BRANCO, V3(x, 0.05, z), nil, nil, "Olho")
		if tipo ~= "sono" then
			ctx.add("Cabeca", V3(0.32, 0.42, 0.07), corOlho, V3(x + 0.05, 0.0, z - 0.01), nil, nil, "Pupila")
			ctx.add("Cabeca", V3(0.16, 0.22, 0.08), ESCURO, V3(x + 0.07, -0.03, z - 0.02), nil, nil, "Pupila")
			ctx.add("Cabeca", V3(0.1, 0.1, 0.09), BRANCO, V3(x + 0.12, 0.1, z - 0.03), nil, M.Neon, "Brilho")
		else
			ctx.add("Cabeca", V3(0.5, 0.08, 0.07), ESCURO, V3(x, 0.0, z - 0.01), nil, nil, "Palpebra")
		end
		-- sobrancelha
		local rot = 0
		if tipo == "bravo" then rot = lado * 0.35 elseif tipo == "doido" then rot = lado * -0.3 end
		ctx.add("Cabeca", V3(0.5, 0.12, 0.07), escurecer(s.cabelo and s.cabelo.cor or ESCURO, 0.2),
			V3(x, 0.45, z), CFrame.Angles(0, 0, rot), nil, "Sobrancelha")
		-- bochecha
		ctx.add("Cabeca", V3(0.35, 0.18, 0.05), rgb(255, 140, 150), V3(lado * 0.78, -0.35, z + 0.01), nil, nil, "Bochecha")
	end
	-- nariz
	ctx.add("Cabeca", V3(0.25, 0.25, 0.18), escurecer(ctx.pele, 0.1), V3(0, -0.2, z - 0.05), nil, nil, "Nariz")
	-- boca
	local corBoca = rgb(140, 50, 60)
	if tipo == "feliz" or tipo == "doido" then
		ctx.add("Cabeca", V3(0.6, 0.12, 0.06), corBoca, V3(0, -0.55, z), nil, nil, "Boca")
		ctx.add("Cabeca", V3(0.12, 0.12, 0.06), corBoca, V3(-0.33, -0.48, z), nil, nil, "Boca")
		ctx.add("Cabeca", V3(0.12, 0.12, 0.06), corBoca, V3(0.33, -0.48, z), nil, nil, "Boca")
		ctx.add("Cabeca", V3(0.36, 0.1, 0.065), rgb(255, 120, 130), V3(0, -0.62, z), nil, nil, "Lingua")
	elseif tipo == "bravo" then
		ctx.add("Cabeca", V3(0.5, 0.12, 0.06), corBoca, V3(0, -0.6, z), nil, nil, "Boca")
		ctx.add("Cabeca", V3(0.12, 0.12, 0.06), corBoca, V3(-0.28, -0.67, z), nil, nil, "Boca")
		ctx.add("Cabeca", V3(0.12, 0.12, 0.06), corBoca, V3(0.28, -0.67, z), nil, nil, "Boca")
	else
		ctx.add("Cabeca", V3(0.45, 0.1, 0.06), corBoca, V3(0, -0.58, z), nil, nil, "Boca")
	end
	-- orelhas
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.18, 0.5, 0.35), escurecer(ctx.pele, 0.06), V3(lado * (d.X / 2 + 0.08), 0, 0.1), nil, nil, "Orelha")
	end
end

---------------------------------------------------------------------
-- CABELO E BARBA
---------------------------------------------------------------------
local CABELOS = {}
local function topoCabeca(ctx) local d = ctx.dim("Cabeca"); return d, d.Y / 2 end

function CABELOS.curto(ctx, cor)
	local d, t = topoCabeca(ctx)
	ctx.add("Cabeca", V3(d.X + 0.12, 0.45, d.Z + 0.12), cor, V3(0, t - 0.1, 0), nil, M.Fabric, "Cabelo")
	ctx.add("Cabeca", V3(d.X + 0.12, d.Y * 0.6, 0.3), cor, V3(0, t - d.Y * 0.3, d.Z / 2 - 0.08), nil, M.Fabric, "Cabelo")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.2, 0.7, d.Z * 0.7), cor, V3(lado * (d.X / 2 + 0.04), t - 0.45, 0.2), nil, M.Fabric, "Cabelo")
	end
end

function CABELOS.franja(ctx, cor)
	CABELOS.curto(ctx, cor)
	local d, t = topoCabeca(ctx)
	ctx.add("Cabeca", V3(d.X * 0.6, 0.35, 0.25), cor, V3(-0.35, t - 0.3, -d.Z / 2 - 0.05), CFrame.Angles(0, 0, -0.15), M.Fabric, "Franja")
	ctx.add("Cabeca", V3(d.X * 0.35, 0.28, 0.25), cor, V3(0.6, t - 0.28, -d.Z / 2 - 0.05), nil, M.Fabric, "Franja")
end

function CABELOS.espetado(ctx, cor)
	CABELOS.curto(ctx, cor)
	local d, t = topoCabeca(ctx)
	for i, p in ipairs({ { -0.7, 0.4 }, { 0, 0.55 }, { 0.7, 0.4 }, { -0.35, -0.3 }, { 0.35, -0.3 } }) do
		local alto = (i == 2) and 1.0 or 0.75
		ctx.add("Cabeca", V3(0.55, alto, 0.55), cor, V3(p[1], t + alto / 2 - 0.05, p[2] * 0.6 - 0.2),
			CFrame.Angles(p[2] * -0.5, 0, -p[1] * 0.5), M.Fabric, "Espeto")
	end
end

function CABELOS.rabo(ctx, cor)
	CABELOS.franja(ctx, cor)
	local d, t = topoCabeca(ctx)
	ctx.add("Cabeca", V3(0.35, 0.35, 0.3), rgb(255, 90, 140), V3(0, t - 0.4, d.Z / 2 + 0.2), nil, nil, "Laco")
	ctx.add("Cabeca", V3(0.55, 1.6, 0.5), cor, V3(0, t - 1.3, d.Z / 2 + 0.38), CFrame.Angles(0.25, 0, 0), M.Fabric, "RaboDeCavalo")
end

function CABELOS.coque(ctx, cor)
	CABELOS.curto(ctx, cor)
	local d, t = topoCabeca(ctx)
	ctx.add("Cabeca", V3(1, 0.8, 1), cor, V3(0, t + 0.45, 0.25), nil, M.Fabric, "Coque")
	ctx.add("Cabeca", V3(1.05, 0.18, 1.05), rgb(255, 90, 140), V3(0, t + 0.12, 0.25), nil, nil, "Elastico")
end

function CABELOS.longo(ctx, cor)
	CABELOS.franja(ctx, cor)
	local d, t = topoCabeca(ctx)
	ctx.add("Cabeca", V3(d.X + 0.2, d.Y + 0.6, 0.4), cor, V3(0, -0.2, d.Z / 2 + 0.12), nil, M.Fabric, "CabeloLongo")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.3, d.Y + 0.2, d.Z * 0.8), cor, V3(lado * (d.X / 2 + 0.1), -0.2, 0.15), nil, M.Fabric, "CabeloLongo")
	end
end

function CABELOS.moicano(ctx, cor)
	local d, t = topoCabeca(ctx)
	for i = -2, 2 do
		ctx.add("Cabeca", V3(0.4, 0.8 - math.abs(i) * 0.1, 0.45), cor, V3(0, t + 0.35, i * 0.42), nil, M.Fabric, "Moicano")
	end
end

function CABELOS.careca(ctx, cor)
	local d, t = topoCabeca(ctx)
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.2, 0.6, d.Z * 0.8), cor, V3(lado * (d.X / 2 + 0.04), -0.05, 0.15), nil, M.Fabric, "Cabelo")
	end
	ctx.add("Cabeca", V3(d.X + 0.12, 0.5, 0.25), cor, V3(0, -0.1, d.Z / 2 + 0.05), nil, M.Fabric, "Cabelo")
	ctx.add("Cabeca", V3(0.5, 0.15, 0.06), BRANCO, V3(-0.4, t + 0.01, -0.3), CFrame.Angles(math.pi / 2, 0, 0), M.Neon, "Brilho").Transparency = 0.5
end

local BARBAS = {}
function BARBAS.bigode(ctx, cor)
	local d = ctx.dim("Cabeca")
	local z = -d.Z / 2 - 0.08
	ctx.add("Cabeca", V3(0.5, 0.2, 0.12), cor, V3(-0.27, -0.36, z), CFrame.Angles(0, 0, 0.2), M.Fabric, "Bigode")
	ctx.add("Cabeca", V3(0.5, 0.2, 0.12), cor, V3(0.27, -0.36, z), CFrame.Angles(0, 0, -0.2), M.Fabric, "Bigode")
end
function BARBAS.barba(ctx, cor)
	local d = ctx.dim("Cabeca")
	ctx.add("Cabeca", V3(d.X + 0.1, 0.6, 0.3), cor, V3(0, -d.Y / 2 + 0.2, -d.Z / 2 - 0.05), nil, M.Fabric, "Barba")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.25, 1.0, d.Z * 0.8), cor, V3(lado * (d.X / 2 + 0.06), -0.45, 0), nil, M.Fabric, "Barba")
	end
	BARBAS.bigode(ctx, cor)
end
function BARBAS.barba_longa(ctx, cor)
	BARBAS.barba(ctx, cor)
	local d = ctx.dim("Cabeca")
	ctx.add("Cabeca", V3(1.5, 1.2, 0.4), cor, V3(0, -d.Y / 2 - 0.5, -d.Z / 2 + 0.05), nil, M.Fabric, "Barba")
	ctx.add("Cabeca", V3(0.9, 0.7, 0.35), cor, V3(0, -d.Y / 2 - 1.3, -d.Z / 2 + 0.05), nil, M.Fabric, "Barba")
end

---------------------------------------------------------------------
-- CHAPÉUS
---------------------------------------------------------------------
local CHAPEUS = {}
function CHAPEUS.palha(ctx, cor, cor2)
	local d, t = topoCabeca(ctx)
	cor = cor or rgb(240, 210, 120)
	ctx.add("Cabeca", V3(3.6, 0.2, 3.4), cor, V3(0, t + 0.1, 0), nil, M.Fabric, "Chapeu")
	ctx.add("Cabeca", V3(2.2, 0.8, 2.1), cor, V3(0, t + 0.55, 0), nil, M.Fabric, "Chapeu")
	ctx.add("Cabeca", V3(2.25, 0.25, 2.15), cor2 or rgb(220, 50, 50), V3(0, t + 0.32, 0), nil, nil, "Fita")
end
function CHAPEUS.bone(ctx, cor, cor2)
	local d, t = topoCabeca(ctx)
	cor = cor or rgb(220, 50, 50)
	ctx.add("Cabeca", V3(d.X + 0.2, 0.7, d.Z + 0.2), cor, V3(0, t + 0.2, 0), nil, M.Fabric, "Bone")
	ctx.add("Cabeca", V3(d.X * 0.9, 0.15, 1.1), cor2 or BRANCO, V3(0, t - 0.08, -d.Z / 2 - 0.5), nil, nil, "Aba")
	ctx.add("Cabeca", V3(0.7, 0.45, 0.06), cor2 or BRANCO, V3(0, t + 0.22, -d.Z / 2 - 0.12), nil, nil, "Logo")
	ctx.add("Cabeca", V3(0.3, 0.2, 0.3), cor2 or BRANCO, V3(0, t + 0.6, 0), nil, nil, "Botao")
end
function CHAPEUS.pirata(ctx, cor, cor2)
	local d, t = topoCabeca(ctx)
	cor = cor or rgb(35, 30, 40)
	ctx.add("Cabeca", V3(3.2, 0.3, 2.6), cor, V3(0, t + 0.15, 0), nil, M.Fabric, "Chapeu")
	ctx.add("Cabeca", V3(2.2, 0.9, 2), cor, V3(0, t + 0.7, 0), nil, M.Fabric, "Chapeu")
	ctx.add("Cabeca", V3(3.2, 0.7, 0.3), cor, V3(0, t + 0.5, -1.2), CFrame.Angles(-0.4, 0, 0), M.Fabric, "Aba")
	ctx.add("Cabeca", V3(3.25, 0.12, 0.32), cor2 or OURO, V3(0, t + 0.83, -1.33), CFrame.Angles(-0.4, 0, 0), M.Metal, "Borda")
	ctx.add("Cabeca", V3(0.6, 0.5, 0.1), BRANCO, V3(0, t + 0.6, -1.4), CFrame.Angles(-0.4, 0, 0), nil, "Caveira")
	ctx.add("Cabeca", V3(0.12, 0.12, 0.05), ESCURO, V3(-0.13, t + 0.65, -1.47), CFrame.Angles(-0.4, 0, 0), nil, "Caveira")
	ctx.add("Cabeca", V3(0.12, 0.12, 0.05), ESCURO, V3(0.13, t + 0.65, -1.47), CFrame.Angles(-0.4, 0, 0), nil, "Caveira")
	ctx.add("Cabeca", V3(0.3, 1.2, 0.15), rgb(240, 80, 70), V3(0.9, t + 1.2, 0.3), CFrame.Angles(0, 0, -0.3), M.Fabric, "Pena")
end
function CHAPEUS.chef(ctx, cor)
	local d, t = topoCabeca(ctx)
	cor = cor or BRANCO
	ctx.add("Cabeca", V3(d.X + 0.1, 0.5, d.Z + 0.1), cor, V3(0, t + 0.2, 0), nil, M.Fabric, "Chapeu")
	ctx.add("Cabeca", V3(2.6, 1.3, 2.4), cor, V3(0, t + 1.1, 0), nil, M.Fabric, "Chapeu")
	for _, p in ipairs({ { -0.7, 0 }, { 0.7, 0 }, { 0, -0.6 }, { 0, 0.6 } }) do
		ctx.add("Cabeca", V3(1.2, 0.9, 1.2), cor, V3(p[1], t + 1.8, p[2]), nil, M.Fabric, "Chapeu")
	end
end
function CHAPEUS.cartola(ctx, cor, cor2)
	local d, t = topoCabeca(ctx)
	cor = cor or rgb(30, 30, 40)
	ctx.add("Cabeca", V3(3, 0.2, 2.8), cor, V3(0, t + 0.1, 0), nil, M.Fabric, "Chapeu")
	ctx.add("Cabeca", V3(1.9, 1.8, 1.8), cor, V3(0, t + 1.1, 0), nil, M.Fabric, "Chapeu")
	ctx.add("Cabeca", V3(1.95, 0.3, 1.85), cor2 or rgb(200, 40, 60), V3(0, t + 0.4, 0), nil, nil, "Fita")
end
function CHAPEUS.bruxa(ctx, cor, cor2)
	local d, t = topoCabeca(ctx)
	cor = cor or rgb(90, 40, 140)
	ctx.add("Cabeca", V3(3.6, 0.2, 3.6), cor, V3(0, t + 0.1, 0), nil, M.Fabric, "Chapeu")
	ctx.add("Cabeca", V3(2, 1, 2), cor, V3(0, t + 0.6, 0), nil, M.Fabric, "Chapeu")
	ctx.add("Cabeca", V3(1.4, 1, 1.4), cor, V3(0.15, t + 1.5, 0.1), CFrame.Angles(0, 0, -0.15), M.Fabric, "Chapeu")
	ctx.add("Cabeca", V3(0.8, 0.9, 0.8), cor, V3(0.45, t + 2.3, 0.25), CFrame.Angles(0.15, 0, -0.35), M.Fabric, "Chapeu")
	ctx.add("Cabeca", V3(2.05, 0.25, 2.05), cor2 or OURO, V3(0, t + 0.35, 0), nil, nil, "Fita")
	ctx.add("Cabeca", V3(0.45, 0.45, 0.1), cor2 or OURO, V3(0, t + 0.38, -1.05), CFrame.Angles(0, 0, math.pi / 4), M.Neon, "Estrela")
end
function CHAPEUS.touca(ctx, cor, cor2)
	local d, t = topoCabeca(ctx)
	cor = cor or rgb(80, 160, 230)
	ctx.add("Cabeca", V3(d.X + 0.2, 1.0, d.Z + 0.2), cor, V3(0, t + 0.15, 0), nil, M.Fabric, "Touca")
	ctx.add("Cabeca", V3(d.X + 0.25, 0.35, d.Z + 0.25), cor2 or BRANCO, V3(0, t - 0.2, 0), nil, M.Fabric, "Barra")
	ctx.add("Cabeca", V3(0.7, 0.7, 0.7), cor2 or BRANCO, V3(0, t + 0.95, 0), nil, M.Fabric, "Pompom")
end
function CHAPEUS.boina(ctx, cor)
	local d, t = topoCabeca(ctx)
	ctx.add("Cabeca", V3(d.X + 0.5, 0.45, d.Z + 0.4), cor or rgb(200, 40, 60), V3(0.2, t + 0.15, 0), CFrame.Angles(0, 0, -0.12), M.Fabric, "Boina")
	ctx.add("Cabeca", V3(0.2, 0.25, 0.2), cor or rgb(200, 40, 60), V3(0.2, t + 0.45, 0), nil, M.Fabric, "Boina")
end
function CHAPEUS.capuz(ctx, cor)
	local d, t = topoCabeca(ctx)
	cor = cor or rgb(50, 55, 70)
	ctx.add("Cabeca", V3(d.X + 0.35, 0.35, d.Z + 0.3), cor, V3(0, t + 0.12, 0.05), nil, M.Fabric, "Capuz")
	ctx.add("Cabeca", V3(d.X + 0.35, d.Y + 0.2, 0.3), cor, V3(0, 0, d.Z / 2 + 0.1), nil, M.Fabric, "Capuz")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.25, d.Y + 0.2, d.Z + 0.3), cor, V3(lado * (d.X / 2 + 0.15), 0, 0.05), nil, M.Fabric, "Capuz")
	end
end
function CHAPEUS.espacial(ctx, cor)
	local d, t = topoCabeca(ctx)
	local vidro = ctx.add("Cabeca", V3(d.X + 0.7, d.Y + 0.7, d.Z + 0.7), rgb(190, 230, 255), V3(0, 0.1, 0), nil, M.Glass, "Capacete")
	vidro.Transparency = 0.65
	ctx.add("Cabeca", V3(d.X + 0.8, 0.4, d.Z + 0.8), cor or rgb(230, 230, 240), V3(0, -d.Y / 2 - 0.25, 0), nil, M.Metal, "Gola")
	ctx.add("Cabeca", V3(0.15, 0.9, 0.15), rgb(180, 180, 190), V3(0.8, t + 0.75, 0), nil, M.Metal, "Antena")
	ctx.add("Cabeca", V3(0.3, 0.3, 0.3), rgb(255, 80, 80), V3(0.8, t + 1.3, 0), nil, M.Neon, "Luz")
end
function CHAPEUS.coroa(ctx, cor)
	local d, t = topoCabeca(ctx)
	cor = cor or OURO
	ctx.add("Cabeca", V3(d.X + 0.1, 0.5, d.Z + 0.1), cor, V3(0, t + 0.25, 0), nil, M.Metal, "Coroa")
	for _, x in ipairs({ -0.9, 0, 0.9 }) do
		ctx.add("Cabeca", V3(0.4, 0.5, 0.4), cor, V3(x, t + 0.7, -d.Z / 2 + 0.2), nil, M.Metal, "Ponta")
		ctx.add("Cabeca", V3(0.4, 0.5, 0.4), cor, V3(x, t + 0.7, d.Z / 2 - 0.2), nil, M.Metal, "Ponta")
	end
	ctx.add("Cabeca", V3(0.35, 0.35, 0.1), rgb(255, 60, 90), V3(0, t + 0.25, -d.Z / 2 - 0.08), nil, M.Neon, "Joia")
end
function CHAPEUS.bandana(ctx, cor)
	local d, t = topoCabeca(ctx)
	cor = cor or rgb(220, 40, 50)
	ctx.add("Cabeca", V3(d.X + 0.14, 0.7, d.Z + 0.14), cor, V3(0, t - 0.15, 0), nil, M.Fabric, "Bandana")
	ctx.add("Cabeca", V3(0.4, 0.4, 0.4), cor, V3(0, t - 0.2, d.Z / 2 + 0.2), nil, M.Fabric, "No")
	ctx.add("Cabeca", V3(0.3, 0.8, 0.12), cor, V3(0.25, t - 0.65, d.Z / 2 + 0.25), CFrame.Angles(0, 0, 0.3), M.Fabric, "Ponta")
	for _, p in ipairs({ { -0.6, 0.1 }, { 0.5, -0.15 }, { 0, 0.15 } }) do
		ctx.add("Cabeca", V3(0.15, 0.15, 0.04), BRANCO, V3(p[1], t - 0.15 + p[2], -d.Z / 2 - 0.08), nil, nil, "Bolinha")
	end
end
function CHAPEUS.mineiro(ctx, cor)
	local d, t = topoCabeca(ctx)
	cor = cor or rgb(255, 200, 40)
	ctx.add("Cabeca", V3(d.X + 0.3, 0.8, d.Z + 0.3), cor, V3(0, t + 0.2, 0), nil, nil, "Capacete")
	ctx.add("Cabeca", V3(d.X + 0.6, 0.15, d.Z + 0.6), cor, V3(0, t - 0.15, 0), nil, nil, "Aba")
	ctx.add("Cabeca", V3(0.6, 0.5, 0.25), rgb(80, 80, 90), V3(0, t + 0.25, -d.Z / 2 - 0.2), nil, M.Metal, "Lanterna")
	ctx.add("Cabeca", V3(0.4, 0.35, 0.05), rgb(255, 250, 200), V3(0, t + 0.25, -d.Z / 2 - 0.34), nil, M.Neon, "Luz")
end

-- elmo de cavaleiro (Guardião da Torre dos Desafios)
function CHAPEUS.elmo(ctx, cor, cor2)
	local d, t = topoCabeca(ctx)
	cor = cor or rgb(190, 195, 210)
	cor2 = cor2 or rgb(220, 50, 60)
	ctx.add("Cabeca", V3(d.X + 0.25, 0.9, d.Z + 0.25), cor, V3(0, t + 0.2, 0), nil, M.Metal, "Elmo")
	ctx.add("Cabeca", V3(0.35, d.Y * 0.9, 0.2), cor, V3(0, -0.05, -d.Z / 2 - 0.12), nil, M.Metal, "Nasal")
	ctx.add("Cabeca", V3(0.3, 0.9, 1.6), cor2, V3(0, t + 1.0, 0.1), nil, M.Fabric, "Pluma")
	ctx.add("Cabeca", V3(0.3, 0.5, 0.6), cor2, V3(0, t + 0.85, 0.95), CFrame.Angles(0.5, 0, 0), M.Fabric, "PontaPluma")
end

---------------------------------------------------------------------
-- ROUPAS (camisa, calça, sapatos e estilos)
---------------------------------------------------------------------
local ROUPAS = {}
local function botoes(ctx, n, cor)
	local d = ctx.dim("Corpo")
	for i = 1, n do
		ctx.add("Corpo", V3(0.18, 0.18, 0.05), cor, V3(0, d.Y / 2 - 0.4 - (i - 1) * 0.45, -d.Z / 2 - 0.04), nil, nil, "Botao")
	end
end
local function gola(ctx, cor)
	local d = ctx.dim("Corpo")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Corpo", V3(0.55, 0.3, 0.1), cor, V3(lado * 0.3, d.Y / 2 - 0.15, -d.Z / 2 - 0.05), CFrame.Angles(0, 0, lado * 0.5), nil, "Gola")
	end
end
local function mangas(ctx, cor, comprimento)
	for _, n in ipairs({ "BracoE", "BracoD" }) do
		local d = ctx.dim(n)
		local h = d.Y * (comprimento or 1)
		ctx.add(n, V3(d.X + 0.1, h, d.Z + 0.1), cor, V3(0, d.Y / 2 - h / 2, 0), nil, M.Fabric, "Manga")
	end
end

function ROUPAS.jaqueta(ctx, r)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(d.X * 0.36, d.Y - 0.1, 0.08), r.camisa2 or BRANCO, V3(0, 0, -d.Z / 2 - 0.03), nil, M.Fabric, "CamisaDentro")
	ctx.add("Corpo", V3(0.08, d.Y - 0.3, 0.1), rgb(200, 200, 210), V3(-0.2, -0.1, -d.Z / 2 - 0.06), nil, M.Metal, "Ziper")
	gola(ctx, escurecer(r.camisa, 0.15))
	mangas(ctx, r.camisa, 0.85)
	for _, n in ipairs({ "BracoE", "BracoD" }) do
		local db = ctx.dim(n)
		ctx.add(n, V3(db.X + 0.14, 0.25, db.Z + 0.14), r.camisa2 or BRANCO, V3(0, -db.Y / 2 + db.Y * 0.15 + 0.12, 0), nil, M.Fabric, "Punho")
	end
end
function ROUPAS.avental(ctx, r)
	local d = ctx.dim("Corpo")
	local cor = r.detalhe or BRANCO
	ctx.add("Corpo", V3(d.X * 0.8, d.Y * 0.9, 0.1), cor, V3(0, -0.05, -d.Z / 2 - 0.05), nil, M.Fabric, "Avental")
	ctx.add("Corpo", V3(0.9, 0.5, 0.06), escurecer(cor, 0.15), V3(0, -0.4, -d.Z / 2 - 0.11), nil, M.Fabric, "Bolso")
	for _, n in ipairs({ "PernaE", "PernaD" }) do
		local dp = ctx.dim(n)
		ctx.add(n, V3(dp.X + 0.05, dp.Y * 0.55, 0.1), cor, V3(0, dp.Y / 2 - dp.Y * 0.27, -dp.Z / 2 - 0.05), nil, M.Fabric, "Avental")
	end
	ctx.add("Corpo", V3(d.X + 0.1, 0.2, d.Z + 0.1), escurecer(cor, 0.2), V3(0, -0.2, 0), nil, M.Fabric, "Laco")
	mangas(ctx, r.camisa, 0.5)
end
function ROUPAS.jaleco(ctx, r)
	local d = ctx.dim("Corpo")
	local cor = r.detalhe or rgb(245, 248, 255)
	ctx.add("Corpo", V3(d.X + 0.12, d.Y + 0.05, d.Z + 0.12), cor, V3(0, 0, 0), nil, M.Fabric, "Jaleco")
	ctx.add("Corpo", V3(d.X * 0.32, d.Y * 0.6, 0.06), r.camisa, V3(0, d.Y * 0.2, -d.Z / 2 - 0.08), nil, M.Fabric, "CamisaDentro")
	ctx.add("Corpo", V3(0.25, d.Y * 0.5, 0.06), rgb(40, 50, 90), V3(0, d.Y * 0.15, -d.Z / 2 - 0.1), nil, nil, "Gravata")
	ctx.add("Corpo", V3(0.55, 0.45, 0.05), escurecer(cor, 0.08), V3(0.55, 0.3, -d.Z / 2 - 0.09), nil, nil, "Bolso")
	ctx.add("Corpo", V3(0.08, 0.5, 0.06), rgb(60, 120, 230), V3(0.45, 0.45, -d.Z / 2 - 0.12), nil, nil, "Caneta")
	ctx.add("Corpo", V3(0.08, 0.5, 0.06), rgb(230, 60, 60), V3(0.6, 0.45, -d.Z / 2 - 0.12), nil, nil, "Caneta")
	gola(ctx, cor)
	mangas(ctx, cor, 1)
	for _, n in ipairs({ "PernaE", "PernaD" }) do
		local dp = ctx.dim(n)
		ctx.add(n, V3(dp.X + 0.12, dp.Y * 0.6, dp.Z + 0.12), cor, V3(0, dp.Y / 2 - dp.Y * 0.3, 0), nil, M.Fabric, "Jaleco")
	end
end
function ROUPAS.macacao(ctx, r)
	local d = ctx.dim("Corpo")
	local cor = r.calca
	ctx.add("Corpo", V3(d.X + 0.06, d.Y * 0.55, d.Z + 0.06), cor, V3(0, -d.Y * 0.225, 0), nil, M.Fabric, "Macacao")
	ctx.add("Corpo", V3(d.X * 0.55, d.Y * 0.35, 0.08), cor, V3(0, d.Y * 0.2, -d.Z / 2 - 0.05), nil, M.Fabric, "Peito")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Corpo", V3(0.28, d.Y * 0.5, d.Z + 0.1), cor, V3(lado * 0.55, d.Y * 0.25, 0), nil, M.Fabric, "Alca")
		ctx.add("Corpo", V3(0.2, 0.2, 0.06), OURO, V3(lado * 0.5, d.Y * 0.3, -d.Z / 2 - 0.1), nil, M.Metal, "Fivela")
	end
	mangas(ctx, r.camisa, 0.45)
end
function ROUPAS.listrada(ctx, r)
	local d = ctx.dim("Corpo")
	for i = 0, 3 do
		ctx.add("Corpo", V3(d.X + 0.04, 0.22, d.Z + 0.04), r.camisa2 or BRANCO, V3(0, d.Y / 2 - 0.35 - i * 0.45, 0), nil, M.Fabric, "Listra")
	end
	for _, n in ipairs({ "BracoE", "BracoD" }) do
		local db = ctx.dim(n)
		for i = 0, 1 do
			ctx.add(n, V3(db.X + 0.04, 0.22, db.Z + 0.04), r.camisa2 or BRANCO, V3(0, db.Y / 2 - 0.35 - i * 0.45, 0), nil, M.Fabric, "Listra")
		end
	end
	mangas(ctx, r.camisa, 0.55)
end
function ROUPAS.manto(ctx, r)
	local d = ctx.dim("Corpo")
	local cor = r.detalhe or r.camisa
	ctx.add("Corpo", V3(d.X + 0.2, d.Y + 0.1, d.Z + 0.2), cor, V3(0, 0, 0), nil, M.Fabric, "Manto")
	ctx.add("Corpo", V3(0.4, d.Y + 0.12, 0.08), r.camisa2 or OURO, V3(0, 0, -d.Z / 2 - 0.12), nil, M.Fabric, "Faixa")
	mangas(ctx, cor, 1)
	for _, n in ipairs({ "BracoE", "BracoD" }) do
		local db = ctx.dim(n)
		ctx.add(n, V3(db.X + 0.4, 0.6, db.Z + 0.4), cor, V3(0, -db.Y / 2 + 0.5, 0), nil, M.Fabric, "MangaLarga")
	end
	for _, n in ipairs({ "PernaE", "PernaD" }) do
		local dp = ctx.dim(n)
		ctx.add(n, V3(dp.X + 0.2, dp.Y * 0.85, dp.Z + 0.2), cor, V3(0, dp.Y * 0.075, 0), nil, M.Fabric, "Manto")
	end
end
function ROUPAS.colete(ctx, r)
	local d = ctx.dim("Corpo")
	local cor = r.detalhe or rgb(140, 90, 50)
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Corpo", V3(d.X * 0.38, d.Y, d.Z + 0.12), cor, V3(lado * d.X * 0.32, 0, 0), nil, M.Fabric, "Colete")
	end
	ctx.add("Corpo", V3(d.X * 0.3, d.Y, 0.1), cor, V3(0, 0, d.Z / 2 + 0.05), nil, M.Fabric, "Colete")
	mangas(ctx, r.camisa, 0.5)
end
function ROUPAS.camisa(ctx, r)
	gola(ctx, clarear(r.camisa, 0.25))
	botoes(ctx, 3, clarear(r.camisa, 0.4))
	mangas(ctx, r.camisa, 0.5)
end
function ROUPAS.traje(ctx, r)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(d.X + 0.08, d.Y + 0.05, d.Z + 0.08), r.camisa, V3(0, 0, 0), nil, M.Fabric, "Traje")
	ctx.add("Corpo", V3(d.X * 0.6, d.Y * 0.6, 0.1), r.camisa2 or rgb(255, 140, 40), V3(0, 0.15, -d.Z / 2 - 0.08), nil, nil, "Painel")
	ctx.add("Corpo", V3(0.3, 0.3, 0.06), rgb(80, 255, 120), V3(-0.3, 0.3, -d.Z / 2 - 0.15), nil, M.Neon, "Luz")
	ctx.add("Corpo", V3(0.3, 0.3, 0.06), rgb(255, 80, 80), V3(0.3, 0.3, -d.Z / 2 - 0.15), nil, M.Neon, "Luz")
	mangas(ctx, r.camisa, 1)
	for _, n in ipairs({ "BracoE", "BracoD" }) do
		local db = ctx.dim(n)
		ctx.add(n, V3(db.X + 0.2, 0.3, db.Z + 0.2), r.camisa2 or rgb(255, 140, 40), V3(0, -db.Y / 2 + 0.55, 0), nil, nil, "Punho")
	end
end

---------------------------------------------------------------------
-- EXTRAS (costas, rosto, pescoço) e ITENS na mão
---------------------------------------------------------------------
local EXTRAS = {}
function EXTRAS.mochila(ctx, cor)
	local d = ctx.dim("Corpo")
	cor = cor or rgb(240, 160, 40)
	ctx.add("Corpo", V3(1.6, 1.7, 0.8), cor, V3(0, 0, d.Z / 2 + 0.4), nil, M.Fabric, "Mochila")
	ctx.add("Corpo", V3(1.2, 0.7, 0.25), escurecer(cor, 0.15), V3(0, -0.3, d.Z / 2 + 0.9), nil, M.Fabric, "Bolso")
	ctx.add("Corpo", V3(1.65, 0.4, 0.85), escurecer(cor, 0.25), V3(0, 0.75, d.Z / 2 + 0.4), nil, M.Fabric, "Tampa")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Corpo", V3(0.25, d.Y, 0.1), escurecer(cor, 0.25), V3(lado * 0.55, 0, -d.Z / 2 - 0.06), nil, M.Fabric, "Alca")
	end
end
function EXTRAS.oculos(ctx, cor)
	local d = ctx.dim("Cabeca")
	local z = -d.Z / 2 - 0.12
	cor = cor or ESCURO
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.7, 0.62, 0.08), cor, V3(lado * 0.5, 0.05, z), nil, nil, "Aro")
		local lente = ctx.add("Cabeca", V3(0.55, 0.47, 0.09), rgb(200, 235, 255), V3(lado * 0.5, 0.05, z - 0.01), nil, M.Glass, "Lente")
		lente.Transparency = 0.55
	end
	ctx.add("Cabeca", V3(0.3, 0.1, 0.08), cor, V3(0, 0.15, z), nil, nil, "Ponte")
end
function EXTRAS.oculos_neve(ctx, cor)
	local d, t = topoCabeca(ctx)
	ctx.add("Cabeca", V3(d.X + 0.2, 0.25, d.Z + 0.2), ESCURO, V3(0, t - 0.15, 0), nil, M.Fabric, "Elastico")
	ctx.add("Cabeca", V3(1.8, 0.6, 0.25), cor or rgb(255, 150, 40), V3(0, t - 0.15, -d.Z / 2 - 0.15), nil, M.Neon, "Lente")
end
function EXTRAS.tapa_olho(ctx)
	local d = ctx.dim("Cabeca")
	ctx.add("Cabeca", V3(0.65, 0.65, 0.1), ESCURO, V3(-0.5, 0.05, -d.Z / 2 - 0.1), nil, nil, "TapaOlho")
	ctx.add("Cabeca", V3(d.X + 0.12, 0.1, d.Z + 0.12), ESCURO, V3(0, 0.45, 0), CFrame.Angles(0, 0, -0.35), nil, "Cordao")
end
function EXTRAS.cachecol(ctx, cor)
	local d = ctx.dim("Corpo")
	cor = cor or rgb(230, 60, 60)
	ctx.add("Corpo", V3(d.X + 0.3, 0.45, d.Z + 0.3), cor, V3(0, d.Y / 2 - 0.1, 0), nil, M.Fabric, "Cachecol")
	ctx.add("Corpo", V3(0.5, 1.4, 0.15), cor, V3(0.45, d.Y / 2 - 0.9, -d.Z / 2 - 0.15), nil, M.Fabric, "Cachecol")
	for i = 0, 1 do
		ctx.add("Corpo", V3(0.52, 0.15, 0.17), BRANCO, V3(0.45, d.Y / 2 - 0.8 - i * 0.4, -d.Z / 2 - 0.15), nil, M.Fabric, "Listra")
	end
end
function EXTRAS.fones(ctx, cor)
	local d, t = topoCabeca(ctx)
	cor = cor or rgb(40, 220, 210)
	ctx.add("Cabeca", V3(d.X + 0.6, 0.2, 0.4), ESCURO, V3(0, t + 0.15, 0), nil, nil, "Arco")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.35, 0.9, 0.9), cor, V3(lado * (d.X / 2 + 0.2), 0, 0), nil, M.Neon, "Fone")
	end
end
function EXTRAS.apito(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(0.1, 0.9, 0.1), rgb(240, 40, 40), V3(-0.25, d.Y / 2 - 0.4, -d.Z / 2 - 0.06), CFrame.Angles(0, 0, 0.4), nil, "Cordao")
	ctx.add("Corpo", V3(0.1, 0.9, 0.1), rgb(240, 40, 40), V3(0.25, d.Y / 2 - 0.4, -d.Z / 2 - 0.06), CFrame.Angles(0, 0, -0.4), nil, "Cordao")
	ctx.add("Corpo", V3(0.45, 0.3, 0.3), rgb(200, 200, 210), V3(0, d.Y / 2 - 0.95, -d.Z / 2 - 0.15), nil, M.Metal, "Apito")
end
function EXTRAS.medalha(ctx)
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(0.55, 0.55, 0.1), OURO, V3(-0.5, 0.35, -d.Z / 2 - 0.06), CFrame.Angles(0, 0, math.pi / 4), M.Metal, "Medalha")
	ctx.add("Corpo", V3(0.25, 0.25, 0.05), rgb(255, 60, 90), V3(-0.5, 0.35, -d.Z / 2 - 0.12), nil, M.Neon, "Joia")
end
function EXTRAS.cinto(ctx, cor)
	local d = ctx.dim("Corpo")
	cor = cor or rgb(70, 45, 30)
	ctx.add("Corpo", V3(d.X + 0.1, 0.3, d.Z + 0.1), cor, V3(0, -d.Y / 2 + 0.15, 0), nil, nil, "Cinto")
	ctx.add("Corpo", V3(0.45, 0.35, 0.06), OURO, V3(0, -d.Y / 2 + 0.15, -d.Z / 2 - 0.06), nil, M.Metal, "Fivela")
end
function EXTRAS.cinto_capturas(ctx, cor)
	EXTRAS.cinto(ctx, cor)
	local d = ctx.dim("Corpo")
	for i, x in ipairs({ -0.75, -0.4, 0.4, 0.75 }) do
		local c = ({ rgb(255, 80, 80), rgb(80, 180, 255), rgb(120, 230, 100), rgb(255, 210, 60) })[i]
		ctx.add("Corpo", V3(0.3, 0.3, 0.3), c, V3(x, -d.Y / 2 + 0.15, -d.Z / 2 - 0.17), nil, M.Neon, "MiniCubo")
	end
end
function EXTRAS.capa(ctx, cor)
	local d = ctx.dim("Corpo")
	cor = cor or rgb(200, 40, 60)
	ctx.add("Corpo", V3(d.X + 0.5, d.Y + 2, 0.15), cor, V3(0, -0.9, d.Z / 2 + 0.15), CFrame.Angles(-0.08, 0, 0), M.Fabric, "Capa")
	ctx.add("Corpo", V3(d.X + 0.6, 0.3, d.Z + 0.3), escurecer(cor, 0.2), V3(0, d.Y / 2 - 0.1, 0), nil, M.Fabric, "Gola")
end
function EXTRAS.tanque(ctx)
	local d = ctx.dim("Corpo")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Corpo", V3(0.7, 1.8, 0.7), rgb(220, 220, 230), V3(lado * 0.42, 0, d.Z / 2 + 0.4), nil, M.Metal, "Tanque")
		ctx.add("Corpo", V3(0.4, 0.3, 0.4), rgb(255, 140, 40), V3(lado * 0.42, -1.05, d.Z / 2 + 0.4), nil, M.Neon, "Bocal")
	end
end
function EXTRAS.papagaio(ctx)
	-- passarinho-monstro no ombro esquerdo
	local db = ctx.dim("BracoE")
	local base = V3(0, db.Y / 2 + 0.45, 0)
	ctx.add("BracoE", V3(0.7, 0.8, 0.8), rgb(60, 200, 90), base, nil, nil, "Passaro")
	ctx.add("BracoE", V3(0.75, 0.6, 0.7), rgb(60, 200, 90), base + V3(0, 0.6, -0.1), nil, nil, "Passaro")
	ctx.add("BracoE", V3(0.3, 0.25, 0.35), rgb(255, 190, 40), base + V3(0, 0.5, -0.55), nil, nil, "Bico")
	ctx.add("BracoE", V3(0.2, 0.2, 0.05), BRANCO, base + V3(-0.2, 0.7, -0.46), nil, nil, "Olho")
	ctx.add("BracoE", V3(0.2, 0.2, 0.05), BRANCO, base + V3(0.2, 0.7, -0.46), nil, nil, "Olho")
	ctx.add("BracoE", V3(0.1, 0.12, 0.06), ESCURO, base + V3(-0.18, 0.68, -0.48), nil, nil, "Pupila")
	ctx.add("BracoE", V3(0.1, 0.12, 0.06), ESCURO, base + V3(0.18, 0.68, -0.48), nil, nil, "Pupila")
	ctx.add("BracoE", V3(0.2, 0.5, 0.15), rgb(230, 60, 50), base + V3(0, 1.05, 0), nil, nil, "Crista")
	ctx.add("BracoE", V3(0.5, 0.15, 0.9), rgb(40, 120, 230), base + V3(0, -0.1, 0.6), CFrame.Angles(0.4, 0, 0), nil, "Cauda")
end
function EXTRAS.chapeu_flor(ctx)
	local d, t = topoCabeca(ctx)
	ctx.add("Cabeca", V3(0.5, 0.5, 0.15), rgb(255, 120, 170), V3(0.8, t - 0.2, -0.6), CFrame.Angles(0, 0, math.pi / 4), nil, "Flor")
	ctx.add("Cabeca", V3(0.22, 0.22, 0.17), rgb(255, 230, 80), V3(0.8, t - 0.2, -0.62), nil, nil, "Miolo")
end
function EXTRAS.luvas(ctx, cor)
	for _, n in ipairs({ "BracoE", "BracoD" }) do
		local d = ctx.dim(n)
		ctx.add(n, V3(d.X + 0.14, 0.6, d.Z + 0.14), cor or rgb(250, 250, 250), V3(0, -d.Y / 2 + 0.3, 0), nil, M.Fabric, "Luva")
	end
end
function EXTRAS.botas(ctx, cor)
	for _, n in ipairs({ "PernaE", "PernaD" }) do
		local d = ctx.dim(n)
		ctx.add(n, V3(d.X + 0.14, 1.0, d.Z + 0.14), cor or rgb(90, 55, 30), V3(0, -d.Y / 2 + 0.5, 0), nil, nil, "Bota")
		ctx.add(n, V3(d.X + 0.2, 0.2, d.Z + 0.2), escurecer(cor or rgb(90, 55, 30), 0.3), V3(0, -d.Y / 2 + 1.0, 0), nil, nil, "Borda")
	end
end
function EXTRAS.perna_pau(ctx)
	local d = ctx.dim("PernaD")
	ctx.add("PernaD", V3(0.5, 1.0, 0.5), rgb(160, 110, 60), V3(0, -d.Y / 2 + 0.5, 0), nil, M.Wood, "PernaDePau")
end

local ITENS = {}
local function naMao(ctx, tamanho, cor, off, rot, material, nome)
	local d = ctx.dim("BracoD")
	return ctx.add("BracoD", tamanho, cor, V3(0, -d.Y / 2 - 0.1, -0.2) + (off or V3()), rot, material, nome)
end
function ITENS.capturador(ctx)
	-- cubo de captura do jogo (original: cubo com faixa brilhante)
	naMao(ctx, V3(0.9, 0.9, 0.9), rgb(240, 240, 245), V3(0, -0.3, -0.4), nil, nil, "Capturador")
	naMao(ctx, V3(0.95, 0.25, 0.95), rgb(255, 70, 110), V3(0, -0.3, -0.4), nil, M.Neon, "Faixa")
	naMao(ctx, V3(0.3, 0.3, 0.1), rgb(255, 230, 80), V3(0, -0.3, -0.9), nil, M.Neon, "Botao")
end
function ITENS.remo(ctx)
	naMao(ctx, V3(0.2, 4.5, 0.2), rgb(160, 110, 60), V3(0, 0.6, -0.3), nil, M.Wood, "Remo")
	naMao(ctx, V3(0.7, 1.4, 0.15), rgb(140, 95, 50), V3(0, -1.9, -0.3), nil, M.Wood, "Pa")
end
function ITENS.prancheta(ctx)
	naMao(ctx, V3(1.2, 1.5, 0.1), rgb(150, 100, 60), V3(0, -0.4, -0.3), CFrame.Angles(-0.3, 0, 0), M.Wood, "Prancheta")
	naMao(ctx, V3(1.0, 1.2, 0.05), BRANCO, V3(0, -0.45, -0.37), CFrame.Angles(-0.3, 0, 0), nil, "Papel")
	naMao(ctx, V3(0.5, 0.15, 0.06), rgb(200, 200, 210), V3(0, 0.3, -0.4), CFrame.Angles(-0.3, 0, 0), M.Metal, "Clipe")
end
function ITENS.cajado(ctx)
	naMao(ctx, V3(0.25, 5.5, 0.25), rgb(120, 80, 45), V3(0, 1.0, -0.3), nil, M.Wood, "Cajado")
	naMao(ctx, V3(0.6, 0.9, 0.6), rgb(150, 90, 255), V3(0, 4.0, -0.3), CFrame.Angles(0, math.pi / 4, 0), M.Neon, "Cristal")
	naMao(ctx, V3(0.6, 0.25, 0.6), OURO, V3(0, 3.45, -0.3), nil, M.Metal, "Anel")
end
function ITENS.ovo(ctx)
	naMao(ctx, V3(1.0, 1.25, 1.0), rgb(255, 245, 220), V3(0, -0.45, -0.35), nil, nil, "Ovo")
	naMao(ctx, V3(1.05, 0.22, 1.05), rgb(255, 140, 180), V3(0, -0.3, -0.35), nil, nil, "Faixa")
	naMao(ctx, V3(0.25, 0.25, 0.1), rgb(120, 200, 255), V3(0.2, -0.65, -0.88), nil, nil, "Pinta")
end
function ITENS.saco_moedas(ctx)
	naMao(ctx, V3(1.1, 1.1, 1.1), rgb(190, 150, 90), V3(0, -0.5, -0.3), nil, M.Fabric, "Saco")
	naMao(ctx, V3(0.6, 0.3, 0.6), rgb(150, 110, 60), V3(0, 0.15, -0.3), nil, M.Fabric, "Boca")
	naMao(ctx, V3(0.5, 0.5, 0.08), OURO, V3(0, -0.5, -0.88), nil, M.Neon, "Moeda")
end
function ITENS.notebook(ctx)
	naMao(ctx, V3(1.4, 0.12, 1.0), rgb(60, 60, 70), V3(0, -0.2, -0.5), nil, M.Metal, "Notebook")
	naMao(ctx, V3(1.4, 0.95, 0.1), rgb(60, 60, 70), V3(0, 0.25, -0.05), CFrame.Angles(-0.2, 0, 0), M.Metal, "Tela")
	naMao(ctx, V3(1.25, 0.8, 0.05), rgb(60, 255, 140), V3(0, 0.25, -0.12), CFrame.Angles(-0.2, 0, 0), M.Neon, "Codigo")
end
function ITENS.batedor(ctx)
	naMao(ctx, V3(0.2, 1.2, 0.2), rgb(200, 200, 210), V3(0, 0.1, -0.3), nil, M.Metal, "Cabo")
	naMao(ctx, V3(0.6, 0.8, 0.6), rgb(220, 220, 230), V3(0, 1.0, -0.3), nil, M.Metal, "Batedor")
	naMao(ctx, V3(0.4, 0.3, 0.4), rgb(120, 70, 40), V3(0, 1.45, -0.3), nil, nil, "Chocolate")
end
function ITENS.luneta(ctx)
	naMao(ctx, V3(0.35, 0.35, 2.0), rgb(160, 110, 60), V3(0, -0.2, -0.9), nil, M.Wood, "Luneta")
	naMao(ctx, V3(0.45, 0.45, 0.4), OURO, V3(0, -0.2, -1.8), nil, M.Metal, "Ponta")
end
function ITENS.espada(ctx)
	naMao(ctx, V3(0.25, 0.7, 0.25), rgb(110, 70, 40), V3(0, -0.3, -0.3), nil, M.Wood, "Cabo")
	naMao(ctx, V3(1.2, 0.2, 0.3), OURO, V3(0, 0.1, -0.3), nil, M.Metal, "Guarda")
	naMao(ctx, V3(0.3, 3.2, 0.12), rgb(220, 230, 245), V3(0, 1.8, -0.3), nil, M.Metal, "Lamina")
	naMao(ctx, V3(0.12, 3.0, 0.05), rgb(150, 220, 255), V3(0, 1.8, -0.38), nil, M.Neon, "Brilho")
end
function ITENS.bandeira(ctx)
	naMao(ctx, V3(0.15, 3.5, 0.15), rgb(220, 220, 230), V3(0, 1.1, -0.3), nil, M.Metal, "Mastro")
	naMao(ctx, V3(1.4, 1.0, 0.06), BRANCO, V3(0.7, 2.4, -0.3), nil, M.Fabric, "Bandeira")
	for i = 0, 1 do for j = 0, 1 do
		if (i + j) % 2 == 0 then
			naMao(ctx, V3(0.7, 0.5, 0.08), ESCURO, V3(0.35 + i * 0.7, 2.15 + j * 0.5, -0.3), nil, M.Fabric, "Xadrez")
		end
	end end
end

---------------------------------------------------------------------
-- CONSTRUÇÃO
---------------------------------------------------------------------
Builder.CABELOS, Builder.CHAPEUS, Builder.ROUPAS, Builder.EXTRAS, Builder.ITENS = CABELOS, CHAPEUS, ROUPAS, EXTRAS, ITENS

---------------------------------------------------------------------
-- ACABAMENTO (leva 2): bordas de luz e sombra, cílios e brilho duplo nos
-- olhos, dedão nas mãos, cinto com fivela, costura da roupa, cadarço e
-- sombra do queixo. Deixa todo NPC com mais cara de boneco caprichado.
---------------------------------------------------------------------
local SEM_CINTO = { manto = true, jaleco = true, macacao = true, avental = true }
local function acabamento(ctx, r)
	local s = ctx.spec
	local cab = ctx.dim("Cabeca")
	local z = -cab.Z / 2 - 0.03
	-- luz em cima e sombra embaixo da cabeça
	ctx.add("Cabeca", V3(cab.X + 0.04, 0.12, cab.Z + 0.04), clarear(ctx.pele, 0.18), V3(0, cab.Y / 2 - 0.06, 0), nil, nil, "BordaClara")
	ctx.add("Cabeca", V3(cab.X + 0.04, 0.14, cab.Z + 0.04), escurecer(ctx.pele, 0.14), V3(0, -cab.Y / 2 + 0.07, 0), nil, nil, "BordaEscura")
	-- olhos: cílio por cima e um brilho pequeno embaixo
	if (s.rosto or "feliz") ~= "sono" then
		for _, lado in ipairs({ -1, 1 }) do
			local x = lado * 0.5
			ctx.add("Cabeca", V3(0.58, 0.07, 0.07), ESCURO, V3(x, 0.34, z - 0.005), nil, nil, "Cilio")
			ctx.add("Cabeca", V3(0.14, 0.07, 0.07), ESCURO, V3(x + lado * 0.3, 0.38, z - 0.005), CFrame.Angles(0, 0, lado * 0.5), nil, "Cilio")
			ctx.add("Cabeca", V3(0.06, 0.06, 0.09), BRANCO, V3(x - 0.02, -0.12, z - 0.035), nil, M.Neon, "Brilho")
		end
	end
	-- dedão nas mãos
	for _, lado in ipairs({ -1, 1 }) do
		local nome = lado < 0 and "BracoE" or "BracoD"
		ctx.add(nome, V3(0.25, 0.3, 0.25), escurecer(ctx.pele, 0.04), V3(-lado * 0.0, -BRACO.Y / 2 + 0.3, -BRACO.Z / 2 - 0.1), nil, nil, "Dedao")
	end
	-- costura da roupa nas laterais do corpo
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Corpo", V3(0.05, TORSO.Y * 0.8, 0.12), escurecer(r.camisa, 0.22), V3(lado * (TORSO.X / 2 + 0.01), 0, 0), nil, M.Fabric, "Costura")
	end
	-- cinto com fivela
	if not SEM_CINTO[r.estilo or "camisa"] then
		local corCinto = r.cinto or rgb(70, 45, 30)
		ctx.add("Corpo", V3(TORSO.X + 0.1, 0.26, TORSO.Z + 0.1), corCinto, V3(0, -TORSO.Y / 2 + 0.36, 0), nil, M.Fabric, "Cinto")
		ctx.add("Corpo", V3(0.42, 0.34, 0.1), OURO, V3(0, -TORSO.Y / 2 + 0.36, -TORSO.Z / 2 - 0.08), nil, M.Metal, "Fivela")
		ctx.add("Corpo", V3(0.2, 0.14, 0.11), escurecer(OURO, 0.4), V3(0, -TORSO.Y / 2 + 0.36, -TORSO.Z / 2 - 0.09), nil, nil, "Fivela")
	end
	-- cadarço nos sapatos
	for _, np in ipairs({ "PernaE", "PernaD" }) do
		for k = 0, 1 do
			ctx.add(np, V3(0.5, 0.06, 0.08), BRANCO, V3(0, -PERNA.Y / 2 + 0.47 - k * 0.0, -PERNA.Z / 2 - 0.2 - k * 0.18), nil, nil, "Cadarco")
		end
	end
	-- bolso no peito (com aba) e barra da calça
	if not SEM_CINTO[r.estilo or "camisa"] and r.estilo ~= "traje" then
		ctx.add("Corpo", V3(0.55, 0.5, 0.08), escurecer(r.camisa, 0.12), V3(0.5, 0.3, -TORSO.Z / 2 - 0.05), nil, M.Fabric, "Bolso")
		ctx.add("Corpo", V3(0.6, 0.14, 0.1), escurecer(r.camisa, 0.25), V3(0.5, 0.52, -TORSO.Z / 2 - 0.06), nil, M.Fabric, "BolsoAba")
	end
	for _, np in ipairs({ "PernaE", "PernaD" }) do
		ctx.add(np, V3(PERNA.X + 0.05, 0.16, PERNA.Z + 0.05), clarear(r.calca, 0.18), V3(0, -PERNA.Y / 2 + 0.55, 0), nil, M.Fabric, "BarraCalca")
	end
	-- treinador: cinto com 3 cápsulas de monstro; quem trabalha: crachá no peito
	if s.funcao == "treinador" then
		for k, x in ipairs({ -0.75, 0.45, 0.85 }) do
			local corC = ({ rgb(230, 50, 60), rgb(60, 140, 240), rgb(255, 200, 40) })[k]
			ctx.add("Corpo", V3(0.34, 0.17, 0.3), corC, V3(x, -TORSO.Y / 2 + 0.45, -TORSO.Z / 2 - 0.17), nil, nil, "Capsula")
			ctx.add("Corpo", V3(0.34, 0.17, 0.3), BRANCO, V3(x, -TORSO.Y / 2 + 0.28, -TORSO.Z / 2 - 0.17), nil, nil, "Capsula")
			ctx.add("Corpo", V3(0.12, 0.12, 0.05), ESCURO, V3(x, -TORSO.Y / 2 + 0.365, -TORSO.Z / 2 - 0.33), nil, nil, "CapsulaBotao")
		end
	elseif s.funcao and s.funcao ~= "npc" and s.funcao ~= "mestre" then
		ctx.add("Corpo", V3(0.55, 0.38, 0.06), BRANCO, V3(-0.5, 0.35, -TORSO.Z / 2 - 0.1), nil, nil, "Cracha")
		ctx.add("Corpo", V3(0.55, 0.1, 0.07), s.corCracha or rgb(80, 160, 255), V3(-0.5, 0.49, -TORSO.Z / 2 - 0.1), nil, nil, "CrachaFaixa")
		ctx.add("Corpo", V3(0.35, 0.06, 0.07), rgb(120, 120, 130), V3(-0.5, 0.3, -TORSO.Z / 2 - 0.11), nil, nil, "CrachaNome")
	end
	-- sombra do queixo no pescoço
	ctx.add("Corpo", V3(1.1, 0.12, 0.8), escurecer(ctx.pele, 0.25), V3(0, TORSO.Y / 2 + 0.03, -0.05), nil, nil, "SombraQueixo")
end

function Builder.buildSpec(spec, cframe, opts)
	opts = opts or {}
	local s = (spec.escala or 1) * (opts.escala or 1)
	local r = spec.roupa or {}
	r.camisa = r.camisa or rgb(220, 60, 60)
	r.calca = r.calca or rgb(40, 50, 90)
	r.sapato = r.sapato or rgb(50, 40, 35)

	local model = Instance.new("Model")
	model.Name = spec.nome or spec.id or "NPC"
	local raiz = novaParte(model, "Raiz", TORSO * s, BRANCO)
	raiz.Transparency = 1
	raiz.Anchored = opts.ancorado ~= false
	raiz.Massless = false
	raiz.CFrame = cframe * CFrame.new(0, (PERNA.Y + TORSO.Y / 2) * s, 0)
	model.PrimaryPart = raiz

	local ctx = { spec = spec, s = s, partes = {}, pele = spec.pele or rgb(255, 205, 160) }
	local function C(x, y, z) return CFrame.new(x * s, y * s, z * s) end
	function ctx.parte(nome, tam, cor, mat)
		local p = novaParte(model, nome, tam * s, cor, mat)
		ctx.partes[nome] = p
		return p
	end
	function ctx.dim(nome) local p = ctx.partes[nome]; return p and (p.Size / s) or nil end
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

	-- corpo
	local corpo = ctx.parte("Corpo", TORSO, r.camisa, M.Fabric)
	juntar("Corpo", raiz, corpo, CFrame.identity)
	local cab = ctx.parte("Cabeca", CABECA, ctx.pele)
	juntar("Cabeca", corpo, cab, C(0, TORSO.Y / 2, 0), C(0, -CABECA.Y / 2, 0))
	for _, lado in ipairs({ -1, 1 }) do
		local nome = lado < 0 and "BracoE" or "BracoD"
		local b = ctx.parte(nome, BRACO, ctx.pele)
		juntar(nome, corpo, b, C(lado * (TORSO.X / 2 + BRACO.X / 2), TORSO.Y / 2 - 0.2, 0), C(0, BRACO.Y / 2 - 0.2, 0))
		local np = lado < 0 and "PernaE" or "PernaD"
		local p = ctx.parte(np, PERNA, r.calca, M.Fabric)
		juntar(np, corpo, p, C(lado * PERNA.X / 2, -TORSO.Y / 2, 0), C(0, PERNA.Y / 2, 0))
		-- sapato
		ctx.add(np, V3(PERNA.X + 0.1, 0.45, PERNA.Z + 0.35), r.sapato, V3(0, -PERNA.Y / 2 + 0.22, -0.15), nil, nil, "Sapato")
		ctx.add(np, V3(PERNA.X + 0.12, 0.12, PERNA.Z + 0.37), clarear(r.sapato, 0.5), V3(0, -PERNA.Y / 2 + 0.06, -0.15), nil, nil, "Sola")
		-- mão
		ctx.add(nome, V3(BRACO.X + 0.06, 0.5, BRACO.Z + 0.06), escurecer(ctx.pele, 0.04), V3(0, -BRACO.Y / 2 + 0.25, 0), nil, nil, "Mao")
	end
	-- bainha da camisa e pescoço
	ctx.add("Corpo", V3(TORSO.X + 0.06, 0.22, TORSO.Z + 0.06), escurecer(r.camisa, 0.18), V3(0, -TORSO.Y / 2 + 0.11, 0), nil, M.Fabric, "Bainha")
	ctx.add("Corpo", V3(0.9, 0.2, 0.7), escurecer(ctx.pele, 0.08), V3(0, TORSO.Y / 2 + 0.05, 0), nil, nil, "Pescoco")

	rosto(ctx)
	local estiloRoupa = ROUPAS[r.estilo or "camisa"] or ROUPAS.camisa
	estiloRoupa(ctx, r)
	if opts.acabamento ~= false then
		local okA, errA = pcall(acabamento, ctx, r)
		if not okA then warn("[NPCBuilder] acabamento: " .. tostring(errA)) end
	end
	if spec.cabelo and CABELOS[spec.cabelo.estilo] then CABELOS[spec.cabelo.estilo](ctx, spec.cabelo.cor) end
	if spec.barba and BARBAS[spec.barba.estilo] then BARBAS[spec.barba.estilo](ctx, spec.barba.cor or (spec.cabelo and spec.cabelo.cor) or ESCURO) end
	if spec.chapeu and CHAPEUS[spec.chapeu.tipo] then CHAPEUS[spec.chapeu.tipo](ctx, spec.chapeu.cor, spec.chapeu.cor2) end
	for _, e in ipairs(spec.extras or {}) do
		local nome, cor = e, nil
		if type(e) == "table" then nome, cor = e[1], e[2] end
		local f = EXTRAS[nome]
		if f then f(ctx, cor) else warn("[NPCBuilder] Extra desconhecido: " .. tostring(nome)) end
	end
	if spec.item then
		local f = ITENS[spec.item]
		if f then
			-- braço do item levemente pra frente, segurando
			local m = corpo:FindFirstChild("BracoD")
			if m then
				m.C1 = m.C1 * CFrame.Angles(math.rad(-25), 0, 0)
				local b = ctx.partes.BracoD
				local antigo = b.CFrame
				b.CFrame = corpo.CFrame * m.C0 * m.C1:Inverse()
				local delta = b.CFrame * antigo:Inverse()
				for _, d in ipairs(model:GetChildren()) do
					local w = d:FindFirstChild("WeldConstraint")
					if w and w.Part0 == b then d.CFrame = delta * d.CFrame end
				end
			end
			f(ctx)
		else
			warn("[NPCBuilder] Item desconhecido: " .. tostring(spec.item))
		end
	end

	model:SetAttribute("NPC", spec.id or spec.nome)
	if spec.funcao then model:SetAttribute("Funcao", spec.funcao) end
	local pai = opts.pai
	if pai == nil then pai = workspace end
	if pai then model.Parent = pai end
	return model, ctx.partes
end

return Builder
