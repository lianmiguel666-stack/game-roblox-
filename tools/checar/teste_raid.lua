-- chefe do mar: invoca, clica até morrer e confere o prêmio
local RaidMar = require(SRC.server.Servicos.RaidMar)
local ChefesMar = require(SRC.shared.Monstros.ChefesMar)
for _, def in ipairs(ChefesMar.LISTA) do
	if RaidMar._estado() then RaidMar._fugiu() end
	local ok = RaidMar.invocar(def.id)
	local m = RaidMar._estado()
	print("invocou", def.id, ok, m and m.vidaMax)
	if m then
		local cd = m.modelo:FindFirstChildOfClass("ClickDetector")
		local voltas = 0
		while RaidMar._estado() == m and voltas < 4000 do
			voltas += 1
			m.vida = math.min(m.vida, m.vidaMax * 0.02 + 1)
			m.danos[LOCAL] = math.max(m.danos[LOCAL] or 0, m.vidaMax * 0.5)
			cd.MouseClick:Fire(LOCAL)
			local t1 = os.clock() while os.clock() - t1 < 0.09 do end
			TICK(1)
		end
		print("  derrotado?", RaidMar._estado() == nil, "voltas", voltas)
		for i = 1, 30 do TICK(1) end
	end
end
local Dados = require(SRC.server.Servicos.Dados)
local p = Dados.perfil(LOCAL)
print("stats chefesMar:", p and p.stats.chefesMar, "monstros:", p and p.monstros and #p.monstros)
for _, e in ipairs(ERROS) do print("ERRO>>", e:sub(1, 600)) end
print("total erros:", #ERROS)
