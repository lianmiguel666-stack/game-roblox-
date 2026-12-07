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
		nome = "Comum", cor = rgb(190, 190, 190), peso = 600, mult = 1.0,
		captura = { pontos = 3, tempo = 6, tamanho = 1.0, movem = false, erros = 3 },
		recompensa = { moedas = 15, xp = 10 },
		evolucao = { { moedas = 250, gemas = 0 }, { moedas = 2500, gemas = 5 } },
	},
	Incomum = {
		nome = "Incomum", cor = rgb(90, 220, 110), peso = 250, mult = 1.15,
		captura = { pontos = 4, tempo = 6, tamanho = 0.9, movem = false, erros = 2 },
		recompensa = { moedas = 40, xp = 25 },
		evolucao = { { moedas = 600, gemas = 0 }, { moedas = 6000, gemas = 10 } },
	},
	Raro = {
		nome = "Raro", cor = rgb(70, 150, 255), peso = 100, mult = 1.35,
		captura = { pontos = 5, tempo = 6, tamanho = 0.8, movem = true, erros = 2 },
		recompensa = { moedas = 120, xp = 60 },
		evolucao = { { moedas = 1500, gemas = 5 }, { moedas = 15000, gemas = 25 } },
	},
	Epico = {
		nome = "Épico", cor = rgb(180, 80, 255), peso = 35, mult = 1.6,
		captura = { pontos = 6, tempo = 6.5, tamanho = 0.7, movem = true, erros = 1 },
		recompensa = { moedas = 400, xp = 150 },
		evolucao = { { moedas = 5000, gemas = 15 }, { moedas = 50000, gemas = 60 } },
	},
	Lendario = {
		nome = "Lendário", cor = rgb(255, 200, 40), peso = 10, mult = 2.0,
		captura = { pontos = 7, tempo = 7, tamanho = 0.6, movem = true, erros = 1 },
		recompensa = { moedas = 1500, xp = 400 },
		evolucao = { { moedas = 20000, gemas = 40 }, { moedas = 200000, gemas = 150 } },
	},
	Mitico = {
		nome = "Mítico", cor = rgb(255, 60, 80), peso = 2, mult = 2.6,
		captura = { pontos = 8, tempo = 7, tamanho = 0.5, movem = true, erros = 0 },
		recompensa = { moedas = 6000, xp = 1000 },
		evolucao = { { moedas = 80000, gemas = 100 }, { moedas = 800000, gemas = 400 } },
	},
	Secreto = {
		nome = "Secreto", cor = rgb(20, 20, 20), peso = 0.3, mult = 3.5,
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
	Fogo = { nome = "Fogo", icone = "🔥", cor = rgb(255, 110, 40) },
	Agua = { nome = "Água", icone = "💧", cor = rgb(60, 160, 255) },
	Planta = { nome = "Planta", icone = "🌿", cor = rgb(80, 210, 90) },
	Gelo = { nome = "Gelo", icone = "❄️", cor = rgb(170, 235, 255) },
	Eletrico = { nome = "Elétrico", icone = "⚡", cor = rgb(255, 230, 50) },
	Sombra = { nome = "Sombra", icone = "🌑", cor = rgb(120, 60, 180) },
	Terra = { nome = "Terra", icone = "🪨", cor = rgb(170, 120, 70) },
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
	{ id = "Prado", nome = "Prado Pão de Queijo", nivel = { 1, 8 } },
	{ id = "Praia", nome = "Praia do Chinelo", nivel = { 6, 14 } },
	{ id = "Floresta", nome = "Floresta Cochilo", nivel = { 12, 20 } },
	{ id = "Pantano", nome = "Pântano do Arroto", nivel = { 18, 28 } },
	{ id = "Deserto", nome = "Deserto Sem Sinal", nivel = { 25, 35 } },
	{ id = "Vulcao", nome = "Vulcão Churrasqueira", nivel = { 32, 45 } },
	{ id = "Gelo", nome = "Geleira Freezer", nivel = { 40, 55 } },
	{ id = "Cidade", nome = "Cidade Buzina", nivel = { 50, 65 } },
	{ id = "Ceu", nome = "Céu de Algodão", nivel = { 60, 80 } },
	{ id = "Abismo", nome = "Abismo do Bug", nivel = { 75, 100 } },
	{ id = "Lua", nome = "Lua de Queijo", nivel = { 80, 95 }, espaco = true },
	{ id = "Nebulosa", nome = "Nebulosa Neon", nivel = { 92, 100 }, espaco = true },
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
		id = "Torradinho", nomes = { "Torradinho", "Torradão Saltitante", "Torradeira Suprema" },
		area = "Prado", raridade = "Comum", elemento = "Fogo", forma = "objeto", locomocao = "pula",
		base = st(40, 9, 6, 8), habilidades = { "PuloCrocante", "Tostada", "ManteigaQuente", "TorradaFinal" },
		cores = { corpo = rgb(225, 170, 95), detalhe = rgb(150, 90, 40), extra = rgb(255, 230, 120) },
		corpo = Vector3.new(3, 3.4, 1.2), rosto = "doido",
		acessorios = { "migalhas" }, estagio2 = { "manteiga" }, estagio3 = { "chamas" },
		descricao = "Uma torrada que pulou da torradeira cedo demais e nunca mais parou.",
	},
	{
		id = "Batatao", nomes = { "Batatão", "Batatão Bocejante", "Purê Imperial" },
		area = "Prado", raridade = "Comum", elemento = "Terra", forma = "blob", locomocao = "anda",
		base = st(55, 7, 9, 4), habilidades = { "Bocejo", "Rolada", "CascaDura", "PureAvalanche" },
		cores = { corpo = rgb(190, 140, 80), detalhe = rgb(140, 95, 50), extra = rgb(90, 160, 60) },
		rosto = "sono", acessorios = { "manchas" }, estagio2 = { "folhas" }, estagio3 = { "coroa" },
		descricao = "Dorme 23 horas por dia. Na hora que sobra, cochila.",
	},
	{
		id = "Vaquinha", nomes = { "Vaquinha Patinete", "Vacona Radical", "Vaca Turbo GT" },
		area = "Prado", raridade = "Incomum", elemento = "Normal", forma = "quadrupede", locomocao = "anda",
		base = st(60, 10, 8, 11), habilidades = { "Investida", "MuuuSonico", "Manobra360", "LeiteNitro" },
		cores = { corpo = rgb(245, 245, 245), detalhe = rgb(30, 30, 30), extra = rgb(255, 150, 190) },
		rosto = "feliz", acessorios = { "manchas", "chifres", "skate" }, estagio2 = { "bone" }, estagio3 = { "oculos" },
		descricao = "Aprendeu a andar de skate vendo vídeo. Ainda não aprendeu a frear.",
	},
	{
		id = "Abacaxi", nomes = { "Abacaxi Tenor", "Abacaxi Maestro", "Abacaxi Pavarotão" },
		area = "Prado", raridade = "Raro", elemento = "Planta", forma = "bipede", locomocao = "anda",
		base = st(58, 13, 8, 9), habilidades = { "NotaAguda", "Espinhada", "AriaCurativa", "OperaFinal" },
		cores = { corpo = rgb(240, 190, 40), detalhe = rgb(170, 120, 20), extra = rgb(60, 170, 60) },
		rosto = "feliz", acessorios = { "folhas", "bigode" }, estagio2 = { "gravata" }, estagio3 = { "cartola" },
		descricao = "Canta ópera às 6h da manhã. Os vizinhos já se mudaram.",
	},
	{
		id = "Pudim", nomes = { "Pudim Tremilique", "Pudinzão", "Pudim Colossal" },
		area = "Prado", raridade = "Epico", elemento = "Normal", forma = "blob", locomocao = "pula",
		base = st(80, 12, 12, 7), habilidades = { "Tremida", "CaldaPegajosa", "Quique", "TerremotoDoce" },
		cores = { corpo = rgb(250, 210, 110), detalhe = rgb(140, 70, 20), extra = rgb(255, 60, 80) },
		rosto = "feliz", acessorios = { "calda" }, estagio2 = { "cereja" }, estagio3 = { "coroa" },
		descricao = "Treme quando está feliz. Treme quando está bravo. Só treme.",
	},

	-- ================= PRAIA =================
	{
		id = "Caranguejo", nomes = { "Siri Cafezinho", "Siri Expresso", "Siri Capuccino" },
		area = "Praia", raridade = "Comum", elemento = "Agua", forma = "quadrupede", locomocao = "anda",
		base = st(45, 10, 10, 7), habilidades = { "Pincada", "CafeQuente", "CascaDura", "TsunamiDeCafe" },
		cores = { corpo = rgb(235, 80, 60), detalhe = rgb(255, 240, 220), extra = rgb(110, 65, 35) },
		rosto = "bravo", acessorios = { "pincas", "xicara" }, estagio2 = { "oculos" }, estagio3 = { "espinhos" },
		descricao = "Carrega o café nas costas. Não oferece para ninguém.",
	},
	{
		id = "TubaraoChinelo", nomes = { "Tubarão de Chinelo", "Tubarão Havaiano", "Megalodão do Rolê" },
		area = "Praia", raridade = "Incomum", elemento = "Agua", forma = "peixe", locomocao = "nada",
		base = st(55, 13, 7, 10), habilidades = { "Mordida", "ChineladaVoadora", "Onda", "MordidaAbissal" },
		cores = { corpo = rgb(110, 140, 170), detalhe = rgb(240, 240, 240), extra = rgb(40, 200, 120) },
		rosto = "bravo", acessorios = { "barbatana", "chinelos" }, estagio2 = { "oculos" }, estagio3 = { "coroa" },
		descricao = "Ninguém sabe como ele usa chinelo sem ter pé.",
	},
	{
		id = "Coqueiro", nomes = { "Coqueiro Sunguinha", "Coqueirão Praiano", "Palmeira Bronzeada" },
		area = "Praia", raridade = "Raro", elemento = "Planta", forma = "bipede", locomocao = "anda",
		base = st(65, 12, 10, 8), habilidades = { "CocoNaCabeca", "SombraFresca", "Bronzeado", "ChuvaDeCocos" },
		cores = { corpo = rgb(150, 100, 60), detalhe = rgb(255, 80, 120), extra = rgb(70, 190, 80) },
		corpo = Vector3.new(2.2, 4, 2.2), rosto = "feliz",
		acessorios = { "folhas", "oculos" }, estagio2 = { "cocos" }, estagio3 = { "coroa" },
		descricao = "Passa protetor solar a cada 15 minutos. É uma árvore.",
	},
	{
		id = "PolvoDJ", nomes = { "Polvo DJ", "Polvo MC", "Polvo Headliner" },
		area = "Praia", raridade = "Epico", elemento = "Eletrico", forma = "blob", locomocao = "nada",
		base = st(70, 15, 9, 12), habilidades = { "Grave", "TintaNeon", "DropPesado", "RaveEletrica" },
		cores = { corpo = rgb(230, 90, 200), detalhe = rgb(255, 180, 240), extra = rgb(60, 255, 230) },
		rosto = "doido", acessorios = { "tentaculos", "fones" }, estagio2 = { "oculos" }, estagio3 = { "antena" },
		descricao = "Toca 8 músicas ao mesmo tempo. Uma com cada braço.",
	},

	-- ================= FLORESTA =================
	{
		id = "Sapo", nomes = { "Sapo Sanfoneiro", "Sapão Forrozeiro", "Sapo Rei do Baião" },
		area = "Floresta", raridade = "Comum", elemento = "Agua", forma = "blob", locomocao = "pula",
		base = st(50, 10, 8, 9), habilidades = { "Linguada", "Forrozinho", "PuloAlto", "XoteSupremo" },
		cores = { corpo = rgb(90, 200, 80), detalhe = rgb(230, 250, 200), extra = rgb(200, 40, 40) },
		rosto = "feliz", acessorios = { "sanfona" }, estagio2 = { "chapeu_couro" }, estagio3 = { "coroa" },
		descricao = "Só sabe tocar uma música, mas toca muito bem.",
	},
	{
		id = "Esquilo", nomes = { "Esquilo Turbina", "Esquilo Jato", "Esquilo Supersônico" },
		area = "Floresta", raridade = "Incomum", elemento = "Eletrico", forma = "bipede", locomocao = "anda",
		base = st(42, 12, 6, 16), habilidades = { "Arranhao", "Choquinho", "Turbo", "RaioNozes" },
		cores = { corpo = rgb(200, 120, 60), detalhe = rgb(255, 220, 180), extra = rgb(255, 230, 50) },
		rosto = "doido", acessorios = { "cauda", "turbina" }, estagio2 = { "oculos" }, estagio3 = { "antena" },
		descricao = "Tomou 14 cafés. Agora vê o tempo em câmera lenta.",
	},
	{
		id = "Cogumelo", nomes = { "Cogumelo Sonolento", "Cogumelão Sonâmbulo", "Cogumelo Hibernal" },
		area = "Floresta", raridade = "Raro", elemento = "Planta", forma = "bipede", locomocao = "anda",
		base = st(70, 11, 12, 5), habilidades = { "Esporos", "Bocejo", "Soneca", "PesadeloFloral" },
		cores = { corpo = rgb(245, 235, 215), detalhe = rgb(210, 50, 70), extra = rgb(255, 255, 255) },
		rosto = "sono", acessorios = { "chapeu_cogumelo" }, estagio2 = { "travesseiro" }, estagio3 = { "manchas" },
		descricao = "Se você bocejar perto dele, perde a vez.",
	},
	{
		id = "Tiozao", nomes = { "Árvore Tiozão", "Carvalho do Pavê", "Sequoia do Churrasco" },
		area = "Floresta", raridade = "Epico", elemento = "Planta", forma = "bipede", locomocao = "anda",
		base = st(100, 14, 15, 4), habilidades = { "PiadaRuim", "Raizada", "Pave", "FlorestaInteira" },
		cores = { corpo = rgb(120, 80, 45), detalhe = rgb(80, 50, 30), extra = rgb(60, 160, 60) },
		corpo = Vector3.new(3.6, 4.2, 3), rosto = "feliz", escala = 1.1,
		acessorios = { "folhas", "bigode" }, estagio2 = { "oculos" }, estagio3 = { "copa_gigante" },
		descricao = "\"É pavê ou pa cumê?\" — ele, sempre.",
	},
	{
		id = "Coruja", nomes = { "Coruja Wi-Fi", "Corujão 5G", "Coruja Satélite" },
		area = "Floresta", raridade = "Lendario", elemento = "Eletrico", forma = "voador", locomocao = "voa",
		base = st(85, 18, 11, 14), habilidades = { "Bicada", "SinalForte", "Hackear", "Desconectar" },
		cores = { corpo = rgb(120, 90, 160), detalhe = rgb(230, 220, 255), extra = rgb(80, 220, 255) },
		rosto = "serio", acessorios = { "antena", "oculos" }, estagio2 = { "tela_peito" }, estagio3 = { "aureola" },
		descricao = "Sabe a senha do Wi-Fi de todo mundo. Não conta.",
	},

	-- ================= PÂNTANO =================
	{
		id = "Mosquito", nomes = { "Mosquito Motoboy", "Mosquito Entregador", "Pernilongo Expresso" },
		area = "Pantano", raridade = "Comum", elemento = "Sombra", forma = "voador", locomocao = "voa",
		base = st(38, 12, 5, 15), habilidades = { "Picada", "Zumbido", "EntregaRapida", "NuvemDeMosquito" },
		cores = { corpo = rgb(70, 70, 80), detalhe = rgb(200, 200, 210), extra = rgb(255, 60, 60) },
		rosto = "doido", acessorios = { "capacete", "bau" }, estagio2 = { "antena" }, estagio3 = { "chamas" },
		descricao = "Entrega em 15 minutos ou a próxima picada é grátis.",
	},
	{
		id = "Jacare", nomes = { "Jacaré de Bota", "Jacaré Caubói", "Xerife Jacarezão" },
		area = "Pantano", raridade = "Incomum", elemento = "Agua", forma = "quadrupede", locomocao = "nada",
		base = st(65, 14, 11, 8), habilidades = { "Mordida", "ChutaoDeBota", "Lamacal", "RodeioAbissal" },
		cores = { corpo = rgb(70, 130, 60), detalhe = rgb(200, 220, 150), extra = rgb(120, 70, 30) },
		corpo = Vector3.new(2.6, 1.8, 5), rosto = "bravo",
		acessorios = { "cauda", "botas" }, estagio2 = { "chapeu_couro" }, estagio3 = { "estrela_xerife" },
		descricao = "Compra botas de couro. Ninguém tem coragem de perguntar de quê.",
	},
	{
		id = "Caldeirao", nomes = { "Panela Bruxa", "Caldeirão Feiticeiro", "Panelão das Trevas" },
		area = "Pantano", raridade = "Epico", elemento = "Sombra", forma = "objeto", locomocao = "pula",
		base = st(80, 16, 12, 7), habilidades = { "Sopao", "Maldicao", "PocaoCura", "FeiticoPanela" },
		cores = { corpo = rgb(40, 40, 50), detalhe = rgb(140, 255, 90), extra = rgb(130, 60, 200) },
		corpo = Vector3.new(3.4, 2.6, 3.4), rosto = "bravo",
		acessorios = { "gosma", "chapeu_bruxa" }, estagio2 = { "bolhas" }, estagio3 = { "aura_sombra" },
		descricao = "A sopa dela cura tudo. Tem gosto de meia.",
	},
	{
		id = "Lesma", nomes = { "Lesma Influencer", "Lesma Viral", "Lesma Celebridade" },
		area = "Pantano", raridade = "Raro", elemento = "Planta", forma = "peixe", locomocao = "anda",
		base = st(75, 10, 14, 3), habilidades = { "Gosma", "Selfie", "Cancelamento", "Trending" },
		cores = { corpo = rgb(200, 230, 120), detalhe = rgb(255, 150, 200), extra = rgb(255, 255, 255) },
		rosto = "feliz", acessorios = { "casca", "antena", "celular" }, estagio2 = { "oculos" }, estagio3 = { "coroa" },
		descricao = "3 milhões de seguidores. Leva 2 horas para chegar no story.",
	},

	-- ================= DESERTO =================
	{
		id = "Cacto", nomes = { "Cacto Abraçador", "Cactão Carente", "Cacto do Abraço Eterno" },
		area = "Deserto", raridade = "Comum", elemento = "Planta", forma = "bipede", locomocao = "anda",
		base = st(55, 12, 10, 6), habilidades = { "Espinhada", "AbracoApertado", "Regar", "AbracoMortal" },
		cores = { corpo = rgb(80, 170, 80), detalhe = rgb(255, 250, 220), extra = rgb(255, 120, 170) },
		rosto = "feliz", acessorios = { "espinhos" }, estagio2 = { "flor" }, estagio3 = { "chapeu_couro" },
		descricao = "Só quer um abraço. Ninguém quer dar um abraço.",
	},
	{
		id = "Camelo", nomes = { "Camelo Wi-Fi", "Camelo Roteador", "Camelo Fibra Ótica" },
		area = "Deserto", raridade = "Raro", elemento = "Eletrico", forma = "quadrupede", locomocao = "anda",
		base = st(75, 13, 11, 9), habilidades = { "Cuspida", "SinalForte", "Corcova", "BandaLarga" },
		cores = { corpo = rgb(210, 170, 110), detalhe = rgb(240, 220, 180), extra = rgb(80, 220, 255) },
		rosto = "serio", acessorios = { "corcova", "antena" }, estagio2 = { "tela_peito" }, estagio3 = { "aureola" },
		descricao = "Uma barrinha de sinal em cada corcova.",
	},
	{
		id = "Piramide", nomes = { "Pirâmide Dançante", "Pirâmide do Passinho", "Pirâmide Lendária" },
		area = "Deserto", raridade = "Epico", elemento = "Terra", forma = "objeto", locomocao = "pula",
		base = st(90, 15, 16, 6), habilidades = { "Passinho", "Areiada", "Maldicao", "DancaDosFaraos" },
		cores = { corpo = rgb(230, 200, 120), detalhe = rgb(180, 140, 70), extra = rgb(60, 120, 255) },
		corpo = Vector3.new(3.6, 3.2, 3.6), rosto = "doido",
		acessorios = { "olho_topo" }, estagio2 = { "oculos" }, estagio3 = { "aura_ouro" },
		descricao = "Construída em 3 mil anos. Dança há 3 mil anos.",
	},
	{
		id = "Escorpiao", nomes = { "Escorpião Contador", "Escorpião Auditor", "Escorpião CEO" },
		area = "Deserto", raridade = "Lendario", elemento = "Sombra", forma = "quadrupede", locomocao = "anda",
		base = st(85, 20, 13, 12), habilidades = { "Ferroada", "Imposto", "Auditoria", "Falencia" },
		cores = { corpo = rgb(50, 40, 60), detalhe = rgb(255, 210, 60), extra = rgb(255, 255, 255) },
		rosto = "serio", acessorios = { "pincas", "cauda_ferrao", "gravata" }, estagio2 = { "oculos" }, estagio3 = { "aura_sombra" },
		descricao = "Cobra 30% de tudo que você ganha. Inclusive XP.",
	},

	-- ================= VULCÃO =================
	{
		id = "Pimentinha", nomes = { "Pimentinha Furiosa", "Pimentão Raivoso", "Pimenta Fantasma" },
		area = "Vulcao", raridade = "Comum", elemento = "Fogo", forma = "bipede", locomocao = "pula",
		base = st(42, 15, 5, 11), habilidades = { "Ardencia", "Birra", "Explosao", "ArdenciaInfinita" },
		cores = { corpo = rgb(230, 30, 30), detalhe = rgb(255, 160, 80), extra = rgb(60, 160, 50) },
		corpo = Vector3.new(2.2, 3.4, 2.2), rosto = "bravo",
		acessorios = { "talo" }, estagio2 = { "chamas" }, estagio3 = { "aura_fogo" },
		descricao = "Está sempre brava. Ninguém sabe por quê. Nem ela.",
	},
	{
		id = "Churrasqueira", nomes = { "Churrasqueira Ambulante", "Churrascão de Domingo", "Grelha Suprema" },
		area = "Vulcao", raridade = "Incomum", elemento = "Fogo", forma = "objeto", locomocao = "anda",
		base = st(65, 14, 12, 6), habilidades = { "Brasa", "Espetinho", "Fumaceira", "PicanhaDoInfinito" },
		cores = { corpo = rgb(50, 50, 55), detalhe = rgb(255, 120, 30), extra = rgb(180, 60, 50) },
		corpo = Vector3.new(3.4, 2.4, 2.4), rosto = "feliz",
		acessorios = { "grelha", "fumaca" }, estagio2 = { "chapeu_chef" }, estagio3 = { "chamas" },
		descricao = "Aparece em todo domingo. Mesmo sem ser convidada.",
	},
	{
		id = "LavaGato", nomes = { "Gato de Lava", "Gatão Magma", "Pantera Vulcânica" },
		area = "Vulcao", raridade = "Raro", elemento = "Fogo", forma = "quadrupede", locomocao = "anda",
		base = st(60, 17, 9, 13), habilidades = { "Arranhao", "PataQuente", "Ronronar", "ErupcaoFelina" },
		cores = { corpo = rgb(60, 30, 30), detalhe = rgb(255, 120, 20), extra = rgb(255, 230, 120) },
		rosto = "serio", acessorios = { "orelhas_gato", "cauda", "rachaduras" }, estagio2 = { "chamas" }, estagio3 = { "aura_fogo" },
		descricao = "Derruba seu copo da mesa. E derrete a mesa.",
	},
	{
		id = "Dragao", nomes = { "Dragão Marmita", "Dragão Quentinha", "Dragão Banquete" },
		area = "Vulcao", raridade = "Lendario", elemento = "Fogo", forma = "voador", locomocao = "voa",
		base = st(95, 21, 13, 12), habilidades = { "Sopro", "Marmitada", "Esquentar", "BanqueteInfernal" },
		cores = { corpo = rgb(200, 50, 40), detalhe = rgb(255, 210, 90), extra = rgb(240, 240, 240) },
		rosto = "bravo", escala = 1.15, acessorios = { "chifres", "cauda", "marmita" }, estagio2 = { "espinhos" }, estagio3 = { "aura_fogo" },
		descricao = "Esquenta a marmita de todo mundo no trabalho. Às vezes demais.",
	},

	-- ================= GELO =================
	{
		id = "Pinguim", nomes = { "Pinguim Geladeira", "Pinguim Freezer", "Pinguim Frigorífico" },
		area = "Gelo", raridade = "Comum", elemento = "Gelo", forma = "bipede", locomocao = "nada",
		base = st(55, 12, 12, 7), habilidades = { "Escorregada", "Cubinho", "PortaDaGeladeira", "Congelamento" },
		cores = { corpo = rgb(30, 35, 50), detalhe = rgb(245, 245, 255), extra = rgb(255, 170, 40) },
		rosto = "serio", acessorios = { "bico", "porta_geladeira" }, estagio2 = { "cachecol" }, estagio3 = { "cristais" },
		descricao = "Guarda refrigerante na barriga. Gelado na hora certa.",
	},
	{
		id = "Picole", nomes = { "Picolé Ninja", "Picolé Sensei", "Picolé Shogun" },
		area = "Gelo", raridade = "Raro", elemento = "Gelo", forma = "bipede", locomocao = "anda",
		base = st(55, 18, 8, 15), habilidades = { "GolpeGelado", "Sumir", "PalitoNinja", "NevascaNinja" },
		cores = { corpo = rgb(255, 120, 170), detalhe = rgb(210, 170, 110), extra = rgb(30, 30, 40) },
		corpo = Vector3.new(2.4, 3.6, 1.4), rosto = "serio",
		acessorios = { "palito", "faixa_ninja" }, estagio2 = { "cobertura" }, estagio3 = { "aura_gelo" },
		descricao = "Ataca rápido antes de derreter.",
	},
	{
		id = "Mamute", nomes = { "Mamute de Sorvete", "Mamutão Napolitano", "Mamute Sundae" },
		area = "Gelo", raridade = "Lendario", elemento = "Gelo", forma = "quadrupede", locomocao = "anda",
		base = st(130, 18, 18, 5), habilidades = { "Pisada", "BolaDeSorvete", "Cobertura", "AvalancheSundae" },
		cores = { corpo = rgb(250, 220, 230), detalhe = rgb(130, 80, 50), extra = rgb(255, 250, 240) },
		corpo = Vector3.new(4, 3.4, 5), rosto = "feliz", escala = 1.25,
		acessorios = { "presas_mamute", "calda" }, estagio2 = { "cereja" }, estagio3 = { "aura_gelo" },
		descricao = "Três sabores. Nenhum deles é de mamute (ufa).",
	},
	{
		id = "BonecoNeve", nomes = { "Boneco de Neve Fofoqueiro", "Boneco Fofocão", "Boneco Jornalista" },
		area = "Gelo", raridade = "Incomum", elemento = "Gelo", forma = "blob", locomocao = "pula",
		base = st(60, 11, 11, 7), habilidades = { "BolaDeNeve", "Fofoca", "Cachecolada", "NevascaNinja" },
		cores = { corpo = rgb(245, 250, 255), detalhe = rgb(255, 140, 30), extra = rgb(200, 40, 40) },
		rosto = "doido", acessorios = { "cenoura", "cachecol" }, estagio2 = { "cartola" }, estagio3 = { "cristais" },
		descricao = "Sabe tudo da vida de todo mundo. Conta tudo também.",
	},

	-- ================= CIDADE =================
	{
		id = "Hidrante", nomes = { "Hidrante Raivoso", "Hidrantão", "Hidrante Bombeiro-Chefe" },
		area = "Cidade", raridade = "Comum", elemento = "Agua", forma = "objeto", locomocao = "pula",
		base = st(60, 13, 13, 6), habilidades = { "Jato", "Birra", "Enchente", "TsunamiUrbano" },
		cores = { corpo = rgb(220, 30, 30), detalhe = rgb(255, 220, 60), extra = rgb(200, 200, 200) },
		corpo = Vector3.new(2.4, 3.4, 2.4), rosto = "bravo",
		acessorios = { "tampa", "bocal" }, estagio2 = { "capacete" }, estagio3 = { "gotas" },
		descricao = "Cachorro nenhum chega perto dele. Por um bom motivo.",
	},
	{
		id = "GeladeiraGamer", nomes = { "Geladeira Gamer", "Geladeira Pro Player", "Geladeira Campeã Mundial" },
		area = "Cidade", raridade = "Raro", elemento = "Eletrico", forma = "objeto", locomocao = "anda",
		base = st(80, 15, 14, 8), habilidades = { "Choquinho", "RageQuit", "Lag", "Speedrun" },
		cores = { corpo = rgb(230, 235, 240), detalhe = rgb(40, 40, 50), extra = rgb(60, 255, 120) },
		corpo = Vector3.new(2.8, 4.4, 2.4), rosto = "doido",
		acessorios = { "fones", "luzes_rgb" }, estagio2 = { "controle" }, estagio3 = { "aura_eletrica" },
		descricao = "Joga 20 horas por dia. A comida dentro dela estragou faz tempo.",
	},
	{
		id = "Onibus", nomes = { "Ônibus Lagarta", "Ônibus Biarticulado", "Ônibus Expresso Infinito" },
		area = "Cidade", raridade = "Epico", elemento = "Terra", forma = "peixe", locomocao = "anda",
		base = st(110, 15, 17, 9), habilidades = { "Atropelo", "Buzinada", "Lotado", "PontoFinal" },
		cores = { corpo = rgb(250, 200, 30), detalhe = rgb(40, 40, 50), extra = rgb(160, 220, 255) },
		corpo = Vector3.new(2.6, 2.6, 6.5), rosto = "feliz",
		acessorios = { "rodas", "janelas" }, estagio2 = { "letreiro" }, estagio3 = { "antena" },
		descricao = "Sempre lotado. Nunca passa quando você precisa.",
	},
	{
		id = "TVFantasma", nomes = { "TV Fantasma", "TV de Tubo Assombrada", "Telão do Além" },
		area = "Cidade", raridade = "Lendario", elemento = "Sombra", forma = "objeto", locomocao = "voa",
		base = st(85, 20, 12, 13), habilidades = { "Chiado", "Assombrar", "MudarDeCanal", "FimDeTransmissao" },
		cores = { corpo = rgb(80, 70, 90), detalhe = rgb(200, 255, 230), extra = rgb(255, 255, 255) },
		corpo = Vector3.new(3.4, 3, 2.6), rosto = "doido",
		acessorios = { "tela_rosto", "antena", "lencol" }, estagio2 = { "chiado" }, estagio3 = { "aura_sombra" },
		descricao = "Só passa reprise. Às 3 da manhã. No volume máximo.",
	},

	-- ================= CÉU =================
	{
		id = "Pombo", nomes = { "Pombo Executivo", "Pombo Gerente", "Pombo Diretor Geral" },
		area = "Ceu", raridade = "Incomum", elemento = "Normal", forma = "voador", locomocao = "voa",
		base = st(55, 14, 9, 14), habilidades = { "Bicada", "Reuniao", "Planilha", "DemissaoEmMassa" },
		cores = { corpo = rgb(150, 150, 165), detalhe = rgb(110, 200, 170), extra = rgb(30, 30, 40) },
		rosto = "serio", acessorios = { "bico", "gravata", "maleta" }, estagio2 = { "oculos" }, estagio3 = { "cartola" },
		descricao = "Tem reunião às 9h. E às 9h15. E às 9h30.",
	},
	{
		id = "Nuvem", nomes = { "Nuvem Pipoqueira", "Nuvem Cinema", "Tempestade de Pipoca" },
		area = "Ceu", raridade = "Raro", elemento = "Eletrico", forma = "blob", locomocao = "voa",
		base = st(65, 15, 10, 11), habilidades = { "Pipoca", "Trovaozinho", "Garoa", "TempestadePipoca" },
		cores = { corpo = rgb(250, 250, 255), detalhe = rgb(255, 230, 120), extra = rgb(255, 60, 60) },
		corpo = Vector3.new(4, 2.6, 3), rosto = "feliz",
		acessorios = { "fofo", "pipocas" }, estagio2 = { "raios" }, estagio3 = { "aura_eletrica" },
		descricao = "Chove pipoca. Com manteiga se estiver de bom humor.",
	},
	{
		id = "AviaoPapel", nomes = { "Avião de Papel Sincero", "Jato de Papel", "Caça de Origami" },
		area = "Ceu", raridade = "Epico", elemento = "Normal", forma = "voador", locomocao = "voa",
		base = st(60, 18, 8, 18), habilidades = { "Cortezinho", "Verdade", "Looping", "BombardeioDeBilhetes" },
		cores = { corpo = rgb(250, 250, 250), detalhe = rgb(80, 140, 255), extra = rgb(255, 80, 80) },
		rosto = "serio", acessorios = { "rabisco" }, estagio2 = { "oculos" }, estagio3 = { "aura_ouro" },
		descricao = "Só fala a verdade. Ninguém quer ouvir.",
	},
	{
		id = "Fenix", nomes = { "Fênix de Algodão Doce", "Fênix Quermesse", "Fênix Festival" },
		area = "Ceu", raridade = "Mitico", elemento = "Fogo", forma = "voador", locomocao = "voa",
		base = st(100, 22, 14, 16), habilidades = { "Sopro", "AlgodaoDoce", "Renascer", "FestaJunina" },
		cores = { corpo = rgb(255, 150, 210), detalhe = rgb(150, 220, 255), extra = rgb(255, 230, 120) },
		rosto = "feliz", escala = 1.2, acessorios = { "crista", "cauda" }, estagio2 = { "chamas" }, estagio3 = { "aura_ouro" },
		descricao = "Renasce das cinzas. As cinzas são açúcar.",
	},

	-- ================= ABISMO =================
	{
		id = "Lula", nomes = { "Lula Lanterna", "Lula Farol", "Lula Abissal" },
		area = "Abismo", raridade = "Raro", elemento = "Sombra", forma = "blob", locomocao = "nada",
		base = st(75, 17, 11, 11), habilidades = { "Tentaculada", "TintaNeon", "Farol", "EscuridaoTotal" },
		cores = { corpo = rgb(40, 30, 80), detalhe = rgb(120, 255, 240), extra = rgb(255, 255, 140) },
		rosto = "doido", acessorios = { "tentaculos", "lanterna" }, estagio2 = { "manchas" }, estagio3 = { "aura_sombra" },
		descricao = "Tem medo do escuro. Mora no lugar mais escuro do mundo.",
	},
	{
		id = "Cubo", nomes = { "Cubo Infinito", "Hipercubo", "Tesserato Sorridente" },
		area = "Abismo", raridade = "Mitico", elemento = "Sombra", forma = "blob", locomocao = "voa",
		base = st(110, 23, 18, 12), habilidades = { "Glitch", "Teleporte", "Recursao", "Paradoxo" },
		cores = { corpo = rgb(30, 20, 50), detalhe = rgb(255, 60, 200), extra = rgb(80, 255, 255) },
		corpo = Vector3.new(3.6, 3.6, 3.6), rosto = "serio",
		acessorios = { "cubos_orbita" }, estagio2 = { "olho_topo" }, estagio3 = { "aura_sombra" },
		descricao = "Tem mais lados do que deveria.",
	},
	{
		id = "Erro404", nomes = { "Errinho 404", "Erro 500", "Tela Azul Suprema" },
		area = "Abismo", raridade = "Secreto", elemento = "Eletrico", forma = "objeto", locomocao = "voa",
		base = st(120, 26, 16, 18), habilidades = { "Glitch", "Lag", "Travar", "ReiniciarTudo" },
		cores = { corpo = rgb(20, 70, 200), detalhe = rgb(255, 255, 255), extra = rgb(255, 60, 60) },
		corpo = Vector3.new(3.6, 3, 1.2), rosto = "doido",
		acessorios = { "tela_rosto", "pixels" }, estagio2 = { "chiado" }, estagio3 = { "aura_eletrica" },
		descricao = "Ninguém sabe de onde veio. Página não encontrada.",
	},
	{
		id = "Abissal", nomes = { "Peixe Boleto", "Peixe Juros", "Leviatã da Fatura" },
		area = "Abismo", raridade = "Epico", elemento = "Agua", forma = "peixe", locomocao = "nada",
		base = st(90, 19, 13, 10), habilidades = { "Mordida", "Cobranca", "Juros", "MordidaAbissal" },
		cores = { corpo = rgb(20, 40, 60), detalhe = rgb(255, 255, 255), extra = rgb(120, 255, 160) },
		rosto = "bravo", acessorios = { "barbatana", "lanterna" }, estagio2 = { "dentes" }, estagio3 = { "aura_sombra" },
		descricao = "Aparece todo mês. Sempre maior.",
	},

	-- ================= LEVA 2: ILHAS ATUAIS =================
	{
		id = "Minhocao", nomes = { "Minhocão de Pijama", "Minhocão Sonâmbulo", "Minhocão do Cobertor" },
		area = "Prado", raridade = "Incomum", elemento = "Terra", forma = "peixe", locomocao = "anda",
		base = st(55, 10, 10, 6), habilidades = { "Rolada", "Bocejo", "Cavar", "PureAvalanche" },
		cores = { corpo = rgb(240, 150, 160), detalhe = rgb(120, 170, 255), extra = rgb(255, 255, 255) },
		corpo = Vector3.new(1.8, 1.8, 4.5), rosto = "sono",
		acessorios = { "touca" }, estagio2 = { "travesseiro" }, estagio3 = { "coroa" },
		descricao = "Acorda ao meio-dia, toma café e volta a dormir.",
	},
	{
		id = "Galinha", nomes = { "Galinha Despertador", "Galinha Alarme", "Galinha Sirene" },
		area = "Prado", raridade = "Raro", elemento = "Eletrico", forma = "voador", locomocao = "voa",
		base = st(55, 14, 8, 13), habilidades = { "Bicada", "Cocorico", "Trovaozinho", "AlarmeInfinito" },
		cores = { corpo = rgb(250, 250, 245), detalhe = rgb(255, 210, 60), extra = rgb(255, 150, 40) },
		rosto = "doido", acessorios = { "bico", "crista_galo" }, estagio2 = { "sinos" }, estagio3 = { "aura_eletrica" },
		descricao = "Toca às 5h da manhã. Não tem botão de soneca.",
	},
	{
		id = "Gaivota", nomes = { "Gaivota Ladra", "Gaivota Assaltante", "Gaivota Chefona" },
		area = "Praia", raridade = "Comum", elemento = "Normal", forma = "voador", locomocao = "voa",
		base = st(42, 11, 6, 14), habilidades = { "Bicada", "RoubarBatata", "Looping", "BombardeioDeBilhetes" },
		cores = { corpo = rgb(240, 240, 245), detalhe = rgb(150, 160, 175), extra = rgb(255, 190, 40) },
		rosto = "bravo", acessorios = { "bico", "batata_frita" }, estagio2 = { "tapa_olho" }, estagio3 = { "chapeu_pirata" },
		descricao = "Já roubou mais batata frita do que você comeu na vida.",
	},
	{
		id = "EstrelaMar", nomes = { "Estrela-do-Mar Cantora", "Estrela Pop", "Estrela Diva" },
		area = "Praia", raridade = "Raro", elemento = "Agua", forma = "blob", locomocao = "pula",
		base = st(62, 13, 10, 10), habilidades = { "NotaAguda", "Jato", "AriaCurativa", "OperaFinal" },
		cores = { corpo = rgb(255, 140, 90), detalhe = rgb(255, 210, 160), extra = rgb(255, 80, 160) },
		corpo = Vector3.new(3.2, 2, 3), rosto = "feliz",
		acessorios = { "pontas_estrela", "microfone" }, estagio2 = { "oculos" }, estagio3 = { "aura_ouro" },
		descricao = "Fez turnê em 7 mares. Só vendeu ingresso em um.",
	},
	{
		id = "Joaninha", nomes = { "Joaninha Tanque", "Joaninha Blindada", "Joaninha Fortaleza" },
		area = "Floresta", raridade = "Raro", elemento = "Terra", forma = "quadrupede", locomocao = "anda",
		base = st(80, 11, 16, 5), habilidades = { "Atropelo", "CascaDura", "Canhonada", "PontoFinal" },
		cores = { corpo = rgb(220, 30, 40), detalhe = rgb(20, 20, 25), extra = rgb(120, 130, 110) },
		corpo = Vector3.new(3, 2, 3.6), rosto = "serio",
		acessorios = { "pintas", "antena" }, estagio2 = { "canhao" }, estagio3 = { "espinhos" },
		descricao = "Fofa por fora. Blindada por dentro também.",
	},
	{
		id = "Pato", nomes = { "Pato de Borracha", "Patão de Banheira", "Pato Almirante" },
		area = "Pantano", raridade = "Incomum", elemento = "Agua", forma = "blob", locomocao = "nada",
		base = st(58, 11, 10, 9), habilidades = { "Quack", "Jato", "Onda", "TsunamiUrbano" },
		cores = { corpo = rgb(255, 220, 40), detalhe = rgb(255, 140, 30), extra = rgb(60, 120, 255) },
		rosto = "feliz", acessorios = { "bico" }, estagio2 = { "bolhas" }, estagio3 = { "chapeu_pirata" },
		descricao = "Faz quack quando apertam. Ninguém deveria apertar.",
	},
	{
		id = "Tatu", nomes = { "Tatu Bola de Boliche", "Tatu Strike", "Tatu Campeão" },
		area = "Deserto", raridade = "Incomum", elemento = "Terra", forma = "quadrupede", locomocao = "anda",
		base = st(62, 12, 14, 9), habilidades = { "Rolada", "Strike", "CascaDura", "PontoFinal" },
		cores = { corpo = rgb(150, 120, 100), detalhe = rgb(100, 80, 65), extra = rgb(60, 60, 200) },
		rosto = "doido", acessorios = { "carapaca", "orelhas_gato" }, estagio2 = { "faixa_ninja" }, estagio3 = { "aura_ouro" },
		descricao = "Derruba 10 pinos com uma rolada. E a parede atrás deles.",
	},
	{
		id = "Marshmallow", nomes = { "Marshmallow Tostado", "Marshmallow Flamejante", "Marshmallow Supernova" },
		area = "Vulcao", raridade = "Epico", elemento = "Fogo", forma = "blob", locomocao = "pula",
		base = st(85, 16, 11, 8), habilidades = { "Tostada", "Grudar", "Esquentar", "ErupcaoFelina" },
		cores = { corpo = rgb(255, 240, 230), detalhe = rgb(190, 120, 60), extra = rgb(255, 150, 40) },
		corpo = Vector3.new(3, 2.8, 3), rosto = "feliz",
		acessorios = { "palito", "tostado" }, estagio2 = { "chamas" }, estagio3 = { "aura_fogo" },
		descricao = "Está queimado por fora e feliz por dentro.",
	},
	{
		id = "Urso", nomes = { "Urso de Pantufa", "Ursão Polar", "Urso do Cobertor Eterno" },
		area = "Gelo", raridade = "Epico", elemento = "Gelo", forma = "quadrupede", locomocao = "anda",
		base = st(110, 16, 15, 6), habilidades = { "Pisada", "AbracoApertado", "Soneca", "AvalancheSundae" },
		cores = { corpo = rgb(245, 248, 255), detalhe = rgb(255, 150, 190), extra = rgb(120, 190, 255) },
		corpo = Vector3.new(3.2, 2.6, 4.4), rosto = "sono", escala = 1.1,
		acessorios = { "orelhas_urso", "pantufas" }, estagio2 = { "cachecol" }, estagio3 = { "aura_gelo" },
		descricao = "Hiberna 11 meses. No outro mês, cochila.",
	},
	{
		id = "Semaforo", nomes = { "Semáforo Indeciso", "Semáforo Confuso", "Semáforo Caótico" },
		area = "Cidade", raridade = "Incomum", elemento = "Eletrico", forma = "objeto", locomocao = "pula",
		base = st(60, 13, 12, 10), habilidades = { "Choquinho", "SinalAmarelo", "Lag", "Speedrun" },
		cores = { corpo = rgb(40, 40, 45), detalhe = rgb(255, 210, 40), extra = rgb(60, 255, 120) },
		corpo = Vector3.new(2, 4, 1.8), rosto = "doido",
		acessorios = { "luzes_semaforo" }, estagio2 = { "capacete" }, estagio3 = { "aura_eletrica" },
		descricao = "Fica verde, vermelho e amarelo ao mesmo tempo. Boa sorte.",
	},
	{
		id = "Balao", nomes = { "Balão Murcho", "Balão de Festa", "Balão Gigante do Desfile" },
		area = "Ceu", raridade = "Comum", elemento = "Normal", forma = "blob", locomocao = "voa",
		base = st(45, 11, 7, 12), habilidades = { "Tremida", "Estouro", "Garoa", "TempestadePipoca" },
		cores = { corpo = rgb(255, 80, 120), detalhe = rgb(255, 255, 255), extra = rgb(255, 230, 80) },
		corpo = Vector3.new(3, 3, 3), rosto = "feliz",
		acessorios = { "barbante" }, estagio2 = { "confete" }, estagio3 = { "coroa" },
		descricao = "Sobreviveu a 300 festas de aniversário. Por pouco.",
	},

	-- ================= LUA DE QUEIJO (espaço) =================
	{
		id = "QueijoLunar", nomes = { "Queijinho Lunar", "Queijão Cratera", "Queijo Eclipse" },
		area = "Lua", raridade = "Comum", elemento = "Terra", forma = "blob", locomocao = "pula",
		base = st(70, 16, 15, 9), habilidades = { "Queijada", "Pisada", "GravidadeZero", "ChuvaDeMeteoros" },
		cores = { corpo = rgb(255, 215, 90), detalhe = rgb(220, 170, 50), extra = rgb(255, 245, 180) },
		corpo = Vector3.new(3.4, 2.4, 3), rosto = "feliz",
		acessorios = { "crateras" }, estagio2 = { "capacete_espacial" }, estagio3 = { "estrelas" },
		descricao = "A Lua sempre foi de queijo. Ele só confirmou.",
	},
	{
		id = "AstroBatata", nomes = { "Astro-Batata", "Batata Comandante", "Batata Interestelar" },
		area = "Lua", raridade = "Incomum", elemento = "Normal", forma = "bipede", locomocao = "anda",
		base = st(75, 17, 15, 10), habilidades = { "Investida", "GravidadeZero", "ContagemRegressiva", "Supernova" },
		cores = { corpo = rgb(190, 140, 80), detalhe = rgb(240, 240, 245), extra = rgb(255, 120, 40) },
		rosto = "serio", acessorios = { "capacete_espacial", "mochila_jato" }, estagio2 = { "bandeira" }, estagio3 = { "estrelas" },
		descricao = "Primeira batata a pisar na Lua. Fritou na volta.",
	},
	{
		id = "ETFofoqueiro", nomes = { "ET Fofoqueiro", "ET Repórter", "ET Âncora do Jornal" },
		area = "Lua", raridade = "Raro", elemento = "Sombra", forma = "bipede", locomocao = "anda",
		base = st(72, 19, 13, 13), habilidades = { "Fofoca", "Abducao", "RaioLunar", "EscuridaoTotal" },
		cores = { corpo = rgb(120, 230, 120), detalhe = rgb(60, 60, 80), extra = rgb(255, 60, 200) },
		rosto = "doido", acessorios = { "antenas_et", "microfone" }, estagio2 = { "oculos" }, estagio3 = { "aura_sombra" },
		descricao = "Veio de outra galáxia só para saber da sua vida.",
	},
	{
		id = "Foguete", nomes = { "Foguete Apressado", "Foguete Atrasado", "Foguete Hiperespaço" },
		area = "Lua", raridade = "Epico", elemento = "Fogo", forma = "objeto", locomocao = "voa",
		base = st(80, 21, 12, 17), habilidades = { "Sopro", "ContagemRegressiva", "Explosao", "Supernova" },
		cores = { corpo = rgb(240, 240, 245), detalhe = rgb(220, 40, 50), extra = rgb(100, 180, 255) },
		corpo = Vector3.new(2.2, 4.4, 2.2), rosto = "bravo",
		acessorios = { "bico_foguete", "propulsor", "janela_foguete" }, estagio2 = { "aletas" }, estagio3 = { "aura_fogo" },
		descricao = "Sai 10 minutos atrasado e chega 10 minutos adiantado.",
	},
	{
		id = "Satelite", nomes = { "Satélite Fofoqueiro", "Satélite Espião", "Estação Espacial Fofoca" },
		area = "Lua", raridade = "Lendario", elemento = "Eletrico", forma = "objeto", locomocao = "voa",
		base = st(90, 22, 15, 14), habilidades = { "SinalForte", "Hackear", "RaioLunar", "Desconectar" },
		cores = { corpo = rgb(200, 200, 210), detalhe = rgb(40, 70, 180), extra = rgb(255, 210, 60) },
		corpo = Vector3.new(2.6, 2.6, 2.6), rosto = "serio",
		acessorios = { "paineis_solares", "antena" }, estagio2 = { "tela_peito" }, estagio3 = { "estrelas" },
		descricao = "Vê tudo lá de cima. Comenta tudo também.",
	},

	-- ================= NEBULOSA NEON (espaço) =================
	{
		id = "Estrelinha", nomes = { "Estrelinha Cadente", "Estrela Guia", "Estrela Gigante" },
		area = "Nebulosa", raridade = "Comum", elemento = "Eletrico", forma = "blob", locomocao = "voa",
		base = st(68, 18, 13, 15), habilidades = { "Pipoca", "RaioLunar", "PedidoDeDesejo", "Supernova" },
		cores = { corpo = rgb(255, 230, 90), detalhe = rgb(255, 255, 200), extra = rgb(255, 140, 220) },
		corpo = Vector3.new(2.8, 2.6, 2.4), rosto = "feliz",
		acessorios = { "pontas_estrela", "rastro" }, estagio2 = { "estrelas" }, estagio3 = { "aura_ouro" },
		descricao = "Realiza um desejo por dia. Geralmente o errado.",
	},
	{
		id = "Cometa", nomes = { "Cometa Atrasado", "Cometa Veloz", "Cometa Lendário" },
		area = "Nebulosa", raridade = "Raro", elemento = "Fogo", forma = "peixe", locomocao = "voa",
		base = st(75, 22, 12, 18), habilidades = { "Sopro", "Investida", "ChuvaDeMeteoros", "Supernova" },
		cores = { corpo = rgb(120, 200, 255), detalhe = rgb(255, 150, 60), extra = rgb(255, 255, 255) },
		corpo = Vector3.new(2.2, 2.2, 3.6), rosto = "bravo",
		acessorios = { "rastro", "crateras" }, estagio2 = { "chamas" }, estagio3 = { "aura_fogo" },
		descricao = "Passa a cada 76 anos. Sempre esquece alguma coisa.",
	},
	{
		id = "PolvoGalactico", nomes = { "Polvo Galáctico", "Polvo Cósmico", "Polvo do Multiverso" },
		area = "Nebulosa", raridade = "Epico", elemento = "Eletrico", forma = "blob", locomocao = "voa",
		base = st(88, 21, 14, 13), habilidades = { "Tentaculada", "Abducao", "GravidadeZero", "RaveEletrica" },
		cores = { corpo = rgb(110, 40, 200), detalhe = rgb(80, 255, 240), extra = rgb(255, 80, 200) },
		rosto = "doido", acessorios = { "tentaculos", "capacete_espacial" }, estagio2 = { "estrelas" }, estagio3 = { "aura_eletrica" },
		descricao = "Tem 8 braços e cada um está em uma galáxia diferente.",
	},
	{
		id = "Ovni", nomes = { "Ovni Taxista", "Ovni Uber Black", "Nave-Mãe Expressa" },
		area = "Nebulosa", raridade = "Lendario", elemento = "Eletrico", forma = "objeto", locomocao = "voa",
		base = st(95, 23, 16, 16), habilidades = { "Abducao", "RaioLunar", "Turbo", "BuracoNegro" },
		cores = { corpo = rgb(170, 180, 200), detalhe = rgb(120, 255, 160), extra = rgb(255, 230, 80) },
		corpo = Vector3.new(4.2, 1.6, 4.2), rosto = "feliz",
		acessorios = { "cupula_ovni", "luzes_ovni" }, estagio2 = { "raio_trator" }, estagio3 = { "aura_eletrica" },
		descricao = "Cobra corrida por ano-luz. Aceita pix intergaláctico.",
	},
	{
		id = "BuracoNegro", nomes = { "Buraquinho Negro", "Buraco Negro Faminto", "Buraco Negro Supremo" },
		area = "Nebulosa", raridade = "Mitico", elemento = "Sombra", forma = "blob", locomocao = "voa",
		base = st(115, 25, 18, 13), habilidades = { "Glitch", "GravidadeZero", "Abducao", "BuracoNegro" },
		cores = { corpo = rgb(15, 10, 25), detalhe = rgb(255, 120, 40), extra = rgb(200, 120, 255) },
		corpo = Vector3.new(3.2, 3.2, 3.2), rosto = "doido",
		acessorios = { "anel_planeta", "estrelas" }, estagio2 = { "cubos_orbita" }, estagio3 = { "aura_sombra" },
		descricao = "Come de tudo. Inclusive a luz. Inclusive seus deveres de casa.",
	},
	{
		id = "Planetinha", nomes = { "Planetinha Anelado", "Planeta Sorridente", "Planeta Rei do Sistema" },
		area = "Nebulosa", raridade = "Secreto", elemento = "Terra", forma = "blob", locomocao = "voa",
		base = st(125, 27, 20, 15), habilidades = { "Pisada", "ChuvaDeMeteoros", "GravidadeZero", "Supernova" },
		cores = { corpo = rgb(240, 170, 90), detalhe = rgb(200, 120, 60), extra = rgb(150, 220, 255) },
		corpo = Vector3.new(3.4, 3.4, 3.4), rosto = "feliz",
		acessorios = { "anel_planeta", "crateras" }, estagio2 = { "estrelas" }, estagio3 = { "coroa" },
		descricao = "Tem 3 luas de estimação. Uma delas morde.",
	},

	-- ============ EXCLUSIVOS DE CHEFE (não nascem no mapa) ============
	{
		id = "MiniTorradao", nomes = { "Torradinha Real", "Torrada Princesa", "Torrada Rainha" },
		area = "Prado", raridade = "Mitico", elemento = "Fogo", forma = "objeto", locomocao = "pula", spawnavel = false,
		base = st(90, 20, 14, 12), habilidades = { "Tostada", "ManteigaQuente", "MigalhaReal", "TorradaFinal" },
		cores = { corpo = rgb(240, 180, 90), detalhe = rgb(120, 70, 30), extra = rgb(255, 215, 60) },
		corpo = Vector3.new(3, 3.4, 1.2), rosto = "feliz",
		acessorios = { "coroa" }, estagio2 = { "manteiga" }, estagio3 = { "aura_ouro" },
		descricao = "Herdeira do trono do café da manhã.",
	},
	{
		id = "MiniAlmirante", nomes = { "Marujinho Siri", "Siri Imediato", "Siri Almirante" },
		area = "Praia", raridade = "Mitico", elemento = "Agua", forma = "quadrupede", locomocao = "nada", spawnavel = false,
		base = st(95, 19, 17, 11), habilidades = { "Pincada", "Canhonada", "CascaDura", "TsunamiDeCafe" },
		cores = { corpo = rgb(255, 110, 70), detalhe = rgb(30, 50, 110), extra = rgb(255, 215, 60) },
		rosto = "bravo", acessorios = { "pincas", "chapeu_pirata" }, estagio2 = { "tapa_olho" }, estagio3 = { "aura_ouro" },
		descricao = "Comanda uma frota de baldinhos de areia.",
	},
	{
		id = "MiniRaiz", nomes = { "Brotinho Ranzinza", "Muda Rabugenta", "Árvore Anciã" },
		area = "Floresta", raridade = "Mitico", elemento = "Planta", forma = "bipede", locomocao = "anda", spawnavel = false,
		base = st(110, 18, 18, 8), habilidades = { "Raizada", "Esporos", "AriaCurativa", "FlorestaInteira" },
		cores = { corpo = rgb(110, 75, 45), detalhe = rgb(255, 160, 200), extra = rgb(80, 200, 80) },
		rosto = "bravo", acessorios = { "folhas", "flor" }, estagio2 = { "bigode" }, estagio3 = { "copa_gigante" },
		descricao = "Reclama de tudo desde a era dos dinossauros.",
	},
	{
		id = "MiniSapoRei", nomes = { "Girino Engasgado", "Sapo Príncipe", "Sapo Imperador" },
		area = "Pantano", raridade = "Mitico", elemento = "Agua", forma = "blob", locomocao = "pula", spawnavel = false,
		base = st(105, 20, 15, 12), habilidades = { "Linguada", "Arroto", "Lamacal", "XoteSupremo" },
		cores = { corpo = rgb(60, 160, 90), detalhe = rgb(255, 230, 120), extra = rgb(150, 60, 200) },
		rosto = "doido", acessorios = { "coroa" }, estagio2 = { "gosma" }, estagio3 = { "aura_sombra" },
		descricao = "Engoliu uma coroa. Agora é da realeza.",
	},
	{
		id = "MiniFarao", nomes = { "Múmia Offline", "Múmia Conectada", "Faraó Online" },
		area = "Deserto", raridade = "Mitico", elemento = "Terra", forma = "bipede", locomocao = "anda", spawnavel = false,
		base = st(100, 21, 16, 11), habilidades = { "Areiada", "SinalForte", "Maldicao", "DancaDosFaraos" },
		cores = { corpo = rgb(235, 225, 200), detalhe = rgb(60, 110, 230), extra = rgb(255, 210, 60) },
		rosto = "serio", acessorios = { "faixas", "antena" }, estagio2 = { "coroa_farao" }, estagio3 = { "aura_ouro" },
		descricao = "Procura sinal há 4 mil anos.",
	},
	{
		id = "MiniChurrasco", nomes = { "Linguicinha Flamejante", "Linguiça Guerreira", "Linguiça Lendária" },
		area = "Vulcao", raridade = "Mitico", elemento = "Fogo", forma = "peixe", locomocao = "anda", spawnavel = false,
		base = st(95, 24, 13, 13), habilidades = { "Brasa", "Espetinho", "Explosao", "PicanhaDoInfinito" },
		cores = { corpo = rgb(170, 50, 40), detalhe = rgb(255, 160, 60), extra = rgb(255, 230, 120) },
		corpo = Vector3.new(2, 2, 5), rosto = "bravo",
		acessorios = { "chamas" }, estagio2 = { "espinhos" }, estagio3 = { "aura_fogo" },
		descricao = "Fugiu da grelha do chefe. Está muito brava com isso.",
	},
	{
		id = "MiniFreezer", nomes = { "Cubinho de Gelo", "Forminha Glacial", "Iceberg Ancestral" },
		area = "Gelo", raridade = "Mitico", elemento = "Gelo", forma = "blob", locomocao = "pula", spawnavel = false,
		base = st(115, 19, 20, 9), habilidades = { "Cubinho", "GolpeGelado", "PortaDaGeladeira", "Congelamento" },
		cores = { corpo = rgb(190, 235, 255), detalhe = rgb(90, 180, 255), extra = rgb(255, 255, 255) },
		corpo = Vector3.new(3, 3, 3), rosto = "feliz",
		acessorios = { "cristais" }, estagio2 = { "cachecol" }, estagio3 = { "aura_gelo" },
		descricao = "Caiu da forminha do chefe e decidiu ser herói.",
	},
	{
		id = "MiniPrefeito", nomes = { "Robozinho Buzina", "Robô Vereador", "Robô Governador" },
		area = "Cidade", raridade = "Mitico", elemento = "Eletrico", forma = "bipede", locomocao = "anda", spawnavel = false,
		base = st(100, 22, 17, 12), habilidades = { "Buzinada", "Choquinho", "Reuniao", "Speedrun" },
		cores = { corpo = rgb(170, 175, 190), detalhe = rgb(255, 210, 40), extra = rgb(255, 60, 60) },
		rosto = "serio", acessorios = { "antena", "gravata" }, estagio2 = { "cartola" }, estagio3 = { "aura_eletrica" },
		descricao = "Promete tudo. Entrega buzina.",
	},
	{
		id = "MiniPombo", nomes = { "Pombinho Estagiário", "Pombo Trainee", "Pombo Imperial" },
		area = "Ceu", raridade = "Mitico", elemento = "Normal", forma = "voador", locomocao = "voa", spawnavel = false,
		base = st(95, 22, 14, 17), habilidades = { "Bicada", "Planilha", "Looping", "DemissaoEmMassa" },
		cores = { corpo = rgb(200, 200, 215), detalhe = rgb(150, 80, 220), extra = rgb(255, 215, 60) },
		rosto = "serio", acessorios = { "bico", "coroa" }, estagio2 = { "capa" }, estagio3 = { "aura_ouro" },
		descricao = "Começou servindo café. Vai acabar dono do céu.",
	},
	{
		id = "MiniBug", nomes = { "Bugzinho", "Bug Crítico", "Bug Lendário" },
		area = "Abismo", raridade = "Secreto", elemento = "Sombra", forma = "quadrupede", locomocao = "voa", spawnavel = false,
		base = st(130, 27, 18, 16), habilidades = { "Glitch", "Teleporte", "Travar", "ReiniciarTudo" },
		cores = { corpo = rgb(10, 10, 10), detalhe = rgb(0, 255, 120), extra = rgb(255, 0, 200) },
		rosto = "doido", acessorios = { "pixels", "antena" }, estagio2 = { "chiado" }, estagio3 = { "aura_eletrica" },
		descricao = "Ninguém conseguiu consertar. Então virou mascote.",
	},
	{
		id = "MiniLua", nomes = { "Fatia de Queijo Lunar", "Queijo Real da Lua", "Queijo Imperial Cósmico" },
		area = "Lua", raridade = "Mitico", elemento = "Terra", forma = "blob", locomocao = "pula", spawnavel = false,
		base = st(135, 28, 20, 14), habilidades = { "Queijada", "RaioLunar", "GravidadeZero", "ChuvaDeMeteoros" },
		cores = { corpo = rgb(255, 225, 110), detalhe = rgb(230, 170, 50), extra = rgb(200, 150, 255) },
		corpo = Vector3.new(3, 2.4, 3), rosto = "feliz",
		acessorios = { "crateras", "coroa" }, estagio2 = { "capacete_espacial" }, estagio3 = { "aura_ouro" },
		descricao = "Caiu da coroa da Imperatriz e decidiu ficar.",
	},
	{
		id = "MiniVacuo", nomes = { "Vaziozinho", "Vazio Curioso", "Vazio Absoluto" },
		area = "Nebulosa", raridade = "Secreto", elemento = "Sombra", forma = "voador", locomocao = "voa", spawnavel = false,
		base = st(140, 30, 20, 18), habilidades = { "Abducao", "BuracoNegro", "Teleporte", "Supernova" },
		cores = { corpo = rgb(20, 15, 40), detalhe = rgb(140, 80, 255), extra = rgb(80, 255, 240) },
		rosto = "serio", acessorios = { "estrelas", "aureola" }, estagio2 = { "cubos_orbita" }, estagio3 = { "aura_sombra" },
		descricao = "Ninguém sabe o que tem dentro. Nem ele.",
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
