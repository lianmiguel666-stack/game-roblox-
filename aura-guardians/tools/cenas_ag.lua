-- Prévia dos guardiões, inimigos e chefes do Aura Guardians
local M = require(SRC.shared.Modelos)
local G = require(SRC.shared.Guardioes)
local Config = require(SRC.shared.Config)
CENAS = {}
local function mover(m, cf)
	for _, p in ipairs(m:GetDescendants()) do
		if p.ClassName == "Part" then p.CFrame = cf * p.CFrame end
	end
end
local function cena(nome, titulo, sub, cam, f, ceu)
	table.insert(CENAS, { nome = nome, titulo = titulo, sub = sub, grupo = "ag", camera = cam, montar = f, ceu = ceu or "noite" })
end
local function folha(de, ate, nome, titulo)
	local nomes = {}
	for i = de, ate do table.insert(nomes, G.LISTA[i].nome) end
	cena(nome, titulo, table.concat(nomes, " · "), { largura = 1400, altura = 560, yaw = 0, alt = 6 }, function(mundo)
		local n = ate - de + 1
		for i = de, ate do
			local m = M.guardiao(G.LISTA[i], false)
			mover(m, CFrame.new((i - de - (n - 1) / 2) * 6.5, 4.5, 0) * CFrame.Angles(0, math.rad(0), 0))
			m.Parent = mundo
		end
	end)
end
folha(1, 6, "guardioes-1", "Guardiões Comuns e Raros")
folha(7, 12, "guardioes-2", "Guardiões Épicos, Lendários e Míticos")
for i, g in ipairs(G.LISTA) do
	cena(string.format("g%02d-%s", i, g.id), g.nome, g.desc, { largura = 640, altura = 640, yaw = 20, alt = 10 }, function(mundo)
		local m = M.guardiao(g, false)
		mover(m, CFrame.new(0, 4.5, 0) * CFrame.Angles(0, math.rad(-25), 0))
		m.Parent = mundo
	end)
end
cena("radiante", "Radiante (dourado, +25% de dano)", "Void Monarch normal e Radiante", { largura = 900, altura = 600, yaw = 0, alt = 8 }, function(mundo)
	local a = M.guardiao(G.get("VoidMonarch"), false); mover(a, CFrame.new(-4, 4.5, 0) * CFrame.Angles(0, math.rad(0), 0)); a.Parent = mundo
	local b = M.guardiao(G.get("VoidMonarch"), true); mover(b, CFrame.new(4, 4.5, 0) * CFrame.Angles(0, math.rad(0), 0)); b.Parent = mundo
end)
cena("inimigos", "Hollows e chefes", "Wisp · Brute · Knight · Gravemaw · Frostbound Titan · Abyssal Sovereign", { largura = 1400, altura = 640, yaw = 0, alt = 8 }, function(mundo)
	local x = -34
	for _, d in ipairs(Config.MOBS) do
		local m = M.inimigo(d.nome, d.cor, d.tamanho)
		mover(m, CFrame.new(x, 3 * d.tamanho, 0) * CFrame.Angles(0, math.rad(0), 0)); m.Parent = mundo
		x += 4 + d.tamanho * 3
	end
	for _, c in ipairs(Config.CHEFES) do
		x += c.tamanho * 2
		local m = M.inimigo(c.nome, c.cor, c.tamanho, c.estilo, c.corOlho)
		mover(m, CFrame.new(x, 3 * c.tamanho, 0) * CFrame.Angles(0, math.rad(0), 0)); m.Parent = mundo
		x += c.tamanho * 4
	end
end)
