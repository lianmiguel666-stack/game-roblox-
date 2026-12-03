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

return NPCs
