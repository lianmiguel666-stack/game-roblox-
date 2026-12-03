-- Treinadores de todas as ilhas e a decoração comum (árvores, pedras, casas...)
local NPCs = require(SRC.shared.NPCs)
local Cons = require(SRC.shared.Construcoes)
CENAS = {}
local ORDEM = { "Prado", "Praia", "Floresta", "Pantano", "Deserto", "Vulcao", "Gelo", "Cidade", "Ceu", "Abismo", "Lua", "Nebulosa", "Pirata", "Doce" }
for _, ilha in ipairs(ORDEM) do
	for i, spec in ipairs(NPCs.TREINADORES[ilha]) do
		table.insert(CENAS, { nome = "treinador-" .. ilha .. i, titulo = spec.nome, sub = "Treinador(a) · " .. ilha, grupo = "treinadores",
			camera = { largura = 360, altura = 420 },
			montar = function(pai) NPCs.Builder.buildSpec(spec, CFrame.new(), { pai = pai }) end })
	end
end
table.insert(CENAS, { nome = "npc-MadameVip", titulo = "Madame VIP", sub = "Barraca VIP", grupo = "treinadores", camera = { largura = 360, altura = 420 },
	montar = function(pai) NPCs.build("MadameVip", CFrame.new(), { pai = pai }) end })
local DECO = {
	{ "Árvore", function(p, r) for i = 0, 2 do Cons.arvore(p, CFrame.new(i * 14, 0, (i % 2) * 6), r) end end },
	{ "Pinheiro com neve", function(p, r) for i = 0, 2 do Cons.pinheiro(p, CFrame.new(i * 12, 0, (i % 2) * 5), r) end end },
	{ "Cacto", function(p, r) for i = 0, 2 do Cons.cacto(p, CFrame.new(i * 8, 0, (i % 2) * 4), r) end end },
	{ "Pedras", function(p, r) for i = 0, 3 do Cons.pedra(p, CFrame.new(i * 9, 0, (i % 2) * 5), r) end end },
	{ "Cogumelos", function(p, r) Cons.cogumelo(p, CFrame.new(0, 0, 0), r, true) for i = 1, 3 do Cons.cogumelo(p, CFrame.new(14 + i * 6, 0, (i % 2) * 5), r) end end },
	{ "Casinha da vila", function(p, r) Cons.casa(p, CFrame.Angles(0, math.pi, 0), r) end },
	{ "Palmeiras", function(p, r) for i = 0, 2 do Cons.palmeira(p, CFrame.new(i * 10, 0, (i % 2) * 6), r) end end },
	{ "Poste", function(p, r) Cons.poste(p, CFrame.new()) end },
}
for i, d in ipairs(DECO) do
	table.insert(CENAS, { nome = "deco-" .. i, titulo = d[1], sub = "Decoração das ilhas", grupo = "decoracao", camera = { largura = 480, altura = 380 },
		montar = function(pai) d[2](pai, Random.new(i * 11)) end })
end
