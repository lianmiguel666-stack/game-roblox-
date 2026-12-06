-- Prévias do chão de blocos, castelos e ilhas (roda o Mapa.lua DE VERDADE com imitações do Roblox)
-- Uso: python3 tools/preview/cena.py tools/preview/cenas_blocos.lua /tmp/blocos.json
--      node tools/preview/render.js /tmp/blocos.json docs/previa-blocos 2
local Mapa = require(SRC.server.Servicos.Mapa)
local Ilhas = require(SRC.shared.Ilhas)
local Castelos = require(SRC.shared.Castelos)

CENAS = {}
local function ilhaCena(id, titulo, sub, ceu, cam)
	table.insert(CENAS, { nome = "ilha-" .. id, titulo = titulo, sub = sub, grupo = "ilhas", chao = "agua", ceu = ceu or "dia", contorno = false,
		camera = cam or { largura = 1600, altura = 1000, yaw = 30, alt = 38, margem = 0.95 },
		montar = function(pai) Mapa._previa(pai, { id }) end })
end
local function pertoCastelo(id, titulo, sub, ceu, yaw, chao)
	table.insert(CENAS, { nome = "castelo-" .. id .. "-na-ilha", titulo = titulo, sub = sub, grupo = "castelos-ilha", chao = chao or "agua", ceu = ceu or "dia",
		camera = { largura = 1600, altura = 1000, yaw = yaw or 200, alt = 24, dist = 170 },
		montar = function(pai, cena)
			Mapa._previa(pai, { id })
			local t = Mapa.dados[id].castelo
			cena.camera.alvo = { t.X, t.Y - 22, t.Z }
		end })
end

ilhaCena("Prado", "Prado Pão de Queijo — agora de blocos", "Chão quadrado em degraus, praça, arena do chefe, parkour e o castelo novo")
pertoCastelo("Prado", "Castelo do Rei Queijo (Prado)", "Portão com ponte levadiça, escada até a muralha e baú dourado no topo da torre", "dia", 160)
ilhaCena("Doce", "Vale Brigadeiro — blocos de glacê", "Grama de glacê rosa em cima e biscoito embaixo", "doce")
pertoCastelo("Doce", "Castelo de Biscoito (Vale Brigadeiro)", "Telhado rosa e bandeira de menta", "doce", 150)
ilhaCena("Gelo", "Geleira Freezer — montanha de blocos", "A montanha de neve virou uma escadaria de blocos")
ilhaCena("Vulcao", "Vulcão Churrasqueira", "O vulcão em degraus de basalto e lava", "tarde")
table.insert(CENAS, { nome = "ilha-Ceu", titulo = "Céu de Algodão — ilha de nuvem em blocos", sub = "Barriga em degraus por baixo, castelo nas nuvens e as ilhotas", grupo = "ilhas", chao = false, ceu = "dia", contorno = false,
	camera = { largura = 1600, altura = 1000, yaw = 30, alt = 22, margem = 0.95 }, montar = function(pai) Mapa._previa(pai, { "Ceu" }) end })
table.insert(CENAS, { nome = "ilha-Lua", titulo = "Lua de Queijo — planetoide de blocos", sub = "Crateras viraram buracos de 1 bloco", grupo = "ilhas", chao = false, ceu = "noite", contorno = false,
	camera = { largura = 1600, altura = 1000, yaw = 30, alt = 25, margem = 0.95 }, montar = function(pai) Mapa._previa(pai, { "Lua" }) end })

-- todos os castelos lado a lado (sozinhos)
for _, ilha in ipairs(Ilhas.lista) do
	local t = Castelos.TEMAS[ilha.id]
	if t then
		table.insert(CENAS, { nome = "castelo-" .. ilha.id, titulo = t[7], sub = ilha.icone .. " " .. ilha.nome, grupo = "castelos",
			camera = { largura = 700, altura = 560, yaw = 205, alt = 22 },
			montar = function(pai) Castelos.construir(pai, CFrame.new(0, 0, 0), ilha.id) end })
	end
end
