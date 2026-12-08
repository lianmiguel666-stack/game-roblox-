-- Config.lua  (ReplicatedStorage.Shared.Config)
-- TODOS os números do jogo ficam aqui. Servidor e cliente leem este arquivo.
-- ▶ Para ligar os GAME PASSES e PRODUTOS, troque os "id = 0" pelos ids criados no Creator Hub (veja o README).

local Config = {}

Config.NOME_JOGO = "Monster CLICK"
Config.VERSAO_DADOS = "IlhasBrainrot_v1" -- mude para zerar o progresso de todos (cuidado!)

---------------------------------------------------------------------
-- CLIQUE / EVOLUÇÃO
---------------------------------------------------------------------
Config.CLIQUES_POR_SEGUNDO_MAX = 16      -- anti auto-clicker externo
Config.MOEDAS_BASE_CLIQUE = 1
Config.XP_BASE_CLIQUE = 1
Config.XP_EQUIPE_FRACAO = 0.4            -- monstros equipados (não-líder) ganham 40% do XP
Config.NIVEL_MAX = 100
Config.EVOLUCAO_PADRAO = { [2] = 15, [3] = 35 } -- usado se o módulo Monstros não definir

function Config.xpParaNivel(nivel: number): number
	return math.floor(12 * 1.13 ^ (nivel - 1) + nivel * 4)
end

Config.CRITICO_BASE = 0.05   -- 5%
Config.CRITICO_MULT = 5

---------------------------------------------------------------------
-- EQUIPE
---------------------------------------------------------------------
Config.EQUIPE_MAX = 3
Config.EQUIPE_MAX_PASSE = 5
Config.INVENTARIO_MAX = 150

---------------------------------------------------------------------
-- UPGRADES (custo no nível N = base * mult ^ N)
---------------------------------------------------------------------
Config.UPGRADES = {
	{ chave = "Forca",   nome = "Strong Click",   icone = "👆", moeda = "Moedas", base = 25,  mult = 1.42, max = 60, desc = "+1 base coin per click" },
	{ chave = "Treino",  nome = "Heavy Training",  icone = "🏋️", moeda = "Moedas", base = 40,  mult = 1.45, max = 50, desc = "+1 XP per click (evolve faster)" },
	{ chave = "Critico", nome = "Critical Hit",  icone = "💥", moeda = "Moedas", base = 120, mult = 1.55, max = 25, desc = "+1% chance of a 5x click" },
	{ chave = "Auto",    nome = "Auto-click",    icone = "🤖", moeda = "Gemas",  base = 5,   mult = 1.6,  max = 15, desc = "+1 automatic click per second" },
	{ chave = "Sorte",   nome = "Luck",          icone = "🍀", moeda = "Gemas",  base = 8,   mult = 1.7,  max = 10, desc = "+5% catch chance and better eggs" },
	{ chave = "Garra",   nome = "Battle Claw", icone = "⚔️", moeda = "Gemas", base = 6,  mult = 1.65, max = 20, desc = "+5% damage in battles" },
}

function Config.upgrade(chave: string)
	for _, u in ipairs(Config.UPGRADES) do
		if u.chave == chave then return u end
	end
	return nil
end

function Config.custoUpgrade(u, nivelAtual: number): number
	return math.floor(u.base * u.mult ^ nivelAtual)
end

---------------------------------------------------------------------
-- RENASCER (rebirth)
---------------------------------------------------------------------
Config.RENASCER_CUSTO_BASE = 100000
Config.RENASCER_CUSTO_MULT = 3
Config.RENASCER_BONUS = 0.5 -- +50% moedas por renascimento
function Config.custoRenascer(renascimentos: number): number
	return math.floor(Config.RENASCER_CUSTO_BASE * Config.RENASCER_CUSTO_MULT ^ renascimentos)
end
function Config.gemasRenascer(renascimentos: number): number
	return 15 + renascimentos * 10
end

---------------------------------------------------------------------
-- OVOS (um por ilha; custo cresce por ilha)
---------------------------------------------------------------------
Config.OVO_CUSTO_BASE = 150
Config.OVO_CUSTO_MULT = 3.2
Config.CHANCE_BRILHANTE = 1 / 80   -- monstro brilhante (shiny)

---------------------------------------------------------------------
-- CAPTURA
---------------------------------------------------------------------
Config.CAPTURA_DISTANCIA = 22
Config.CAPTURA_PADRAO = {        -- usado se o módulo Monstros não informar
	Comum    = { pontos = 4, tempo = 1.4, tamanho = 90, minimo = 3 },
	Incomum  = { pontos = 5, tempo = 1.25, tamanho = 80, minimo = 4 },
	Raro     = { pontos = 6, tempo = 1.1, tamanho = 72, minimo = 5 },
	Epico    = { pontos = 7, tempo = 0.95, tamanho = 64, minimo = 6 },
	Lendario = { pontos = 8, tempo = 0.85, tamanho = 56, minimo = 7 },
	Mitico   = { pontos = 10, tempo = 0.75, tamanho = 50, minimo = 9 },
	Secreto  = { pontos = 10, tempo = 0.7, tamanho = 45, minimo = 10 },
}

Config.RARIDADES = {
	Comum    = { nome = "Common",    cor = Color3.fromRGB(190, 190, 200), ordem = 1 },
	Incomum  = { nome = "Uncommon",  cor = Color3.fromRGB(90, 220, 110),  ordem = 2 },
	Raro     = { nome = "Rare",     cor = Color3.fromRGB(70, 160, 255),  ordem = 3 },
	Epico    = { nome = "Epic",    cor = Color3.fromRGB(190, 90, 255),  ordem = 4 },
	Lendario = { nome = "Legendary", cor = Color3.fromRGB(255, 190, 40),  ordem = 5 },
	Mitico   = { nome = "Mythic",   cor = Color3.fromRGB(255, 70, 120),  ordem = 6 },
	Secreto  = { nome = "Secret",  cor = Color3.fromRGB(30, 30, 30),    ordem = 7 },
}

Config.ELEMENTOS = {
	Fogo     = { nome = "Fire", icone = "🔥", cor = Color3.fromRGB(255, 110, 40) },
	Agua     = { nome = "Water", icone = "💧", cor = Color3.fromRGB(60, 160, 255) },
	Planta   = { nome = "Plant", icone = "🌿", cor = Color3.fromRGB(80, 210, 90) },
	Gelo     = { nome = "Ice", icone = "❄️", cor = Color3.fromRGB(150, 230, 255) },
	Eletrico = { nome = "Electric", icone = "⚡", cor = Color3.fromRGB(255, 225, 50) },
	Sombra   = { nome = "Shadow", icone = "🌑", cor = Color3.fromRGB(140, 80, 200) },
	Terra    = { nome = "Earth", icone = "🪨", cor = Color3.fromRGB(170, 120, 70) },
	Normal   = { nome = "Normal", icone = "⭐", cor = Color3.fromRGB(230, 230, 230) },
}

---------------------------------------------------------------------
-- BATALHA
---------------------------------------------------------------------
Config.BATALHA = {
	TICK = 0.1,
	DURACAO_MAX = 150,
	CLIQUES_SEG_MAX = 12,
	ENERGIA_POR_CLIQUE = 2,
	DANO_CLIQUE = 0.10,      -- cada clique = 10% do ataque
	DANO_ESPECIAL = 3.2,     -- especial = 320% do ataque
	COOLDOWN_TREINADOR = 60,
	COOLDOWN_CHEFE = 120,
	CONVITE_PVP_TEMPO = 15,
	MULT_VIDA_CHEFE = 0.15,  -- os chefes do módulo Monstros têm muita vida; aqui a luta é 1 contra a equipe
	MULT_ATAQUE_CHEFE = 1.4,
}

---------------------------------------------------------------------
-- BAÚS e DIÁRIO
---------------------------------------------------------------------
Config.BAU_INTERVALO = 90     -- segundos entre baús novos por ilha
Config.BAU_MAX_POR_ILHA = 3
Config.BAU_CASTELO_INTERVALO = 240 -- segundos para o Baú Dourado voltar no topo de cada castelo

-- Chão de blocos (Servicos/Blocos.lua) e Pincel (pinta e quebra)
Config.BLOCOS = {
	TAMANHO = 8,         -- largura de cada bloco do chão (studs)
	ALTURA = 4,          -- altura de cada degrau (4 dá para subir pulando)
	JUNTAR = 8,          -- blocos iguais vizinhos viram 1 peça de até 8x8 (menos peças = menos lag)
	VOLTA_SEGUNDOS = 90, -- o bloco quebrado volta sozinho depois disso
	FUNDO_MAX = 3,       -- quantos blocos dá para cavar para baixo do chão original
	ALCANCE = 22,        -- distância máxima (studs) do jogador até o bloco
	INTERVALO = 0.22,    -- tempo mínimo entre uma batida e outra
	INTERVALO_PINTAR = 0.12, -- tempo mínimo entre uma pincelada e outra
}
-- cores do Pincel (a última opção do jogo é a borracha, que devolve a cor original)
Config.CORES_PINCEL = {
	{ nome = "Red", cor = Color3.fromRGB(240, 70, 70) },
	{ nome = "Orange",  cor = Color3.fromRGB(255, 150, 40) },
	{ nome = "Yellow",  cor = Color3.fromRGB(255, 215, 50) },
	{ nome = "Green",    cor = Color3.fromRGB(80, 205, 80) },
	{ nome = "Cyan",    cor = Color3.fromRGB(70, 220, 230) },
	{ nome = "Blue",     cor = Color3.fromRGB(60, 130, 255) },
	{ nome = "Purple",     cor = Color3.fromRGB(150, 90, 255) },
	{ nome = "Pink",     cor = Color3.fromRGB(255, 110, 190) },
	{ nome = "Brown",   cor = Color3.fromRGB(140, 90, 55) },
	{ nome = "White",   cor = Color3.fromRGB(245, 245, 245) },
	{ nome = "Black",    cor = Color3.fromRGB(35, 30, 45) },
}
Config.DIARIO = { -- recompensa por dia seguido (repete o último)
	{ moedas = 200,  gemas = 5 },
	{ moedas = 500,  gemas = 8 },
	{ moedas = 1000, gemas = 12 },
	{ moedas = 2500, gemas = 15 },
	{ moedas = 5000, gemas = 20 },
	{ moedas = 8000, gemas = 25 },
	{ moedas = 15000, gemas = 50 },
}

---------------------------------------------------------------------
-- EVENTOS AO VIVO (Shared/Eventos.lua): 2x moedas, 2x XP, brilhantes, gemas
---------------------------------------------------------------------
Config.EVENTOS = {
	PERIODO_MIN = 30,           -- começa um evento a cada 30 minutos (no relógio: :00 e :30)
	DURACAO_MIN = 8,            -- cada evento dura 8 minutos
	FIM_DE_SEMANA_MOEDAS = 1.5, -- sábado e domingo: +50% de moedas o dia todo
}

---------------------------------------------------------------------
-- FUSÃO: junta 3 monstros iguais (o escolhido + 2 cópias) num só, mais forte
---------------------------------------------------------------------
Config.FUSAO = {
	COPIAS = 2,              -- quantas cópias da mesma espécie são usadas
	ESTRELAS_MAX = 5,        -- cada fusão dá 1 estrela ★ (máximo 5)
	BONUS_ESTRELA = 0.15,    -- cada estrela = +15% de moedas por clique quando o monstro é o líder
	NIVEIS_BASE = 3,         -- níveis ganhos sempre
	NIVEIS_POR_COPIA = 1 / 3, -- + 1 nível a cada 3 níveis das cópias usadas
	PRECO_POR_NIVEL = 60,    -- moedas = nível do monstro x isto x (estrelas + 1)
	CHANCE_BRILHANTE = 0.08, -- 8% de chance da fusão deixar o monstro brilhante ✨
}

---------------------------------------------------------------------
-- TORRE DOS DESAFIOS (Servicos/Torre.lua): masmorra de andares no Prado
---------------------------------------------------------------------
Config.TORRE = {
	RECARGA = 30,             -- segundos de espera depois que a corrida acaba
	PAUSA = 4.2,              -- segundos entre um andar e outro
	CURA = 0.35,              -- entre andares cada monstro recupera 35% da vida (desmaiado volta também)
	GUARDIAO_CADA = 5,        -- andar 5, 10, 15... tem um Guardião
	GUARDIAO_VIDA = 2.0,      -- vida do Guardião (x)
	GUARDIAO_ATAQUE = 1.2,    -- ataque do Guardião (x)
	NIVEL_BASE = 2,           -- nível dos inimigos = NIVEL_BASE + andar x NIVEL_POR_ANDAR
	NIVEL_POR_ANDAR = 1.6,
	ANDAR_NIVEL_MAX = 62,     -- depois deste andar o nível não sobe mais, mas a força sim:
	FORCA_EXTRA_POR_ANDAR = 0.04,
	IA_CPS_BASE = 1.5, IA_CPS_POR_ANDAR = 0.12, IA_CPS_MAX = 8, -- cliques por segundo do inimigo
	MOEDAS_BASE = 80, MOEDAS_MULT = 1.13, ANDAR_MAX_PREMIO = 80, -- moedas por andar vencido
	GEMAS_MAX = 30,           -- gemas do Guardião = 2 + 2 a cada 5 andares (até 30)
	BONUS_RECORDE = 2,        -- andar vencido pela 1ª vez = prêmio em dobro
	XP_POR_NIVEL = 12,        -- XP para cada monstro da equipe = isto x nível do andar
}

---------------------------------------------------------------------
-- RODA DA SORTE (Servicos/Roda.lua): 1 giro grátis a cada X horas, giro extra com gemas
-- "peso" = chance relativa. "moedasMin" = valor em minutos de cliques (cresce com o jogador).
---------------------------------------------------------------------
Config.RODA = {
	HORAS_GRATIS = 4,
	PRECO_GEMAS = 25,
	PREMIOS = {
		{ nome = "Coins",      icone = "🪙", cor = Color3.fromRGB(255, 205, 60),  peso = 30, moedasMin = 3 },
		{ nome = "Gems",       icone = "💎", cor = Color3.fromRGB(80, 200, 255),  peso = 22, gemas = 15 },
		{ nome = "Big Coins",  icone = "💰", cor = Color3.fromRGB(255, 150, 40),  peso = 14, moedasMin = 10 },
		{ nome = "2x Coins",   icone = "⚡", cor = Color3.fromRGB(255, 240, 90),  peso = 12, boost = "Moedas2x", minutos = 15 },
		{ nome = "Gem Pile",   icone = "💎", cor = Color3.fromRGB(150, 110, 255), peso = 9,  gemas = 50 },
		{ nome = "2x Luck",    icone = "🍀", cor = Color3.fromRGB(90, 220, 110),  peso = 8,  boost = "Sorte2x", minutos = 15 },
		{ nome = "Mega Coins", icone = "👑", cor = Color3.fromRGB(255, 90, 140),  peso = 4,  moedasMin = 40 },
		{ nome = "JACKPOT",    icone = "🎰", cor = Color3.fromRGB(255, 60, 60),   peso = 1,  gemas = 250 },
	},
}

---------------------------------------------------------------------
-- BARCO
---------------------------------------------------------------------
Config.BARCO_VELOCIDADE = 90
Config.BARCO_VELOCIDADE_VIP = 135
Config.BARCO_TEMPO_PARADO = 120 -- barco sem ninguém pilotando volta para o porto depois disso (segundos)
Config.BARCO_TEMPO_LONGE = 20   -- ...ou bem antes, se o dono já foi para longe dele

---------------------------------------------------------------------
-- GAME PASSES  ▶ troque id = 0 pelo id do passe (Creator Hub > seu jogo > Monetização > Passes)
-- O "preco" aqui é só o que aparece se o Roblox não responder. O preço que o jogador PAGA
-- é o do Creator Hub, e a loja lê esse preço sozinha. Para mudar o preço, mude lá também.
-- Preços iguais aos que o Lian colocou no Creator Hub (dez/2026).
---------------------------------------------------------------------
Config.PASSES = {
	{ chave = "VIP",          id = 2107259973, nome = "VIP",             icone = "👑", preco = 169, desc = "+50% coins, +25% gems, turbo boat and VIP tag" },
	{ chave = "Cliques2x",    id = 2109298511, nome = "2x Clicks",      icone = "✌️", preco = 85, desc = "Every click gives double coins and XP" },
	{ chave = "AutoClique",   id = 2107278020, nome = "Auto-click Pro", icone = "🤖", preco = 115, desc = "+4 automatic clicks per second" },
	{ chave = "EquipeExtra",  id = 2107433587, nome = "+2 Team Slots",    icone = "🧩", preco = 139, desc = "Bring 5 monsters on your team instead of 3" },
	{ chave = "CapturaFacil", id = 2108956690, nome = "Easy Catch",   icone = "🎯", preco = 105, desc = "Bigger targets and more time to catch" },
	{ chave = "SorteDupla",   id = 2105424041, nome = "Double Luck",     icone = "🍀", preco = 129, desc = "2x chance of shiny and rare monsters from eggs" },
	{ chave = "AsaDelta",     id = 2109322969, nome = "Rainbow Hang Glider", icone = "🪂", preco = 75, desc = "Get the hang glider right away, rainbow colored and 40% faster" },
	{ chave = "Apoiador",     id = 2109598914, nome = "Support the Creators", icone = "💖", preco = 29, desc = "Help the people who make the game! 💖 Supporter tag, +20% coins and +10% gems" },
	{ chave = "Velocidade",   id = 2109364991, nome = "Turbo Sneakers",     icone = "👟", preco = 59,  desc = "Run 35% faster and jump higher" },
}

-- Contas que ganham TODOS os passes de graça. O dono do jogo (game.CreatorId) já ganha
-- automaticamente; coloque aqui outros UserIds se quiser (ex.: { 12345678 }).
Config.DONOS_EXTRAS = {}

-- ADMINS: o dono do jogo já é admin. Coloque aqui o UserId de quem mais pode usar os
-- comandos (/dar, /banir, /kick...). Ex.: Config.ADMINS = { 12345678 }
Config.ADMINS = {}

-- ASA DELTA (aperte F no ar para abrir)
Config.ASA_DELTA_PRECO = 2500        -- moedas
Config.ASA_VELOCIDADE = 52           -- velocidade para frente
Config.ASA_VELOCIDADE_PASSE = 1.4    -- multiplicador do passe Asa Delta Arco-íris

-- PARKOUR (moedas nas torres de cada ilha)
Config.PARKOUR_MOEDA_BASE = 12       -- moedas por moedinha na 1ª ilha (cresce por ilha)
Config.PARKOUR_RECARGA = 45          -- segundos para a mesma moedinha voltar
Config.PARKOUR_TOPO_RECARGA = 300    -- segundos para pegar o prêmio do topo de novo

-- TROCA ENTRE JOGADORES
Config.TROCA = {
	MAX_MONSTROS = 6,        -- monstros por lado
	CONTAGEM = 3,            -- segundos de espera antes do "Confirmar" liberar
	CONVITE_TEMPO = 20,      -- segundos para aceitar o convite
	RECARGA_CONVITE = 8,     -- segundos entre convites
	DISTANCIA = 20,          -- distância para pedir troca
}

-- ESPAÇO
Config.GRAVIDADE_ESPACO = 60         -- gravidade nas ilhas espaciais (normal = 196.2)

function Config.passe(chave: string)
	for _, p in ipairs(Config.PASSES) do
		if p.chave == chave then return p end
	end
	return nil
end

---------------------------------------------------------------------
-- PRODUTOS (compras repetíveis) ▶ troque id = 0 pelo id do Developer Product
-- (o preço também é definido no Creator Hub, igual aos passes)
---------------------------------------------------------------------
Config.PRODUTOS = {
	{ chave = "Gemas100",  id = 0, nome = "Handful of Gems", icone = "💎", gemas = 100,  preco = 19 },
	{ chave = "Gemas550",  id = 0, nome = "Bag of Gems",    icone = "💎", gemas = 550,  preco = 79 },
	{ chave = "Gemas1500", id = 0, nome = "Chest of Gems",     icone = "💎", gemas = 1500, preco = 179 },
	{ chave = "Boost2x",   id = 0, nome = "2x Coins (30 min)", icone = "⚡", boost = "Moedas2x", minutos = 30, preco = 29 },
}

function Config.produtoPorId(id: number)
	for _, p in ipairs(Config.PRODUTOS) do
		if p.id == id and id ~= 0 then return p end
	end
	return nil
end

---------------------------------------------------------------------
-- COMBO DE CLIQUES (clique rápido seguido = mais moedas)
---------------------------------------------------------------------
Config.COMBO_JANELA = 0.8        -- segundos sem clicar que zeram o combo
Config.COMBO_MAX_BONUS = 1.0     -- +100% de moedas no combo máximo
Config.COMBO_MAX = 100           -- combo em que o bônus chega no máximo
Config.COMBO_MARCOS = { 10, 25, 50, 100, 200, 500 } -- aparece texto grande na tela
function Config.multCombo(combo: number): number
	local frac = math.clamp(combo / Config.COMBO_MAX, 0, 1)
	-- sobe de 10% em 10% para o jogador sentir cada degrau
	return 1 + math.floor(frac * Config.COMBO_MAX_BONUS * 10) / 10
end

---------------------------------------------------------------------
-- PRESENTES GRÁTIS POR TEMPO JOGADO (voltam a zerar a cada vez que entra)
---------------------------------------------------------------------
Config.PRESENTES = {
	{ minutos = 1,  moedas = 150 },
	{ minutos = 3,  gemas = 5 },
	{ minutos = 5,  moedas = 600 },
	{ minutos = 8,  gemas = 10 },
	{ minutos = 12, moedas = 2000 },
	{ minutos = 17, gemas = 20 },
	{ minutos = 23, boost = "Moedas2x", boostMin = 10 },
	{ minutos = 30, gemas = 40, moedas = 5000 },
}

---------------------------------------------------------------------
-- CÓDIGOS ▶ crie códigos novos aqui e divulgue (descrição do jogo, YouTube, Discord)
-- maiúsculas/minúsculas não importam. Cada jogador usa cada código uma vez só.
-- "ate" é opcional: dia em que o código para de funcionar (ano, mês, dia).
---------------------------------------------------------------------
Config.CODIGOS = {
	LANCAMENTO = { moedas = 1000, gemas = 25 },
	MONSTERCLICK = { gemas = 15 },
	CLIQUE = { moedas = 500 },
	-- NATAL = { gemas = 50, ate = { 2026, 12, 31 } },
}

-- BOAS-VINDAS: presente depois dos primeiros cliques de quem nunca jogou
Config.BOAS_VINDAS_CLIQUES = 20
Config.BOAS_VINDAS = { moedas = 300, gemas = 15 }

-- RANKING (placar no Prado + painel): atualiza a cada X segundos
Config.RANKING_INTERVALO = 90

return Config
