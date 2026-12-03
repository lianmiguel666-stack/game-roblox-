--[[
	NPCs  (ReplicatedStorage.Shared.NPCs)

	Lista dos NPCs do jogo (treinadores, vendedores, barqueiro...) e a função para montar.

		local NPCs = require(ReplicatedStorage.Shared.NPCs)
		local modelo, partes = NPCs.build("CapitaBolacha", CFrame.new(0, 5, 0))
		-- partes.Cabeca serve para pôr a plaquinha com o nome; partes.Corpo para o ProximityPrompt

	Para criar um NPC novo, copie um da LISTA e troque as cores/estilos.
	Estilos disponíveis estão no NPCBuilder (CABELOS, CHAPEUS, ROUPAS, EXTRAS, ITENS).
]]

local Builder = require(script.NPCBuilder)
local rgb = Color3.fromRGB

local NPCs = {}
NPCs.Builder = Builder

local PELE = {
	clara = rgb(255, 214, 175),
	media = rgb(225, 170, 120),
	morena = rgb(175, 115, 75),
	escura = rgb(120, 75, 50),
}
NPCs.PELE = PELE

NPCs.LISTA = {
	{
		id = "CapitaBolacha", nome = "Capitã Bolacha", funcao = "treinador", ilha = "Prado",
		pele = PELE.clara, rosto = "feliz", olhos = rgb(60, 130, 60),
		cabelo = { estilo = "rabo", cor = rgb(200, 90, 40) },
		chapeu = { tipo = "bone", cor = rgb(230, 50, 60), cor2 = rgb(255, 255, 255) },
		roupa = { estilo = "jaqueta", camisa = rgb(230, 50, 60), camisa2 = rgb(255, 255, 255), calca = rgb(50, 70, 140), sapato = rgb(240, 240, 240) },
		extras = { "mochila", "cinto_capturas" }, item = "capturador",
		fala = "Bora batalhar? Quero ver se você treinou de verdade!",
	},
	{
		id = "DonaMoeda", nome = "Dona Moeda", funcao = "loja", ilha = "Prado",
		pele = PELE.media, rosto = "feliz", olhos = rgb(90, 60, 30),
		cabelo = { estilo = "coque", cor = rgb(110, 70, 40) },
		roupa = { estilo = "avental", camisa = rgb(90, 170, 230), detalhe = rgb(255, 230, 120), calca = rgb(70, 60, 110), sapato = rgb(120, 60, 40) },
		extras = { "oculos", "chapeu_flor" }, item = "saco_moedas",
		fala = "Tudo fresquinho! Aceito moedas e gemas.",
	},
	{
		id = "SeuGema", nome = "Seu Gema", funcao = "ovos", ilha = "Prado",
		pele = PELE.morena, rosto = "doido", olhos = rgb(60, 40, 25),
		cabelo = { estilo = "curto", cor = rgb(40, 30, 25) }, barba = { estilo = "bigode" },
		chapeu = { tipo = "chef" },
		roupa = { estilo = "avental", camisa = rgb(255, 200, 60), detalhe = rgb(255, 255, 255), calca = rgb(60, 60, 70), sapato = rgb(40, 40, 45) },
		item = "ovo",
		fala = "Ovinho quentinho! Que monstro será que sai?",
	},
	{
		id = "BarqueiroRemo", nome = "Barqueiro Remo", funcao = "barco", ilha = "Prado",
		pele = PELE.media, rosto = "serio", olhos = rgb(50, 90, 140),
		cabelo = { estilo = "curto", cor = rgb(120, 80, 40) }, barba = { estilo = "barba", cor = rgb(140, 90, 45) },
		chapeu = { tipo = "pirata", cor = rgb(40, 50, 90), cor2 = rgb(255, 205, 50) },
		roupa = { estilo = "listrada", camisa = rgb(40, 80, 170), camisa2 = rgb(255, 255, 255), calca = rgb(140, 100, 60), sapato = rgb(70, 45, 30) },
		extras = { "botas" }, item = "remo",
		fala = "Pra onde vamos, marujo? O barco é rapidinho!",
	},
	{
		id = "DoutoraFaisca", nome = "Doutora Faísca", funcao = "evolucao", ilha = "Prado",
		pele = PELE.clara, rosto = "doido", olhos = rgb(140, 60, 200),
		cabelo = { estilo = "espetado", cor = rgb(170, 90, 230) },
		roupa = { estilo = "jaleco", camisa = rgb(90, 200, 255), calca = rgb(60, 60, 80), sapato = rgb(60, 60, 70) },
		extras = { "oculos", "luvas" }, item = "prancheta",
		fala = "Seu monstro está pronto pra evoluir? Deixa eu medir!",
	},
	{
		id = "VovoEvolucio", nome = "Vovô Evolúcio", funcao = "mestre", ilha = "Floresta",
		pele = PELE.clara, rosto = "sono",
		cabelo = { estilo = "careca", cor = rgb(235, 235, 240) }, barba = { estilo = "barba_longa", cor = rgb(240, 240, 245) },
		roupa = { estilo = "manto", camisa = rgb(80, 60, 160), detalhe = rgb(90, 70, 180), camisa2 = rgb(255, 205, 50), calca = rgb(80, 60, 160), sapato = rgb(120, 80, 50) },
		item = "cajado",
		fala = "Hmmm... no meu tempo, monstro evoluía a pé. Na neve. Subindo.",
	},
	{
		id = "EsquiadoraBrrr", nome = "Esquiadora Brrr", funcao = "treinador", ilha = "Gelo",
		pele = PELE.morena, rosto = "feliz", olhos = rgb(60, 40, 25),
		cabelo = { estilo = "longo", cor = rgb(30, 25, 25) },
		chapeu = { tipo = "touca", cor = rgb(80, 170, 240), cor2 = rgb(255, 255, 255) },
		roupa = { estilo = "jaqueta", camisa = rgb(255, 120, 60), camisa2 = rgb(255, 255, 255), calca = rgb(60, 80, 160), sapato = rgb(255, 255, 255) },
		extras = { "cachecol", "oculos_neve", "luvas" },
		fala = "Aqui é tão frio que meu monstro de gelo pediu casaco.",
	},
	{
		id = "HackerBit", nome = "Hacker Bit", funcao = "treinador", ilha = "Cidade",
		pele = PELE.escura, rosto = "serio", olhos = rgb(40, 200, 120),
		cabelo = { estilo = "curto", cor = rgb(20, 20, 25) },
		chapeu = { tipo = "capuz", cor = rgb(40, 45, 60) },
		roupa = { estilo = "camisa", camisa = rgb(40, 45, 60), calca = rgb(30, 30, 40), sapato = rgb(40, 220, 210) },
		extras = { "fones", { "oculos", rgb(40, 220, 120) } }, item = "notebook",
		fala = "Já hackeei o Wi-Fi da Coruja. Agora vou hackear sua equipe.",
	},
	{
		id = "AstronautaRequeijao", nome = "Astronauta Requeijão", funcao = "foguete", ilha = "Lua",
		pele = PELE.media, rosto = "feliz", olhos = rgb(60, 100, 200),
		cabelo = { estilo = "franja", cor = rgb(60, 40, 30) },
		chapeu = { tipo = "espacial" },
		roupa = { estilo = "traje", camisa = rgb(240, 240, 248), camisa2 = rgb(255, 140, 40), calca = rgb(230, 230, 240), sapato = rgb(120, 120, 135) },
		extras = { "tanque", "luvas" },
		fala = "3, 2, 1... cadê o queijo? Ah, é a Lua mesmo.",
	},
	{
		id = "CapitaoBanguela", nome = "Capitão Banguela", funcao = "treinador", ilha = "Pirata",
		pele = PELE.media, rosto = "bravo", olhos = rgb(60, 40, 25),
		cabelo = { estilo = "longo", cor = rgb(25, 20, 20) }, barba = { estilo = "barba", cor = rgb(25, 20, 20) },
		chapeu = { tipo = "pirata", cor = rgb(30, 25, 35), cor2 = rgb(255, 205, 50) },
		roupa = { estilo = "colete", camisa = rgb(245, 240, 225), detalhe = rgb(150, 30, 40), calca = rgb(60, 50, 45), sapato = rgb(50, 35, 25) },
		extras = { "tapa_olho", "cinto", "botas", "papagaio", "perna_pau" }, item = "luneta",
		fala = "Arrr! Quem ganhar leva o tesouro. Quem perder lava o convés!",
	},
	{
		id = "ChefBrigadeira", nome = "Chef Brigadeira", funcao = "treinador", ilha = "Doce",
		pele = PELE.morena, rosto = "feliz", olhos = rgb(120, 60, 30),
		cabelo = { estilo = "coque", cor = rgb(90, 50, 30) },
		chapeu = { tipo = "chef", cor = rgb(255, 225, 240) },
		roupa = { estilo = "avental", camisa = rgb(255, 130, 180), detalhe = rgb(255, 245, 250), calca = rgb(110, 60, 40), sapato = rgb(255, 130, 180) },
		item = "batedor",
		fala = "Minha receita secreta: 3 colheres de açúcar e 1 monstro bravo!",
	},
	{
		id = "JuizApito", nome = "Juiz Apito", funcao = "arena", ilha = "Prado",
		pele = PELE.clara, rosto = "serio", olhos = rgb(50, 50, 60),
		cabelo = { estilo = "moicano", cor = rgb(250, 200, 50) },
		chapeu = { tipo = "bandana", cor = rgb(30, 30, 35) },
		roupa = { estilo = "listrada", camisa = rgb(30, 30, 35), camisa2 = rgb(250, 250, 250), calca = rgb(30, 30, 35), sapato = rgb(250, 250, 250) },
		extras = { "apito", "medalha" }, item = "bandeira",
		fala = "Na arena tem regra: nada de morder o juiz!",
	},
}

NPCs.porId = {}
for _, n in ipairs(NPCs.LISTA) do NPCs.porId[n.id] = n end

function NPCs.get(id) return NPCs.porId[id] end

function NPCs.build(id, cframe, opts)
	local spec = NPCs.porId[id]
	assert(spec, "NPC inexistente: " .. tostring(id))
	return Builder.buildSpec(spec, cframe or CFrame.new(), opts)
end

---------------------------------------------------------------------
-- TREINADORES DE CADA ILHA (2 por ilha, na ordem do Ilhas.lista)
-- Campos iguais aos da LISTA. O nome aparece na plaquinha.
---------------------------------------------------------------------
local function T(nome, pele, cabelo, chapeu, roupa, extras, item, rosto, barba)
	return { nome = nome, funcao = "treinador", pele = pele, cabelo = cabelo, chapeu = chapeu, roupa = roupa,
		extras = extras, item = item, rosto = rosto or "feliz", barba = barba }
end
local C = function(estilo, cor) return { estilo = estilo, cor = cor } end
local H = function(tipo, cor, cor2) return { tipo = tipo, cor = cor, cor2 = cor2 } end
local R = function(estilo, camisa, calca, sapato, camisa2, detalhe)
	return { estilo = estilo, camisa = camisa, calca = calca, sapato = sapato, camisa2 = camisa2, detalhe = detalhe }
end

NPCs.TREINADORES = {
	Prado = {
		NPCs.porId.CapitaBolacha,
		T("Marujo Pudim", PELE.media, C("curto", rgb(240, 200, 90)), H("boina", rgb(40, 80, 170)),
			R("listrada", rgb(40, 80, 170), rgb(240, 240, 245), rgb(40, 40, 50), rgb(255, 255, 255)), { "cinto" }, "capturador", "doido"),
	},
	Praia = {
		T("Surfista Chinelão", PELE.morena, C("espetado", rgb(255, 220, 120)), nil,
			R("camisa", rgb(255, 150, 50), rgb(60, 170, 220), rgb(255, 230, 80)), { { "oculos", rgb(255, 60, 120) } }, "capturador", "feliz"),
		T("Tia do Picolé", PELE.clara, C("coque", rgb(230, 120, 60)), H("palha", rgb(250, 230, 160), rgb(80, 180, 255)),
			R("avental", rgb(80, 180, 255), rgb(240, 240, 245), rgb(255, 255, 255), nil, rgb(255, 200, 220)), { "chapeu_flor" }, nil, "feliz"),
	},
	Floresta = {
		T("Mateiro Zé Banana", PELE.morena, C("curto", rgb(60, 40, 25)), H("palha", rgb(200, 160, 80), rgb(60, 140, 50)),
			R("colete", rgb(240, 230, 200), rgb(90, 70, 45), rgb(70, 45, 25), nil, rgb(80, 130, 60)), { "mochila", "botas" }, "capturador", "serio", { estilo = "bigode" }),
		T("Escoteira Lili", PELE.clara, C("rabo", rgb(240, 200, 90)), H("bone", rgb(60, 150, 60)),
			R("camisa", rgb(60, 150, 60), rgb(170, 130, 80), rgb(90, 60, 35)), { { "mochila", rgb(220, 70, 60) }, "medalha" }, "capturador", "feliz"),
	},
	Pantano = {
		T("Bruxa Gosminha", PELE.clara, C("longo", rgb(90, 200, 90)), H("bruxa", rgb(80, 50, 110), rgb(140, 255, 100)),
			R("manto", rgb(80, 50, 110), rgb(60, 40, 80), rgb(40, 30, 40), rgb(140, 255, 100), rgb(90, 60, 120)), nil, "cajado", "doido"),
		T("Pescador Lodo", PELE.media, C("careca", rgb(120, 120, 110)), H("bone", rgb(90, 110, 60)),
			R("macacao", rgb(230, 200, 80), rgb(80, 100, 60), rgb(50, 60, 40)), { "botas" }, "remo", "sono", { estilo = "barba", cor = rgb(130, 120, 110) }),
	},
	Deserto = {
		T("Xerife Torrada", PELE.morena, C("curto", rgb(80, 50, 30)), H("palha", rgb(170, 110, 60), rgb(60, 40, 30)),
			R("colete", rgb(240, 230, 210), rgb(110, 80, 60), rgb(90, 55, 30), nil, rgb(150, 90, 50)), { "medalha", "cinto", "botas" }, "capturador", "serio", { estilo = "bigode" }),
		T("Nômade Areião", PELE.escura, C("curto", rgb(20, 20, 25)), H("bandana", rgb(240, 200, 120)),
			R("manto", rgb(230, 200, 140), rgb(200, 170, 120), rgb(140, 100, 60), rgb(200, 80, 50), rgb(230, 200, 140)), { "cachecol" }, "cajado", "serio"),
	},
	Vulcao = {
		T("Ferreiro Faísca", PELE.media, C("moicano", rgb(255, 110, 40)), nil,
			R("avental", rgb(60, 60, 70), rgb(50, 45, 45), rgb(30, 30, 35), nil, rgb(110, 70, 45)), { { "luvas", rgb(90, 60, 40) }, "botas" }, "batedor", "bravo", { estilo = "barba", cor = rgb(255, 110, 40) }),
		T("Bombeira Pipoca", PELE.clara, C("rabo", rgb(255, 150, 60)), H("mineiro", rgb(230, 40, 40)),
			R("jaqueta", rgb(230, 60, 40), rgb(60, 60, 70), rgb(30, 30, 35), rgb(255, 220, 60)), { "luvas" }, "capturador", "feliz"),
	},
	Gelo = {
		NPCs.porId.EsquiadoraBrrr,
		T("Vovó Iglu", PELE.clara, C("coque", rgb(240, 240, 245)), H("touca", rgb(255, 120, 160), rgb(255, 255, 255)),
			R("jaqueta", rgb(140, 200, 255), rgb(90, 90, 140), rgb(255, 255, 255), rgb(255, 255, 255)), { "oculos", "cachecol" }, nil, "sono"),
	},
	Cidade = {
		NPCs.porId.HackerBit,
		T("Motoboy Turbo", PELE.morena, C("curto", rgb(30, 25, 25)), H("mineiro", rgb(255, 210, 40)),
			R("jaqueta", rgb(255, 210, 40), rgb(40, 40, 50), rgb(30, 30, 35), rgb(40, 40, 50)), { "luvas", { "mochila", rgb(230, 40, 40) } }, "capturador", "doido"),
	},
	Ceu = {
		T("Piloto Nimbus", PELE.media, C("curto", rgb(80, 50, 30)), H("bone", rgb(90, 60, 40)),
			R("jaqueta", rgb(120, 80, 50), rgb(90, 80, 70), rgb(60, 40, 25), rgb(255, 255, 255)), { "oculos_neve", "cachecol", "botas" }, "capturador", "feliz"),
		T("Anjinho Algodão", PELE.clara, C("espetado", rgb(255, 240, 180)), H("coroa", rgb(255, 230, 120)),
			R("manto", rgb(255, 255, 255), rgb(255, 240, 250), rgb(255, 230, 120), rgb(255, 200, 230), rgb(255, 250, 255)), { { "capa", rgb(255, 200, 230) } }, "cajado", "feliz"),
	},
	Abismo = {
		T("Sombra Silenciosa", PELE.escura, C("curto", rgb(20, 20, 25)), H("capuz", rgb(40, 25, 60)),
			R("manto", rgb(40, 25, 60), rgb(30, 20, 40), rgb(20, 15, 25), rgb(170, 80, 255), rgb(45, 30, 70)), { { "capa", rgb(30, 20, 45) } }, "cajado", "serio"),
		T("Monge Bocejo", PELE.media, C("careca", rgb(60, 40, 30)), nil,
			R("manto", rgb(255, 150, 40), rgb(230, 120, 30), rgb(120, 70, 30), rgb(200, 60, 40), rgb(255, 160, 50)), nil, nil, "sono"),
	},
	Lua = {
		NPCs.porId.AstronautaRequeijao,
		T("Cientista Cratera", PELE.clara, C("espetado", rgb(240, 240, 245)), nil,
			R("jaleco", rgb(255, 210, 80), rgb(80, 80, 100), rgb(60, 60, 70)), { "oculos", "luvas" }, "prancheta", "doido"),
	},
	Nebulosa = {
		T("Piloto Cometa", PELE.morena, C("franja", rgb(255, 90, 200)), H("espacial", rgb(200, 90, 255)),
			R("traje", rgb(60, 40, 120), rgb(50, 35, 100), rgb(30, 20, 60), rgb(80, 255, 240)), { "tanque" }, nil, "feliz"),
		T("Bruxa Estelar", PELE.clara, C("longo", rgb(120, 200, 255)), H("bruxa", rgb(40, 30, 90), rgb(255, 230, 100)),
			R("manto", rgb(40, 30, 90), rgb(30, 20, 70), rgb(20, 15, 40), rgb(255, 230, 100), rgb(60, 40, 130)), { { "capa", rgb(120, 60, 220) } }, "cajado", "doido"),
	},
	Pirata = {
		NPCs.porId.CapitaoBanguela,
		T("Grumete Maré", PELE.morena, C("curto", rgb(40, 30, 25)), H("bandana", rgb(40, 90, 200)),
			R("listrada", rgb(200, 40, 50), rgb(90, 70, 50), rgb(60, 40, 25), rgb(255, 255, 255)), { "cinto" }, "remo", "doido"),
	},
	Doce = {
		NPCs.porId.ChefBrigadeira,
		T("Confeiteiro Granulado", PELE.clara, C("espetado", rgb(255, 120, 180)), H("chef", rgb(200, 240, 255)),
			R("avental", rgb(140, 220, 255), rgb(130, 75, 45), rgb(255, 255, 255), nil, rgb(255, 250, 240)), nil, "batedor", "feliz", { estilo = "bigode", cor = rgb(255, 120, 180) }),
	},
}

-- Nomes de lugares que viram um NPC da LISTA (usado pelo Mapa.npc)
NPCs.APELIDOS = {
	["Loja do Seu Clique"] = "DonaMoeda",
	["Altar do Renascer"] = "VovoEvolucio",
	["Barraca VIP"] = "MadameVip",
}
table.insert(NPCs.LISTA, {
	id = "MadameVip", nome = "Madame VIP", funcao = "passes", ilha = "Prado",
	pele = PELE.morena, rosto = "feliz", olhos = rgb(120, 60, 30),
	cabelo = { estilo = "longo", cor = rgb(40, 25, 20) }, chapeu = { tipo = "cartola", cor = rgb(255, 200, 40), cor2 = rgb(200, 40, 120) },
	roupa = { estilo = "jaqueta", camisa = rgb(255, 200, 40), camisa2 = rgb(200, 40, 120), calca = rgb(60, 30, 80), sapato = rgb(255, 200, 40) },
	extras = { "oculos", "medalha" }, item = "saco_moedas",
	fala = "Passe VIP? Tenho todos. Até um que nem existe ainda.",
})
NPCs.porId.MadameVip = NPCs.LISTA[#NPCs.LISTA]

-- NPC gerado a partir do nome (quando não tem um modelo feito à mão)
local ESTILOS_CABELO = { "curto", "franja", "espetado", "rabo", "coque", "longo", "moicano" }
local ESTILOS_ROUPA = { "jaqueta", "camisa", "colete", "listrada", "macacao", "avental" }
local PELES = { PELE.clara, PELE.media, PELE.morena, PELE.escura }
function NPCs.gerar(nome, corRoupa, corCabelo, chapeu)
	local h = 7
	for i = 1, #nome do h = (h * 31 + string.byte(nome, i)) % 1000003 end
	local function pick(t, salto) return t[(math.floor(h / salto) % #t) + 1] end
	corRoupa = corRoupa or rgb(220, 60, 60)
	return {
		id = nome, nome = nome, funcao = "npc",
		pele = pick(PELES, 1), rosto = pick({ "feliz", "doido", "serio", "feliz" }, 7),
		cabelo = { estilo = pick(ESTILOS_CABELO, 3), cor = corCabelo or rgb(60, 40, 30) },
		chapeu = chapeu and { tipo = chapeu } or nil,
		roupa = { estilo = pick(ESTILOS_ROUPA, 11), camisa = corRoupa, camisa2 = rgb(255, 255, 255),
			calca = corRoupa:Lerp(Color3.new(0, 0, 0), 0.55), sapato = rgb(50, 40, 35) },
		extras = { pick({ "cinto", "mochila", "medalha", "cachecol" }, 13) },
	}
end

-- Monta pelo nome: usa o modelo feito à mão se existir, senão gera um
function NPCs.buildPorNome(nome, cframe, opts, corRoupa, corCabelo, chapeu)
	local id = NPCs.APELIDOS[nome]
	local spec = id and NPCs.porId[id]
	if not spec then
		for _, n in ipairs(NPCs.LISTA) do if n.nome == nome then spec = n break end end
	end
	if not spec then
		for _, lista in pairs(NPCs.TREINADORES) do
			for _, n in ipairs(lista) do if n.nome == nome then spec = n end end
		end
	end
	spec = spec or NPCs.gerar(nome, corRoupa, corCabelo, chapeu)
	return Builder.buildSpec(spec, cframe or CFrame.new(), opts)
end

return NPCs
