--[[
	Monstros  (ReplicatedStorage.Shared.Monstros)

	API única para o resto do jogo. Servidor e cliente podem usar.

		local Monstros = require(ReplicatedStorage.Shared.Monstros)

		Monstros.lista                         -- {ids} de todos os monstros (na ordem do mapa)
		Monstros.get(id)                       -- tabela do monstro (ver MonsterData)
		Monstros.nome(id, estagio)             -- nome no estágio
		Monstros.daArea(areaId, incluirChefe)  -- {ids} da ilha
		Monstros.statsNoNivel(id, nivel, estagio, brilhante) -> {vida, ataque, defesa, velocidade}
		Monstros.habilidadesDisponiveis(id, estagio) -> {tabelas de Habilidades}
		Monstros.podeEvoluir(id, nivel, estagioAtual) -> bool, custo {moedas, gemas}
		Monstros.xpParaNivel(nivel)
		Monstros.vantagem(elemAtacante, elemDefensor) -> 1.5 | 1 | 0.75
		Monstros.calcularDano(habilidade, atacante, defensor) -> dano, mult
		Monstros.sortearSpawn(areaId, sorte, rng) -> id      (sorte 1 = normal, 2 = passe de sorte...)
		Monstros.sortearBrilhante(sorte, rng) -> bool
		Monstros.nivelSelvagem(areaId, rng) -> nível
		Monstros.pontosDeCaptura(id, rng) -> regras da captura + pontos para clicar
		Monstros.recompensaCaptura(id, nivel) -> {moedas, xp}

		Monstros.Data, Monstros.Habilidades, Monstros.Bosses   -- módulos crus
		Monstros.Builder, Monstros.BossBuilder                  -- construtores de modelo
		Monstros.NIVEL_EVOLUCAO, Monstros.RARIDADES, Monstros.ELEMENTOS, Monstros.AREAS
]]

local Data = require(script.MonsterData)
local Habilidades = require(script.Habilidades)
local Bosses = require(script.BossData)

local Monstros = {}

Monstros.Data = Data
Monstros.Habilidades = Habilidades
Monstros.Bosses = Bosses
Monstros.NIVEL_EVOLUCAO = Data.NIVEL_EVOLUCAO
Monstros.NIVEL_MAX = Data.NIVEL_MAX
Monstros.RARIDADES = Data.RARIDADES
Monstros.ORDEM_RARIDADE = Data.ORDEM_RARIDADE
Monstros.ELEMENTOS = Data.ELEMENTOS
Monstros.AREAS = Data.AREAS

-- Os builders só funcionam onde existe Instance (no jogo). Carregados sob demanda
-- para que este módulo também possa ser usado em testes fora do Roblox.
setmetatable(Monstros, {
	__index = function(t, k)
		if k == "Builder" then
			local m = require(script.MonsterBuilder)
			rawset(t, k, m)
			return m
		elseif k == "BossBuilder" then
			local m = require(script.BossBuilder)
			rawset(t, k, m)
			return m
		end
		return nil
	end,
})

---------------------------------------------------------------------
-- ÍNDICES
---------------------------------------------------------------------
local porId = {}
local porArea = {}
Monstros.lista = {}

for _, m in ipairs(Data.LISTA) do
	assert(not porId[m.id], "Monstro repetido: " .. m.id)
	assert(Data.RARIDADES[m.raridade], "Raridade inválida em " .. m.id)
	assert(Data.ELEMENTOS[m.elemento], "Elemento inválido em " .. m.id)
	for _, h in ipairs(m.habilidades) do
		assert(Habilidades.LISTA[h], "Habilidade inexistente '" .. h .. "' em " .. m.id)
	end
	if m.spawnavel == nil then m.spawnavel = true end
	m.escala = m.escala or 1
	porId[m.id] = m
	porArea[m.area] = porArea[m.area] or {}
	table.insert(porArea[m.area], m)
	table.insert(Monstros.lista, m.id)
end

local areaPorId = {}
for _, a in ipairs(Data.AREAS) do areaPorId[a.id] = a end

local function rand(rng, a, b)
	if rng then
		if a then return rng:NextInteger(a, b) end
		return rng:NextNumber()
	end
	if a then return math.random(a, b) end
	return math.random()
end

---------------------------------------------------------------------
-- CONSULTAS
---------------------------------------------------------------------
function Monstros.get(id)
	return porId[id]
end

function Monstros.nome(id, estagio)
	local m = porId[id]
	if not m then return "???" end
	return m.nomes[math.clamp(estagio or 1, 1, #m.nomes)]
end

function Monstros.daArea(areaId, incluirChefe)
	local ids = {}
	for _, m in ipairs(porArea[areaId] or {}) do
		if m.spawnavel or incluirChefe then table.insert(ids, m.id) end
	end
	return ids
end

function Monstros.area(areaId)
	return areaPorId[areaId]
end

function Monstros.xpParaNivel(nivel)
	return Data.xpParaNivel(nivel)
end

---------------------------------------------------------------------
-- STATUS E EVOLUÇÃO
---------------------------------------------------------------------
function Monstros.statsNoNivel(id, nivel, estagio, brilhante)
	local m = porId[id]
	assert(m, "Monstro inexistente: " .. tostring(id))
	nivel = math.clamp(nivel or 1, 1, Data.NIVEL_MAX)
	estagio = math.clamp(estagio or 1, 1, 3)
	local mult = (1 + (nivel - 1) * Data.CRESCIMENTO_NIVEL)
		* Data.MULT_ESTAGIO[estagio]
		* Data.RARIDADES[m.raridade].mult
		* (brilhante and Data.MULT_BRILHANTE or 1)
	return {
		vida = math.floor(m.base.vida * mult),
		ataque = math.floor(m.base.ataque * mult),
		defesa = math.floor(m.base.defesa * mult),
		velocidade = math.floor(m.base.velocidade * (1 + (nivel - 1) * 0.02) * Data.MULT_ESTAGIO[estagio] ^ 0.5),
	}
end

-- Golpes liberados: 1 e 2 no estágio 1, o 3º no estágio 2, o 4º no estágio 3
function Monstros.habilidadesDisponiveis(id, estagio)
	local m = porId[id]
	local qtd = ({ 2, 3, 4 })[math.clamp(estagio or 1, 1, 3)]
	local lista = {}
	for i = 1, math.min(qtd, #m.habilidades) do
		table.insert(lista, Habilidades.LISTA[m.habilidades[i]])
	end
	return lista
end

function Monstros.custoEvolucao(id, estagioAlvo)
	local m = porId[id]
	local c = Data.RARIDADES[m.raridade].evolucao[estagioAlvo - 1]
	return c and { moedas = c.moedas, gemas = c.gemas } or nil
end

function Monstros.podeEvoluir(id, nivel, estagioAtual)
	if estagioAtual >= 3 then return false, nil end
	local alvo = estagioAtual + 1
	return nivel >= Data.NIVEL_EVOLUCAO[alvo], Monstros.custoEvolucao(id, alvo)
end

---------------------------------------------------------------------
-- BATALHA
---------------------------------------------------------------------
function Monstros.vantagem(atacante, defensor)
	for _, e in ipairs(Data.FORTE[atacante] or {}) do
		if e == defensor then return Data.MULT_FORTE end
	end
	for _, e in ipairs(Data.FORTE[defensor] or {}) do
		if e == atacante then return Data.MULT_FRACO end
	end
	return 1
end

-- atacante/defensor = {ataque, defesa, elemento}. Retorna dano (inteiro >= 1) e multiplicador de elemento.
function Monstros.calcularDano(habilidade, atacante, defensor, rng)
	if habilidade.poder <= 0 then return 0, 1 end
	local mult = Monstros.vantagem(habilidade.elemento, defensor.elemento)
	-- bônus por usar golpe do próprio elemento
	if habilidade.elemento == atacante.elemento then mult *= 1.2 end
	local variacao = 0.9 + rand(rng) * 0.2
	local dano = habilidade.poder * (atacante.ataque / math.max(1, defensor.defesa)) * 0.5 * mult * variacao
	return math.max(1, math.floor(dano)), mult
end

---------------------------------------------------------------------
-- SPAWN NO MAPA
---------------------------------------------------------------------
local indiceRaridade = {}
for i, r in ipairs(Data.ORDEM_RARIDADE) do indiceRaridade[r] = i end

-- sorte > 1 aumenta a chance das raridades altas (passe de Sorte, poções...)
function Monstros.sortearSpawn(areaId, sorte, rng)
	sorte = sorte or 1
	local candidatos = porArea[areaId]
	assert(candidatos, "Área inexistente: " .. tostring(areaId))
	local total, pesos = 0, {}
	for _, m in ipairs(candidatos) do
		if m.spawnavel then
			local tier = indiceRaridade[m.raridade] - 1
			local p = Data.RARIDADES[m.raridade].peso * (sorte ^ tier)
			table.insert(pesos, { m.id, p })
			total += p
		end
	end
	local r = rand(rng) * total
	for _, par in ipairs(pesos) do
		r -= par[2]
		if r <= 0 then return par[1] end
	end
	return pesos[#pesos][1]
end

function Monstros.sortearBrilhante(sorte, rng)
	return rand(rng) < Data.CHANCE_BRILHANTE * (sorte or 1)
end

function Monstros.nivelSelvagem(areaId, rng)
	local a = areaPorId[areaId]
	return rand(rng, a.nivel[1], a.nivel[2])
end

---------------------------------------------------------------------
-- CAPTURA
-- Retorna:
-- {
--   quantidade = 5,       -- pontos certos a clicar (em sequência)
--   tempo      = 6,       -- segundos para clicar todos
--   tamanho    = 0.8,     -- tamanho do alvo (1 = normal; use p/ escalar o BillboardGui)
--   movem      = true,    -- se true, o ponto anda devagar pela parte do corpo
--   erros      = 2,       -- cliques fora permitidos
--   pontos     = { {parte = "Cabeca", offset = Vector3 (de -0.5 a 0.5, relativo ao tamanho da parte)}, ... }
-- }
-- As partes existem em todo modelo do MonsterBuilder (ver MonsterBuilder.PARTES_CAPTURA).
---------------------------------------------------------------------
local PARTES_POR_FORMA = {
	bipede = { "Cabeca", "Corpo", "BracoE", "BracoD", "PernaE", "PernaD" },
	quadrupede = { "Cabeca", "Corpo", "BracoE", "BracoD", "PernaE", "PernaD" },
	blob = { "Cabeca", "Corpo", "BracoE", "BracoD", "PernaE", "PernaD" },
	voador = { "Cabeca", "Corpo", "AsaE", "AsaD", "PernaE", "PernaD" },
	peixe = { "Cabeca", "Corpo", "BracoE", "BracoD", "Cauda" },
	objeto = { "Cabeca", "Corpo", "BracoE", "BracoD", "PernaE", "PernaD" },
}
Monstros.PARTES_POR_FORMA = PARTES_POR_FORMA

function Monstros.pontosDeCaptura(id, rng)
	local m = porId[id]
	assert(m, "Monstro inexistente: " .. tostring(id))
	local base = Data.RARIDADES[m.raridade].captura
	local regras = {
		quantidade = base.pontos,
		tempo = base.tempo,
		tamanho = base.tamanho,
		movem = base.movem,
		erros = base.erros,
		pontos = {},
	}
	if m.captura then -- ajuste opcional por monstro
		for k, v in pairs(m.captura) do regras[k] = v end
	end
	local partes = PARTES_POR_FORMA[m.forma] or PARTES_POR_FORMA.bipede
	local ultima
	for i = 1, regras.quantidade do
		local parte
		repeat
			parte = partes[rand(rng, 1, #partes)]
		until parte ~= ultima or #partes == 1
		ultima = parte
		regras.pontos[i] = {
			parte = parte,
			offset = Vector3.new(rand(rng) - 0.5, rand(rng) - 0.5, -0.5), -- -0.5 em Z = frente da parte
		}
	end
	return regras
end

function Monstros.recompensaCaptura(id, nivel)
	local m = porId[id]
	local r = Data.RARIDADES[m.raridade].recompensa
	local mult = 1 + ((nivel or 1) - 1) * 0.05
	return { moedas = math.floor(r.moedas * mult), xp = math.floor(r.xp * mult) }
end

---------------------------------------------------------------------
-- CHEFES (atalhos)
---------------------------------------------------------------------
function Monstros.chefe(id)
	return Bosses.get(id)
end

function Monstros.chefeDaArea(areaId)
	return Bosses.daArea(areaId)
end

-- validação dos chefes
for _, c in ipairs(Bosses.LISTA) do
	for _, f in ipairs(c.fases) do
		for _, h in ipairs(f.habilidades) do
			assert(Habilidades.LISTA[h], "Habilidade inexistente '" .. h .. "' no chefe " .. c.id)
		end
		for _, a in ipairs(f.ataquesArea) do
			assert(Bosses.ATAQUES_AREA[a], "Ataque de área inexistente '" .. a .. "' no chefe " .. c.id)
		end
		if f.invocar then
			assert(porId[f.invocar.monstro], "Invocação inexistente no chefe " .. c.id)
		end
	end
	for _, d in ipairs(c.recompensas.drops) do
		assert(porId[d.monstro], "Drop inexistente '" .. d.monstro .. "' no chefe " .. c.id)
	end
end

return Monstros
