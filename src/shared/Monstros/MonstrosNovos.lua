--[[
	MonstrosNovos  (ReplicatedStorage.Shared.Monstros.MonstrosNovos)

	Monstros das 2 ilhas novas (Vale Brigadeiro e Baía Banguela): 12 selvagens + 2 exclusivos
	de chefe, os 2 chefes e 6 enfeites novos (granulado, pirulito, moedas, ancora, velas, bandana_pirata).
	Mesmo formato da LISTA do MonsterData / BossData. O MonsterData, o BossData e o MonsterBuilder
	puxam este arquivo sozinhos (no fim de cada um).
]]

local rgb = Color3.fromRGB
local V3 = Vector3.new
local OURO = rgb(255, 205, 50)

local Novos = {}

local function st(vida, ataque, defesa, velocidade)
	return { vida = vida, ataque = ataque, defesa = defesa, velocidade = velocidade }
end

---------------------------------------------------------------------
-- ENFEITES NOVOS (registrados no MonsterBuilder com Novos.registrarEnfeites)
---------------------------------------------------------------------
local ENFEITES = {}
local function topo(ctx) local d = ctx.dim("Cabeca"); return d, d.Y / 2 end
local CORES_DOCE = { rgb(255, 80, 120), rgb(255, 230, 70), rgb(90, 200, 255), rgb(120, 230, 100), rgb(255, 255, 255), rgb(190, 110, 255) }

function ENFEITES.granulado(ctx)
	for _, n in ipairs({ "Cabeca", "Corpo" }) do
		local d = ctx.dim(n)
		if d then
			for i = 1, 14 do
				local x = (ctx.rng:NextNumber() - 0.5) * d.X * 0.85
				local z = (ctx.rng:NextNumber() - 0.5) * d.Z * 0.85
				ctx.add(n, V3(0.45, 0.14, 0.14), CORES_DOCE[(i % #CORES_DOCE) + 1], V3(x, d.Y / 2 + 0.05, z),
					CFrame.Angles(0, ctx.rng:NextNumber() * math.pi, 0), nil, "Granulado")
			end
			if n == "Cabeca" then
				for i = 1, 6 do
					local x = (ctx.rng:NextNumber() - 0.5) * d.X * 0.8
					local y = (ctx.rng:NextNumber() - 0.1) * d.Y * 0.4
					ctx.add(n, V3(0.4, 0.13, 0.12), CORES_DOCE[(i % #CORES_DOCE) + 1], V3(x, y + d.Y * 0.25, d.Z / 2 + 0.05),
						CFrame.Angles(0, 0, ctx.rng:NextNumber() * math.pi), nil, "Granulado")
				end
			end
		end
	end
end

function ENFEITES.pirulito(ctx)
	local _, t = topo(ctx)
	ctx.add("Cabeca", V3(0.2, 1.4, 0.2), rgb(250, 250, 250), V3(0.6, t + 0.7, 0), nil, nil, "Palito")
	ctx.add("Cabeca", V3(1.6, 1.6, 0.35), ctx.cores.extra, V3(0.6, t + 1.9, 0), nil, nil, "Pirulito")
	for i = 0, 3 do
		ctx.add("Cabeca", V3(1.62 - i * 0.38, 0.22, 0.38), (i % 2 == 0) and rgb(255, 255, 255) or ctx.cores.detalhe,
			V3(0.6, t + 1.9, 0), CFrame.Angles(0, 0, i * math.pi / 4 + 0.3), nil, "Espiral")
	end
end

function ENFEITES.moedas(ctx)
	local d = ctx.dim("Corpo")
	for i = 0, 3 do
		ctx.add("Corpo", V3(0.8, 0.18, 0.8), OURO, V3(d.X / 2 + 0.5, -d.Y / 2 + 0.1 + i * 0.2, -0.3), CFrame.Angles(0, i * 0.4, 0), Enum.Material.Metal, "Moeda")
	end
	for _, p in ipairs({ { -0.3, 0.2 }, { 0.25, -0.15 } }) do
		ctx.add("Corpo", V3(0.55, 0.55, 0.1), OURO, V3(p[1] * d.X, p[2] * d.Y, -d.Z / 2 - 0.06), CFrame.Angles(0, 0, math.pi / 4), Enum.Material.Neon, "Moeda")
	end
end

function ENFEITES.ancora(ctx)
	local d = ctx.dim("Corpo")
	local z = -d.Z / 2 - 0.12
	local cor = rgb(200, 205, 215)
	ctx.add("Corpo", V3(0.3, d.Y * 0.7, 0.15), cor, V3(0, 0, z), nil, Enum.Material.Metal, "Ancora")
	ctx.add("Corpo", V3(d.X * 0.55, 0.25, 0.15), cor, V3(0, d.Y * 0.22, z), nil, Enum.Material.Metal, "Ancora")
	ctx.add("Corpo", V3(0.55, 0.55, 0.15), cor, V3(0, d.Y * 0.38, z), CFrame.Angles(0, 0, math.pi / 4), Enum.Material.Metal, "Argola")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Corpo", V3(0.25, 0.8, 0.15), cor, V3(lado * d.X * 0.2, -d.Y * 0.28, z), CFrame.Angles(0, 0, lado * 0.8), Enum.Material.Metal, "Ancora")
	end
	-- corrente até a cabeça
	for i = 1, 3 do
		ctx.add("Corpo", V3(0.25, 0.35, 0.25), rgb(150, 155, 165), V3(d.X / 2 + 0.2, d.Y / 2 - i * 0.45, 0), CFrame.Angles(0, i * 0.8, 0), Enum.Material.Metal, "Corrente")
	end
end

function ENFEITES.velas(ctx)
	local _, t = topo(ctx)
	for i, x in ipairs({ -0.8, 0, 0.8 }) do
		local cor = CORES_DOCE[i]
		ctx.add("Cabeca", V3(0.3, 1.0, 0.3), cor, V3(x, t + 0.5, 0), nil, nil, "Vela")
		ctx.add("Cabeca", V3(0.32, 0.12, 0.32), rgb(255, 255, 255), V3(x, t + 0.6, 0), nil, nil, "Listra")
		ctx.add("Cabeca", V3(0.25, 0.4, 0.25), rgb(255, 190, 60), V3(x, t + 1.2, 0), nil, Enum.Material.Neon, "Chama")
	end
end

Novos.ENFEITES = ENFEITES
function Novos.registrarEnfeites(Builder)
	for nome, f in pairs(ENFEITES) do
		if not Builder.ENFEITES[nome] then Builder.ENFEITES[nome] = f end
	end
end

---------------------------------------------------------------------
-- ILHAS NOVAS (sugestão de nível: entre a Cidade e o Céu)
---------------------------------------------------------------------
Novos.AREAS = {
	{ id = "Doce", nome = "Vale Brigadeiro", nivel = { 55, 70 } },
	{ id = "Pirata", nome = "Baía Banguela", nivel = { 45, 60 } },
}

---------------------------------------------------------------------
-- MONSTROS
---------------------------------------------------------------------
Novos.LISTA = {
	-- ================= VALE BRIGADEIRO =================
	{
		id = "Brigadeirinho", nomes = { "Brigadeirinho", "Brigadeirão", "Brigadeiro Gourmet Supremo" },
		area = "Doce", raridade = "Comum", elemento = "Terra", forma = "blob", locomocao = "pula",
		base = st(55, 9, 9, 7), habilidades = { "Rolada", "Quique", "CaldaPegajosa", "TerremotoDoce" },
		cores = { corpo = rgb(105, 60, 38), detalhe = rgb(75, 40, 25), extra = rgb(230, 60, 80) },
		rosto = "feliz", acessorios = { "granulado" }, estagio2 = { "cereja" }, estagio3 = { "coroa" },
		descricao = "Fugiu de uma festa de aniversário. Ainda está com a forminha grudada.",
	},
	{
		id = "Jujuba", nomes = { "Jujuba Pula-Pula", "Jujubona Elástica", "Jujuba Gigante Gelatinosa" },
		area = "Doce", raridade = "Comum", elemento = "Planta", forma = "blob", locomocao = "pula",
		base = st(50, 8, 8, 10), habilidades = { "Quique", "Gosma", "Grudar", "Esporos" },
		cores = { corpo = rgb(120, 225, 90), detalhe = rgb(80, 170, 60), extra = rgb(255, 255, 255) },
		rosto = "doido", acessorios = { "gotas" }, estagio2 = { "antena" }, estagio3 = { "aureola" },
		descricao = "Gruda no dente de quem tenta comer. E não solta mais.",
	},
	{
		id = "Pirulito", nomes = { "Pirulito Tonto", "Pirulitão Girador", "Pirulito Hipnótico" },
		area = "Doce", raridade = "Incomum", elemento = "Eletrico", forma = "objeto", locomocao = "pula",
		base = st(52, 12, 7, 12), habilidades = { "Choquinho", "Tremida", "Trovaozinho", "RaveEletrica" },
		cores = { corpo = rgb(255, 110, 170), detalhe = rgb(255, 60, 120), extra = rgb(120, 200, 255) },
		corpo = V3(2.6, 3, 1.4), rosto = "doido", acessorios = { "pirulito" }, estagio2 = { "raios" }, estagio3 = { "oculos" },
		descricao = "Fica rodando até ficar tonto. Depois roda mais um pouco.",
	},
	{
		id = "Cupcake", nomes = { "Cupcake Vulcânico", "Cupcake Explosivo", "Bolo Erupção" },
		area = "Doce", raridade = "Raro", elemento = "Fogo", forma = "bipede", locomocao = "anda",
		base = st(62, 15, 9, 9), habilidades = { "Brasa", "Cobertura", "Esquentar", "Explosao" },
		cores = { corpo = rgb(235, 165, 95), detalhe = rgb(180, 110, 60), extra = rgb(255, 150, 200) },
		rosto = "bravo", acessorios = { "cobertura", "granulado" }, estagio2 = { "velas" }, estagio3 = { "chamas" },
		descricao = "Assou demais no forno e agora solta fumaça quando fica bravo.",
	},
	{
		id = "DonutXerife", nomes = { "Donut Xerife", "Donut Delegado", "Donut Justiceiro" },
		area = "Doce", raridade = "Epico", elemento = "Normal", forma = "objeto", locomocao = "anda",
		base = st(78, 15, 13, 10), habilidades = { "Investida", "Rolada", "Strike", "DropPesado" },
		cores = { corpo = rgb(230, 180, 110), detalhe = rgb(255, 120, 180), extra = rgb(120, 70, 40) },
		corpo = V3(3.4, 3.4, 1.4), rosto = "serio", acessorios = { "calda", "granulado", "estrela_xerife" },
		estagio2 = { "chapeu_couro" }, estagio3 = { "oculos" },
		descricao = "Prende qualquer um que coma doce sem dividir.",
	},
	{
		id = "Chiclete", nomes = { "Chiclete Esticadão", "Chiclete Bolha", "Chiclete Infinito" },
		area = "Doce", raridade = "Lendario", elemento = "Sombra", forma = "blob", locomocao = "pula",
		base = st(90, 18, 12, 11), habilidades = { "Grudar", "Gosma", "AbracoApertado", "Estouro" },
		cores = { corpo = rgb(255, 140, 200), detalhe = rgb(220, 80, 160), extra = rgb(255, 210, 240) },
		rosto = "doido", acessorios = { "gosma", "bolhas" }, estagio2 = { "dentes" }, estagio3 = { "chifres" },
		descricao = "Foi mastigado por 3 anos sem parar. Ficou com raiva.",
	},
	-- ================= BAÍA BANGUELA =================
	{
		id = "PeixeTapaOlho", nomes = { "Peixe Tapa-Olho", "Peixe Corsário", "Peixe Capitão dos Sete Mares" },
		area = "Pirata", raridade = "Comum", elemento = "Agua", forma = "peixe", locomocao = "nada",
		base = st(48, 10, 7, 11), habilidades = { "Jato", "Mordida", "Onda", "Enchente" },
		cores = { corpo = rgb(80, 170, 230), detalhe = rgb(40, 110, 180), extra = rgb(255, 210, 80) },
		rosto = "bravo", acessorios = { "tapa_olho", "barbatana" }, estagio2 = { "bandana_pirata" }, estagio3 = { "chapeu_pirata" },
		descricao = "Perdeu o olho? Não. Só acha que fica mais estiloso assim.",
	},
	{
		id = "Papagaio", nomes = { "Papagaio Fofoqueiro", "Papagaio Repórter", "Papagaio Âncora do Jornal" },
		area = "Pirata", raridade = "Comum", elemento = "Eletrico", forma = "voador", locomocao = "voa",
		base = st(45, 11, 6, 13), habilidades = { "Bicada", "Fofoca", "Zumbido", "Trending" },
		cores = { corpo = rgb(60, 200, 90), detalhe = rgb(230, 60, 50), extra = rgb(255, 200, 40) },
		rosto = "doido", acessorios = { "bico", "crista" }, estagio2 = { "microfone" }, estagio3 = { "chapeu_pirata" },
		descricao = "Repete tudo que ouve. Principalmente o que era segredo.",
	},
	{
		id = "RatoMaoDeVaca", nomes = { "Rato Mão-de-Vaca", "Ratão Pão-Duro", "Rei Rato Milionário" },
		area = "Pirata", raridade = "Incomum", elemento = "Normal", forma = "quadrupede", locomocao = "anda",
		base = st(55, 12, 9, 12), habilidades = { "Mordida", "Imposto", "Cobranca", "Juros" },
		cores = { corpo = rgb(150, 150, 165), detalhe = rgb(255, 170, 190), extra = rgb(90, 90, 105) },
		rosto = "serio", acessorios = { "orelhas_urso", "moedas" }, estagio2 = { "tapa_olho" }, estagio3 = { "coroa" },
		descricao = "Nunca paga a conta. Diz que esqueceu a carteira no navio.",
	},
	{
		id = "Ancora", nomes = { "Âncora Ranzinza", "Âncora Rabugenta", "Âncora Abissal" },
		area = "Pirata", raridade = "Raro", elemento = "Agua", forma = "objeto", locomocao = "pula",
		base = st(70, 13, 15, 6), habilidades = { "Pisada", "Jato", "DropPesado", "TsunamiDeCafe" },
		cores = { corpo = rgb(95, 105, 125), detalhe = rgb(60, 65, 80), extra = rgb(200, 205, 215) },
		corpo = V3(2.8, 3.2, 1.6), rosto = "bravo", acessorios = { "ancora", "bigode" }, estagio2 = { "rachaduras" }, estagio3 = { "coroa" },
		descricao = "Passou 200 anos no fundo do mar e voltou reclamando da comida.",
	},
	{
		id = "TartarugaCanhao", nomes = { "Tartaruga Canhão", "Tartaruga Fragata", "Tartaruga Galeão" },
		area = "Pirata", raridade = "Epico", elemento = "Terra", forma = "quadrupede", locomocao = "anda",
		base = st(95, 15, 18, 5), habilidades = { "CascaDura", "Canhonada", "Cavar", "Explosao" },
		cores = { corpo = rgb(115, 175, 85), detalhe = rgb(140, 95, 55), extra = rgb(70, 70, 80) },
		rosto = "serio", acessorios = { "carapaca", "canhao" }, estagio2 = { "tapa_olho" }, estagio3 = { "chapeu_pirata" },
		descricao = "Lenta pra andar, rápida pra atirar bolinha de coco.",
	},
	{
		id = "BauMordedor", nomes = { "Baú Mordedor", "Baú Comilão", "Baú do Tesouro Maldito" },
		area = "Pirata", raridade = "Lendario", elemento = "Sombra", forma = "objeto", locomocao = "pula",
		base = st(92, 19, 14, 9), habilidades = { "Mordida", "MordidaAbissal", "Maldicao", "Falencia" },
		cores = { corpo = rgb(150, 95, 50), detalhe = rgb(255, 200, 60), extra = rgb(120, 60, 200) },
		corpo = V3(3.4, 2.8, 2.2), rosto = "doido", acessorios = { "dentes", "moedas" }, estagio2 = { "olho_topo" }, estagio3 = { "coroa" },
		descricao = "Parece um tesouro. É um tesouro. Que morde.",
	},
}

-- bandana pirata (versão simples para monstros)
function ENFEITES.bandana_pirata(ctx)
	local d, t = topo(ctx)
	local cor = rgb(220, 40, 50)
	ctx.add("Cabeca", V3(d.X * 1.05, 0.6, d.Z * 1.05), cor, V3(0, t - 0.2, 0), nil, Enum.Material.Fabric, "Bandana")
	ctx.add("Cabeca", V3(0.5, 0.5, 0.5), cor, V3(0, t - 0.2, d.Z / 2 + 0.25), nil, Enum.Material.Fabric, "No")
	for _, x in ipairs({ -0.6, 0, 0.6 }) do
		ctx.add("Cabeca", V3(0.18, 0.18, 0.04), rgb(255, 255, 255), V3(x, t - 0.2, -d.Z * 0.525 - 0.02), nil, nil, "Bolinha")
	end
end

---------------------------------------------------------------------
-- EXCLUSIVOS DE CHEFE (só caem como prêmio)
---------------------------------------------------------------------
table.insert(Novos.LISTA, {
	id = "MiniCoral", nomes = { "Marujinho Coral", "Imediato Coral", "Almirante Coral" },
	area = "Pirata", raridade = "Mitico", elemento = "Agua", forma = "bipede", locomocao = "anda", spawnavel = false,
	base = st(110, 22, 16, 13), habilidades = { "Canhonada", "Onda", "Enchente", "TsunamiUrbano" },
	cores = { corpo = rgb(255, 120, 110), detalhe = rgb(40, 60, 120), extra = rgb(255, 205, 50) },
	rosto = "bravo", acessorios = { "chapeu_pirata", "ancora" }, estagio2 = { "capa" }, estagio3 = { "coroa" },
	descricao = "Caiu do chapéu do Capitão Barba-Coral e já quer mandar no navio.",
})
table.insert(Novos.LISTA, {
	id = "MiniBolo", nomes = { "Bolinho Real", "Bolo Nobre", "Bolo Imperador" },
	area = "Doce", raridade = "Mitico", elemento = "Terra", forma = "blob", locomocao = "pula", spawnavel = false,
	base = st(118, 24, 18, 12), habilidades = { "TerremotoDoce", "CaldaPegajosa", "Cobertura", "AvalancheSundae" },
	cores = { corpo = rgb(255, 180, 210), detalhe = rgb(130, 75, 45), extra = rgb(255, 245, 250) },
	rosto = "feliz", acessorios = { "cobertura", "granulado" }, estagio2 = { "velas" }, estagio3 = { "coroa" },
	descricao = "Primeira fatia do bolo da Rainha. Ninguém teve coragem de comer.",
})

---------------------------------------------------------------------
-- CHEFES DAS ILHAS NOVAS
---------------------------------------------------------------------
Novos.CHEFES = {
	{
		id = "BarbaCoral", nome = "Capitão Barba-Coral", titulo = "Terror da Baía", area = "Pirata", elemento = "Agua",
		descricao = "Afundou 40 navios. 39 foram sem querer.",
		nivel = 66, vida = 1500000, ataque = 70, defesa = 66, tempoRespawn = 270, tempoLimite = 240, nivelMinimo = 45,
		forma = "bipede", corpo = V3(3, 2.8, 2.4), escala = 5, rosto = "bravo",
		cores = { corpo = rgb(255, 120, 110), detalhe = rgb(40, 60, 120), extra = rgb(255, 205, 50) },
		acessorios = { "chapeu_pirata", "tapa_olho", "ancora", "capa", "moedas" },
		fases = {
			{ vidaAte = 1.0, nome = "Todos ao convés!", habilidades = { "Canhonada", "Jato" }, intervaloAtaque = 2.8,
				ataquesArea = { "Chuva", "Marcacao" }, pontosFracos = { quantidade = 3, multDano = 3, duracao = 3.5 }, corOlhos = rgb(255, 230, 120) },
			{ vidaAte = 0.6, nome = "Fogo nos canhões!", habilidades = { "Canhonada", "Onda" }, intervaloAtaque = 2.2,
				ataquesArea = { "ChuvaForte", "Investida" }, pontosFracos = { quantidade = 4, multDano = 3, duracao = 3 },
				invocar = { monstro = "PeixeTapaOlho", quantidade = 3 }, corOlhos = rgb(80, 200, 255) },
			{ vidaAte = 0.25, nome = "O KRAKEN ACORDOU!", habilidades = { "TsunamiUrbano", "Enchente" }, intervaloAtaque = 1.6,
				ataquesArea = { "PisaoGigante", "OndaDupla", "ChuvaForte" }, pontosFracos = { quantidade = 5, multDano = 4, duracao = 2.5 },
				escudo = { cliques = 250 }, corOlhos = rgb(255, 80, 60) },
		},
		recompensas = { moedas = 380000, gemas = 180, xp = 70000,
			drops = { { monstro = "MiniCoral", chance = 0.05 }, { monstro = "BauMordedor", chance = 0.1 } } },
	},
	{
		id = "RainhaConfeita", nome = "Rainha Confeita", titulo = "Dona do Bolo Gigante", area = "Doce", elemento = "Terra",
		descricao = "Manda no Vale inteiro. Quem pegar o último brigadeiro vira granulado.",
		nivel = 78, vida = 3200000, ataque = 82, defesa = 75, tempoRespawn = 290, tempoLimite = 250, nivelMinimo = 55,
		forma = "blob", corpo = V3(3.8, 3, 3.4), escala = 5.5, rosto = "doido",
		cores = { corpo = rgb(255, 170, 205), detalhe = rgb(130, 75, 45), extra = rgb(255, 245, 250) },
		acessorios = { "cobertura", "granulado", "velas", "coroa", "capa" },
		fases = {
			{ vidaAte = 1.0, nome = "Hora do lanche!", habilidades = { "CaldaPegajosa", "Cobertura" }, intervaloAtaque = 2.6,
				ataquesArea = { "Chuva", "Pisao" }, pontosFracos = { quantidade = 3, multDano = 3, duracao = 3.3 }, corOlhos = rgb(255, 150, 200) },
			{ vidaAte = 0.6, nome = "Chuva de granulado!", habilidades = { "TerremotoDoce", "AvalancheSundae" }, intervaloAtaque = 2,
				ataquesArea = { "ChuvaForte", "Onda" }, pontosFracos = { quantidade = 4, multDano = 3, duracao = 3 },
				invocar = { monstro = "Brigadeirinho", quantidade = 4 }, corOlhos = rgb(255, 220, 80) },
			{ vidaAte = 0.25, nome = "AÇÚCAR NO MÁXIMO!", habilidades = { "AvalancheSundae", "Estouro" }, intervaloAtaque = 1.4,
				ataquesArea = { "PisaoGigante", "OndaDupla", "ChuvaForte", "Investida" }, pontosFracos = { quantidade = 5, multDano = 4, duracao = 2.5 },
				escudo = { cliques = 320 }, corOlhos = rgb(255, 60, 120) },
		},
		recompensas = { moedas = 800000, gemas = 230, xp = 120000,
			drops = { { monstro = "MiniBolo", chance = 0.04 }, { monstro = "Chiclete", chance = 0.1 } } },
	},
}

return Novos
