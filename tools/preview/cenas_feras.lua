-- Monstros novos (MonstrosFeras) nos 3 estágios + detalhes do elemento ao evoluir
-- Uso: python3 tools/preview/cena.py tools/preview/cenas_feras.lua /tmp/feras.json
--      node tools/preview/render.js /tmp/feras.json /tmp/feras 6 360 380
local Data = require(SRC.shared.Monstros.MonsterData)
local Builder = require(SRC.shared.Monstros.MonsterBuilder)
local Feras = require(SRC.shared.Monstros.MonstrosFeras)
CENAS = {}
local por = {}
for _, m in ipairs(Data.LISTA) do por[m.id] = m end
for _, f in ipairs(Feras.LISTA) do
	for est = 1, 3 do
		table.insert(CENAS, { nome = "fera-" .. f.id .. "-" .. est, titulo = f.nomes[est], sub = f.elemento .. " · estágio " .. est, grupo = "feras",
			camera = { largura = 360, altura = 380, yaw = 32, alt = 12 },
			montar = function(pai) Builder.build(f.id, est, CFrame.new(), { pai = pai }) end })
	end
end
-- um monstro antigo de cada elemento nos 3 estágios (o que ele ganha ao evoluir)
local EXEMPLOS = { "Caranguejo", "Pimentinha", "Cogumelo", "Pinguim", "Hidrante", "Lula", "Cacto", "Torradinho", "Pombo" }
for _, id in ipairs(EXEMPLOS) do
	local m = por[id]
	if m then
		for est = 1, 3 do
			table.insert(CENAS, { nome = "elem-" .. id .. "-" .. est, titulo = m.nomes[est], sub = m.elemento .. " · estágio " .. est, grupo = "elementos",
				camera = { largura = 360, altura = 380, yaw = 32, alt = 12 },
				montar = function(pai) Builder.build(id, est, CFrame.new(), { pai = pai }) end })
		end
	end
end
