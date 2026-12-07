-- Confere se alguma coluna do chão de blocos ficou alta demais (sinal de ilha no alto
-- em cima de outra ilha: a grade só tem 1 coluna por quadradinho e as duas se juntam num paredão).
-- As barrigas da Lua e da Nebulosa têm até ~260 de altura, por isso o limite é 300.
local Bl = require(SRC.server.Servicos.Blocos)
local Ilhas = require(SRC.shared.Ilhas)
local por, total = {}, 0
for _, c in pairs(Bl.grade) do
	local h = (c.qt or c.top) - (c.qb or c.base)
	if h > 300 then
		total += 1
		local x, z = c.ix * Bl.LARGURA, c.iz * Bl.LARGURA
		local melhor, md = "?", 1e9
		for _, il in ipairs(Ilhas.lista) do
			local d = math.sqrt((x - il.centro.X) ^ 2 + (z - il.centro.Z) ^ 2) / il.raio
			if d < md then md, melhor = d, il.id end
		end
		por[melhor] = (por[melhor] or 0) + 1
	end
end
print("colunas altas demais (paredões):", total)
for k, v in pairs(por) do print("  perto de", k, v) end
