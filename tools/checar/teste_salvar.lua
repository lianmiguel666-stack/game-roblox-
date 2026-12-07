-- entra, ganha coisas, sai, entra de novo e confere se voltou tudo
local Dados = require(SRC.server.Servicos.Dados)
local Equipe = require(SRC.server.Servicos.Equipe)
local Pl = game:GetService("Players")
local function tick(n) for _ = 1, n do TICK(1) end end
local pj = NOVO_JOGADOR("Salvador", 3003)
pj.Parent = Pl; table.insert(PLAYERS, pj); Pl.PlayerAdded:Fire(pj); tick(30)
local p = Dados.perfil(pj)
assert(p, "perfil não carregou")
p.moedas = 12345; p.gemas = 678
local Monstros = require(SRC.shared.MonstrosAdapter)
local id = Monstros.lista()[1]
local uid = Equipe.adicionar(pj, id, 20, true)
p.monstros[uid].xp = 33
p.monstros[uid].apelido = "Zé"
p.codigos.TESTE = true
p.asaDelta = true
p.boosts.Sorte = os.time() + 600
local antes = {}
for k, v in pairs(p.monstros) do antes[k] = v end
-- sai
for i, x in ipairs(PLAYERS) do if x == pj then table.remove(PLAYERS, i) break end end
Pl.PlayerRemoving:Fire(pj); pj.Parent = nil; tick(30)
local salvo = BANCO["u_3003"]
print("salvo no banco:", salvo ~= nil, "trava solta:", salvo and salvo._sessao == nil)
-- entra de novo (servidor novo)
local pj2 = NOVO_JOGADOR("Salvador", 3003)
pj2.Parent = Pl; table.insert(PLAYERS, pj2); Pl.PlayerAdded:Fire(pj2); tick(30)
local q = Dados.perfil(pj2)
local m = q and q.monstros[uid]
print("moedas", q.moedas, "gemas", q.gemas, "asaDelta", q.asaDelta, "codigo", q.codigos.TESTE, "boost", q.boosts.Sorte ~= nil)
print("monstro", m and m.id, "nivel", m and m.nivel, "xp", m and m.xp, "estagio", m and m.estagio, "dourado", m and m.brilhante, "apelido", m and m.apelido)
print("na equipe", table.find(q.equipe, uid) ~= nil, "lider", q.lider, "colecao", q.colecao[id])
