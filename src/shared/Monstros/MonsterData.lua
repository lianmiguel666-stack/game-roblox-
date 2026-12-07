--[[
	MonsterData  (ReplicatedStorage.Shared.Monstros.MonsterData)

	Todos os números e a lista de monstros do jogo. Mexa aqui para balancear.
	Para usar no jogo, prefira a API do módulo pai:  require(ReplicatedStorage.Shared.Monstros)

	Formato de cada monstro (tabela LISTA):
	{
		id          = "Torradinho",                 -- chave única (sem espaços/acentos)
		nomes       = {"Est. 1", "Est. 2", "Est. 3"}, -- nome em cada estágio de evolução
		area        = "Prado",                      -- ilha onde nasce
		raridade    = "Comum",                      -- ver RARIDADES
		elemento    = "Fogo",                       -- ver ELEMENTOS
		forma       = "bipede",                     -- bipede | quadrupede | blob | voador | peixe | objeto
		locomocao   = "anda",                       -- anda | voa | nada | pula
		base        = {vida, ataque, defesa, velocidade}, -- status no nível 1, estágio 1
		habilidades = {"id1", "id2", "id3", "id4"}, -- ids do módulo Habilidades
		                                            -- 1 e 2 no estágio 1, 3 no estágio 2, 4 no estágio 3
		cores       = {corpo, detalhe, extra},      -- Color3
		acessorios  = {...},                        -- enfeites do estágio 1 (ver MonsterBuilder)
		estagio2    = {...}, estagio3 = {...},      -- enfeites que entram ao evoluir
		rosto       = "feliz",                      -- feliz | bravo | sono | doido | serio
		corpo       = Vector3?,                     -- tamanho do corpo (opcional)
		escala      = 1,                            -- tamanho geral (opcional)
		spawnavel   = true,                         -- false = só aparece como prêmio de chefe
		descricao   = "texto engraçado",
	}
]]

local rgb = Color3.fromRGB

local Data = {}

---------------------------------------------------------------------
-- EVOLUÇÃO
---------------------------------------------------------------------
Data.NIVEL_MAX = 100
Data.NIVEL_EVOLUCAO = { [2] = 15, [3] = 35 } -- nível mínimo para evoluir ao estágio 2 / 3
Data.MULT_ESTAGIO = { 1, 1.6, 2.5 }          -- multiplicador de status por estágio
Data.ESCALA_ESTAGIO = { 1, 1.35, 1.8 }       -- quanto o modelo cresce por estágio
Data.CRESCIMENTO_NIVEL = 0.08                -- +8% de status por nível

-- XP que o monstro precisa para ir do nível N para N+1 (cada clique dá XP)
Data.XP_BASE = 10
Data.XP_CRESCIMENTO = 1.12
function Data.xpParaNivel(nivel)
	return math.floor(Data.XP_BASE * Data.XP_CRESCIMENTO ^ (nivel - 1))
end

---------------------------------------------------------------------
-- RARIDADES
-- peso:     chance relativa de nascer no mapa
-- mult:     multiplicador de status
-- captura:  pontos = quantos pontos certos clicar, tempo = segundos para clicar todos,
--           tamanho = tamanho do alvo (1 = normal), movem = alvos andam pelo corpo,
--           erros = cliques errados permitidos
-- evolucao: custo em moedas/gemas para evoluir (estágio 2, estágio 3)
---------------------------------------------------------------------
Data.ORDEM_RARIDADE = { "Comum", "Incomum", "Raro", "Epico", "Lendario", "Mitico", "Secreto" }

Data.RARIDADES = {
	Comum = {
		nome = "Common", cor = rgb(190, 190, 190), peso = 600, mult = 1.0,
		captura = { pontos = 3, tempo = 6, tamanho = 1.0, movem = false, erros = 3 },
		recompensa = { moedas = 15, xp = 10 },
		evolucao = { { moedas = 250, gemas = 0 }, { moedas = 2500, gemas = 5 } },
	},
	Incomum = {
		nome = "Uncommon", cor = rgb(90, 220, 110), peso = 250, mult = 1.15,
		captura = { pontos = 4, tempo = 6, tamanho = 0.9, movem = false, erros = 2 },
		recompensa = { moedas = 40, xp = 25 },
		evolucao = { { moedas = 600, gemas = 0 }, { moedas = 6000, gemas = 10 } },
	},
	Raro = {
		nome = "Rare", cor = rgb(70, 150, 255), peso = 100, mult = 1.35,
		captura = { pontos = 5, tempo = 6, tamanho = 0.8, movem = true, erros = 2 },
		recompensa = { moedas = 120, xp = 60 },
		evolucao = { { moedas = 1500, gemas = 5 }, { moedas = 15000, gemas = 25 } },
	},
	Epico = {
		nome = "Epic", cor = rgb(180, 80, 255), peso = 35, mult = 1.6,
		captura = { pontos = 6, tempo = 6.5, tamanho = 0.7, movem = true, erros = 1 },
		recompensa = { moedas = 400, xp = 150 },
		evolucao = { { moedas = 5000, gemas = 15 }, { moedas = 50000, gemas = 60 } },
	},
	Lendario = {
		nome = "Legendary", cor = rgb(255, 200, 40), peso = 10, mult = 2.0,
		captura = { pontos = 7, tempo = 7, tamanho = 0.6, movem = true, erros = 1 },
		recompensa = { moedas = 1500, xp = 400 },
		evolucao = { { moedas = 20000, gemas = 40 }, { moedas = 200000, gemas = 150 } },
	},
	Mitico = {
		nome = "Mythic", cor = rgb(255, 60, 80), peso = 2, mult = 2.6,
		captura = { pontos = 8, tempo = 7, tamanho = 0.5, movem = true, erros = 0 },
		recompensa = { moedas = 6000, xp = 1000 },
		evolucao = { { moedas = 80000, gemas = 100 }, { moedas = 800000, gemas = 400 } },
	},
	Secreto = {
		nome = "Secret", cor = rgb(20, 20, 20), peso = 0.3, mult = 3.5,
		captura = { pontos = 10, tempo = 8, tamanho = 0.45, movem = true, erros = 0 },
		recompensa = { moedas = 25000, xp = 3000 },
		evolucao = { { moedas = 300000, gemas = 300 }, { moedas = 3000000, gemas = 1000 } },
	},
}

Data.CHANCE_BRILHANTE = 1 / 250 -- monstro "brilhante" (shiny): status x1.5 e visual especial
Data.MULT_BRILHANTE = 1.5

---------------------------------------------------------------------
-- ELEMENTOS
-- FORTE[a] = elementos que "a" acerta com dano x1.5. O contrário é x0.75.
---------------------------------------------------------------------
Data.ELEMENTOS = {
	Fogo = { nome = "Fire", icone = "🔥", cor = rgb(255, 110, 40) },
	Agua = { nome = "Water", icone = "💧", cor = rgb(60, 160, 255) },
	Planta = { nome = "Plant", icone = "🌿", cor = rgb(80, 210, 90) },
	Gelo = { nome = "Ice", icone = "❄️", cor = rgb(170, 235, 255) },
	Eletrico = { nome = "Electric", icone = "⚡", cor = rgb(255, 230, 50) },
	Sombra = { nome = "Shadow", icone = "🌑", cor = rgb(120, 60, 180) },
	Terra = { nome = "Earth", icone = "🪨", cor = rgb(170, 120, 70) },
	Normal = { nome = "Normal", icone = "⭐", cor = rgb(230, 230, 230) },
}

Data.FORTE = {
	Fogo = { "Planta", "Gelo", "Sombra" },
	Agua = { "Fogo", "Terra" },
	Planta = { "Agua", "Terra" },
	Gelo = { "Planta", "Agua" },
	Eletrico = { "Agua", "Gelo" },
	Terra = { "Fogo", "Eletrico" },
	Sombra = { "Normal", "Eletrico" },
	Normal = {},
}
Data.MULT_FORTE = 1.5
Data.MULT_FRACO = 0.75

---------------------------------------------------------------------
-- ÁREAS (ilhas). nivel = nível sugerido dos monstros selvagens.
---------------------------------------------------------------------
Data.AREAS = {
	{ id = "Prado", nome = "Cheese Bread Meadow", nivel = { 1, 8 } },
	{ id = "Praia", nome = "Flip-Flop Beach", nivel = { 6, 14 } },
	{ id = "Floresta", nome = "Nap Forest", nivel = { 12, 20 } },
	{ id = "Pantano", nome = "Burp Swamp", nivel = { 18, 28 } },
	{ id = "Deserto", nome = "No Signal Desert", nivel = { 25, 35 } },
	{ id = "Vulcao", nome = "BBQ Volcano", nivel = { 32, 45 } },
	{ id = "Gelo", nome = "Freezer Glacier", nivel = { 40, 55 } },
	{ id = "Cidade", nome = "Honk City", nivel = { 50, 65 } },
	{ id = "Ceu", nome = "Cotton Candy Sky", nivel = { 60, 80 } },
	{ id = "Abismo", nome = "Glitch Abyss", nivel = { 75, 100 } },
	{ id = "Lua", nome = "Cheese Moon", nivel = { 80, 95 }, espaco = true },
	{ id = "Nebulosa", nome = "Neon Nebula", nivel = { 92, 100 }, espaco = true },
}

---------------------------------------------------------------------
-- MONSTROS
---------------------------------------------------------------------
local function st(vida, ataque, defesa, velocidade)
	return { vida = vida, ataque = ataque, defesa = defesa, velocidade = velocidade }
end

Data.LISTA = {
	-- ================= PRADO =================
	{
		id = "Torradinho", nomes = { "Lil Toast", "Bouncy Toast", "Supreme Toaster" },
		area = "Prado", raridade = "Comum", elemento = "Fogo", forma = "objeto", locomocao = "pula",
		base = st(40, 9, 6, 8), habilidades = { "PuloCrocante", "Tostada", "ManteigaQuente", "TorradaFinal" },
		cores = { corpo = rgb(225, 170, 95), detalhe = rgb(150, 90, 40), extra = rgb(255, 230, 120) },
		corpo = Vector3.new(3, 3.4, 1.2), rosto = "doido",
		acessorios = { "migalhas" }, estagio2 = { "manteiga" }, estagio3 = { "chamas" },
		descricao = "A toast that popped out of the toaster too early and never stopped.",
	},
	{
		id = "Batatao", nomes = { "Big Potato", "Yawning Potato", "Imperial Mash" },
		area = "Prado", raridade = "Comum", elemento = "Terra", forma = "blob", locomocao = "anda",
		base = st(55, 7, 9, 4), habilidades = { "Bocejo", "Rolada", "CascaDura", "PureAvalanche" },
		cores = { corpo = rgb(190, 140, 80), detalhe = rgb(140, 95, 50), extra = rgb(90, 160, 60) },
		rosto = "sono", acessorios = { "manchas" }, estagio2 = { "folhas" }, estagio3 = { "coroa" },
		descricao = "Sleeps 23 hours a day. In the hour left, it naps.",
	},
	{
		id = "Vaquinha", nomes = { "Scooter Cow", "Radical Cow", "Turbo GT Cow" },
		area = "Prado", raridade = "Incomum", elemento = "Normal", forma = "quadrupede", locomocao = "anda",
		base = st(60, 10, 8, 11), habilidades = { "Investida", "MuuuSonico", "Manobra360", "LeiteNitro" },
		cores = { corpo = rgb(245, 245, 245), detalhe = rgb(30, 30, 30), extra = rgb(255, 150, 190) },
		rosto = "feliz", acessorios = { "manchas", "chifres", "skate" }, estagio2 = { "bone" }, estagio3 = { "oculos" },
		descricao = "Learned to skate from videos. Hasn't learned to brake yet.",
	},
	{
		id = "Abacaxi", nomes = { "Tenor Pineapple", "Maestro Pineapple", "Pavarotti Pineapple" },
		area = "Prado", raridade = "Raro", elemento = "Planta", forma = "bipede", locomocao = "anda",
		base = st(58, 13, 8, 9), habilidades = { "NotaAguda", "Espinhada", "AriaCurativa", "OperaFinal" },
		cores = { corpo = rgb(240, 190, 40), detalhe = rgb(170, 120, 20), extra = rgb(60, 170, 60) },
		rosto = "feliz", acessorios = { "folhas", "bigode" }, estagio2 = { "gravata" }, estagio3 = { "cartola" },
		descricao = "Sings opera at 6 AM. The neighbors already moved out.",
	},
	{
		id = "Pudim", nomes = { "Wobbly Pudding", "Big Pudding", "Colossal Pudding" },
		area = "Prado", raridade = "Epico", elemento = "Normal", forma = "blob", locomocao = "pula",
		base = st(80, 12, 12, 7), habilidades = { "Tremida", "CaldaPegajosa", "Quique", "TerremotoDoce" },
		cores = { corpo = rgb(250, 210, 110), detalhe = rgb(140, 70, 20), extra = rgb(255, 60, 80) },
		rosto = "feliz", acessorios = { "calda" }, estagio2 = { "cereja" }, estagio3 = { "coroa" },
		descricao = "Wobbles when happy. Wobbles when angry. Just wobbles.",
	},

	-- ================= PRAIA =================
	{
		id = "Caranguejo", nomes = { "Coffee Crab", "Espresso Crab", "Cappuccino Crab" },
		area = "Praia", raridade = "Comum", elemento = "Agua", forma = "quadrupede", locomocao = "anda",
		base = st(45, 10, 10, 7), habilidades = { "Pincada", "CafeQuente", "CascaDura", "TsunamiDeCafe" },
		cores = { corpo = rgb(235, 80, 60), detalhe = rgb(255, 240, 220), extra = rgb(110, 65, 35) },
		rosto = "bravo", acessorios = { "pincas", "xicara" }, estagio2 = { "oculos" }, estagio3 = { "espinhos" },
		descricao = "Carries coffee on its back. Never shares it.",
	},
	{
		id = "TubaraoChinelo", nomes = { "Flip-Flop Shark", "Hawaiian Shark", "Party Megalodon" },
		area = "Praia", raridade = "Incomum", elemento = "Agua", forma = "peixe", locomocao = "nada",
		base = st(55, 13, 7, 10), habilidades = { "Mordida", "ChineladaVoadora", "Onda", "MordidaAbissal" },
		cores = { corpo = rgb(110, 140, 170), detalhe = rgb(240, 240, 240), extra = rgb(40, 200, 120) },
		rosto = "bravo", acessorios = { "barbatana", "chinelos" }, estagio2 = { "oculos" }, estagio3 = { "coroa" },
		descricao = "Nobody knows how it wears flip-flops without feet.",
	},
	{
		id = "Coqueiro", nomes = { "Speedo Palm", "Beachy Palm", "Tanned Palm Tree" },
		area = "Praia", raridade = "Raro", elemento = "Planta", forma = "bipede", locomocao = "anda",
		base = st(65, 12, 10, 8), habilidades = { "CocoNaCabeca", "SombraFresca", "Bronzeado", "ChuvaDeCocos" },
		cores = { corpo = rgb(150, 100, 60), detalhe = rgb(255, 80, 120), extra = rgb(70, 190, 80) },
		corpo = Vector3.new(2.2, 4, 2.2), rosto = "feliz",
		acessorios = { "folhas", "oculos" }, estagio2 = { "cocos" }, estagio3 = { "coroa" },
		descricao = "Puts on sunscreen every 15 minutes. It's a tree.",
	},
	{
		id = "PolvoDJ", nomes = { "DJ Octopus", "MC Octopus", "Headliner Octopus" },
		area = "Praia", raridade = "Epico", elemento = "Eletrico", forma = "blob", locomocao = "nada",
		base = st(70, 15, 9, 12), habilidades = { "Grave", "TintaNeon", "DropPesado", "RaveEletrica" },
		cores = { corpo = rgb(230, 90, 200), detalhe = rgb(255, 180, 240), extra = rgb(60, 255, 230) },
		rosto = "doido", acessorios = { "tentaculos", "fones" }, estagio2 = { "oculos" }, estagio3 = { "antena" },
		descricao = "Plays 8 songs at once. One with each arm.",
	},

	-- ================= FLORESTA =================
	{
		id = "Sapo", nomes = { "Accordion Frog", "Dancing Frog", "King of Country Frog" },
		area = "Floresta", raridade = "Comum", elemento = "Agua", forma = "blob", locomocao = "pula",
		base = st(50, 10, 8, 9), habilidades = { "Linguada", "Forrozinho", "PuloAlto", "XoteSupremo" },
		cores = { corpo = rgb(90, 200, 80), detalhe = rgb(230, 250, 200), extra = rgb(200, 40, 40) },
		rosto = "feliz", acessorios = { "sanfona" }, estagio2 = { "chapeu_couro" }, estagio3 = { "coroa" },
		descricao = "Only knows one song, but plays it really well.",
	},
	{
		id = "Esquilo", nomes = { "Turbine Squirrel", "Jet Squirrel", "Supersonic Squirrel" },
		area = "Floresta", raridade = "Incomum", elemento = "Eletrico", forma = "bipede", locomocao = "anda",
		base = st(42, 12, 6, 16), habilidades = { "Arranhao", "Choquinho", "Turbo", "RaioNozes" },
		cores = { corpo = rgb(200, 120, 60), detalhe = rgb(255, 220, 180), extra = rgb(255, 230, 50) },
		rosto = "doido", acessorios = { "cauda", "turbina" }, estagio2 = { "oculos" }, estagio3 = { "antena" },
		descricao = "Drank 14 coffees. Now sees time in slow motion.",
	},
	{
		id = "Cogumelo", nomes = { "Sleepy Mushroom", "Sleepwalking Mushroom", "Hibernating Mushroom" },
		area = "Floresta", raridade = "Raro", elemento = "Planta", forma = "bipede", locomocao = "anda",
		base = st(70, 11, 12, 5), habilidades = { "Esporos", "Bocejo", "Soneca", "PesadeloFloral" },
		cores = { corpo = rgb(245, 235, 215), detalhe = rgb(210, 50, 70), extra = rgb(255, 255, 255) },
		rosto = "sono", acessorios = { "chapeu_cogumelo" }, estagio2 = { "travesseiro" }, estagio3 = { "manchas" },
		descricao = "If you yawn near it, you lose your turn.",
	},
	{
		id = "Tiozao", nomes = { "Uncle Tree", "Dad Joke Oak", "BBQ Sequoia" },
		area = "Floresta", raridade = "Epico", elemento = "Planta", forma = "bipede", locomocao = "anda",
		base = st(100, 14, 15, 4), habilidades = { "PiadaRuim", "Raizada", "Pave", "FlorestaInteira" },
		cores = { corpo = rgb(120, 80, 45), detalhe = rgb(80, 50, 30), extra = rgb(60, 160, 60) },
		corpo = Vector3.new(3.6, 4.2, 3), rosto = "feliz", escala = 1.1,
		acessorios = { "folhas", "bigode" }, estagio2 = { "oculos" }, estagio3 = { "copa_gigante" },
		descricao = "\"Wood you like to hear a joke?\" — him, every time.",
	},
	{
		id = "Coruja", nomes = { "Wi-Fi Owl", "5G Owl", "Satellite Owl" },
		area = "Floresta", raridade = "Lendario", elemento = "Eletrico", forma = "voador", locomocao = "voa",
		base = st(85, 18, 11, 14), habilidades = { "Bicada", "SinalForte", "Hackear", "Desconectar" },
		cores = { corpo = rgb(120, 90, 160), detalhe = rgb(230, 220, 255), extra = rgb(80, 220, 255) },
		rosto = "serio", acessorios = { "antena", "oculos" }, estagio2 = { "tela_peito" }, estagio3 = { "aureola" },
		descricao = "Knows everyone's Wi-Fi password. Won't tell.",
	},

	-- ================= PÂNTANO =================
	{
		id = "Mosquito", nomes = { "Delivery Mosquito", "Courier Mosquito", "Express Mosquito" },
		area = "Pantano", raridade = "Comum", elemento = "Sombra", forma = "voador", locomocao = "voa",
		base = st(38, 12, 5, 15), habilidades = { "Picada", "Zumbido", "EntregaRapida", "NuvemDeMosquito" },
		cores = { corpo = rgb(70, 70, 80), detalhe = rgb(200, 200, 210), extra = rgb(255, 60, 60) },
		rosto = "doido", acessorios = { "capacete", "bau" }, estagio2 = { "antena" }, estagio3 = { "chamas" },
		descricao = "Delivers in 15 minutes or the next bite is free.",
	},
	{
		id = "Jacare", nomes = { "Booted Gator", "Cowboy Gator", "Sheriff Gator" },
		area = "Pantano", raridade = "Incomum", elemento = "Agua", forma = "quadrupede", locomocao = "nada",
		base = st(65, 14, 11, 8), habilidades = { "Mordida", "ChutaoDeBota", "Lamacal", "RodeioAbissal" },
		cores = { corpo = rgb(70, 130, 60), detalhe = rgb(200, 220, 150), extra = rgb(120, 70, 30) },
		corpo = Vector3.new(2.6, 1.8, 5), rosto = "bravo",
		acessorios = { "cauda", "botas" }, estagio2 = { "chapeu_couro" }, estagio3 = { "estrela_xerife" },
		descricao = "Buys leather boots. Nobody dares to ask what kind.",
	},
	{
		id = "Caldeirao", nomes = { "Witch Pot", "Sorcerer Cauldron", "Dark Cauldron" },
		area = "Pantano", raridade = "Epico", elemento = "Sombra", forma = "objeto", locomocao = "pula",
		base = st(80, 16, 12, 7), habilidades = { "Sopao", "Maldicao", "PocaoCura", "FeiticoPanela" },
		cores = { corpo = rgb(40, 40, 50), detalhe = rgb(140, 255, 90), extra = rgb(130, 60, 200) },
		corpo = Vector3.new(3.4, 2.6, 3.4), rosto = "bravo",
		acessorios = { "gosma", "chapeu_bruxa" }, estagio2 = { "bolhas" }, estagio3 = { "aura_sombra" },
		descricao = "Her soup cures everything. It tastes like socks.",
	},
	{
		id = "Lesma", nomes = { "Influencer Slug", "Viral Slug", "Celebrity Slug" },
		area = "Pantano", raridade = "Raro", elemento = "Planta", forma = "peixe", locomocao = "anda",
		base = st(75, 10, 14, 3), habilidades = { "Gosma", "Selfie", "Cancelamento", "Trending" },
		cores = { corpo = rgb(200, 230, 120), detalhe = rgb(255, 150, 200), extra = rgb(255, 255, 255) },
		rosto = "feliz", acessorios = { "casca", "antena", "celular" }, estagio2 = { "oculos" }, estagio3 = { "coroa" },
		descricao = "3 million followers. Takes 2 hours to reach its own story.",
	},

	-- ================= DESERTO =================
	{
		id = "Cacto", nomes = { "Hugging Cactus", "Needy Cactus", "Eternal Hug Cactus" },
		area = "Deserto", raridade = "Comum", elemento = "Planta", forma = "bipede", locomocao = "anda",
		base = st(55, 12, 10, 6), habilidades = { "Espinhada", "AbracoApertado", "Regar", "AbracoMortal" },
		cores = { corpo = rgb(80, 170, 80), detalhe = rgb(255, 250, 220), extra = rgb(255, 120, 170) },
		rosto = "feliz", acessorios = { "espinhos" }, estagio2 = { "flor" }, estagio3 = { "chapeu_couro" },
		descricao = "Just wants a hug. Nobody wants to give it one.",
	},
	{
		id = "Camelo", nomes = { "Wi-Fi Camel", "Router Camel", "Fiber Optic Camel" },
		area = "Deserto", raridade = "Raro", elemento = "Eletrico", forma = "quadrupede", locomocao = "anda",
		base = st(75, 13, 11, 9), habilidades = { "Cuspida", "SinalForte", "Corcova", "BandaLarga" },
		cores = { corpo = rgb(210, 170, 110), detalhe = rgb(240, 220, 180), extra = rgb(80, 220, 255) },
		rosto = "serio", acessorios = { "corcova", "antena" }, estagio2 = { "tela_peito" }, estagio3 = { "aureola" },
		descricao = "One signal bar on each hump.",
	},
	{
		id = "Piramide", nomes = { "Dancing Pyramid", "Groovy Pyramid", "Legendary Pyramid" },
		area = "Deserto", raridade = "Epico", elemento = "Terra", forma = "objeto", locomocao = "pula",
		base = st(90, 15, 16, 6), habilidades = { "Passinho", "Areiada", "Maldicao", "DancaDosFaraos" },
		cores = { corpo = rgb(230, 200, 120), detalhe = rgb(180, 140, 70), extra = rgb(60, 120, 255) },
		corpo = Vector3.new(3.6, 3.2, 3.6), rosto = "doido",
		acessorios = { "olho_topo" }, estagio2 = { "oculos" }, estagio3 = { "aura_ouro" },
		descricao = "Took 3,000 years to build. Has been dancing for 3,000 years.",
	},
	{
		id = "Escorpiao", nomes = { "Accountant Scorpion", "Auditor Scorpion", "CEO Scorpion" },
		area = "Deserto", raridade = "Lendario", elemento = "Sombra", forma = "quadrupede", locomocao = "anda",
		base = st(85, 20, 13, 12), habilidades = { "Ferroada", "Imposto", "Auditoria", "Falencia" },
		cores = { corpo = rgb(50, 40, 60), detalhe = rgb(255, 210, 60), extra = rgb(255, 255, 255) },
		rosto = "serio", acessorios = { "pincas", "cauda_ferrao", "gravata" }, estagio2 = { "oculos" }, estagio3 = { "aura_sombra" },
		descricao = "Takes 30% of everything you earn. Even XP.",
	},

	-- ================= VULCÃO =================
	{
		id = "Pimentinha", nomes = { "Furious Pepper", "Raging Pepper", "Ghost Pepper" },
		area = "Vulcao", raridade = "Comum", elemento = "Fogo", forma = "bipede", locomocao = "pula",
		base = st(42, 15, 5, 11), habilidades = { "Ardencia", "Birra", "Explosao", "ArdenciaInfinita" },
		cores = { corpo = rgb(230, 30, 30), detalhe = rgb(255, 160, 80), extra = rgb(60, 160, 50) },
		corpo = Vector3.new(2.2, 3.4, 2.2), rosto = "bravo",
		acessorios = { "talo" }, estagio2 = { "chamas" }, estagio3 = { "aura_fogo" },
		descricao = "Always angry. Nobody knows why. Not even her.",
	},
	{
		id = "Churrasqueira", nomes = { "Walking Grill", "Sunday BBQ", "Supreme Grill" },
		area = "Vulcao", raridade = "Incomum", elemento = "Fogo", forma = "objeto", locomocao = "anda",
		base = st(65, 14, 12, 6), habilidades = { "Brasa", "Espetinho", "Fumaceira", "PicanhaDoInfinito" },
		cores = { corpo = rgb(50, 50, 55), detalhe = rgb(255, 120, 30), extra = rgb(180, 60, 50) },
		corpo = Vector3.new(3.4, 2.4, 2.4), rosto = "feliz",
		acessorios = { "grelha", "fumaca" }, estagio2 = { "chapeu_chef" }, estagio3 = { "chamas" },
		descricao = "Shows up every Sunday. Even when not invited.",
	},
	{
		id = "LavaGato", nomes = { "Lava Cat", "Magma Cat", "Volcanic Panther" },
		area = "Vulcao", raridade = "Raro", elemento = "Fogo", forma = "quadrupede", locomocao = "anda",
		base = st(60, 17, 9, 13), habilidades = { "Arranhao", "PataQuente", "Ronronar", "ErupcaoFelina" },
		cores = { corpo = rgb(60, 30, 30), detalhe = rgb(255, 120, 20), extra = rgb(255, 230, 120) },
		rosto = "serio", acessorios = { "orelhas_gato", "cauda", "rachaduras" }, estagio2 = { "chamas" }, estagio3 = { "aura_fogo" },
		descricao = "Knocks your cup off the table. And melts the table.",
	},
	{
		id = "Dragao", nomes = { "Lunchbox Dragon", "Takeout Dragon", "Banquet Dragon" },
		area = "Vulcao", raridade = "Lendario", elemento = "Fogo", forma = "voador", locomocao = "voa",
		base = st(95, 21, 13, 12), habilidades = { "Sopro", "Marmitada", "Esquentar", "BanqueteInfernal" },
		cores = { corpo = rgb(200, 50, 40), detalhe = rgb(255, 210, 90), extra = rgb(240, 240, 240) },
		rosto = "bravo", escala = 1.15, acessorios = { "chifres", "cauda", "marmita" }, estagio2 = { "espinhos" }, estagio3 = { "aura_fogo" },
		descricao = "Heats up everyone's lunch at work. Sometimes too much.",
	},

	-- ================= GELO =================
	{
		id = "Pinguim", nomes = { "Fridge Penguin", "Freezer Penguin", "Cold Storage Penguin" },
		area = "Gelo", raridade = "Comum", elemento = "Gelo", forma = "bipede", locomocao = "nada",
		base = st(55, 12, 12, 7), habilidades = { "Escorregada", "Cubinho", "PortaDaGeladeira", "Congelamento" },
		cores = { corpo = rgb(30, 35, 50), detalhe = rgb(245, 245, 255), extra = rgb(255, 170, 40) },
		rosto = "serio", acessorios = { "bico", "porta_geladeira" }, estagio2 = { "cachecol" }, estagio3 = { "cristais" },
		descricao = "Keeps soda in its belly. Ice cold at the right time.",
	},
	{
		id = "Picole", nomes = { "Ninja Popsicle", "Sensei Popsicle", "Shogun Popsicle" },
		area = "Gelo", raridade = "Raro", elemento = "Gelo", forma = "bipede", locomocao = "anda",
		base = st(55, 18, 8, 15), habilidades = { "GolpeGelado", "Sumir", "PalitoNinja", "NevascaNinja" },
		cores = { corpo = rgb(255, 120, 170), detalhe = rgb(210, 170, 110), extra = rgb(30, 30, 40) },
		corpo = Vector3.new(2.4, 3.6, 1.4), rosto = "serio",
		acessorios = { "palito", "faixa_ninja" }, estagio2 = { "cobertura" }, estagio3 = { "aura_gelo" },
		descricao = "Attacks fast before it melts.",
	},
	{
		id = "Mamute", nomes = { "Ice Cream Mammoth", "Neapolitan Mammoth", "Sundae Mammoth" },
		area = "Gelo", raridade = "Lendario", elemento = "Gelo", forma = "quadrupede", locomocao = "anda",
		base = st(130, 18, 18, 5), habilidades = { "Pisada", "BolaDeSorvete", "Cobertura", "AvalancheSundae" },
		cores = { corpo = rgb(250, 220, 230), detalhe = rgb(130, 80, 50), extra = rgb(255, 250, 240) },
		corpo = Vector3.new(4, 3.4, 5), rosto = "feliz", escala = 1.25,
		acessorios = { "presas_mamute", "calda" }, estagio2 = { "cereja" }, estagio3 = { "aura_gelo" },
		descricao = "Three flavors. None of them is mammoth (phew).",
	},
	{
		id = "BonecoNeve", nomes = { "Gossip Snowman", "Big Gossip Snowman", "Reporter Snowman" },
		area = "Gelo", raridade = "Incomum", elemento = "Gelo", forma = "blob", locomocao = "pula",
		base = st(60, 11, 11, 7), habilidades = { "BolaDeNeve", "Fofoca", "Cachecolada", "NevascaNinja" },
		cores = { corpo = rgb(245, 250, 255), detalhe = rgb(255, 140, 30), extra = rgb(200, 40, 40) },
		rosto = "doido", acessorios = { "cenoura", "cachecol" }, estagio2 = { "cartola" }, estagio3 = { "cristais" },
		descricao = "Knows everything about everyone. Tells everything too.",
	},

	-- ================= CIDADE =================
	{
		id = "Hidrante", nomes = { "Angry Hydrant", "Big Hydrant", "Fire Chief Hydrant" },
		area = "Cidade", raridade = "Comum", elemento = "Agua", forma = "objeto", locomocao = "pula",
		base = st(60, 13, 13, 6), habilidades = { "Jato", "Birra", "Enchente", "TsunamiUrbano" },
		cores = { corpo = rgb(220, 30, 30), detalhe = rgb(255, 220, 60), extra = rgb(200, 200, 200) },
		corpo = Vector3.new(2.4, 3.4, 2.4), rosto = "bravo",
		acessorios = { "tampa", "bocal" }, estagio2 = { "capacete" }, estagio3 = { "gotas" },
		descricao = "No dog goes near it. For a good reason.",
	},
	{
		id = "GeladeiraGamer", nomes = { "Gamer Fridge", "Pro Player Fridge", "World Champion Fridge" },
		area = "Cidade", raridade = "Raro", elemento = "Eletrico", forma = "objeto", locomocao = "anda",
		base = st(80, 15, 14, 8), habilidades = { "Choquinho", "RageQuit", "Lag", "Speedrun" },
		cores = { corpo = rgb(230, 235, 240), detalhe = rgb(40, 40, 50), extra = rgb(60, 255, 120) },
		corpo = Vector3.new(2.8, 4.4, 2.4), rosto = "doido",
		acessorios = { "fones", "luzes_rgb" }, estagio2 = { "controle" }, estagio3 = { "aura_eletrica" },
		descricao = "Games 20 hours a day. The food inside went bad ages ago.",
	},
	{
		id = "Onibus", nomes = { "Caterpillar Bus", "Double Bendy Bus", "Infinite Express Bus" },
		area = "Cidade", raridade = "Epico", elemento = "Terra", forma = "peixe", locomocao = "anda",
		base = st(110, 15, 17, 9), habilidades = { "Atropelo", "Buzinada", "Lotado", "PontoFinal" },
		cores = { corpo = rgb(250, 200, 30), detalhe = rgb(40, 40, 50), extra = rgb(160, 220, 255) },
		corpo = Vector3.new(2.6, 2.6, 6.5), rosto = "feliz",
		acessorios = { "rodas", "janelas" }, estagio2 = { "letreiro" }, estagio3 = { "antena" },
		descricao = "Always packed. Never comes when you need it.",
	},
	{
		id = "TVFantasma", nomes = { "Ghost TV", "Haunted Tube TV", "Afterlife Big Screen" },
		area = "Cidade", raridade = "Lendario", elemento = "Sombra", forma = "objeto", locomocao = "voa",
		base = st(85, 20, 12, 13), habilidades = { "Chiado", "Assombrar", "MudarDeCanal", "FimDeTransmissao" },
		cores = { corpo = rgb(80, 70, 90), detalhe = rgb(200, 255, 230), extra = rgb(255, 255, 255) },
		corpo = Vector3.new(3.4, 3, 2.6), rosto = "doido",
		acessorios = { "tela_rosto", "antena", "lencol" }, estagio2 = { "chiado" }, estagio3 = { "aura_sombra" },
		descricao = "Only shows reruns. At 3 AM. At max volume.",
	},

	-- ================= CÉU =================
	{
		id = "Pombo", nomes = { "Executive Pigeon", "Manager Pigeon", "CEO Pigeon" },
		area = "Ceu", raridade = "Incomum", elemento = "Normal", forma = "voador", locomocao = "voa",
		base = st(55, 14, 9, 14), habilidades = { "Bicada", "Reuniao", "Planilha", "DemissaoEmMassa" },
		cores = { corpo = rgb(150, 150, 165), detalhe = rgb(110, 200, 170), extra = rgb(30, 30, 40) },
		rosto = "serio", acessorios = { "bico", "gravata", "maleta" }, estagio2 = { "oculos" }, estagio3 = { "cartola" },
		descricao = "Has a meeting at 9:00. And 9:15. And 9:30.",
	},
	{
		id = "Nuvem", nomes = { "Popcorn Cloud", "Cinema Cloud", "Popcorn Storm" },
		area = "Ceu", raridade = "Raro", elemento = "Eletrico", forma = "blob", locomocao = "voa",
		base = st(65, 15, 10, 11), habilidades = { "Pipoca", "Trovaozinho", "Garoa", "TempestadePipoca" },
		cores = { corpo = rgb(250, 250, 255), detalhe = rgb(255, 230, 120), extra = rgb(255, 60, 60) },
		corpo = Vector3.new(4, 2.6, 3), rosto = "feliz",
		acessorios = { "fofo", "pipocas" }, estagio2 = { "raios" }, estagio3 = { "aura_eletrica" },
		descricao = "Rains popcorn. Buttered if it's in a good mood.",
	},
	{
		id = "AviaoPapel", nomes = { "Honest Paper Plane", "Paper Jet", "Origami Fighter" },
		area = "Ceu", raridade = "Epico", elemento = "Normal", forma = "voador", locomocao = "voa",
		base = st(60, 18, 8, 18), habilidades = { "Cortezinho", "Verdade", "Looping", "BombardeioDeBilhetes" },
		cores = { corpo = rgb(250, 250, 250), detalhe = rgb(80, 140, 255), extra = rgb(255, 80, 80) },
		rosto = "serio", acessorios = { "rabisco" }, estagio2 = { "oculos" }, estagio3 = { "aura_ouro" },
		descricao = "Only tells the truth. Nobody wants to hear it.",
	},
	{
		id = "Fenix", nomes = { "Cotton Candy Phoenix", "Carnival Phoenix", "Festival Phoenix" },
		area = "Ceu", raridade = "Mitico", elemento = "Fogo", forma = "voador", locomocao = "voa",
		base = st(100, 22, 14, 16), habilidades = { "Sopro", "AlgodaoDoce", "Renascer", "FestaJunina" },
		cores = { corpo = rgb(255, 150, 210), detalhe = rgb(150, 220, 255), extra = rgb(255, 230, 120) },
		rosto = "feliz", escala = 1.2, acessorios = { "crista", "cauda" }, estagio2 = { "chamas" }, estagio3 = { "aura_ouro" },
		descricao = "Rises from the ashes. The ashes are sugar.",
	},

	-- ================= ABISMO =================
	{
		id = "Lula", nomes = { "Lantern Squid", "Lighthouse Squid", "Abyssal Squid" },
		area = "Abismo", raridade = "Raro", elemento = "Sombra", forma = "blob", locomocao = "nada",
		base = st(75, 17, 11, 11), habilidades = { "Tentaculada", "TintaNeon", "Farol", "EscuridaoTotal" },
		cores = { corpo = rgb(40, 30, 80), detalhe = rgb(120, 255, 240), extra = rgb(255, 255, 140) },
		rosto = "doido", acessorios = { "tentaculos", "lanterna" }, estagio2 = { "manchas" }, estagio3 = { "aura_sombra" },
		descricao = "Afraid of the dark. Lives in the darkest place in the world.",
	},
	{
		id = "Cubo", nomes = { "Infinite Cube", "Hypercube", "Smiling Tesseract" },
		area = "Abismo", raridade = "Mitico", elemento = "Sombra", forma = "blob", locomocao = "voa",
		base = st(110, 23, 18, 12), habilidades = { "Glitch", "Teleporte", "Recursao", "Paradoxo" },
		cores = { corpo = rgb(30, 20, 50), detalhe = rgb(255, 60, 200), extra = rgb(80, 255, 255) },
		corpo = Vector3.new(3.6, 3.6, 3.6), rosto = "serio",
		acessorios = { "cubos_orbita" }, estagio2 = { "olho_topo" }, estagio3 = { "aura_sombra" },
		descricao = "Has more sides than it should.",
	},
	{
		id = "Erro404", nomes = { "Lil Error 404", "Error 500", "Supreme Blue Screen" },
		area = "Abismo", raridade = "Secreto", elemento = "Eletrico", forma = "objeto", locomocao = "voa",
		base = st(120, 26, 16, 18), habilidades = { "Glitch", "Lag", "Travar", "ReiniciarTudo" },
		cores = { corpo = rgb(20, 70, 200), detalhe = rgb(255, 255, 255), extra = rgb(255, 60, 60) },
		corpo = Vector3.new(3.6, 3, 1.2), rosto = "doido",
		acessorios = { "tela_rosto", "pixels" }, estagio2 = { "chiado" }, estagio3 = { "aura_eletrica" },
		descricao = "Nobody knows where it came from. Page not found.",
	},
	{
		id = "Abissal", nomes = { "Bill Fish", "Interest Fish", "Invoice Leviathan" },
		area = "Abismo", raridade = "Epico", elemento = "Agua", forma = "peixe", locomocao = "nada",
		base = st(90, 19, 13, 10), habilidades = { "Mordida", "Cobranca", "Juros", "MordidaAbissal" },
		cores = { corpo = rgb(20, 40, 60), detalhe = rgb(255, 255, 255), extra = rgb(120, 255, 160) },
		rosto = "bravo", acessorios = { "barbatana", "lanterna" }, estagio2 = { "dentes" }, estagio3 = { "aura_sombra" },
		descricao = "Shows up every month. Always bigger.",
	},

	-- ================= LEVA 2: ILHAS ATUAIS =================
	{
		id = "Minhocao", nomes = { "Pajama Worm", "Sleepwalking Worm", "Blanket Worm" },
		area = "Prado", raridade = "Incomum", elemento = "Terra", forma = "peixe", locomocao = "anda",
		base = st(55, 10, 10, 6), habilidades = { "Rolada", "Bocejo", "Cavar", "PureAvalanche" },
		cores = { corpo = rgb(240, 150, 160), detalhe = rgb(120, 170, 255), extra = rgb(255, 255, 255) },
		corpo = Vector3.new(1.8, 1.8, 4.5), rosto = "sono",
		acessorios = { "touca" }, estagio2 = { "travesseiro" }, estagio3 = { "coroa" },
		descricao = "Wakes up at noon, eats breakfast and goes back to sleep.",
	},
	{
		id = "Galinha", nomes = { "Alarm Clock Hen", "Alarm Hen", "Siren Hen" },
		area = "Prado", raridade = "Raro", elemento = "Eletrico", forma = "voador", locomocao = "voa",
		base = st(55, 14, 8, 13), habilidades = { "Bicada", "Cocorico", "Trovaozinho", "AlarmeInfinito" },
		cores = { corpo = rgb(250, 250, 245), detalhe = rgb(255, 210, 60), extra = rgb(255, 150, 40) },
		rosto = "doido", acessorios = { "bico", "crista_galo" }, estagio2 = { "sinos" }, estagio3 = { "aura_eletrica" },
		descricao = "Goes off at 5 AM. No snooze button.",
	},
	{
		id = "Gaivota", nomes = { "Thief Seagull", "Robber Seagull", "Boss Seagull" },
		area = "Praia", raridade = "Comum", elemento = "Normal", forma = "voador", locomocao = "voa",
		base = st(42, 11, 6, 14), habilidades = { "Bicada", "RoubarBatata", "Looping", "BombardeioDeBilhetes" },
		cores = { corpo = rgb(240, 240, 245), detalhe = rgb(150, 160, 175), extra = rgb(255, 190, 40) },
		rosto = "bravo", acessorios = { "bico", "batata_frita" }, estagio2 = { "tapa_olho" }, estagio3 = { "chapeu_pirata" },
		descricao = "Has stolen more fries than you've eaten in your life.",
	},
	{
		id = "EstrelaMar", nomes = { "Singing Starfish", "Pop Star Starfish", "Diva Starfish" },
		area = "Praia", raridade = "Raro", elemento = "Agua", forma = "blob", locomocao = "pula",
		base = st(62, 13, 10, 10), habilidades = { "NotaAguda", "Jato", "AriaCurativa", "OperaFinal" },
		cores = { corpo = rgb(255, 140, 90), detalhe = rgb(255, 210, 160), extra = rgb(255, 80, 160) },
		corpo = Vector3.new(3.2, 2, 3), rosto = "feliz",
		acessorios = { "pontas_estrela", "microfone" }, estagio2 = { "oculos" }, estagio3 = { "aura_ouro" },
		descricao = "Toured all 7 seas. Only sold tickets in one.",
	},
	{
		id = "Joaninha", nomes = { "Tank Ladybug", "Armored Ladybug", "Fortress Ladybug" },
		area = "Floresta", raridade = "Raro", elemento = "Terra", forma = "quadrupede", locomocao = "anda",
		base = st(80, 11, 16, 5), habilidades = { "Atropelo", "CascaDura", "Canhonada", "PontoFinal" },
		cores = { corpo = rgb(220, 30, 40), detalhe = rgb(20, 20, 25), extra = rgb(120, 130, 110) },
		corpo = Vector3.new(3, 2, 3.6), rosto = "serio",
		acessorios = { "pintas", "antena" }, estagio2 = { "canhao" }, estagio3 = { "espinhos" },
		descricao = "Cute on the outside. Armored on the inside too.",
	},
	{
		id = "Pato", nomes = { "Rubber Duck", "Bathtub Duck", "Admiral Duck" },
		area = "Pantano", raridade = "Incomum", elemento = "Agua", forma = "blob", locomocao = "nada",
		base = st(58, 11, 10, 9), habilidades = { "Quack", "Jato", "Onda", "TsunamiUrbano" },
		cores = { corpo = rgb(255, 220, 40), detalhe = rgb(255, 140, 30), extra = rgb(60, 120, 255) },
		rosto = "feliz", acessorios = { "bico" }, estagio2 = { "bolhas" }, estagio3 = { "chapeu_pirata" },
		descricao = "Goes quack when squeezed. Nobody should squeeze it.",
	},
	{
		id = "Tatu", nomes = { "Bowling Ball Armadillo", "Strike Armadillo", "Champion Armadillo" },
		area = "Deserto", raridade = "Incomum", elemento = "Terra", forma = "quadrupede", locomocao = "anda",
		base = st(62, 12, 14, 9), habilidades = { "Rolada", "Strike", "CascaDura", "PontoFinal" },
		cores = { corpo = rgb(150, 120, 100), detalhe = rgb(100, 80, 65), extra = rgb(60, 60, 200) },
		rosto = "doido", acessorios = { "carapaca", "orelhas_gato" }, estagio2 = { "faixa_ninja" }, estagio3 = { "aura_ouro" },
		descricao = "Knocks down 10 pins in one roll. And the wall behind them.",
	},
	{
		id = "Marshmallow", nomes = { "Toasted Marshmallow", "Flaming Marshmallow", "Supernova Marshmallow" },
		area = "Vulcao", raridade = "Epico", elemento = "Fogo", forma = "blob", locomocao = "pula",
		base = st(85, 16, 11, 8), habilidades = { "Tostada", "Grudar", "Esquentar", "ErupcaoFelina" },
		cores = { corpo = rgb(255, 240, 230), detalhe = rgb(190, 120, 60), extra = rgb(255, 150, 40) },
		corpo = Vector3.new(3, 2.8, 3), rosto = "feliz",
		acessorios = { "palito", "tostado" }, estagio2 = { "chamas" }, estagio3 = { "aura_fogo" },
		descricao = "Burnt on the outside, happy on the inside.",
	},
	{
		id = "Urso", nomes = { "Slipper Bear", "Big Polar Bear", "Eternal Blanket Bear" },
		area = "Gelo", raridade = "Epico", elemento = "Gelo", forma = "quadrupede", locomocao = "anda",
		base = st(110, 16, 15, 6), habilidades = { "Pisada", "AbracoApertado", "Soneca", "AvalancheSundae" },
		cores = { corpo = rgb(245, 248, 255), detalhe = rgb(255, 150, 190), extra = rgb(120, 190, 255) },
		corpo = Vector3.new(3.2, 2.6, 4.4), rosto = "sono", escala = 1.1,
		acessorios = { "orelhas_urso", "pantufas" }, estagio2 = { "cachecol" }, estagio3 = { "aura_gelo" },
		descricao = "Hibernates 11 months. The other month, it naps.",
	},
	{
		id = "Semaforo", nomes = { "Undecided Traffic Light", "Confused Traffic Light", "Chaotic Traffic Light" },
		area = "Cidade", raridade = "Incomum", elemento = "Eletrico", forma = "objeto", locomocao = "pula",
		base = st(60, 13, 12, 10), habilidades = { "Choquinho", "SinalAmarelo", "Lag", "Speedrun" },
		cores = { corpo = rgb(40, 40, 45), detalhe = rgb(255, 210, 40), extra = rgb(60, 255, 120) },
		corpo = Vector3.new(2, 4, 1.8), rosto = "doido",
		acessorios = { "luzes_semaforo" }, estagio2 = { "capacete" }, estagio3 = { "aura_eletrica" },
		descricao = "Turns green, red and yellow at the same time. Good luck.",
	},
	{
		id = "Balao", nomes = { "Deflated Balloon", "Party Balloon", "Giant Parade Balloon" },
		area = "Ceu", raridade = "Comum", elemento = "Normal", forma = "blob", locomocao = "voa",
		base = st(45, 11, 7, 12), habilidades = { "Tremida", "Estouro", "Garoa", "TempestadePipoca" },
		cores = { corpo = rgb(255, 80, 120), detalhe = rgb(255, 255, 255), extra = rgb(255, 230, 80) },
		corpo = Vector3.new(3, 3, 3), rosto = "feliz",
		acessorios = { "barbante" }, estagio2 = { "confete" }, estagio3 = { "coroa" },
		descricao = "Survived 300 birthday parties. Barely.",
	},

	-- ================= LUA DE QUEIJO (espaço) =================
	{
		id = "QueijoLunar", nomes = { "Lil Moon Cheese", "Crater Cheese", "Eclipse Cheese" },
		area = "Lua", raridade = "Comum", elemento = "Terra", forma = "blob", locomocao = "pula",
		base = st(70, 16, 15, 9), habilidades = { "Queijada", "Pisada", "GravidadeZero", "ChuvaDeMeteoros" },
		cores = { corpo = rgb(255, 215, 90), detalhe = rgb(220, 170, 50), extra = rgb(255, 245, 180) },
		corpo = Vector3.new(3.4, 2.4, 3), rosto = "feliz",
		acessorios = { "crateras" }, estagio2 = { "capacete_espacial" }, estagio3 = { "estrelas" },
		descricao = "The Moon was always made of cheese. It just confirmed it.",
	},
	{
		id = "AstroBatata", nomes = { "Astro-Potato", "Commander Potato", "Interstellar Potato" },
		area = "Lua", raridade = "Incomum", elemento = "Normal", forma = "bipede", locomocao = "anda",
		base = st(75, 17, 15, 10), habilidades = { "Investida", "GravidadeZero", "ContagemRegressiva", "Supernova" },
		cores = { corpo = rgb(190, 140, 80), detalhe = rgb(240, 240, 245), extra = rgb(255, 120, 40) },
		rosto = "serio", acessorios = { "capacete_espacial", "mochila_jato" }, estagio2 = { "bandeira" }, estagio3 = { "estrelas" },
		descricao = "First potato on the Moon. Got fried on the way back.",
	},
	{
		id = "ETFofoqueiro", nomes = { "Gossip Alien", "Reporter Alien", "News Anchor Alien" },
		area = "Lua", raridade = "Raro", elemento = "Sombra", forma = "bipede", locomocao = "anda",
		base = st(72, 19, 13, 13), habilidades = { "Fofoca", "Abducao", "RaioLunar", "EscuridaoTotal" },
		cores = { corpo = rgb(120, 230, 120), detalhe = rgb(60, 60, 80), extra = rgb(255, 60, 200) },
		rosto = "doido", acessorios = { "antenas_et", "microfone" }, estagio2 = { "oculos" }, estagio3 = { "aura_sombra" },
		descricao = "Came from another galaxy just to know your business.",
	},
	{
		id = "Foguete", nomes = { "Hasty Rocket", "Late Rocket", "Hyperspace Rocket" },
		area = "Lua", raridade = "Epico", elemento = "Fogo", forma = "objeto", locomocao = "voa",
		base = st(80, 21, 12, 17), habilidades = { "Sopro", "ContagemRegressiva", "Explosao", "Supernova" },
		cores = { corpo = rgb(240, 240, 245), detalhe = rgb(220, 40, 50), extra = rgb(100, 180, 255) },
		corpo = Vector3.new(2.2, 4.4, 2.2), rosto = "bravo",
		acessorios = { "bico_foguete", "propulsor", "janela_foguete" }, estagio2 = { "aletas" }, estagio3 = { "aura_fogo" },
		descricao = "Leaves 10 minutes late and arrives 10 minutes early.",
	},
	{
		id = "Satelite", nomes = { "Gossip Satellite", "Spy Satellite", "Gossip Space Station" },
		area = "Lua", raridade = "Lendario", elemento = "Eletrico", forma = "objeto", locomocao = "voa",
		base = st(90, 22, 15, 14), habilidades = { "SinalForte", "Hackear", "RaioLunar", "Desconectar" },
		cores = { corpo = rgb(200, 200, 210), detalhe = rgb(40, 70, 180), extra = rgb(255, 210, 60) },
		corpo = Vector3.new(2.6, 2.6, 2.6), rosto = "serio",
		acessorios = { "paineis_solares", "antena" }, estagio2 = { "tela_peito" }, estagio3 = { "estrelas" },
		descricao = "Sees everything from up there. Comments on everything too.",
	},

	-- ================= NEBULOSA NEON (espaço) =================
	{
		id = "Estrelinha", nomes = { "Lil Shooting Star", "Guiding Star", "Giant Star" },
		area = "Nebulosa", raridade = "Comum", elemento = "Eletrico", forma = "blob", locomocao = "voa",
		base = st(68, 18, 13, 15), habilidades = { "Pipoca", "RaioLunar", "PedidoDeDesejo", "Supernova" },
		cores = { corpo = rgb(255, 230, 90), detalhe = rgb(255, 255, 200), extra = rgb(255, 140, 220) },
		corpo = Vector3.new(2.8, 2.6, 2.4), rosto = "feliz",
		acessorios = { "pontas_estrela", "rastro" }, estagio2 = { "estrelas" }, estagio3 = { "aura_ouro" },
		descricao = "Grants one wish a day. Usually the wrong one.",
	},
	{
		id = "Cometa", nomes = { "Late Comet", "Speedy Comet", "Legendary Comet" },
		area = "Nebulosa", raridade = "Raro", elemento = "Fogo", forma = "peixe", locomocao = "voa",
		base = st(75, 22, 12, 18), habilidades = { "Sopro", "Investida", "ChuvaDeMeteoros", "Supernova" },
		cores = { corpo = rgb(120, 200, 255), detalhe = rgb(255, 150, 60), extra = rgb(255, 255, 255) },
		corpo = Vector3.new(2.2, 2.2, 3.6), rosto = "bravo",
		acessorios = { "rastro", "crateras" }, estagio2 = { "chamas" }, estagio3 = { "aura_fogo" },
		descricao = "Comes by every 76 years. Always forgets something.",
	},
	{
		id = "PolvoGalactico", nomes = { "Galactic Octopus", "Cosmic Octopus", "Multiverse Octopus" },
		area = "Nebulosa", raridade = "Epico", elemento = "Eletrico", forma = "blob", locomocao = "voa",
		base = st(88, 21, 14, 13), habilidades = { "Tentaculada", "Abducao", "GravidadeZero", "RaveEletrica" },
		cores = { corpo = rgb(110, 40, 200), detalhe = rgb(80, 255, 240), extra = rgb(255, 80, 200) },
		rosto = "doido", acessorios = { "tentaculos", "capacete_espacial" }, estagio2 = { "estrelas" }, estagio3 = { "aura_eletrica" },
		descricao = "Has 8 arms and each one is in a different galaxy.",
	},
	{
		id = "Ovni", nomes = { "Taxi UFO", "Luxury Ride UFO", "Express Mothership" },
		area = "Nebulosa", raridade = "Lendario", elemento = "Eletrico", forma = "objeto", locomocao = "voa",
		base = st(95, 23, 16, 16), habilidades = { "Abducao", "RaioLunar", "Turbo", "BuracoNegro" },
		cores = { corpo = rgb(170, 180, 200), detalhe = rgb(120, 255, 160), extra = rgb(255, 230, 80) },
		corpo = Vector3.new(4.2, 1.6, 4.2), rosto = "feliz",
		acessorios = { "cupula_ovni", "luzes_ovni" }, estagio2 = { "raio_trator" }, estagio3 = { "aura_eletrica" },
		descricao = "Charges per light-year. Accepts intergalactic payments.",
	},
	{
		id = "BuracoNegro", nomes = { "Lil Black Hole", "Hungry Black Hole", "Supreme Black Hole" },
		area = "Nebulosa", raridade = "Mitico", elemento = "Sombra", forma = "blob", locomocao = "voa",
		base = st(115, 25, 18, 13), habilidades = { "Glitch", "GravidadeZero", "Abducao", "BuracoNegro" },
		cores = { corpo = rgb(15, 10, 25), detalhe = rgb(255, 120, 40), extra = rgb(200, 120, 255) },
		corpo = Vector3.new(3.2, 3.2, 3.2), rosto = "doido",
		acessorios = { "anel_planeta", "estrelas" }, estagio2 = { "cubos_orbita" }, estagio3 = { "aura_sombra" },
		descricao = "Eats everything. Even light. Even your homework.",
	},
	{
		id = "Planetinha", nomes = { "Lil Ringed Planet", "Smiling Planet", "King of the System Planet" },
		area = "Nebulosa", raridade = "Secreto", elemento = "Terra", forma = "blob", locomocao = "voa",
		base = st(125, 27, 20, 15), habilidades = { "Pisada", "ChuvaDeMeteoros", "GravidadeZero", "Supernova" },
		cores = { corpo = rgb(240, 170, 90), detalhe = rgb(200, 120, 60), extra = rgb(150, 220, 255) },
		corpo = Vector3.new(3.4, 3.4, 3.4), rosto = "feliz",
		acessorios = { "anel_planeta", "crateras" }, estagio2 = { "estrelas" }, estagio3 = { "coroa" },
		descricao = "Has 3 pet moons. One of them bites.",
	},

	-- ============ EXCLUSIVOS DE CHEFE (não nascem no mapa) ============
	{
		id = "MiniTorradao", nomes = { "Royal Lil Toast", "Princess Toast", "Queen Toast" },
		area = "Prado", raridade = "Mitico", elemento = "Fogo", forma = "objeto", locomocao = "pula", spawnavel = false,
		base = st(90, 20, 14, 12), habilidades = { "Tostada", "ManteigaQuente", "MigalhaReal", "TorradaFinal" },
		cores = { corpo = rgb(240, 180, 90), detalhe = rgb(120, 70, 30), extra = rgb(255, 215, 60) },
		corpo = Vector3.new(3, 3.4, 1.2), rosto = "feliz",
		acessorios = { "coroa" }, estagio2 = { "manteiga" }, estagio3 = { "aura_ouro" },
		descricao = "Heir to the breakfast throne.",
	},
	{
		id = "MiniAlmirante", nomes = { "Sailor Crab", "First Mate Crab", "Admiral Crab" },
		area = "Praia", raridade = "Mitico", elemento = "Agua", forma = "quadrupede", locomocao = "nada", spawnavel = false,
		base = st(95, 19, 17, 11), habilidades = { "Pincada", "Canhonada", "CascaDura", "TsunamiDeCafe" },
		cores = { corpo = rgb(255, 110, 70), detalhe = rgb(30, 50, 110), extra = rgb(255, 215, 60) },
		rosto = "bravo", acessorios = { "pincas", "chapeu_pirata" }, estagio2 = { "tapa_olho" }, estagio3 = { "aura_ouro" },
		descricao = "Commands a fleet of sand buckets.",
	},
	{
		id = "MiniRaiz", nomes = { "Grumpy Sprout", "Cranky Seedling", "Ancient Tree" },
		area = "Floresta", raridade = "Mitico", elemento = "Planta", forma = "bipede", locomocao = "anda", spawnavel = false,
		base = st(110, 18, 18, 8), habilidades = { "Raizada", "Esporos", "AriaCurativa", "FlorestaInteira" },
		cores = { corpo = rgb(110, 75, 45), detalhe = rgb(255, 160, 200), extra = rgb(80, 200, 80) },
		rosto = "bravo", acessorios = { "folhas", "flor" }, estagio2 = { "bigode" }, estagio3 = { "copa_gigante" },
		descricao = "Has been complaining since the age of dinosaurs.",
	},
	{
		id = "MiniSapoRei", nomes = { "Choking Tadpole", "Prince Frog", "Emperor Frog" },
		area = "Pantano", raridade = "Mitico", elemento = "Agua", forma = "blob", locomocao = "pula", spawnavel = false,
		base = st(105, 20, 15, 12), habilidades = { "Linguada", "Arroto", "Lamacal", "XoteSupremo" },
		cores = { corpo = rgb(60, 160, 90), detalhe = rgb(255, 230, 120), extra = rgb(150, 60, 200) },
		rosto = "doido", acessorios = { "coroa" }, estagio2 = { "gosma" }, estagio3 = { "aura_sombra" },
		descricao = "Swallowed a crown. Now it's royalty.",
	},
	{
		id = "MiniFarao", nomes = { "Offline Mummy", "Connected Mummy", "Online Pharaoh" },
		area = "Deserto", raridade = "Mitico", elemento = "Terra", forma = "bipede", locomocao = "anda", spawnavel = false,
		base = st(100, 21, 16, 11), habilidades = { "Areiada", "SinalForte", "Maldicao", "DancaDosFaraos" },
		cores = { corpo = rgb(235, 225, 200), detalhe = rgb(60, 110, 230), extra = rgb(255, 210, 60) },
		rosto = "serio", acessorios = { "faixas", "antena" }, estagio2 = { "coroa_farao" }, estagio3 = { "aura_ouro" },
		descricao = "Has been looking for signal for 4,000 years.",
	},
	{
		id = "MiniChurrasco", nomes = { "Flaming Lil Sausage", "Warrior Sausage", "Legendary Sausage" },
		area = "Vulcao", raridade = "Mitico", elemento = "Fogo", forma = "peixe", locomocao = "anda", spawnavel = false,
		base = st(95, 24, 13, 13), habilidades = { "Brasa", "Espetinho", "Explosao", "PicanhaDoInfinito" },
		cores = { corpo = rgb(170, 50, 40), detalhe = rgb(255, 160, 60), extra = rgb(255, 230, 120) },
		corpo = Vector3.new(2, 2, 5), rosto = "bravo",
		acessorios = { "chamas" }, estagio2 = { "espinhos" }, estagio3 = { "aura_fogo" },
		descricao = "Escaped from the boss's grill. Is very mad about it.",
	},
	{
		id = "MiniFreezer", nomes = { "Lil Ice Cube", "Glacial Ice Tray", "Ancestral Iceberg" },
		area = "Gelo", raridade = "Mitico", elemento = "Gelo", forma = "blob", locomocao = "pula", spawnavel = false,
		base = st(115, 19, 20, 9), habilidades = { "Cubinho", "GolpeGelado", "PortaDaGeladeira", "Congelamento" },
		cores = { corpo = rgb(190, 235, 255), detalhe = rgb(90, 180, 255), extra = rgb(255, 255, 255) },
		corpo = Vector3.new(3, 3, 3), rosto = "feliz",
		acessorios = { "cristais" }, estagio2 = { "cachecol" }, estagio3 = { "aura_gelo" },
		descricao = "Fell out of the boss's ice tray and decided to be a hero.",
	},
	{
		id = "MiniPrefeito", nomes = { "Lil Honk Robot", "Councilor Robot", "Governor Robot" },
		area = "Cidade", raridade = "Mitico", elemento = "Eletrico", forma = "bipede", locomocao = "anda", spawnavel = false,
		base = st(100, 22, 17, 12), habilidades = { "Buzinada", "Choquinho", "Reuniao", "Speedrun" },
		cores = { corpo = rgb(170, 175, 190), detalhe = rgb(255, 210, 40), extra = rgb(255, 60, 60) },
		rosto = "serio", acessorios = { "antena", "gravata" }, estagio2 = { "cartola" }, estagio3 = { "aura_eletrica" },
		descricao = "Promises everything. Delivers honks.",
	},
	{
		id = "MiniPombo", nomes = { "Intern Pigeon", "Trainee Pigeon", "Imperial Pigeon" },
		area = "Ceu", raridade = "Mitico", elemento = "Normal", forma = "voador", locomocao = "voa", spawnavel = false,
		base = st(95, 22, 14, 17), habilidades = { "Bicada", "Planilha", "Looping", "DemissaoEmMassa" },
		cores = { corpo = rgb(200, 200, 215), detalhe = rgb(150, 80, 220), extra = rgb(255, 215, 60) },
		rosto = "serio", acessorios = { "bico", "coroa" }, estagio2 = { "capa" }, estagio3 = { "aura_ouro" },
		descricao = "Started out serving coffee. Will end up owning the sky.",
	},
	{
		id = "MiniBug", nomes = { "Lil Bug", "Critical Bug", "Legendary Bug" },
		area = "Abismo", raridade = "Secreto", elemento = "Sombra", forma = "quadrupede", locomocao = "voa", spawnavel = false,
		base = st(130, 27, 18, 16), habilidades = { "Glitch", "Teleporte", "Travar", "ReiniciarTudo" },
		cores = { corpo = rgb(10, 10, 10), detalhe = rgb(0, 255, 120), extra = rgb(255, 0, 200) },
		rosto = "doido", acessorios = { "pixels", "antena" }, estagio2 = { "chiado" }, estagio3 = { "aura_eletrica" },
		descricao = "Nobody could fix it. So it became the mascot.",
	},
	{
		id = "MiniLua", nomes = { "Moon Cheese Slice", "Royal Moon Cheese", "Cosmic Imperial Cheese" },
		area = "Lua", raridade = "Mitico", elemento = "Terra", forma = "blob", locomocao = "pula", spawnavel = false,
		base = st(135, 28, 20, 14), habilidades = { "Queijada", "RaioLunar", "GravidadeZero", "ChuvaDeMeteoros" },
		cores = { corpo = rgb(255, 225, 110), detalhe = rgb(230, 170, 50), extra = rgb(200, 150, 255) },
		corpo = Vector3.new(3, 2.4, 3), rosto = "feliz",
		acessorios = { "crateras", "coroa" }, estagio2 = { "capacete_espacial" }, estagio3 = { "aura_ouro" },
		descricao = "Fell from the Empress's crown and decided to stay.",
	},
	{
		id = "MiniVacuo", nomes = { "Lil Void", "Curious Void", "Absolute Void" },
		area = "Nebulosa", raridade = "Secreto", elemento = "Sombra", forma = "voador", locomocao = "voa", spawnavel = false,
		base = st(140, 30, 20, 18), habilidades = { "Abducao", "BuracoNegro", "Teleporte", "Supernova" },
		cores = { corpo = rgb(20, 15, 40), detalhe = rgb(140, 80, 255), extra = rgb(80, 255, 240) },
		rosto = "serio", acessorios = { "estrelas", "aureola" }, estagio2 = { "cubos_orbita" }, estagio3 = { "aura_sombra" },
		descricao = "Nobody knows what's inside. Not even it.",
	},
}

-- Monstros e áreas das ilhas novas (Vale Brigadeiro e Baía Banguela)
do
	local Novos = require(script.Parent.MonstrosNovos)
	for _, a in ipairs(Novos.AREAS) do table.insert(Data.AREAS, a) end
	for _, m in ipairs(Novos.LISTA) do table.insert(Data.LISTA, m) end
end

-- Leva extra: monstros novos em todas as ilhas (MonstrosExtras)
do
	local Extras = require(script.Parent.MonstrosExtras)
	for _, m in ipairs(Extras.LISTA) do table.insert(Data.LISTA, m) end
end

-- Leva das feras: criaturas do mar, aves mitológicas e felinos/canídeos de fogo (MonstrosFeras)
do
	local Feras = require(script.Parent.MonstrosFeras)
	for _, m in ipairs(Feras.LISTA) do table.insert(Data.LISTA, m) end
end

return Data
