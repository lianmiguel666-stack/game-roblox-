-- BonusEquipe.lua (ReplicatedStorage.Shared.BonusEquipe)
-- BÔNUS DA EQUIPE: além do líder, cada monstro equipado dá um pouco mais de moedas por clique,
-- conforme a raridade (brilhante vale 1,5x). Equipe toda do MESMO ELEMENTO (3 ou mais) ganha um extra.
-- Servidor (Clique.lua) e cliente (Inventario.lua) usam esta mesma conta.

local Config = require(script.Parent.Config)

local B = {}

B.POR_RARIDADE = { -- % de moedas por monstro equipado que não é o líder
	Comum = 0.02, Incomum = 0.04, Raro = 0.06, Epico = 0.10, Lendario = 0.15, Mitico = 0.22, Secreto = 0.30,
}
B.MULT_BRILHANTE = 1.5
B.SINERGIA_MIN = 3        -- quantos monstros do mesmo elemento (contando o líder)
B.SINERGIA_BONUS = 0.15   -- +15% de moedas

-- p = perfil do jogador; infoDe(id) -> { raridade, elemento } (MonstrosAdapter.info)
-- devolve: multiplicador (ex.: 1.23), % dos monstros, elemento da sinergia (ou nil)
function B.calcular(p, infoDe)
	if not p or type(p.equipe) ~= "table" or type(p.monstros) ~= "table" then return 1, 0, nil end
	local soma = 0
	local elementos = {}
	local total = 0
	for _, uid in ipairs(p.equipe) do
		local m = p.monstros[uid]
		local okInfo, info = pcall(infoDe, m and m.id)
		if m and okInfo and info then
			total += 1
			elementos[info.elemento] = (elementos[info.elemento] or 0) + 1
			if uid ~= p.lider then
				soma += (B.POR_RARIDADE[info.raridade] or 0.02) * (m.brilhante and B.MULT_BRILHANTE or 1)
			end
		end
	end
	local sinergia
	for el, n in pairs(elementos) do
		if n >= B.SINERGIA_MIN and n == total then sinergia = el end
	end
	local mult = (1 + soma) * (sinergia and (1 + B.SINERGIA_BONUS) or 1)
	return mult, math.floor(soma * 100 + 0.5), sinergia
end

-- texto curto para a interface: "+12% 🪙 · 🔥 Fire team +15%"
function B.texto(p, infoDe)
	local mult, pct, sinergia = B.calcular(p, infoDe)
	local partes = { ("Team bonus: +%d%% 🪙"):format(math.floor((mult - 1) * 100 + 0.5)) }
	if sinergia then
		local el = Config.ELEMENTOS[sinergia]
		table.insert(partes, (el and el.icone or "") .. " " .. (el and el.nome or sinergia) .. " team!")
	end
	_ = pct
	return table.concat(partes, "  ·  ")
end

return B
