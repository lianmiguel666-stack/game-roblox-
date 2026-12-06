-- Prado de verdade (Mapa.lua) para ver a vila de casas novas e a barraca do ovo no lugar
local Mapa = require(SRC.server.Servicos.Mapa)
local Ilhas = require(SRC.shared.Ilhas)
CENAS = {}
table.insert(CENAS, { nome = "prado-inteiro", titulo = "Prado com as casas e a barraca nova", sub = "", grupo = "prado", chao = "agua", contorno = false,
	camera = { largura = 1600, altura = 1000, yaw = 30, alt = 38, margem = 0.95 }, montar = function(pai) Mapa._previa(pai, { "Prado" }) end })
local il = Ilhas.porId.Prado
local c = il.centro
local a = math.rad(208)
table.insert(CENAS, { nome = "prado-vila", titulo = "Vila do Prado", sub = "chalés, sobrados e cabanas", grupo = "prado", chao = "agua", contorno = false,
	camera = { largura = 1600, altura = 1000, yaw = 118, alt = 30, dist = 170, alvo = { c.X + math.cos(a) * 70, 10, c.Z + math.sin(a) * 70 } }, montar = function(pai) Mapa._previa(pai, { "Prado" }) end })
local b = math.rad(125)
table.insert(CENAS, { nome = "prado-barraca", titulo = "Barraca do Ovo no Prado", sub = "", grupo = "prado", chao = "agua", contorno = false,
	camera = { largura = 1600, altura = 1000, yaw = 60, alt = 32, dist = 48, alvo = { c.X + math.cos(b) * 34, 12, c.Z + math.sin(b) * 34 } }, montar = function(pai) Mapa._previa(pai, { "Prado" }) end })
