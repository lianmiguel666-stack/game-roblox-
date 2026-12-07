-- Chefes de raid do mar (ChefesMar), saindo da água
-- Uso: python3 tools/preview/cena.py tools/preview/cenas_chefes_mar.lua /tmp/mar.json
--      node tools/preview/render.js /tmp/mar.json /tmp/mar 2 960 720
local CM = require(SRC.shared.Monstros.ChefesMar)
CENAS = {}
local function agua(pai, tam)
	local p = Instance.new("Part")
	p.Name = "Agua"
	p.Size = Vector3.new(tam, 0.5, tam)
	p.CFrame = CFrame.new(0, -0.3, 0)
	p.Color = Color3.fromRGB(40, 130, 200)
	p.Transparency = 0.12
	p.Parent = pai
end
local CAM = {
	PolvoTsunami = { yaw = 25, alt = 12 }, BaleiaGinormica = { yaw = 40, alt = 14 },
	SerpenteOceano = { yaw = 55, alt = 10 }, Megalodonte = { yaw = 38, alt = 12 },
}
for _, c in ipairs(CM.LISTA) do
	table.insert(CENAS, { nome = "mar-" .. c.id, titulo = c.nome, sub = c.titulo, grupo = "chefes-mar", chao = "agua", agua = "#2a8fd0", ceu = "dia",
		camera = { largura = 960, altura = 720, yaw = CAM[c.id].yaw, alt = CAM[c.id].alt },
		montar = function(pai)
			CM.construir(c.id, CFrame.new(), { pai = pai })
			-- barquinho com jogador para mostrar o tamanho
			local m = CM.get(c.id).escala
			local cf = CFrame.new(-9 * m, 0, -9 * m) * CFrame.Angles(0, math.rad(60), 0)
			local function bloco(t, off, cor)
				local p = Instance.new("Part")
				p.Size = t
				p.CFrame = cf * CFrame.new(off)
				p.Color = cor
				p.Parent = pai
			end
			bloco(Vector3.new(5, 1.5, 11), Vector3.new(0, 0.5, 0), Color3.fromRGB(140, 90, 50))
			bloco(Vector3.new(1, 2, 1), Vector3.new(0, 2.3, 1), Color3.fromRGB(40, 50, 90))
			bloco(Vector3.new(2, 2, 1), Vector3.new(0, 4.3, 1), Color3.fromRGB(60, 140, 255))
			bloco(Vector3.new(1.3, 1.3, 1.3), Vector3.new(0, 6, 1), Color3.fromRGB(255, 205, 160))
		end })
end
