-- Torre.lua — TORRE DOS DESAFIOS (masmorra de andares) no Prado
-- O jogador entra pelo portão (prompt "Torre") e luta andar por andar com a própria equipe.
-- A vida dos monstros NÃO volta toda entre os andares (só um pouco: Config.TORRE.CURA).
-- A cada 5 andares tem um GUARDIÃO (mais forte, dá gemas). Perdeu ou fugiu = a corrida acaba.
-- O andar mais alto vencido fica salvo em perfil.torre.melhor (conquista "Tower Climber" e ranking).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ilhas = require(Shared.Ilhas)
local Net = require(Shared.Net)
local Monstros = require(Shared.MonstrosAdapter)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)
local Equipe = require(script.Parent.Equipe)
local Batalha = require(script.Parent.Batalha)
local Interacoes = require(script.Parent.Interacoes)
local Estruturas = require(script.Parent.Estruturas)
local Missoes = require(script.Parent.Missoes)

local CFG = Config.TORRE
local Torre = {}
local corridas = {}   -- [player] = { andar, lado, moedas, gemas, melhorAntes }
local ultimaSaida = {} -- [player] = os.clock() do fim da última corrida

-- ilhas em ordem de dificuldade (pelo nível)
local PROGRESSAO = {}
for _, il in ipairs(Ilhas.lista) do table.insert(PROGRESSAO, il) end
table.sort(PROGRESSAO, function(a, b) return a.nivel < b.nivel end)

local function perfilTorre(p)
	if type(p.torre) ~= "table" then p.torre = { melhor = 0, corridas = 0 } end
	p.torre.melhor = tonumber(p.torre.melhor) or 0
	p.torre.corridas = tonumber(p.torre.corridas) or 0
	return p.torre
end
Torre.perfil = perfilTorre

function Torre.ehGuardiao(andar)
	return andar % CFG.GUARDIAO_CADA == 0
end

-- nível dos inimigos e de qual ilha eles vêm
function Torre.nivelDoAndar(andar)
	return math.clamp(math.floor(CFG.NIVEL_BASE + andar * CFG.NIVEL_POR_ANDAR), 1, Config.NIVEL_MAX)
end
function Torre.ilhaDoAndar(andar)
	local nivel = Torre.nivelDoAndar(andar)
	local escolhida = PROGRESSAO[1]
	for _, il in ipairs(PROGRESSAO) do
		if il.nivel <= nivel then escolhida = il end
	end
	return escolhida
end

-- prêmio em moedas por vencer um andar (antes dos bônus de passe/renascer)
function Torre.moedasDoAndar(andar)
	return math.floor(CFG.MOEDAS_BASE * CFG.MOEDAS_MULT ^ math.min(andar, CFG.ANDAR_MAX_PREMIO))
end
function Torre.gemasDoAndar(andar)
	if not Torre.ehGuardiao(andar) then return 0 end
	return math.min(CFG.GEMAS_MAX, 2 + math.floor(andar / CFG.GUARDIAO_CADA) * 2)
end

-- monta o lado inimigo de um andar
function Torre.inimigos(andar)
	local ilha = Torre.ilhaDoAndar(andar)
	local nivel = Torre.nivelDoAndar(andar)
	-- depois do nível máximo os monstros continuam ficando mais fortes
	local extra = 1 + math.max(0, andar - CFG.ANDAR_NIVEL_MAX) * CFG.FORCA_EXTRA_POR_ANDAR
	local lista = {}
	if Torre.ehGuardiao(andar) then
		local id = Monstros.sortearSpawn(ilha.id, 2)
		local n = math.min(Config.NIVEL_MAX, nivel + 2)
		local m = Batalha.monstroDeBatalha(id, n, Monstros.estagioPorNivel(n), true)
		m.nome = "Guardian " .. m.nome
		m.vidaMax = math.floor(m.vidaMax * CFG.GUARDIAO_VIDA * extra)
		m.vida = m.vidaMax
		m.ataque *= CFG.GUARDIAO_ATAQUE * extra
		m.defesa *= extra
		table.insert(lista, m)
	else
		local qtd = andar < 3 and 1 or (andar < 8 and 2 or 3)
		for _ = 1, qtd do
			local id = Monstros.sortearSpawn(ilha.id)
			local n = math.clamp(nivel + math.random(-1, 1), 1, Config.NIVEL_MAX)
			local m = Batalha.monstroDeBatalha(id, n, Monstros.estagioPorNivel(n), false)
			m.vidaMax = math.floor(m.vidaMax * extra)
			m.vida = m.vidaMax
			m.ataque *= extra
			m.defesa *= extra
			table.insert(lista, m)
		end
	end
	local nome = (Torre.ehGuardiao(andar) and "🛡️ Floor " or "🗼 Floor ") .. andar
	local cps = math.min(CFG.IA_CPS_MAX, CFG.IA_CPS_BASE + andar * CFG.IA_CPS_POR_ANDAR)
	return Batalha.ladoIA(nome, lista, cps)
end

-- cura um pouco a equipe entre um andar e outro (e levanta quem desmaiou)
local function curar(lado)
	for _, m in ipairs(lado.monstros) do
		m.vida = math.min(m.vidaMax, m.vida + math.floor(m.vidaMax * CFG.CURA))
		m.timer = 1.5
	end
	lado.ativo = 1
	lado.janela = { t = 0, n = 0 }
end

local function vivo(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return player.Parent and hum and hum.Health > 0
end

-- fim da corrida. soltar = true quando acaba na pausa entre andares (sem batalha para soltar o jogador)
local function encerrar(player, soltar)
	corridas[player] = nil
	ultimaSaida[player] = os.clock()
	if soltar and player.Parent then Batalha.descongelar(player) end
end

local lutarAndar -- (declarada antes para as duas funções se chamarem)

local function aoVencer(b, r)
	local player = b.A.jogador
	local c = corridas[player]
	local p = Dados.perfil(player)
	if not c or not p then return end
	local t = perfilTorre(p)
	local andar = c.andar
	local recorde = andar > t.melhor
	local moedas = Torre.moedasDoAndar(andar) * (recorde and CFG.BONUS_RECORDE or 1)
	local gemas = Torre.gemasDoAndar(andar) * (recorde and CFG.BONUS_RECORDE or 1)
	r.moedas = Economia.dar(player, "Moedas", moedas)
	if gemas > 0 then r.gemas = Economia.dar(player, "Gemas", gemas) end
	r.xp = math.floor(CFG.XP_POR_NIVEL * Torre.nivelDoAndar(andar))
	if recorde then t.melhor = andar end
	Missoes.contar(player, "andares")
	c.moedas += r.moedas or 0
	c.gemas += r.gemas or 0
	r.torre = { andar = andar, melhor = t.melhor, recorde = recorde }
end

local function aoTerminar(b, vencedor, motivo, recompensas)
	local player = b.A.jogador
	local c = corridas[player]
	if not c then return end
	local r = recompensas.A
	r.torre = r.torre or { andar = c.andar, melhor = perfilTorre(Dados.perfil(player) or {}).melhor }
	if vencedor == "A" and motivo == "nocaute" and player.Parent then
		-- próximo andar daqui a pouco, com a mesma equipe (vida que sobrou + um pouco de cura)
		b.continua = true
		r.torre.proximo = c.andar + 1
		local esperado = c.andar
		task.delay(CFG.PAUSA, function()
			local atual = corridas[player]
			if not atual or atual.andar ~= esperado then return end
			if not vivo(player) then encerrar(player, true) return end
			atual.andar += 1
			curar(atual.lado)
			lutarAndar(player)
		end)
	else
		r.torre.fimCorrida = true
		r.torre.totalMoedas = c.moedas
		r.torre.totalGemas = c.gemas
		r.torre.alcancado = c.andar - 1
		encerrar(player)
	end
	Dados.sujo(player)
end

lutarAndar = function(player)
	local c = corridas[player]
	if not c or not Estruturas.torre then return end
	local ladoB = Torre.inimigos(c.andar)
	local guardiao = Torre.ehGuardiao(c.andar)
	Batalha.comecar("Torre", c.lado, ladoB, Estruturas.torre.arena, nil, {
		aoVencer = aoVencer,
		aoTerminar = aoTerminar,
		info = { andar = c.andar, guardiao = guardiao, melhor = c.melhorAntes },
	})
end

function Torre.entrar(player)
	if corridas[player] or Batalha.ocupado(player) or not vivo(player) then return end
	if not Estruturas.torre then return end
	local saida = ultimaSaida[player]
	if saida and os.clock() - saida < CFG.RECARGA then
		Economia.aviso(player, ("Tower Keeper: \"Catch your breath! Come back in %ds.\""):format(math.ceil(CFG.RECARGA - (os.clock() - saida))), "erro")
		return
	end
	local p = Dados.perfil(player)
	local lado = p and Batalha.ladoJogador(player)
	if not lado then
		Economia.aviso(player, "You need a monster on your team to enter the tower!", "erro")
		return
	end
	local t = perfilTorre(p)
	t.corridas += 1
	corridas[player] = { andar = 1, lado = lado, moedas = 0, gemas = 0, melhorAntes = t.melhor }
	lutarAndar(player)
end

function Torre._corrida(player) return corridas[player] end -- para os testes (tools/checar/teste_torre.lua)

function Torre.emCorrida(player)
	return corridas[player] ~= nil
end

function Torre.iniciar()
	Interacoes.registrar("Torre", function(player)
		Torre.entrar(player)
	end)
	Players.PlayerRemoving:Connect(function(pl)
		corridas[pl] = nil
		ultimaSaida[pl] = nil
	end)
	Dados.aoCarregar.Event:Connect(function(player, p)
		perfilTorre(p)
	end)
end

return Torre
