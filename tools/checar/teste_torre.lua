-- Torre dos Desafios e Roda da Sorte. Rode depois do smoke_srv.lua e antes do fim.lua.
local Torre = require(SRC.server.Servicos.Torre)
local Roda = require(SRC.server.Servicos.Roda)
local Dados = require(SRC.server.Servicos.Dados)
local E = require(SRC.server.Servicos.Estruturas)
local falhas = 0
local function confere(nome, ok, extra)
	print((ok and "  OK  " or "  FALHOU  ") .. nome .. (extra ~= nil and ("  " .. tostring(extra)) or ""))
	if not ok then falhas += 1 end
end
local p = Dados.perfil(LOCAL)
confere("torre construída no Prado", E.torre ~= nil and E.torre.arena ~= nil)
-- inimigos e prêmios de vários andares
for _, andar in ipairs({ 1, 4, 5, 10, 30, 62, 100 }) do
	local l = Torre.inimigos(andar)
	print(("  andar %3d: %d inimigo(s), ilha %s, nível %d, vida %d, %s moedas, %d gemas"):format(andar, #l.monstros, Torre.ilhaDoAndar(andar).id,
		Torre.nivelDoAndar(andar), l.monstros[1].vidaMax, tostring(Torre.moedasDoAndar(andar)), Torre.gemasDoAndar(andar)))
end
-- corrida: equipe superforte vence 6 andares e depois foge
-- garante um monstro na equipe
local Equipe = require(SRC.server.Servicos.Equipe)
if #p.equipe == 0 then
	local Monstros = require(SRC.shared.MonstrosAdapter)
	local uid = Equipe.adicionar(LOCAL, Monstros.sortearSpawn("Prado"), 10, false)
	if uid and #p.equipe == 0 then table.insert(p.equipe, uid) end
	p.lider = p.lider or uid
end
print("  equipe:", #p.equipe)
local m0, g0 = p.moedas, p.gemas
LOCAL:SetAttribute("EmBatalha", nil)
Torre.entrar(LOCAL)
local c = Torre._corrida(LOCAL)
confere("entrou na torre", c ~= nil)
if c then
	for _, m in ipairs(c.lado.monstros) do m.ataque = 1e7; m.vidaMax = 1e7; m.vida = 1e7 end
	local voltas = 0
	while Torre._corrida(LOCAL) and Torre._corrida(LOCAL).andar < 7 and voltas < 20000 do
		voltas += 1
		TICK(1)
	end
	confere("chegou no andar 7", Torre._corrida(LOCAL) and Torre._corrida(LOCAL).andar >= 7, voltas)
	-- foge no meio do andar 7
	for _ = 1, 30 do TICK(1) end
	game:GetService("ReplicatedStorage").Remotes.BatalhaFugir.OnServerEvent:Fire(LOCAL)
	for _ = 1, 30 do TICK(1) end
end
confere("corrida acabou depois de fugir", Torre._corrida(LOCAL) == nil)
confere("recorde salvo (>= 6)", p.torre and p.torre.melhor >= 6, p.torre and p.torre.melhor)
confere("ganhou moedas", p.moedas > m0, p.moedas - m0)
confere("ganhou gemas do guardião", p.gemas > g0, p.gemas - g0)
-- recarga
Torre.entrar(LOCAL)
confere("recarga impede entrar logo de novo", Torre._corrida(LOCAL) == nil)
-- Roda da Sorte
for _ = 1, 30 do TICK(1) end
p.roda.gratis = 0
local r1 = Roda.girar(LOCAL, false)
confere("giro grátis", r1.ok and r1.premio ~= nil, r1.premio and r1.premio.nome)
local r2 = Roda.girar(LOCAL, false)
confere("2º giro grátis bloqueado", not r2.ok and (r2.falta or 0) > 0, r2.falta)
p.gemas = 100
local r3 = Roda.girar(LOCAL, true)
confere("giro pago", r3.ok and p.gemas <= 75 + 250, p.gemas)
p.gemas = 3
local r4 = Roda.girar(LOCAL, true)
confere("giro pago sem gemas bloqueado", not r4.ok, r4.motivo)
-- distribuição do sorteio
local cont = {}
local rng = Random.new(5)
for _ = 1, 10000 do local i = Roda.sortear(rng) cont[i] = (cont[i] or 0) + 1 end
local txt = {}
for i, pr in ipairs(require(SRC.shared.Config).RODA.PREMIOS) do table.insert(txt, pr.nome .. "=" .. (cont[i] or 0)) end
print("  sorteio 10000x: " .. table.concat(txt, ", "))
print("falhas torre/roda:", falhas)
