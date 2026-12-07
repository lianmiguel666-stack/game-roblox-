-- Missoes.lua (ReplicatedStorage.Shared.Missoes)
-- Os dados das missões: a JORNADA (o "destino" do jogador, um passo de cada vez, com seta no mapa),
-- as MISSÕES DO DIA (3 por dia, trocam à meia-noite) e as CONQUISTAS (medalhas que ficam para sempre).
--
-- Tipos de objetivo (o que conta):
--   cliques, capturas, vitorias, ovos, chocados, segredos, parkours, desafios, moedasParkour  -> contadores
--   ilha = "Praia"      -> visitar a ilha
--   chefe = "Prado"     -> derrotar o chefe da ilha
--   renascer            -> número de renascimentos
--   ilhas, chefes       -> quantas ilhas visitadas / chefes derrotados (no total)
--
-- "onde" diz para onde a seta aponta (o servidor acha a posição):
--   "porto_X", "arena_X", "ovo_X", "treinador_X", "praca_X", "parkour_X", "mirante_X", "marco_X",
--   "obby_X", "mercadoOvos", "chocadeira", "peDeFeijao"
-- O prêmio em moedas cresce com a ilha (fator x o preço do ovo daquela ilha).

local M = {}

local function premio(ilha, fatorMoedas, gemas)
	return { ilha = ilha, fator = fatorMoedas, gemas = gemas }
end

M.JORNADA = {
	{ texto = "Clique 30 vezes para treinar seu monstro", tipo = "cliques", qtd = 30, onde = "praca_Prado", premio = premio("Prado", 1, 3) },
	{ texto = "Capture um monstro selvagem", tipo = "capturas", qtd = 1, onde = "praca_Prado", premio = premio("Prado", 1, 3) },
	{ texto = "Compre um ovo no Mercado de Ovos", tipo = "ovos", qtd = 1, onde = "mercadoOvos", premio = premio("Prado", 1, 3) },
	{ texto = "Choque um ovo na Chocadeira", tipo = "chocados", qtd = 1, onde = "chocadeira", premio = premio("Prado", 1.5, 5) },
	{ texto = "Vença um treinador do Prado", tipo = "vitorias", qtd = 1, onde = "treinador_Prado", premio = premio("Prado", 1.5, 5) },
	{ texto = "Suba no topo da torre de parkour do Prado", tipo = "parkours", qtd = 1, onde = "parkour_Prado", premio = premio("Prado", 2, 6) },
	{ texto = "Ache um segredo (dica: suba no Mirante!)", tipo = "segredos", qtd = 1, onde = "mirante_Prado", premio = premio("Prado", 2, 8) },
	{ texto = "Derrote o chefe do Prado", tipo = "chefe", alvo = "Prado", onde = "arena_Prado", premio = premio("Prado", 3, 10) },
	{ texto = "Pegue o barco e chegue na Praia do Chinelo", tipo = "ilha", alvo = "Praia", onde = "porto_Prado", premio = premio("Praia", 0.6, 8) },
	{ texto = "Derrote o chefe da Praia", tipo = "chefe", alvo = "Praia", onde = "arena_Praia", premio = premio("Praia", 1.5, 10) },
	{ texto = "Navegue até a Floresta Cochilo", tipo = "ilha", alvo = "Floresta", onde = "porto_Praia", premio = premio("Floresta", 0.6, 10) },
	{ texto = "Complete o Desafio da Copa das Árvores", tipo = "desafios", qtd = 1, onde = "obby_Floresta", premio = premio("Floresta", 1.5, 12) },
	{ texto = "Derrote o chefe da Floresta", tipo = "chefe", alvo = "Floresta", onde = "arena_Floresta", premio = premio("Floresta", 1.5, 12) },
	{ texto = "Visite o Pântano do Arroto", tipo = "ilha", alvo = "Pantano", onde = "porto_Floresta", premio = premio("Pantano", 0.6, 12) },
	{ texto = "Derrote o chefe do Pântano", tipo = "chefe", alvo = "Pantano", onde = "arena_Pantano", premio = premio("Pantano", 1.5, 14) },
	{ texto = "Atravesse o deserto até o Deserto Sem Sinal", tipo = "ilha", alvo = "Deserto", onde = "porto_Pantano", premio = premio("Deserto", 0.6, 14) },
	{ texto = "Ache 5 segredos pelo mundo", tipo = "segredos", qtd = 5, onde = "marco_Deserto", premio = premio("Deserto", 1.5, 20) },
	{ texto = "Derrote o chefe do Deserto", tipo = "chefe", alvo = "Deserto", onde = "arena_Deserto", premio = premio("Deserto", 1.5, 16) },
	{ texto = "Encare o calor do Vulcão Churrasqueira", tipo = "ilha", alvo = "Vulcao", onde = "porto_Deserto", premio = premio("Vulcao", 0.6, 16) },
	{ texto = "Complete a Travessia da Lava", tipo = "desafios", qtd = 2, onde = "obby_Vulcao", premio = premio("Vulcao", 1.5, 18) },
	{ texto = "Derrote o chefe do Vulcão", tipo = "chefe", alvo = "Vulcao", onde = "arena_Vulcao", premio = premio("Vulcao", 1.5, 18) },
	{ texto = "Vá para a Geleira Freezer", tipo = "ilha", alvo = "Gelo", onde = "porto_Vulcao", premio = premio("Gelo", 0.6, 18) },
	{ texto = "Derrote o chefe da Geleira", tipo = "chefe", alvo = "Gelo", onde = "arena_Gelo", premio = premio("Gelo", 1.5, 20) },
	{ texto = "Descubra a Baía Banguela dos piratas", tipo = "ilha", alvo = "Pirata", onde = "porto_Gelo", premio = premio("Pirata", 0.6, 20) },
	{ texto = "Derrote o chefe pirata", tipo = "chefe", alvo = "Pirata", onde = "arena_Pirata", premio = premio("Pirata", 1.5, 22) },
	{ texto = "Chegue na Cidade Buzina", tipo = "ilha", alvo = "Cidade", onde = "porto_Pirata", premio = premio("Cidade", 0.6, 22) },
	{ texto = "Derrote o chefe da Cidade", tipo = "chefe", alvo = "Cidade", onde = "arena_Cidade", premio = premio("Cidade", 1.5, 24) },
	{ texto = "Prove o Vale Brigadeiro", tipo = "ilha", alvo = "Doce", onde = "porto_Cidade", premio = premio("Doce", 0.6, 24) },
	{ texto = "Derrote o chefe do Vale Brigadeiro", tipo = "chefe", alvo = "Doce", onde = "arena_Doce", premio = premio("Doce", 1.5, 26) },
	{ texto = "Escale o Pé de Feijão até o Céu de Algodão", tipo = "ilha", alvo = "Ceu", onde = "peDeFeijao", premio = premio("Ceu", 0.6, 30) },
	{ texto = "Derrote o chefe do Céu", tipo = "chefe", alvo = "Ceu", onde = "arena_Ceu", premio = premio("Ceu", 1.5, 30) },
	{ texto = "Desça ao Abismo do Bug", tipo = "ilha", alvo = "Abismo", onde = "porto_Doce", premio = premio("Abismo", 0.6, 30) },
	{ texto = "Derrote o chefe do Abismo", tipo = "chefe", alvo = "Abismo", onde = "arena_Abismo", premio = premio("Abismo", 1.5, 35) },
	{ texto = "Pegue o foguete para a Lua de Queijo", tipo = "ilha", alvo = "Lua", onde = "praca_Prado", premio = premio("Lua", 0.6, 35) },
	{ texto = "Derrote o chefe da Lua", tipo = "chefe", alvo = "Lua", onde = "arena_Lua", premio = premio("Lua", 1.5, 40) },
	{ texto = "Atravesse o portal para a Nebulosa Neon", tipo = "ilha", alvo = "Nebulosa", onde = "praca_Lua", premio = premio("Nebulosa", 0.6, 40) },
	{ texto = "Derrote o chefe final da Nebulosa", tipo = "chefe", alvo = "Nebulosa", onde = "arena_Nebulosa", premio = premio("Nebulosa", 2, 100) },
}

-- MISSÕES DO DIA: o servidor sorteia 3 por dia (mesmo sorteio para o dia inteiro)
M.DIARIAS = {
	{ id = "cliques", texto = "Clique %d vezes", tipo = "cliques", qtd = 400, gemas = 6 },
	{ id = "capturas", texto = "Capture %d monstros", tipo = "capturas", qtd = 5, gemas = 8 },
	{ id = "vitorias", texto = "Vença %d batalhas", tipo = "vitorias", qtd = 3, gemas = 8 },
	{ id = "ovos", texto = "Abra ou compre %d ovos", tipo = "ovos", qtd = 3, gemas = 6 },
	{ id = "chocados", texto = "Choque %d ovos na Chocadeira", tipo = "chocados", qtd = 2, gemas = 8 },
	{ id = "moedas", texto = "Pegue %d moedinhas de parkour", tipo = "moedasParkour", qtd = 15, gemas = 6 },
	{ id = "desafio", texto = "Complete %d desafio de parkour", tipo = "desafios", qtd = 1, gemas = 10 },
	{ id = "parkour", texto = "Suba em %d torre de parkour", tipo = "parkours", qtd = 1, gemas = 8 },
	{ id = "segredo", texto = "Ache %d segredo novo", tipo = "segredos", qtd = 1, gemas = 12 },
}
M.BONUS_DIA = { gemas = 15 } -- fez as 3 do dia? ganha um bônus

-- CONQUISTAS (medalhas): cada uma tem níveis; o prêmio é em gemas
M.CONQUISTAS = {
	{ id = "clicador", nome = "Dedo Nervoso", icone = "👆", tipo = "cliques", niveis = { 100, 1000, 10000, 100000, 1000000 }, gemas = { 5, 10, 25, 50, 150 } },
	{ id = "cacador", nome = "Caçador de Monstros", icone = "🕸️", tipo = "capturas", niveis = { 1, 10, 50, 200, 1000 }, gemas = { 5, 10, 25, 60, 150 } },
	{ id = "lutador", nome = "Campeão", icone = "⚔️", tipo = "vitorias", niveis = { 1, 10, 50, 200, 1000 }, gemas = { 5, 10, 25, 60, 150 } },
	{ id = "ovos", nome = "Colecionador de Ovos", icone = "🥚", tipo = "ovos", niveis = { 1, 10, 50, 200 }, gemas = { 5, 15, 40, 100 } },
	{ id = "choca", nome = "Mamãe Galinha", icone = "🐣", tipo = "chocados", niveis = { 1, 10, 50, 150 }, gemas = { 5, 15, 40, 100 } },
	{ id = "explorador", nome = "Explorador", icone = "🧭", tipo = "ilhas", niveis = { 3, 7, 11, 14 }, gemas = { 10, 25, 50, 120 } },
	{ id = "chefes", nome = "Derruba-Chefes", icone = "☠️", tipo = "chefes", niveis = { 1, 5, 10, 14 }, gemas = { 10, 30, 60, 150 } },
	{ id = "segredos", nome = "Caçador de Segredos", icone = "🔍", tipo = "segredos", niveis = { 1, 5, 15, 30 }, gemas = { 10, 25, 60, 150 } },
	{ id = "parkour", nome = "Rei do Parkour", icone = "🧗", tipo = "parkours", niveis = { 1, 5, 20 }, gemas = { 8, 20, 60 } },
	{ id = "desafios", nome = "Ninja dos Desafios", icone = "🏃", tipo = "desafios", niveis = { 1, 5, 10, 25 }, gemas = { 8, 20, 40, 100 } },
	{ id = "renascer", nome = "Fênix", icone = "🔥", tipo = "renascer", niveis = { 1, 5, 20 }, gemas = { 20, 60, 200 } },
	{ id = "tempo", nome = "Viciado em Clique", icone = "⏰", tipo = "tempo", niveis = { 3600, 36000, 180000 }, gemas = { 10, 40, 150 }, emHoras = true },
	{ id = "jornada", nome = "Destino Cumprido", icone = "🌟", tipo = "jornada", niveis = { 8, 20, #M.JORNADA }, gemas = { 15, 50, 250 } },
}

-- tempo para chocar um ovo na Chocadeira (segundos) e o bônus de quem choca lá
M.CHOCAR_SEGUNDOS = 45
M.CHOCAR_SORTE = 1.5      -- x sorte de raridade
M.CHOCAR_BRILHANTE = 2    -- x chance de brilhante (além dos 3x dos ovos)
M.OVOS_GUARDADOS_MAX = 30
M.NINHOS = 3

return M
