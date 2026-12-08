-- Missoes.lua (ReplicatedStorage.Shared.Missoes)
-- Os dados das missões: a JORNADA (o "destino" do jogador, um passo de cada vez, com seta no mapa),
-- as MISSÕES DO DIA (3 por dia, trocam à meia-noite) e as CONQUISTAS (medalhas que ficam para sempre).
--
-- Tipos de objetivo (o que conta):
--   cliques, capturas, vitorias, ovos, chocados, segredos, parkours, desafios, moedasParkour,
--   andares (andares da Torre vencidos), giros (giros da Roda da Sorte)  -> contadores
--   ilha = "Praia"      -> visitar a ilha
--   chefe = "Prado"     -> derrotar o chefe da ilha
--   renascer            -> número de renascimentos
--   colecao             -> espécies diferentes que o jogador já teve
--   torre               -> andar mais alto vencido na Torre dos Desafios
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
	{ texto = "Click 30 times to train your monster", tipo = "cliques", qtd = 30, onde = "praca_Prado", premio = premio("Prado", 1, 3) },
	{ texto = "Catch a wild monster", tipo = "capturas", qtd = 1, onde = "praca_Prado", premio = premio("Prado", 1, 3) },
	{ texto = "Buy an egg at the Egg Market", tipo = "ovos", qtd = 1, onde = "mercadoOvos", premio = premio("Prado", 1, 3) },
	{ texto = "Hatch an egg at the Incubator", tipo = "chocados", qtd = 1, onde = "chocadeira", premio = premio("Prado", 1.5, 5) },
	{ texto = "Beat a Meadow trainer", tipo = "vitorias", qtd = 1, onde = "treinador_Prado", premio = premio("Prado", 1.5, 5) },
	{ texto = "Reach the top of the Meadow parkour tower", tipo = "parkours", qtd = 1, onde = "parkour_Prado", premio = premio("Prado", 2, 6) },
	{ texto = "Find a secret (tip: climb the Lookout!)", tipo = "segredos", qtd = 1, onde = "mirante_Prado", premio = premio("Prado", 2, 8) },
	{ texto = "Defeat the Meadow boss", tipo = "chefe", alvo = "Prado", onde = "arena_Prado", premio = premio("Prado", 3, 10) },
	{ texto = "Take the boat to Flip-Flop Beach", tipo = "ilha", alvo = "Praia", onde = "porto_Prado", premio = premio("Praia", 0.6, 8) },
	{ texto = "Defeat the Beach boss", tipo = "chefe", alvo = "Praia", onde = "arena_Praia", premio = premio("Praia", 1.5, 10) },
	{ texto = "Sail to Nap Forest", tipo = "ilha", alvo = "Floresta", onde = "porto_Praia", premio = premio("Floresta", 0.6, 10) },
	{ texto = "Complete the Treetop Run Challenge", tipo = "desafios", qtd = 1, onde = "obby_Floresta", premio = premio("Floresta", 1.5, 12) },
	{ texto = "Defeat the Forest boss", tipo = "chefe", alvo = "Floresta", onde = "arena_Floresta", premio = premio("Floresta", 1.5, 12) },
	{ texto = "Visit Burp Swamp", tipo = "ilha", alvo = "Pantano", onde = "porto_Floresta", premio = premio("Pantano", 0.6, 12) },
	{ texto = "Defeat the Swamp boss", tipo = "chefe", alvo = "Pantano", onde = "arena_Pantano", premio = premio("Pantano", 1.5, 14) },
	{ texto = "Cross over to No Signal Desert", tipo = "ilha", alvo = "Deserto", onde = "porto_Pantano", premio = premio("Deserto", 0.6, 14) },
	{ texto = "Find 5 secrets around the world", tipo = "segredos", qtd = 5, onde = "marco_Deserto", premio = premio("Deserto", 1.5, 20) },
	{ texto = "Defeat the Desert boss", tipo = "chefe", alvo = "Deserto", onde = "arena_Deserto", premio = premio("Deserto", 1.5, 16) },
	{ texto = "Brave the heat of BBQ Volcano", tipo = "ilha", alvo = "Vulcao", onde = "porto_Deserto", premio = premio("Vulcao", 0.6, 16) },
	{ texto = "Complete the Lava Crossing", tipo = "desafios", qtd = 2, onde = "obby_Vulcao", premio = premio("Vulcao", 1.5, 18) },
	{ texto = "Defeat the Volcano boss", tipo = "chefe", alvo = "Vulcao", onde = "arena_Vulcao", premio = premio("Vulcao", 1.5, 18) },
	{ texto = "Go to Freezer Glacier", tipo = "ilha", alvo = "Gelo", onde = "porto_Vulcao", premio = premio("Gelo", 0.6, 18) },
	{ texto = "Defeat the Glacier boss", tipo = "chefe", alvo = "Gelo", onde = "arena_Gelo", premio = premio("Gelo", 1.5, 20) },
	{ texto = "Discover the pirates' Toothless Bay", tipo = "ilha", alvo = "Pirata", onde = "porto_Gelo", premio = premio("Pirata", 0.6, 20) },
	{ texto = "Defeat the pirate boss", tipo = "chefe", alvo = "Pirata", onde = "arena_Pirata", premio = premio("Pirata", 1.5, 22) },
	{ texto = "Reach Honk City", tipo = "ilha", alvo = "Cidade", onde = "porto_Pirata", premio = premio("Cidade", 0.6, 22) },
	{ texto = "Defeat the City boss", tipo = "chefe", alvo = "Cidade", onde = "arena_Cidade", premio = premio("Cidade", 1.5, 24) },
	{ texto = "Taste Fudge Valley", tipo = "ilha", alvo = "Doce", onde = "porto_Cidade", premio = premio("Doce", 0.6, 24) },
	{ texto = "Defeat the Fudge Valley boss", tipo = "chefe", alvo = "Doce", onde = "arena_Doce", premio = premio("Doce", 1.5, 26) },
	{ texto = "Climb the Beanstalk to Cotton Candy Sky", tipo = "ilha", alvo = "Ceu", onde = "peDeFeijao", premio = premio("Ceu", 0.6, 30) },
	{ texto = "Defeat the Sky boss", tipo = "chefe", alvo = "Ceu", onde = "arena_Ceu", premio = premio("Ceu", 1.5, 30) },
	{ texto = "Go down to the Glitch Abyss", tipo = "ilha", alvo = "Abismo", onde = "porto_Doce", premio = premio("Abismo", 0.6, 30) },
	{ texto = "Defeat the Abyss boss", tipo = "chefe", alvo = "Abismo", onde = "arena_Abismo", premio = premio("Abismo", 1.5, 35) },
	{ texto = "Take the rocket to the Cheese Moon", tipo = "ilha", alvo = "Lua", onde = "praca_Prado", premio = premio("Lua", 0.6, 35) },
	{ texto = "Defeat the Moon boss", tipo = "chefe", alvo = "Lua", onde = "arena_Lua", premio = premio("Lua", 1.5, 40) },
	{ texto = "Go through the portal to the Neon Nebula", tipo = "ilha", alvo = "Nebulosa", onde = "praca_Lua", premio = premio("Nebulosa", 0.6, 40) },
	{ texto = "Defeat the Nebula's final boss", tipo = "chefe", alvo = "Nebulosa", onde = "arena_Nebulosa", premio = premio("Nebulosa", 2, 100) },
}

-- MISSÕES DO DIA: o servidor sorteia 3 por dia (mesmo sorteio para o dia inteiro)
M.DIARIAS = {
	{ id = "cliques", texto = "Click %d times", tipo = "cliques", qtd = 400, gemas = 6 },
	{ id = "capturas", texto = "Catch %d monsters", tipo = "capturas", qtd = 5, gemas = 8 },
	{ id = "vitorias", texto = "Win %d battles", tipo = "vitorias", qtd = 3, gemas = 8 },
	{ id = "ovos", texto = "Open or buy %d eggs", tipo = "ovos", qtd = 3, gemas = 6 },
	{ id = "chocados", texto = "Hatch %d eggs at the Incubator", tipo = "chocados", qtd = 2, gemas = 8 },
	{ id = "moedas", texto = "Grab %d parkour coins", tipo = "moedasParkour", qtd = 15, gemas = 6 },
	{ id = "desafio", texto = "Complete %d parkour challenge", tipo = "desafios", qtd = 1, gemas = 10 },
	{ id = "parkour", texto = "Climb %d parkour tower", tipo = "parkours", qtd = 1, gemas = 8 },
	{ id = "segredo", texto = "Find %d new secret", tipo = "segredos", qtd = 1, gemas = 12 },
	{ id = "torre", texto = "Clear %d Trial Tower floors", tipo = "andares", qtd = 5, gemas = 10 },
	{ id = "roda", texto = "Spin the Lucky Wheel %d time", tipo = "giros", qtd = 1, gemas = 5 },
}
M.BONUS_DIA = { gemas = 15 } -- fez as 3 do dia? ganha um bônus

-- CONQUISTAS (medalhas): cada uma tem níveis; o prêmio é em gemas
M.CONQUISTAS = {
	{ id = "clicador", nome = "Twitchy Finger", icone = "👆", tipo = "cliques", niveis = { 100, 1000, 10000, 100000, 1000000 }, gemas = { 5, 10, 25, 50, 150 } },
	{ id = "cacador", nome = "Monster Hunter", icone = "🕸️", tipo = "capturas", niveis = { 1, 10, 50, 200, 1000 }, gemas = { 5, 10, 25, 60, 150 } },
	{ id = "lutador", nome = "Champion", icone = "⚔️", tipo = "vitorias", niveis = { 1, 10, 50, 200, 1000 }, gemas = { 5, 10, 25, 60, 150 } },
	{ id = "ovos", nome = "Egg Collector", icone = "🥚", tipo = "ovos", niveis = { 1, 10, 50, 200 }, gemas = { 5, 15, 40, 100 } },
	{ id = "choca", nome = "Mother Hen", icone = "🐣", tipo = "chocados", niveis = { 1, 10, 50, 150 }, gemas = { 5, 15, 40, 100 } },
	{ id = "explorador", nome = "Explorer", icone = "🧭", tipo = "ilhas", niveis = { 3, 7, 11, 14 }, gemas = { 10, 25, 50, 120 } },
	{ id = "chefes", nome = "Boss Breaker", icone = "☠️", tipo = "chefes", niveis = { 1, 5, 10, 14 }, gemas = { 10, 30, 60, 150 } },
	{ id = "segredos", nome = "Secret Hunter", icone = "🔍", tipo = "segredos", niveis = { 1, 5, 15, 30 }, gemas = { 10, 25, 60, 150 } },
	{ id = "parkour", nome = "Parkour King", icone = "🧗", tipo = "parkours", niveis = { 1, 5, 20 }, gemas = { 8, 20, 60 } },
	{ id = "desafios", nome = "Challenge Ninja", icone = "🏃", tipo = "desafios", niveis = { 1, 5, 10, 25 }, gemas = { 8, 20, 40, 100 } },
	{ id = "colecao", nome = "Monster Index", icone = "📖", tipo = "colecao", niveis = { 5, 15, 30, 60, 100 }, gemas = { 10, 25, 50, 120, 300 } },
	{ id = "torre", nome = "Tower Climber", icone = "🗼", tipo = "torre", niveis = { 5, 10, 25, 50, 100 }, gemas = { 10, 25, 60, 150, 400 } },
	{ id = "renascer", nome = "Phoenix", icone = "🔥", tipo = "renascer", niveis = { 1, 5, 20 }, gemas = { 20, 60, 200 } },
	{ id = "tempo", nome = "Click Addict", icone = "⏰", tipo = "tempo", niveis = { 3600, 36000, 180000 }, gemas = { 10, 40, 150 }, emHoras = true },
	{ id = "jornada", nome = "Quest Complete", icone = "🌟", tipo = "jornada", niveis = { 8, 20, #M.JORNADA }, gemas = { 15, 50, 250 } },
}

-- tempo para chocar um ovo na Chocadeira (segundos) e o bônus de quem choca lá
M.CHOCAR_SEGUNDOS = 45
M.CHOCAR_SORTE = 1.5      -- x sorte de raridade
M.CHOCAR_BRILHANTE = 2    -- x chance de brilhante (além dos 3x dos ovos)
M.OVOS_GUARDADOS_MAX = 30
M.NINHOS = 3

return M
