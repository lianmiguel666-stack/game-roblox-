-- Todos os monstros (estágio escolhido) e todos os chefes, para conferir o visual.
local Data = require(SRC.shared.Monstros.MonsterData)
local Builder = require(SRC.shared.Monstros.MonsterBuilder)
local Bosses = require(SRC.shared.Monstros.BossData)
local ESTAGIOS = { 1, 3 }
CENAS = {}
for _, est in ipairs(ESTAGIOS) do
	for _, m in ipairs(Data.LISTA) do
		table.insert(CENAS, { nome = "todos-e" .. est .. "-" .. m.id, titulo = m.nomes[est], sub = m.area, grupo = "todos-e" .. est,
			camera = { largura = 300, altura = 300, yaw = 30, alt = 12 },
			montar = function(pai) Builder.buildSpec(table.clone(m), est, CFrame.new(), { pai = pai }) end })
	end
end
local BossBuilder = require(SRC.shared.Monstros.BossBuilder)
for _, c in ipairs(Bosses.LISTA) do
	table.insert(CENAS, { nome = "chefe-" .. c.id, titulo = c.nome, sub = c.area, grupo = "chefes",
		camera = { largura = 360, altura = 360, yaw = 30, alt = 12 },
		montar = function(pai) BossBuilder.build(c.id, CFrame.new(), { pai = pai }) end })
end
