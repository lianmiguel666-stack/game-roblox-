-- Config.lua (ReplicatedStorage.Shared.Config)
-- Tudo que dá para ajustar no jogo fica aqui: preços, códigos, zonas, chefes, passes.
local Config = {}

Config.NOME_JOGO = "Aura Guardians"
-- NÃO mude depois de lançar: trocar isto apaga o progresso de todo mundo.
Config.VERSAO_DADOS = "AuraGuardians_v1"

-- UserIds de quem pode usar comandos de admin (o dono do jogo já pode sempre).
Config.ADMINS = {}

---------------------------------------------------------------------------
-- STATS (treino)
---------------------------------------------------------------------------
Config.STATS = {
	{ id = "Forca", nome = "Strength", icone = "👊", cor = Color3.fromRGB(255, 95, 80), desc = "More damage" },
	{ id = "Defesa", nome = "Durability", icone = "🛡️", cor = Color3.fromRGB(90, 170, 255), desc = "More health" },
	{ id = "Agilidade", nome = "Agility", icone = "💨", cor = Color3.fromRGB(110, 235, 140), desc = "Run faster" },
	{ id = "Espirito", nome = "Spirit", icone = "✨", cor = Color3.fromRGB(205, 130, 255), desc = "Faster skills" },
}

-- Cliques de treino por segundo que o servidor aceita (contra auto-clicker roubado).
Config.TREINO_MAX_POR_SEGUNDO = 12
Config.AUTO_TREINO_INTERVALO = 0.35 -- passe Auto Train

-- Zonas de treino: ficar dentro multiplica o treino daquele stat.
Config.ZONAS_TREINO = {
	{ nome = "Boulder Field", stat = "Forca", mult = 3, poderMin = 0, pos = Vector3.new(-96, 0, -90), raio = 14 },
	{ nome = "Titan Quarry", stat = "Forca", mult = 10, poderMin = 2500, pos = Vector3.new(-96, 0, -160), raio = 14 },
	{ nome = "Iron Waterfall", stat = "Defesa", mult = 3, poderMin = 0, pos = Vector3.new(-32, 0, -90), raio = 14 },
	{ nome = "Magma Pool", stat = "Defesa", mult = 10, poderMin = 2500, pos = Vector3.new(-32, 0, -160), raio = 14 },
	{ nome = "Wind Track", stat = "Agilidade", mult = 3, poderMin = 0, pos = Vector3.new(32, 0, -90), raio = 14 },
	{ nome = "Storm Runway", stat = "Agilidade", mult = 10, poderMin = 2500, pos = Vector3.new(32, 0, -160), raio = 14 },
	{ nome = "Calm Shrine", stat = "Espirito", mult = 3, poderMin = 0, pos = Vector3.new(96, 0, -90), raio = 14 },
	{ nome = "Astral Peak", stat = "Espirito", mult = 10, poderMin = 2500, pos = Vector3.new(96, 0, -160), raio = 14 },
}

-- Renascer: zera os stats e multiplica o treino para sempre.
Config.RENASCER_BASE = 1000 -- poder pedido no 1º renascer (depois cresce ao quadrado)
Config.RENASCER_BONUS = 1 -- +100% de treino por renascer

---------------------------------------------------------------------------
-- RARIDADES e FRAGMENTOS (Spirit Shard = item que dá um guardião aleatório)
---------------------------------------------------------------------------
Config.RARIDADES = {
	{ id = "Comum", nome = "Common", cor = Color3.fromRGB(200, 200, 210), dano = 1.0, treino = 0.0 },
	{ id = "Raro", nome = "Rare", cor = Color3.fromRGB(80, 170, 255), dano = 1.25, treino = 0.10 },
	{ id = "Epico", nome = "Epic", cor = Color3.fromRGB(190, 90, 255), dano = 1.6, treino = 0.25 },
	{ id = "Lendario", nome = "Legendary", cor = Color3.fromRGB(255, 190, 40), dano = 2.1, treino = 0.5 },
	{ id = "Mitico", nome = "Mythic", cor = Color3.fromRGB(255, 60, 120), dano = 2.8, treino = 1.0 },
}

-- Chances em % (somam 100)
Config.CHANCES = {
	Fragmento = { Comum = 55, Raro = 28, Epico = 12, Lendario = 4.2, Mitico = 0.8 },
	FragmentoSorte = { Comum = 25, Raro = 37, Epico = 23, Lendario = 11, Mitico = 4 },
}
Config.CHANCE_RADIANTE = 1 / 40 -- guardião Radiante (dourado, +25% de dano)
Config.RADIANTE_DANO = 1.25

Config.ARMAZEM_SLOTS = 3 -- guardiões guardados (o passe dá +3)

---------------------------------------------------------------------------
-- LOJA
---------------------------------------------------------------------------
Config.LOJA = {
	{ id = "Fragmento", nome = "Spirit Shard", icone = "🔮", moedas = 750, desc = "Awakens a random guardian." },
	{ id = "FragmentoSorte", nome = "Lucky Shard", icone = "🌟", gemas = 30, desc = "Much better odds for Epic, Legendary and Mythic." },
	{ id = "Pocao", nome = "Training Potion", icone = "🧪", moedas = 2000, desc = "2x training for 10 minutes." },
	{ id = "Fragmento5", nome = "5 Spirit Shards", icone = "🔮", moedas = 3400, desc = "Five shards with a discount." },
}
Config.POCAO_SEGUNDOS = 600

---------------------------------------------------------------------------
-- RECOMPENSAS
---------------------------------------------------------------------------
Config.MOEDAS_POR_DANO_BONECO = 0.12 -- moedas por ponto de dano no boneco de treino
Config.PVP_MOEDAS_ABATE = 150
Config.ENERGIA_POR_ACERTO = 5 -- energia do ULTIMATE por golpe acertado (0 a 100)

-- Primeira vez no jogo
Config.INICIO = { moedas = 250, gemas = 10, fragmentos = 1 }

-- Códigos (escreva em maiúsculas). Divulgue na descrição do jogo!
Config.CODIGOS = {
	RELEASE = { moedas = 1500, fragmentos = 1 },
	AURA = { gemas = 30 },
	GUARDIAN = { fragmentosSorte = 1 },
}

---------------------------------------------------------------------------
-- LUGARES DO MAPA
---------------------------------------------------------------------------
Config.SPAWN = Vector3.new(0, 3, 30)
Config.ALTAR = Vector3.new(0, 0, -6)
Config.BONECOS_CENTRO = Vector3.new(80, 0, 10)
Config.FLORESTA = { centro = Vector3.new(-150, 0, 50), raio = 62 }
Config.PVP = { centro = Vector3.new(165, 0, 70), raio = 30, altura = 2 }

-- Inimigos da Floresta Oca (Hollow Woods)
Config.MOBS = {
	{ id = "Wisp", nome = "Hollow Wisp", vida = 120, dano = 8, vel = 13, moedas = 25, tamanho = 1, cor = Color3.fromRGB(120, 255, 210), qtd = 6 },
	{ id = "Brute", nome = "Hollow Brute", vida = 900, dano = 35, vel = 11, moedas = 120, tamanho = 1.5, cor = Color3.fromRGB(255, 140, 70), qtd = 4 },
	{ id = "Knight", nome = "Hollow Knight", vida = 6000, dano = 140, vel = 14, moedas = 600, tamanho = 1.9, cor = Color3.fromRGB(255, 60, 90), qtd = 2, gemas = 2 },
}
Config.MOB_RESPAWN = 12

-- Chefes (cada um tem a sua arena)
Config.CHEFES = {
	{
		id = "Gravemaw", nome = "Gravemaw the Hungry", vida = 8000, dano = 90, vel = 14, tamanho = 3.2,
		cor = Color3.fromRGB(110, 200, 90), corOlho = Color3.fromRGB(255, 240, 80), estilo = "chifres",
		arena = Vector3.new(-110, 0, 175), poderRecomendado = 300,
		moedas = 2500, gemas = 8, chanceFragmento = 0.35, respawn = 90,
	},
	{
		id = "Frostbound", nome = "Frostbound Titan", vida = 60000, dano = 320, vel = 15, tamanho = 4,
		cor = Color3.fromRGB(150, 210, 255), corOlho = Color3.fromRGB(40, 120, 255), estilo = "coroa",
		arena = Vector3.new(0, 0, 210), poderRecomendado = 3000,
		moedas = 15000, gemas = 20, chanceFragmento = 0.6, respawn = 120,
	},
	{
		id = "Abyssal", nome = "Abyssal Sovereign", vida = 400000, dano = 1300, vel = 16, tamanho = 5,
		cor = Color3.fromRGB(60, 20, 90), corOlho = Color3.fromRGB(255, 40, 200), estilo = "asas",
		arena = Vector3.new(110, 0, 175), poderRecomendado = 25000,
		moedas = 90000, gemas = 50, chanceFragmento = 1, chanceSorte = 0.3, respawn = 180,
	},
}
Config.CHEFE_RAIO_ARENA = 36

---------------------------------------------------------------------------
-- GAME PASSES e PRODUTOS (coloque os ids depois de criar no Creator Hub)
-- O dono do jogo ganha todos os passes de graça.
---------------------------------------------------------------------------
Config.PASSES = {
	{ id = "Treino2x", nome = "2x Training", icone = "⚡", idRoblox = 0, preco = 99, desc = "Train twice as fast. Forever." },
	{ id = "AutoTreino", nome = "Auto Train", icone = "🤖", idRoblox = 0, preco = 129, desc = "Your guardian trains for you." },
	{ id = "Sorte", nome = "Lucky Aura", icone = "🍀", idRoblox = 0, preco = 149, desc = "Better odds on every shard + 2x Radiant chance." },
	{ id = "Armazem", nome = "+3 Storage", icone = "📦", idRoblox = 0, preco = 49, desc = "Keep 3 more guardians." },
	{ id = "VIP", nome = "VIP", icone = "👑", idRoblox = 0, preco = 199, desc = "+50% coins, VIP tag and a gold name." },
}

Config.PRODUTOS = {
	{ id = "Gemas100", nome = "100 Gems", icone = "💎", idRoblox = 0, preco = 25, gemas = 100 },
	{ id = "Gemas600", nome = "600 Gems", icone = "💎", idRoblox = 0, preco = 129, gemas = 600 },
}

return Config
