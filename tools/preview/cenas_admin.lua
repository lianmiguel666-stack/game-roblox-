-- Prévia dos itens de admin (Tapa Kick, Tapa Voador, Varinha de Gelo) e da mão gigante do /tapa
-- Uso: python3 tools/preview/cena.py tools/preview/cenas_admin.lua /tmp/admin.json
--      node tools/preview/render.js /tmp/admin.json /tmp/previa-admin 2
local ItensAdmin = require(SRC.server.Servicos.ItensAdmin)

local function mover(modelo, cf)
	for _, p in ipairs(modelo:GetDescendants()) do
		if p:IsA("BasePart") then p.CFrame = cf * p.CFrame end
	end
end

CENAS = {}
table.insert(CENAS, { nome = "itens-admin", titulo = "Itens de admin", sub = "👋 Tapa Kick (expulsa)  •  💨 Tapa Voador  •  ❄️ Varinha de Gelo", grupo = "itens",
	camera = { largura = 1400, altura = 800, yaw = 180, alt = 10 },
	montar = function(pai)
		for i, chave in ipairs(ItensAdmin.ORDEM) do
			local t = ItensAdmin.criar(chave)
			mover(t, CFrame.new((i - 2) * 4.2, 0, 0))
			t.Parent = pai
		end
	end })
table.insert(CENAS, { nome = "mao-gigante", titulo = "/tapa Fulano", sub = "Uma mão gigante desce do céu e dá o tapa", grupo = "mao",
	camera = { largura = 1200, altura = 900, yaw = 200, alt = 12 },
	montar = function(pai)
		local m = Instance.new("Model")
		ItensAdmin.montarMao(m, CFrame.new(0, 6, 0) * CFrame.Angles(0, math.rad(160), math.rad(-15)), 5, ItensAdmin.ITENS.tapa.cor, Color3.fromRGB(250, 245, 235))
		m.Parent = pai
	end })
