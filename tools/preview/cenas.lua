-- Cenas de prévia: NPCs, monstros novos (3 estágios lado a lado) e ilhas novas.
-- Uso: python3 tools/preview/cena.py tools/preview/cenas.lua cenas.json
local NPCs = require(SRC.shared.NPCs)
local Builder = require(SRC.shared.Monstros.MonsterBuilder)
local Novos = require(SRC.shared.Monstros.MonstrosNovos)
Novos.registrarEnfeites(Builder)

local RAR = { Comum = "Comum", Incomum = "Incomum", Raro = "Raro", Epico = "Épico", Lendario = "Lendário", Mitico = "Mítico", Secreto = "Secreto" }
local ELEM = { Fogo = "Fogo", Agua = "Água", Planta = "Planta", Gelo = "Gelo", Eletrico = "Elétrico", Sombra = "Sombra", Terra = "Terra", Normal = "Normal" }
local ILHA = { Doce = "Vale Brigadeiro", Pirata = "Baía Banguela" }

CENAS = {}
local FUNCAO = { treinador = "Treinador(a) de batalha", loja = "Vendedora da loja", ovos = "Vendedor de ovos", barco = "Leva de barco para as ilhas",
	evolucao = "Cientista da evolução", mestre = "Mestre dos monstros", foguete = "Piloto do foguete", arena = "Juiz da arena" }
for _, n in ipairs(NPCs.LISTA) do
	table.insert(CENAS, { nome = "npc-" .. n.id, titulo = n.nome, sub = FUNCAO[n.funcao] or n.funcao, grupo = "npcs",
		montar = function(pai) NPCs.build(n.id, CFrame.new(0, 0, 0), { pai = pai }) end })
end

for _, m in ipairs(Novos.LISTA) do
	table.insert(CENAS, { nome = "mob-" .. m.id, grupo = "mobs-" .. m.area,
		titulo = m.nomes[1] .. "  →  " .. m.nomes[3],
		sub = RAR[m.raridade] .. " · " .. ELEM[m.elemento] .. " · " .. ILHA[m.area],
		camera = { largura = 760, altura = 430, yaw = 24, alt = 10 },
		montar = function(pai)
			local larguras, total = {}, 0
			for est = 1, 3 do
				local mod = Builder.buildSpec(table.clone(m), est, CFrame.new(), { pai = false, semAura = true })
				local _, tam = mod:GetBoundingBox()
				larguras[est] = math.max(tam.X, tam.Z * 0.6)
				total = total + larguras[est]
			end
			local folga = 2.5
			local x = (total + folga * 2) / 2 -- o +X fica à esquerda na câmera, então vai do maior X pro menor
			for est = 1, 3 do
				x = x - larguras[est] / 2
				Builder.buildSpec(table.clone(m), est, CFrame.new(x, 0, 0), { pai = pai })
				x = x - larguras[est] / 2 - folga
			end
		end })
end

---------------------------------------------------------------------
-- ILHAS NOVAS (maquete: o chão aqui é feito de colunas de blocos só para a prévia;
-- no jogo o chão é Terrain igual às outras ilhas)
---------------------------------------------------------------------
local Cons = require(SRC.shared.Construcoes)
local rgb = Color3.fromRGB

local function ruido(x, z)
	return math.sin(x * 0.045 + 1.3) * math.cos(z * 0.05 - 0.7) + 0.5 * math.sin(x * 0.11 - z * 0.09 + 2.1) + 0.25 * math.cos(x * 0.23 + z * 0.19)
end

-- altura(x, z) -> h (nil = água); cor(x, z, h) -> corTopo, corLado, materialTopo
local function chaoIlha(pai, R, cel, altura, cor)
	local alturas = {}
	for gx = -R, R, cel do
		for gz = -R, R, cel do
			local x, z = gx + cel / 2, gz + cel / 2
			local h = altura(x, z)
			if h then
				local topo, lado, mat = cor(x, z, h)
				local fundo = -8
				Cons.bloco(pai, Vector3.new(cel, h - fundo - 1.2, cel), CFrame.new(x, (h - 1.2 + fundo) / 2, z), lado, Enum.Material.Rock, "Chao")
				Cons.bloco(pai, Vector3.new(cel, 1.2, cel), CFrame.new(x, h - 0.6, z), topo, mat or Enum.Material.Grass, "Topo")
				alturas[x .. "," .. z] = h
			end
		end
	end
	return function(x, z)
		local cx = math.floor((x + R) / cel) * cel - R + cel / 2
		local cz = math.floor((z + R) / cel) * cel - R + cel / 2
		return alturas[cx .. "," .. cz] or 0
	end
end

local function borda(x, z, R)
	local d = math.sqrt(x * x + z * z)
	local a = math.atan(z, x)
	local rr = R * (0.9 + 0.07 * math.sin(a * 5 + 1) + 0.04 * math.cos(a * 9))
	return d, rr
end

local function noChao(alt, x, z) return CFrame.new(x, alt(x, z), z) end

-- ===================== VALE BRIGADEIRO =====================
local function rioDoce(x) return -10 + 22 * math.sin(x / 45) end

local function montarDoce(pai)
	local R = 150
	local rng = Random.new(42)
	local alt = chaoIlha(pai, R, 6, function(x, z)
		local d, rr = borda(x, z, R)
		if d > rr then return nil end
		if d > rr - 18 then return 2 end -- praia de biscoito
		if math.abs(z - rioDoce(x)) < 7 then return 1.5 end -- rio de chocolate
		local h = 7 + math.max(0, ruido(x, z)) * 5
		if math.sqrt(x * x + (z - 55) ^ 2) < 40 then h = 8 end -- base plana do bolo
		if math.abs(x) < 10 and z < -20 then h = 7 end -- caminho
		return math.floor(h / 1.5 + 0.5) * 1.5
	end, function(x, z, h)
		if h <= 1.5 then return rgb(95, 50, 30), rgb(80, 42, 25), Enum.Material.SmoothPlastic end
		if h <= 2 then return rgb(230, 185, 120), rgb(200, 150, 90), Enum.Material.Sand end
		if math.abs(x) < 10 and z < -20 then return rgb(255, 245, 250), rgb(120, 70, 45), Enum.Material.SmoothPlastic end
		local t = (math.floor(x / 6) + math.floor(z / 6)) % 2
		local zona = ruido(x * 0.7 + 40, z * 0.7 - 20)
		if zona > 0.9 then -- manchas de menta
			return (t == 0) and rgb(165, 235, 200) or rgb(180, 242, 210), rgb(120, 70, 45), Enum.Material.SmoothPlastic
		elseif zona < -0.9 then -- manchas de baunilha
			return (t == 0) and rgb(255, 238, 190) or rgb(255, 245, 205), rgb(120, 70, 45), Enum.Material.SmoothPlastic
		end
		return (t == 0) and rgb(255, 190, 215) or rgb(255, 205, 225), rgb(120, 70, 45), Enum.Material.SmoothPlastic
	end)
	Cons.boloGigante(pai, noChao(alt, 0, 60) * CFrame.Angles(0, math.pi, 0), rng)
	Cons.arcoBengalas(pai, noChao(alt, 0, -118))
	Cons.ponteWafer(pai, CFrame.new(0, 0, rioDoce(0)), 22)
	for _, p in ipairs({ { -72, -50 }, { -95, 30 }, { 78, -62 }, { 100, 22 }, { -40, 95 } }) do
		Cons.casaCupcake(pai, noChao(alt, p[1], p[2]) * CFrame.Angles(0, math.atan(p[1], -p[2]) + math.pi, 0), rng)
	end
	Cons.sorveteria(pai, noChao(alt, 34, -78) * CFrame.Angles(0, -0.4, 0))
	Cons.donut(pai, noChao(alt, -46, -100) * CFrame.Angles(0, 0.5, 0), 8)
	local n = 0
	while n < 40 do
		local x, z = (rng:NextNumber() - 0.5) * 2 * R, (rng:NextNumber() - 0.5) * 2 * R
		local d, rr = borda(x, z, R)
		local livre = d < rr - 22 and math.abs(z - rioDoce(x)) > 12 and math.abs(x) > 14 and math.sqrt(x * x + (z - 60) ^ 2) > 42
		for _, p in ipairs({ { -72, -50 }, { -95, 30 }, { 78, -62 }, { 100, 22 }, { -40, 95 }, { 34, -78 }, { -46, -100 }, { 22, -86 } }) do
			if math.sqrt((x - p[1]) ^ 2 + (z - p[2]) ^ 2) < 18 then livre = false end
		end
		if livre then
			n += 1
			if n % 3 == 0 then Cons.jujuba(pai, noChao(alt, x, z), rng) else Cons.pirulito(pai, noChao(alt, x, z), rng) end
		end
	end
	for _ = 1, 18 do
		local a = rng:NextNumber() * math.pi * 2
		local _, rr = borda(math.cos(a), math.sin(a), R)
		local x, z = math.cos(a) * (rr - 9), math.sin(a) * (rr - 9)
		Cons.jujuba(pai, noChao(alt, x, z), rng, 4)
	end
	-- NPC e monstros
	NPCs.build("ChefBrigadeira", noChao(alt, 22, -86) * CFrame.Angles(0, math.pi + 0.6, 0), { pai = pai })
	local mobs = { { "Brigadeirinho", 1, -18, -70 }, { "Jujuba", 1, 16, -50 }, { "Cupcake", 2, -24, -40 }, { "Pirulito", 1, 26, -32 },
		{ "DonutXerife", 2, -60, -78 }, { "Chiclete", 3, 50, 50 }, { "Brigadeirinho", 2, 60, -100 } }
	for _, mm in ipairs(mobs) do
		local spec
		for _, s in ipairs(Novos.LISTA) do if s.id == mm[1] then spec = s end end
		Builder.buildSpec(table.clone(spec), mm[2], noChao(alt, mm[3], mm[4]) * CFrame.Angles(0, math.pi + 0.3, 0), { pai = pai })
	end
end

-- ===================== BAÍA BANGUELA =====================
local function montarPirata(pai)
	local R = 150
	local rng = Random.new(7)
	local function naBaia(x, z) return math.sqrt((x - 70) ^ 2 + (z + 150) ^ 2) < 62 end
	local alt = chaoIlha(pai, R, 6, function(x, z)
		local d, rr = borda(x, z, R)
		if d > rr or naBaia(x, z) then return nil end
		local praia = d > rr - 20 or math.sqrt((x - 70) ^ 2 + (z + 150) ^ 2) < 76
		local penhasco = math.sqrt((x + 105) ^ 2 + (z + 78) ^ 2) < 30
		if penhasco then return 22 end
		if praia then return 2 end
		local h = 7 + math.max(0, ruido(x * 1.2, z)) * 6
		if math.sqrt((x + 30) ^ 2 + (z - 82) ^ 2) < 26 then h = 9 end
		return math.floor(h / 1.5 + 0.5) * 1.5
	end, function(x, z, h)
		if h <= 2 then return rgb(240, 215, 150), rgb(215, 185, 120), Enum.Material.Sand end
		if h >= 20 then return rgb(110, 170, 80), rgb(125, 125, 135), Enum.Material.Grass end
		local t = (math.floor(x / 6) + math.floor(z / 6)) % 2
		return (t == 0) and rgb(105, 185, 85) or rgb(95, 175, 78), rgb(140, 120, 95), Enum.Material.Grass
	end)
	Cons.navio(pai, CFrame.new(72, 0, -160) * CFrame.Angles(0, math.pi / 2 + 0.25, 0))
	Cons.cais(pai, CFrame.new(46, 0, -96) * CFrame.Angles(0, 0.35, 0), 42)
	Cons.farol(pai, noChao(alt, -105, -78))
	Cons.rochaCaveira(pai, noChao(alt, -30, 84) * CFrame.Angles(0, 0.25, 0))
	Cons.taverna(pai, noChao(alt, 62, 30) * CFrame.Angles(0, -0.6, 0))
	for _, p in ipairs({ { -52, 62 }, { -8, 60 }, { -42, 52 }, { 20, -20 } }) do
		Cons.bau(pai, noChao(alt, p[1], p[2]) * CFrame.Angles(0, rng:NextNumber() * 3, 0), rng)
	end
	for _, p in ipairs({ { -120, -60 }, { -92, -98 }, { -122, -92 } }) do
		Cons.canhao(pai, noChao(alt, p[1], p[2]) * CFrame.Angles(0, math.atan(-p[1], p[2]) * 0 + 0.6, 0))
	end
	local n = 0
	while n < 34 do
		local x, z = (rng:NextNumber() - 0.5) * 2 * R, (rng:NextNumber() - 0.5) * 2 * R
		local d, rr = borda(x, z, R)
		local livre = d < rr - 6 and not naBaia(x, z) and math.sqrt((x + 30) ^ 2 + (z - 84) ^ 2) > 30 and math.sqrt((x - 62) ^ 2 + (z - 30) ^ 2) > 22
			and math.sqrt((x + 105) ^ 2 + (z + 78) ^ 2) > 34 and math.sqrt((x - 46) ^ 2 + (z + 110) ^ 2) > 20
		if livre then
			n += 1
			Cons.palmeira(pai, noChao(alt, x, z), rng)
		end
	end
	NPCs.build("CapitaoBanguela", CFrame.new(46, 3.4, -96) * CFrame.Angles(0, 0.35, 0) * CFrame.new(0, 0, -30) * CFrame.Angles(0, math.pi, 0), { pai = pai })
	local mobs = { { "Papagaio", 1, 34, -70 }, { "RatoMaoDeVaca", 1, 14, -50 }, { "Ancora", 2, -10, -60 }, { "TartarugaCanhao", 2, -30, -20 },
		{ "BauMordedor", 1, -20, 50 }, { "Papagaio", 2, 40, -30 }, { "PeixeTapaOlho", 1, 100, -110 } }
	for _, mm in ipairs(mobs) do
		local spec
		for _, s in ipairs(Novos.LISTA) do if s.id == mm[1] then spec = s end end
		local y = (mm[1] == "PeixeTapaOlho") and 0.5 or nil
		local cf = y and CFrame.new(mm[3], y, mm[4]) or noChao(alt, mm[3], mm[4])
		Builder.buildSpec(table.clone(spec), mm[2], cf * CFrame.Angles(0, math.pi + 0.3, 0), { pai = pai })
	end
end

local ILHAS = {
	{ "Doce", "Vale Brigadeiro", "Ilha nova dos doces · visão de cima", montarDoce, "doce" },
	{ "Pirata", "Baía Banguela", "Ilha nova dos piratas · visão de cima", montarPirata, "pirata" },
}
for _, il in ipairs(ILHAS) do
	table.insert(CENAS, { nome = "ilha-" .. il[1], titulo = il[2], sub = il[3], grupo = "ilha-" .. il[1], chao = "agua", ceu = il[5],
		camera = { largura = 1500, altura = 900, yaw = 25, alt = 40, margem = 0.92 }, montar = il[4] })
end
-- closes (de perto)
table.insert(CENAS, { nome = "ilha-Doce-perto", titulo = "Vale Brigadeiro de perto", sub = "Entrada: arco de bengalas, sorveteria, Chef Brigadeira e os monstros",
	grupo = "ilha-Doce", chao = "agua", ceu = "doce", camera = { largura = 1500, altura = 900, alvo = { 0, 14, -55 }, dist = 120, yaw = 20, alt = 16 }, montar = montarDoce })
table.insert(CENAS, { nome = "ilha-Pirata-perto", titulo = "Baía Banguela de perto", sub = "O navio no cais, o Capitão Banguela e os monstros da praia",
	grupo = "ilha-Pirata", chao = "agua", ceu = "pirata", camera = { largura = 1500, altura = 900, alvo = { 36, 9, -124 }, dist = 75, yaw = 150, alt = 15 }, montar = montarPirata })
