-- Chefes das ilhas com corpo de bicho de verdade (Anatomia + CorposChefes), antes x depois
-- Uso: python3 tools/preview/cena.py tools/preview/cenas_chefes_anatomicos.lua /tmp/ca.json
--      node tools/preview/render.js /tmp/ca.json /tmp/ca 4 520 520
local Bosses = require(SRC.shared.Monstros.BossData)
local BossBuilder = require(SRC.shared.Monstros.BossBuilder)
local Corpos = require(SRC.shared.Monstros.CorposChefes)
CENAS = {}
local SO = rawget(_G, "SO_CHEFE")
for _, c in ipairs(Bosses.LISTA) do
	if not SO or SO == c.id then
		table.insert(CENAS, { nome = "chefe-" .. c.id, titulo = c.nome, sub = (Corpos.BICHO[c.id] or "") .. " · " .. c.area, grupo = "chefes-ilhas",
			camera = { largura = 520, altura = 520, yaw = 35, alt = 14 },
			montar = function(pai) BossBuilder.build(c.id, CFrame.new(), { pai = pai }) end })
	end
end
