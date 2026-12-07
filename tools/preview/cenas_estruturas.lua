-- Prévias das construções novas, parkours, segredos, Zona dos Ovos e Pé de Feijão
-- (roda o Mapa.lua DE VERDADE com imitações do Roblox)
-- Uso: python3 tools/preview/cena.py tools/preview/cenas_estruturas.lua /tmp/est.json
--      node tools/preview/render.js /tmp/est.json /tmp/prev-est 2
local Mapa = require(SRC.server.Servicos.Mapa)
local Ilhas = require(SRC.shared.Ilhas)
local E = require(SRC.server.Servicos.Estruturas)

CENAS = {}
local SO = rawget(_G, "SO_CENAS") -- opcional: só algumas cenas

local function add(c)
	if SO and not SO[c.nome] then return end
	table.insert(CENAS, c)
end

-- câmera olhando para "ponto", vinda do lado "de" (ou da praça)
local function mirar(cena, ponto, de, dist, alt, dy)
	local d = (de or ponto) - ponto
	local yaw = math.deg(math.atan(d.X, -d.Z))
	cena.camera.alvo = { ponto.X, ponto.Y + (dy or 10), ponto.Z }
	cena.camera.yaw = yaw
	cena.camera.dist = dist
	cena.camera.alt = alt or 20
end

local function perto(nome, ids, titulo, sub, chave, dist, alt, dy, ceu, giro)
	add({ nome = nome, titulo = titulo, sub = sub, grupo = "perto", chao = (ids[1] == "Ceu" or ids[1] == "Lua") and false or "agua", ceu = ceu or "dia",
		camera = { largura = 1600, altura = 1000 },
		montar = function(pai, cena)
			Mapa._previa(pai, ids)
			local ilha = Ilhas.porId[ids[1]]
			local p = E.pontos[chave] or ilha.centro
			local praca = Vector3.new(ilha.centro.X, p.Y, ilha.centro.Z)
			local de = praca
			if giro then
				local v = praca - p
				local a = math.atan2(v.Z, v.X) + giro
				de = p + Vector3.new(math.cos(a), 0, math.sin(a)) * 50
			end
			mirar(cena, p, de, dist, alt, dy)
		end })
end

add({ nome = "prado-zona-ovos", titulo = "Zona dos Ovos (Prado)", sub = "Mercado para COMPRAR (tenda laranja) e Chocadeira para CHOCAR (estufa), separados", grupo = "perto", chao = "agua", ceu = "dia",
	camera = { largura = 1600, altura = 1000 },
	montar = function(pai, cena)
		Mapa._previa(pai, { "Prado" })
		local a, b = E.zonaOvos.compra, E.zonaOvos.chocadeira
		local meio = (a + b) / 2
		mirar(cena, meio, Vector3.new(0, meio.Y, 0), 240, 40, 2)
	end })
perto("prado-moinho", { "Prado" }, "Moinho Gigante (Prado)", "Marco novo do Prado. Atrás dele tem uma sala com parede falsa", "marco_Prado", 120, 18, 18)
perto("prado-mirante", { "Prado" }, "Mirante do Prado", "Escada por fora até o deque. No topo do telhado tem um segredo", "mirante_Prado", 150, 16, -18)
add({ nome = "prado-pe-de-feijao", titulo = "Pé de Feijão até o Céu", sub = "Escada verde para escalar + folhas de parkour com moedas + ponte de nuvem lá em cima", grupo = "perto", chao = "agua", ceu = "dia",
	camera = { largura = 1100, altura = 1400 },
	montar = function(pai, cena)
		Mapa._previa(pai, { "Ceu", "Prado" })
		local p, dir = E.lugarFeijao()
		local lado = Vector3.new(-dir.Z, 0, dir.X)
		mirar(cena, p + dir * 60, p + lado * 300 - dir * 200, 820, 10, 250)
		cena.camera.fov = 40
	end })
add({ nome = "ilha-Ceu", titulo = "Céu de Algodão — maior e mais fácil", sub = "Chão de nuvem maior, cerquinha na beira, Templo dos Ventos, parkour de nuvens e nuvem secreta", grupo = "ilhas", chao = false, ceu = "dia", contorno = false,
	camera = { largura = 1600, altura = 1000, yaw = 30, alt = 30, margem = 0.95 }, montar = function(pai) Mapa._previa(pai, { "Ceu" }) end })
perto("ceu-templo", { "Ceu" }, "Templo dos Ventos (Céu)", "Escada até o teto. O segredo fica em cima da cúpula", "marco_Ceu", 120, 18, 10, "dia")
perto("floresta-casa-arvore", { "Floresta" }, "Casa na Árvore Gigante (Floresta)", "Tábuas em volta do tronco até a casa lá em cima", "marco_Floresta", 140, 14, 26)
perto("floresta-desafio", { "Floresta" }, "Desafio: Copa das Árvores (Floresta)", "Parkour em linha que sobe até o troféu", "obby_Floresta", 150, 28, 14, "dia", 1.2)
perto("praia-roda", { "Praia" }, "Roda-Gigante (Praia)", "Com quiosque de picolé do lado", "marco_Praia", 110, 10, 22)
perto("pantano-bruxa", { "Pantano" }, "Cabana da Bruxa (Pântano)", "Em palafitas, com caldeirão borbulhando", "marco_Pantano", 95, 14, 12, "tarde")
perto("deserto-esfinge", { "Deserto" }, "Esfinge-Gato (Deserto)", "Com obeliscos dourados", "marco_Deserto", 100, 12, 12, "tarde")
perto("vulcao-forja", { "Vulcao" }, "Forja Gigante (Vulcão)", "Fornalha, bigorna e cascata de lava", "marco_Vulcao", 90, 14, 10, "tarde")
perto("vulcao-desafio", { "Vulcao" }, "Desafio: Travessia da Lava (Vulcão)", "Caiu na lava? Volta para o começo (não morre)", "obby_Vulcao", 150, 30, 14, "tarde", 1.2)
perto("gelo-palacio", { "Gelo" }, "Palácio de Gelo (Geleira)", "Torres de gelo com cristais no topo", "marco_Gelo", 110, 12, 16)
perto("cidade-torre", { "Cidade" }, "Torre de TV (Cidade)", "Letreiro neon e antena piscando", "marco_Cidade", 170, 14, 40, "noite")
perto("abismo-torre", { "Abismo" }, "Torre do Bug (Abismo)", "Torta, com cubos de erro flutuando", "marco_Abismo", 110, 12, 24, "noite")
perto("pirata-forte", { "Pirata" }, "Forte Pirata (Baía Banguela)", "Muralhas, torres com canhão e bandeira", "marco_Pirata", 110, 22, 8)
perto("doce-fabrica", { "Doce" }, "Fábrica de Doces (Vale Brigadeiro)", "Chaminés listradas soltando fumaça colorida", "marco_Doce", 110, 14, 14)
perto("doce-desafio", { "Doce" }, "Desafio: Pula-Pirulito (Vale Brigadeiro)", "Chão de chocolate embaixo: caiu, volta pro começo", "obby_Doce", 150, 30, 14, "dia", 1.2)
add({ nome = "ilha-Prado", titulo = "Prado com as novidades", sub = "Zona dos Ovos, moinho, mirante, Pé de Feijão e tesouro enterrado", grupo = "ilhas", chao = "agua", ceu = "dia", contorno = false,
	camera = { largura = 1600, altura = 1000, yaw = 30, alt = 38, margem = 0.95 }, montar = function(pai) Mapa._previa(pai, { "Prado" }) end })
