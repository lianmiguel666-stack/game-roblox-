--[[
	MonstrosFeras  (ReplicatedStorage.Shared.Monstros.MonstrosFeras)

	Leva de monstros FORTES e com cara de bravo, inspirados em bichos de verdade:
	criaturas do mar (tubarão, arraia, orca, lula, tartaruga, enguia, dragão-marinho),
	aves mitológicas (fênix, grifo, corvo, águia-trovão) e felinos/canídeos de fogo
	(lobo, onça, raposa, tigre). Tudo original e em blocos.

	- Os que têm spawnavel = false só nascem dos OVOS DO MAR (prêmio dos chefes do mar).
	- Enfeites novos (registrados no MonsterBuilder): feroz, mandibula_tubarao, barbatana_dorsal,
	  serrote, tentaculos_grandes, asas_penas, asas_fogo, cauda_fogo, juba_fogo, crista_penas,
	  cauda_penas, casco_espinhos, garras_grandes, focinho_lobo, orelhas_lobo, nadadeiras,
	  listra_eletrica, chifres_coral, bico_rapina.
	- GOLPES: golpes novos que o Habilidades junta sozinho.
	Mesmo formato da LISTA do MonsterData (o MonsterData puxa este arquivo no fim).
]]

local rgb = Color3.fromRGB
local V3 = Vector3.new
local ang = CFrame.Angles

local Feras = {}

local function st(vida, ataque, defesa, velocidade)
	return { vida = vida, ataque = ataque, defesa = defesa, velocidade = velocidade }
end

local function clarear(c, f) return c:Lerp(Color3.new(1, 1, 1), f or 0.25) end
local function escurecer(c, f) return c:Lerp(Color3.new(0, 0, 0), f or 0.25) end

local OSSO = rgb(245, 238, 215)
local ESCURO = rgb(25, 20, 30)
local NEON = Enum.Material.Neon
local function BrancoOu(c) return c:Lerp(Color3.new(1, 1, 1), 0.4) end

---------------------------------------------------------------------
-- GOLPES NOVOS  Id = {"Nome", "Elemento", nível, "animação", "efeito"?}
---------------------------------------------------------------------
Feras.GOLPES = {
	MordidaSerrote = { "Mordida Serrote", "Agua", 2, "investida", "debuffDefesa" },
	Redemoinho = { "Redemoinho", "Agua", 3, "giro", "atordoar" },
	TsunamiAbissal = { "Tsunami Abissal", "Agua", 4, "pulo_esmagador", "lentidao" },
	TintaNegra = { "Tinta Negra", "Sombra", 2, "sopro", "debuffAtaque" },
	ChoqueEnguia = { "Choque de Enguia", "Eletrico", 2, "rajada", "atordoar" },
	PenaFlamejante = { "Pena Flamejante", "Fogo", 2, "rajada", "queimar" },
	RenascerDasCinzas = { "Renascer das Cinzas", "Fogo", 4, "cura", "curar" },
	GarraDoGrifo = { "Garra do Grifo", "Eletrico", 3, "investida", "debuffDefesa" },
	VooRasante = { "Voo Rasante", "Normal", 2, "investida" },
	GritoAgourento = { "Grito Agourento", "Sombra", 3, "grito", "debuffAtaque" },
	UivoInfernal = { "Uivo Infernal", "Fogo", 3, "grito", "buffAtaque" },
	BoteDeMagma = { "Bote de Magma", "Fogo", 4, "investida", "queimar" },
	CascoBlindado = { "Casco Blindado", "Agua", 2, "cura", "escudo" },
}

---------------------------------------------------------------------
-- ENFEITES NOVOS
---------------------------------------------------------------------
local E = {}
local function topo(ctx) local d = ctx.dim("Cabeca"); return d, d.Y / 2 end

-- deixa o rosto bravo: olho amarelado, íris brilhante, pupila de fenda, sem bochecha rosa
function E.feroz(ctx)
	for _, p in ipairs(ctx.model:GetChildren()) do
		local n = p.Name
		if n == "OlhoE" or n == "OlhoD" then
			p.Color = rgb(255, 236, 150)
		elseif n == "PupilaCorE" or n == "PupilaCorD" then
			p.Material = NEON
		elseif n == "PupilaE" or n == "PupilaD" then
			p.Size = V3(p.Size.X * 0.38, p.Size.Y * 1.2, p.Size.Z)
		elseif n == "Bochecha" or n == "Cilio" or n == "Lingua" or n == "Baba" then
			p:Destroy()
		end
	end
	local r = ctx.rosto
	if not r then return end
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add(r.parte, V3(r.olho * 1.4, r.olho * 0.3, 0.2), escurecer(ctx.cores.corpo, 0.5), V3(lado * r.ex, r.ey + r.olho * 0.72, r.z - 0.12), ang(0, 0, lado * 0.4), nil, "Sobrancelha")
	end
	-- boca larga com presas
	local my = -r.fh * 0.24
	ctx.add(r.parte, V3(r.fw * 0.5, r.fh * 0.13, 0.1), rgb(70, 10, 20), V3(0, my, r.z - 0.06), nil, nil, "Boca")
	for i = -2, 2 do
		local t = (math.abs(i) == 2) and 0.32 or 0.2
		ctx.add(r.parte, V3(0.16, t, 0.08), OSSO, V3(i * r.fw * 0.1, my + r.fh * 0.065 - t / 2, r.z - 0.12), nil, nil, "Dente")
	end
end

-- mandíbula de tubarão aberta com 2 fileiras de dentes (na frente da cabeça)
function E.mandibula_tubarao(ctx)
	local d = ctx.dim("Cabeca")
	local z = -d.Z / 2
	ctx.add("Cabeca", V3(d.X * 0.9, d.Y * 0.32, 0.12), rgb(80, 10, 25), V3(0, -d.Y * 0.22, z - 0.05), nil, nil, "Boca")
	ctx.add("Cabeca", V3(d.X * 0.95, d.Y * 0.22, d.Z * 0.7), escurecer(ctx.cores.corpo, 0.08), V3(0, -d.Y * 0.48, -d.Z * 0.12), ang(-0.25, 0, 0), nil, "Mandibula")
	ctx.add("Cabeca", V3(d.X * 0.85, d.Y * 0.14, d.Z * 0.6), ctx.cores.detalhe, V3(0, -d.Y * 0.56, -d.Z * 0.12), ang(-0.25, 0, 0), nil, "Queixo")
	local n = 7
	for i = 0, n - 1 do
		local x = -d.X * 0.4 + d.X * 0.8 * i / (n - 1)
		ctx.add("Cabeca", V3(0.22, 0.4, 0.14), OSSO, V3(x, -d.Y * 0.1, z - 0.12), nil, nil, "Dente")
		ctx.add("Cabeca", V3(0.13, 0.22, 0.12), BrancoOu(OSSO), V3(x, -d.Y * 0.1 - 0.28, z - 0.12), nil, nil, "Dente")
		if i < n - 1 then
			ctx.add("Cabeca", V3(0.2, 0.3, 0.14), OSSO, V3(x + d.X * 0.4 / (n - 1), -d.Y * 0.34, z - 0.1), nil, nil, "Dente")
		end
	end
end

-- barbatana dorsal alta e curva (tubarão/orca)
function E.barbatana_dorsal(ctx)
	local d = ctx.dim("Corpo")
	local cor = ctx.cores.corpo
	ctx.add("Corpo", V3(0.45, 1.8, 1.8), cor, V3(0, d.Y / 2 + 0.6, 0), ang(-0.45, 0, 0), nil, "Dorsal")
	ctx.add("Corpo", V3(0.4, 1.2, 1.0), cor, V3(0, d.Y / 2 + 1.5, 0.55), ang(-0.85, 0, 0), nil, "Dorsal")
	ctx.add("Corpo", V3(0.35, 0.6, 0.5), escurecer(cor, 0.2), V3(0, d.Y / 2 + 2.0, 0.95), ang(-1.1, 0, 0), nil, "Dorsal")
end

-- focinho em serra (tubarão-serra)
function E.serrote(ctx)
	local d = ctx.dim("Cabeca")
	local z = -d.Z / 2
	ctx.add("Cabeca", V3(0.7, 0.3, 2.6), ctx.cores.detalhe, V3(0, d.Y * 0.05, z - 1.3), nil, nil, "Serra")
	for i = 0, 4 do
		for _, lado in ipairs({ -1, 1 }) do
			ctx.add("Cabeca", V3(0.25, 0.2, 0.18), OSSO, V3(lado * 0.45, d.Y * 0.05, z - 0.3 - i * 0.55), ang(0, lado * 0.5, 0), nil, "Dente")
		end
	end
end

-- tentáculos compridos e grossos embaixo do corpo (lula colossal)
function E.tentaculos_grandes(ctx)
	local d = ctx.dim("Corpo")
	for i = 0, 7 do
		local a = i * math.pi / 4 + math.pi / 8
		local x, z = math.cos(a) * d.X * 0.36, math.sin(a) * d.Z * 0.36
		local inc = 0.35
		for g = 0, 2 do
			local t = 0.62 - g * 0.15
			local y = -d.Y / 2 - 0.4 - g * 0.85
			local k = 1 + g * 0.45
			ctx.add("Corpo", V3(t, 1.0, t), (g % 2 == 0) and ctx.cores.corpo or escurecer(ctx.cores.corpo, 0.1), V3(x * k, y, z * k), ang(math.sin(a) * inc, 0, -math.cos(a) * inc), nil, "Tentaculo")
			ctx.add("Corpo", V3(t * 0.6, 0.15, t * 0.6), ctx.cores.detalhe, V3(x * k * 0.95, y, z * k * 0.95), nil, nil, "Ventosa")
		end
	end
end

-- asas grandes de penas nas costas (para quem não é voador)
function E.asas_penas(ctx)
	local d = ctx.dim("Corpo")
	local quad = ctx.spec.forma == "quadrupede"
	local base = quad and V3(0, d.Y / 2, -d.Z * 0.15) or V3(0, d.Y * 0.25, d.Z / 2)
	local cor = ctx.cores.detalhe
	for _, lado in ipairs({ -1, 1 }) do
		local rot = ang(0, lado * 0.3, lado * 0.55)
		local c0 = CFrame.new(base + V3(lado * (d.X * 0.3 + 1.2), 1.2, 0.3)) * rot
		ctx.add("Corpo", V3(2.8, 1.0, 0.35), clarear(cor, 0.1), c0.Position, rot, nil, "AsaPena")
		for i = 0, 4 do
			local p = c0 * CFrame.new(lado * (-1.1 + i * 0.6), -0.6 - i * 0.12, 0.05)
			ctx.add("Corpo", V3(0.55, 1.2 + i * 0.25, 0.3), (i % 2 == 0) and cor or escurecer(cor, 0.15), p.Position, rot * ang(0, 0, lado * (-0.3 + i * 0.08)), nil, "Pena")
		end
	end
end

-- asas de fogo (neon) nas costas
function E.asas_fogo(ctx)
	local d = ctx.dim("Corpo")
	local cores = { rgb(255, 230, 90), rgb(255, 150, 40), rgb(240, 70, 30) }
	local quad = ctx.spec.forma == "quadrupede"
	local base = quad and V3(0, d.Y / 2, 0) or V3(0, d.Y * 0.25, d.Z / 2)
	for _, lado in ipairs({ -1, 1 }) do
		for i = 1, 3 do
			local rot = ang(0, lado * 0.25, lado * (0.35 + i * 0.25))
			ctx.add("Corpo", V3(2.6 - i * 0.4, 0.7, 0.25), cores[i], base + V3(lado * (d.X * 0.3 + 1.0 + i * 0.2), 0.6 + i * 0.35, 0.3), rot, NEON, "AsaFogo")
		end
	end
end

-- rabo de fogo
function E.cauda_fogo(ctx)
	local d = ctx.dim("Corpo")
	local cores = { rgb(255, 120, 30), rgb(255, 200, 60), rgb(255, 240, 150) }
	for i = 1, 3 do
		ctx.add("Corpo", V3(0.9 - i * 0.2, 0.9 - i * 0.2, 1.0), cores[i], V3(0, d.Y * 0.1 + i * 0.35, d.Z / 2 + 0.3 + i * 0.6), ang(0.6, 0, 0), NEON, "CaudaFogo")
	end
	local f = Instance.new("Fire")
	f.Size = 2 * ctx.s
	f.Heat = 5
	f.Color = rgb(255, 120, 30)
	f.SecondaryColor = rgb(255, 220, 90)
	f.Parent = ctx.partes.Corpo
end

-- juba de chamas em volta da cabeça
function E.juba_fogo(ctx)
	local c = ctx.dim("Cabeca")
	local cores = { rgb(255, 90, 20), rgb(255, 170, 40), rgb(255, 230, 100) }
	for i = 0, 9 do
		local a = i * math.pi * 2 / 10
		ctx.add("Cabeca", V3(0.75, 1.1, 0.6), cores[(i % 3) + 1], V3(math.cos(a) * c.X * 0.62, math.sin(a) * c.Y * 0.62 + 0.1, c.Z * 0.2), ang(0, 0, a - math.pi / 2), NEON, "JubaFogo")
	end
end

-- crista de penas na cabeça (aves)
function E.crista_penas(ctx)
	local d, t = topo(ctx)
	for i = 0, 3 do
		ctx.add("Cabeca", V3(0.28, 1.2 - i * 0.12, 0.45), (i % 2 == 0) and ctx.cores.extra or ctx.cores.detalhe, V3(0, t + 0.4, -d.Z * 0.1 + i * 0.4), ang(-0.5 - i * 0.15, 0, 0), nil, "Crista")
	end
end

-- leque de penas no rabo
function E.cauda_penas(ctx)
	local d = ctx.dim("Corpo")
	for i = -2, 2 do
		ctx.add("Corpo", V3(0.45, 0.2, 2.0), (i % 2 == 0) and ctx.cores.detalhe or ctx.cores.extra, V3(i * 0.35, -d.Y * 0.1, d.Z / 2 + 0.9), ang(-0.4, i * 0.25, 0), nil, "PenaCauda")
	end
end

-- casco com espinhos (tartaruga brava)
function E.casco_espinhos(ctx)
	local d = ctx.dim("Corpo")
	local cor = ctx.cores.detalhe
	ctx.add("Corpo", V3(d.X * 1.12, 0.8, d.Z * 1.05), cor, V3(0, d.Y / 2 + 0.3, 0), nil, nil, "Casco")
	ctx.add("Corpo", V3(d.X * 0.8, 0.6, d.Z * 0.75), clarear(cor, 0.1), V3(0, d.Y / 2 + 0.9, 0), nil, nil, "Casco")
	for i = -1, 1 do
		for j = -1, 1, 2 do
			ctx.add("Corpo", V3(0.45, 0.9, 0.45), OSSO, V3(j * d.X * 0.3, d.Y / 2 + 1.2, i * d.Z * 0.28), ang(0, math.rad(45), 0), nil, "Espinho")
		end
	end
end

-- garras grandes nas mãos
function E.garras_grandes(ctx)
	for _, n in ipairs({ "BracoE", "BracoD", "PernaE", "PernaD" }) do
		local d = ctx.dim(n)
		if d then
			for i = -1, 1 do
				ctx.add(n, V3(0.25, 0.6, 0.25), OSSO, V3(i * d.X * 0.32, -d.Y / 2 - 0.15, -d.Z / 2 - 0.15), ang(-0.6, 0, 0), nil, "Garra")
			end
		end
	end
end

-- focinho comprido de lobo/raposa com presas
function E.focinho_lobo(ctx)
	local d = ctx.dim("Cabeca")
	local z = -d.Z / 2
	ctx.add("Cabeca", V3(d.X * 0.5, d.Y * 0.38, 1.3), ctx.cores.corpo, V3(0, -d.Y * 0.22, z - 0.6), nil, nil, "Focinho")
	ctx.add("Cabeca", V3(d.X * 0.42, d.Y * 0.16, 1.1), ctx.cores.detalhe, V3(0, -d.Y * 0.43, z - 0.5), nil, nil, "Focinho")
	ctx.add("Cabeca", V3(0.5, 0.35, 0.3), ESCURO, V3(0, -d.Y * 0.08, z - 1.25), nil, nil, "Nariz")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.18, 0.45, 0.18), OSSO, V3(lado * d.X * 0.18, -d.Y * 0.42, z - 1.05), nil, nil, "Presa")
	end
end

function E.orelhas_lobo(ctx)
	local d, t = topo(ctx)
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.8, 1.3, 0.4), ctx.cores.corpo, V3(lado * d.X * 0.32, t + 0.5, 0.1), ang(0, 0, lado * -0.25), nil, "Orelha")
		ctx.add("Cabeca", V3(0.4, 0.8, 0.42), ctx.cores.detalhe, V3(lado * d.X * 0.32, t + 0.4, 0.05), ang(0, 0, lado * -0.25), nil, "Orelha")
	end
end

-- nadadeiras laterais e crista aquática
function E.nadadeiras(ctx)
	local d = ctx.dim("Cabeca")
	for _, lado in ipairs({ -1, 1 }) do
		for i = 0, 2 do
			ctx.add("Cabeca", V3(0.18, 1.0 - i * 0.2, 0.7), (i % 2 == 0) and ctx.cores.detalhe or ctx.cores.extra, V3(lado * (d.X / 2 + 0.25 + i * 0.2), 0.2 - i * 0.3, 0.2 + i * 0.25), ang(0, lado * 0.4, lado * -0.5), nil, "Nadadeira")
		end
	end
end

-- listra elétrica neon no corpo (enguia)
function E.listra_eletrica(ctx)
	local d = ctx.dim("Corpo")
	for _, lado in ipairs({ -1, 1 }) do
		for i = 0, 3 do
			ctx.add("Corpo", V3(0.08, 0.25, d.Z * 0.22), rgb(255, 240, 90), V3(lado * (d.X / 2 + 0.03), ((i % 2 == 0) and 0.25 or -0.15), -d.Z * 0.35 + i * d.Z * 0.24), ang((i % 2 == 0) and 0.4 or -0.4, 0, 0), NEON, "Raio")
		end
	end
end

-- chifres de coral (dragão-marinho)
function E.chifres_coral(ctx)
	local d, t = topo(ctx)
	local cores = { rgb(255, 110, 140), rgb(255, 170, 80) }
	for _, lado in ipairs({ -1, 1 }) do
		local cor = cores[lado < 0 and 1 or 2]
		ctx.add("Cabeca", V3(0.35, 1.4, 0.35), cor, V3(lado * d.X * 0.3, t + 0.6, 0.1), ang(0, 0, lado * -0.3), nil, "Coral")
		ctx.add("Cabeca", V3(0.28, 0.8, 0.28), cor, V3(lado * (d.X * 0.3 + 0.45), t + 1.1, 0.1), ang(0, 0, lado * -1.0), nil, "Coral")
		ctx.add("Cabeca", V3(0.28, 0.7, 0.28), cor, V3(lado * (d.X * 0.3 - 0.15), t + 1.45, 0.1), ang(0, 0, lado * 0.4), nil, "Coral")
	end
end

-- bico curvo de ave de rapina
function E.bico_rapina(ctx)
	local d = ctx.dim("Cabeca")
	local z = -d.Z / 2
	local cor = ctx.cores.extra
	ctx.add("Cabeca", V3(0.9, 0.6, 0.8), cor, V3(0, -d.Y * 0.12, z - 0.35), nil, nil, "Bico")
	ctx.add("Cabeca", V3(0.6, 0.5, 0.5), cor, V3(0, -d.Y * 0.25, z - 0.8), ang(0.6, 0, 0), nil, "Bico")
	ctx.add("Cabeca", V3(0.35, 0.35, 0.3), escurecer(cor, 0.25), V3(0, -d.Y * 0.36, z - 0.95), ang(1.0, 0, 0), nil, "Bico")
end

Feras.ENFEITES = E
function Feras.registrarEnfeites(Builder)
	for nome, f in pairs(E) do
		if not Builder.ENFEITES[nome] then Builder.ENFEITES[nome] = f end
	end
end

---------------------------------------------------------------------
-- MONSTROS
---------------------------------------------------------------------
Feras.LISTA = {
	-- ================= MAR =================
	{
		id = "TubaraoSerrote", nomes = { "Tubarão Serrote", "Tubarão Motosserra", "Megatubarão Abissal" },
		area = "Praia", raridade = "Epico", elemento = "Agua", forma = "peixe", locomocao = "nada",
		base = st(90, 22, 12, 15), habilidades = { "Mordida", "MordidaSerrote", "Redemoinho", "MordidaAbissal" },
		cores = { corpo = rgb(95, 120, 150), detalhe = rgb(225, 230, 235), extra = rgb(200, 40, 50) }, corpo = V3(2.8, 2.6, 4.6),
		rosto = "bravo", acessorios = { "feroz", "mandibula_tubarao", "barbatana_dorsal" }, estagio2 = { "serrote" }, estagio3 = {},
		descricao = "Corta ondas como se fossem papel. Os peixinhos fogem só de ouvir o barulho.",
	},
	{
		id = "ArraiaSombria", nomes = { "Arraia Sombria", "Arraia Espectral", "Arraia do Fim do Mar" },
		area = "Abismo", raridade = "Raro", elemento = "Sombra", forma = "peixe", locomocao = "nada",
		base = st(80, 19, 13, 14), habilidades = { "Picada", "TintaNegra", "Assombrar", "EscuridaoTotal" },
		cores = { corpo = rgb(45, 35, 75), detalhe = rgb(140, 110, 220), extra = rgb(120, 255, 230) }, corpo = V3(4.2, 1.4, 3.6),
		rosto = "serio", acessorios = { "feroz", "bolinhas_neon" }, estagio2 = { "cauda_ferrao" }, estagio3 = {},
		descricao = "Desliza no escuro sem fazer barulho. Só dá para ver os olhos brilhando.",
	},
	{
		id = "TartarugaCouraca", nomes = { "Tartaruga Espinhosa", "Tartaruga Couraça", "Tartaruga Fortaleza" },
		area = "Pirata", raridade = "Raro", elemento = "Agua", forma = "quadrupede", locomocao = "nada",
		base = st(110, 15, 22, 7), habilidades = { "Onda", "CascoBlindado", "CascaDura", "TsunamiAbissal" },
		cores = { corpo = rgb(110, 160, 95), detalhe = rgb(95, 70, 45), extra = rgb(245, 235, 210) }, corpo = V3(3, 1.8, 3.8),
		rosto = "bravo", acessorios = { "feroz", "casco_espinhos" }, estagio2 = { "garras_grandes" }, estagio3 = {},
		descricao = "O casco é tão duro que os canhões do porto quicam nele.",
	},
	{
		id = "CaranguejoAranha", nomes = { "Caranguejo-Aranha", "Caranguejo Couraçado", "Caranguejo Titã" },
		area = "Praia", raridade = "Incomum", elemento = "Agua", forma = "quadrupede", locomocao = "anda",
		base = st(70, 17, 16, 10), habilidades = { "Pincada", "Jato", "CascaDura", "Redemoinho" },
		cores = { corpo = rgb(220, 90, 50), detalhe = rgb(255, 210, 170), extra = rgb(255, 245, 230) }, corpo = V3(3.6, 1.6, 2.8),
		rosto = "bravo", acessorios = { "feroz", "pincas" }, estagio2 = { "garras_grandes" }, estagio3 = {},
		descricao = "Anda de lado bem rápido e belisca qualquer pé que aparecer.",
	},
	{
		id = "OrcaTrovao", nomes = { "Orca Trovão", "Orca Tempestade", "Orca Rainha da Tormenta" },
		area = "Praia", raridade = "Lendario", elemento = "Agua", forma = "peixe", locomocao = "nada", spawnavel = false,
		base = st(120, 25, 17, 15), habilidades = { "Onda", "ChoqueEnguia", "Redemoinho", "TsunamiAbissal" },
		cores = { corpo = rgb(25, 25, 35), detalhe = rgb(245, 245, 250), extra = rgb(120, 200, 255) }, corpo = V3(3, 2.8, 5),
		rosto = "bravo", acessorios = { "feroz", "barbatana_dorsal", "mandibula_tubarao" }, estagio2 = {}, estagio3 = {},
		descricao = "Só nasce do Ovo do Mar. Quando pula, cai um raio junto.",
	},
	{
		id = "LulaColossal", nomes = { "Lulinha Abissal", "Lula Colossal", "Kraken Jovem" },
		area = "Abismo", raridade = "Mitico", elemento = "Agua", forma = "blob", locomocao = "nada", spawnavel = false,
		base = st(130, 26, 18, 13), habilidades = { "Tentaculada", "TintaNegra", "AbracoMortal", "TsunamiAbissal" },
		cores = { corpo = rgb(170, 50, 70), detalhe = rgb(255, 190, 170), extra = rgb(90, 255, 230) }, corpo = V3(3, 3.4, 3),
		rosto = "bravo", acessorios = { "feroz", "tentaculos_grandes" }, estagio2 = {}, estagio3 = {},
		descricao = "Filhote do Polvo Tsunami. Só nasce do Ovo do Mar.",
	},
	{
		id = "EnguiaVolt", nomes = { "Enguia Volt", "Moreia Elétrica", "Serpente Voltaica" },
		area = "Abismo", raridade = "Epico", elemento = "Eletrico", forma = "peixe", locomocao = "nada", spawnavel = false,
		base = st(95, 24, 12, 17), habilidades = { "Choquinho", "ChoqueEnguia", "SinalForte", "RaveEletrica" },
		cores = { corpo = rgb(60, 90, 70), detalhe = rgb(220, 230, 120), extra = rgb(255, 240, 90) }, corpo = V3(1.8, 2, 5.4),
		rosto = "bravo", acessorios = { "feroz", "listra_eletrica" }, estagio2 = { "mandibula_tubarao" }, estagio3 = {},
		descricao = "Dá um choque de 1000 volts. Só nasce do Ovo do Mar.",
	},
	{
		id = "DragaoMarinho", nomes = { "Cavalo-Marinho Bravo", "Dragão-Marinho", "Dragão das Marés" },
		area = "Pirata", raridade = "Lendario", elemento = "Agua", forma = "bipede", locomocao = "nada", spawnavel = false,
		base = st(115, 24, 16, 14), habilidades = { "Jato", "Redemoinho", "Enchente", "TsunamiAbissal" },
		cores = { corpo = rgb(40, 150, 170), detalhe = rgb(255, 210, 120), extra = rgb(255, 120, 140) },
		rosto = "bravo", acessorios = { "feroz", "nadadeiras", "chifres_coral", "cauda" }, estagio2 = {}, estagio3 = {},
		descricao = "Comanda as correntes do mar. Só nasce do Ovo do Mar.",
	},
	-- ================= AR =================
	{
		id = "FenixBrasa", nomes = { "Fênix de Brasa", "Fênix Flamejante", "Fênix Imortal" },
		area = "Vulcao", raridade = "Mitico", elemento = "Fogo", forma = "voador", locomocao = "voa",
		base = st(115, 27, 14, 18), habilidades = { "Brasa", "PenaFlamejante", "Explosao", "RenascerDasCinzas" },
		cores = { corpo = rgb(240, 90, 30), detalhe = rgb(255, 190, 50), extra = rgb(255, 230, 120) },
		rosto = "serio", acessorios = { "feroz", "bico_rapina", "crista_penas", "cauda_fogo" }, estagio2 = { "asas_fogo" }, estagio3 = {},
		descricao = "Quando cai, vira cinza e renasce mais forte. Ninguém sabe quantas vezes já renasceu.",
	},
	{
		id = "GrifoTempestade", nomes = { "Grifinho", "Grifo Real", "Grifo da Tempestade" },
		area = "Ceu", raridade = "Lendario", elemento = "Eletrico", forma = "quadrupede", locomocao = "voa",
		base = st(110, 26, 16, 17), habilidades = { "Bicada", "GarraDoGrifo", "Trovaozinho", "BandaLarga" },
		cores = { corpo = rgb(200, 150, 80), detalhe = rgb(245, 240, 230), extra = rgb(255, 205, 60) },
		rosto = "bravo", acessorios = { "feroz", "bico_rapina", "asas_penas", "crista_penas", "cauda" }, estagio2 = { "garras_grandes" }, estagio3 = {},
		descricao = "Metade águia, metade leão. Guarda o tesouro das nuvens.",
	},
	{
		id = "CorvoAgourento", nomes = { "Corvo Agourento", "Corvo das Sombras", "Corvo Rei da Noite" },
		area = "Floresta", raridade = "Raro", elemento = "Sombra", forma = "voador", locomocao = "voa",
		base = st(78, 21, 11, 17), habilidades = { "Bicada", "VooRasante", "GritoAgourento", "EscuridaoTotal" },
		cores = { corpo = rgb(35, 35, 50), detalhe = rgb(70, 60, 110), extra = rgb(90, 90, 100) },
		rosto = "serio", acessorios = { "feroz", "bico_rapina", "crista_penas" }, estagio2 = { "cauda_penas" }, estagio3 = {},
		descricao = "Aparece antes das tempestades. Rouba tudo o que brilha.",
	},
	{
		id = "AguiaTrovao", nomes = { "Águia Faísca", "Águia Trovão", "Águia Senhora dos Raios" },
		area = "Ceu", raridade = "Epico", elemento = "Eletrico", forma = "voador", locomocao = "voa",
		base = st(92, 24, 12, 19), habilidades = { "Bicada", "VooRasante", "GarraDoGrifo", "RaveEletrica" },
		cores = { corpo = rgb(110, 80, 50), detalhe = rgb(250, 250, 245), extra = rgb(255, 210, 50) },
		rosto = "bravo", acessorios = { "feroz", "bico_rapina", "cauda_penas" }, estagio2 = { "crista_penas" }, estagio3 = {},
		descricao = "Cada bater de asas solta faíscas. Mergulha do céu mais rápido que um raio.",
	},
	-- ================= FOGO (felinos e canídeos) =================
	{
		id = "LoboBrasa", nomes = { "Lobinho Brasa", "Lobo Incandescente", "Lobo Infernal" },
		area = "Vulcao", raridade = "Epico", elemento = "Fogo", forma = "quadrupede", locomocao = "anda",
		base = st(95, 25, 13, 16), habilidades = { "Mordida", "PataQuente", "UivoInfernal", "BoteDeMagma" },
		cores = { corpo = rgb(60, 45, 45), detalhe = rgb(255, 110, 30), extra = rgb(255, 210, 80) },
		rosto = "bravo", acessorios = { "feroz", "focinho_lobo", "orelhas_lobo", "cauda_fogo" }, estagio2 = { "rachaduras" }, estagio3 = {},
		descricao = "Uiva para o vulcão e o vulcão responde com uma erupção.",
	},
	{
		id = "OncaMagma", nomes = { "Onça Fagulha", "Onça de Magma", "Onça Vulcânica" },
		area = "Vulcao", raridade = "Lendario", elemento = "Fogo", forma = "quadrupede", locomocao = "anda",
		base = st(108, 28, 14, 18), habilidades = { "Arranhao", "PataQuente", "ErupcaoFelina", "BoteDeMagma" },
		cores = { corpo = rgb(240, 150, 40), detalhe = rgb(60, 30, 20), extra = rgb(255, 230, 120) },
		rosto = "bravo", acessorios = { "feroz", "manchas", "orelhas_gato", "cauda" }, estagio2 = { "juba_fogo" }, estagio3 = {},
		descricao = "As pintas dela são de lava de verdade. Pisa e deixa pegada queimada.",
	},
	{
		id = "RaposaFaisca", nomes = { "Raposa Faísca", "Raposa de Fogo", "Raposa Nove Chamas" },
		area = "Deserto", raridade = "Raro", elemento = "Fogo", forma = "quadrupede", locomocao = "anda",
		base = st(80, 22, 11, 18), habilidades = { "Arranhao", "Brasa", "PenaFlamejante", "ErupcaoFelina" },
		cores = { corpo = rgb(235, 110, 40), detalhe = rgb(255, 240, 220), extra = rgb(255, 200, 60) },
		rosto = "serio", acessorios = { "feroz", "focinho_lobo", "orelhas_lobo", "cauda_fogo" }, estagio2 = {}, estagio3 = { "juba_fogo" },
		descricao = "Cada vez que evolui ganha mais uma chama no rabo.",
	},
	{
		id = "TigreCarvao", nomes = { "Tigre Carvão", "Tigre Brasa", "Tigre do Inferno" },
		area = "Prado", raridade = "Incomum", elemento = "Fogo", forma = "quadrupede", locomocao = "anda",
		base = st(76, 20, 11, 14), habilidades = { "Arranhao", "Brasa", "UivoInfernal", "ErupcaoFelina" },
		cores = { corpo = rgb(80, 70, 70), detalhe = rgb(255, 120, 40), extra = rgb(255, 210, 90) },
		rosto = "bravo", acessorios = { "feroz", "orelhas_gato", "cauda" }, estagio2 = { "garras_grandes" }, estagio3 = {},
		descricao = "As listras brilham como brasa quando ele fica bravo.",
	},
}

return Feras
