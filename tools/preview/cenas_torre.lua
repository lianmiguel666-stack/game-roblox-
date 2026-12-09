-- Prévia da Torre dos Desafios (Prado) e do Guardião da Torre
-- Uso: python3 tools/preview/cena.py tools/preview/cenas_torre.lua /tmp/torre.json && node tools/preview/render.js /tmp/torre.json /tmp/prev-torre 2
local Mapa = require(SRC.server.Servicos.Mapa)
local E = require(SRC.server.Servicos.Estruturas)
local NPCs = require(SRC.shared.NPCs)
local function mirar(cena, ponto, de, dist, alt, dy)
	local d = (de or ponto) - ponto
	cena.camera.alvo = { ponto.X, ponto.Y + (dy or 10), ponto.Z }
	cena.camera.yaw = math.deg(math.atan(d.X, -d.Z)); cena.camera.dist = dist; cena.camera.alt = alt or 20
end
CENAS = {
	{ nome = "torre-dos-desafios", titulo = "Trial Tower (Prado)", sub = "Masmorra de andares perto da praça", grupo = "torre", chao = "agua", ceu = "dia", camera = { largura = 1600, altura = 1000 },
		montar = function(pai, cena) Mapa._previa(pai, { "Prado" }); mirar(cena, E.torre.base, (E.torre.cf * CFrame.new(30, 0, -60)).Position, 120, 16, 24) end },
	{ nome = "torre-de-longe", titulo = "Trial Tower vista da praça", sub = "", grupo = "torre", chao = "agua", ceu = "dia", camera = { largura = 1600, altura = 1000 },
		montar = function(pai, cena) Mapa._previa(pai, { "Prado" }); mirar(cena, E.torre.base, (E.torre.cf * CFrame.new(-40, 0, -100)).Position, 230, 22, 20) end },
	{ nome = "guardiao-da-torre", titulo = "Tower Keeper", sub = "NPC da Torre (elmo, capa e espada)", grupo = "torre", camera = { largura = 420, altura = 520 },
		montar = function(pai) NPCs.build("GuardiaoTorre", CFrame.new(), { pai = pai }) end },
}
