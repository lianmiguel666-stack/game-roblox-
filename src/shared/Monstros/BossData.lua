--[[
	BossData  (ReplicatedStorage.Shared.Monstros.BossData)

	Um chefe por ilha. Cada chefe tem 3 fases que mudam conforme a vida cai.
	A luta é de clique (o jogador e o monstro dele batem no chefe), e o chefe solta
	ataques de área com aviso no chão para o jogador desviar (estilo raid).

	Formato de cada chefe:
	{
		id, nome, titulo, area, elemento, descricao,
		nivel          = nível do chefe (para calcular dano com Monstros.calcularDano)
		vida, ataque, defesa,       -- status base (multiplique por nº de jogadores se quiser)
		tempoRespawn   = segundos até renascer depois de derrotado
		tempoLimite    = segundos de luta; ao passar, o chefe fica furioso (dano x2)
		nivelMinimo    = nível de jogador sugerido para entrar na arena
		-- visual (usado pelo BossBuilder):
		forma, cores = {corpo, detalhe, extra}, rosto, corpo (Vector3?), escala, acessorios
		fases = {
			{
				vidaAte          = 1.0,  -- a fase vale enquanto vida/vidaMax <= vidaAte (fase 1 = 1.0)
				nome             = "texto mostrado na tela ao entrar na fase",
				habilidades      = {...}, -- ids do módulo Habilidades (golpes contra o monstro do jogador)
				intervaloAtaque  = 3,     -- segundos entre golpes
				ataquesArea      = {...}, -- ids de BossData.ATAQUES_AREA
				pontosFracos     = {quantidade, multDano, duracao}, -- pontos para clicar (dano extra)
				escudo           = {cliques = N} ou nil,  -- precisa de N cliques para quebrar antes de levar dano
				invocar          = {monstro = id, quantidade = N} ou nil,
				corOlhos         = Color3, -- muda o brilho dos olhos na fase
			},
		},
		recompensas = { moedas, gemas, xp, drops = { {monstro = id, chance = 0..1}, ... } },
	}
]]

local rgb = Color3.fromRGB

local B = {}

---------------------------------------------------------------------
-- ATAQUES DE ÁREA (aviso no chão -> dano). raio em studs, aviso em segundos.
-- tipo: circulo (em volta do chefe) | alvo (em cima do jogador) | chuva (vários círculos
--       aleatórios) | linha (investida em linha reta) | onda (anel que cresce: pule por cima)
---------------------------------------------------------------------
B.ATAQUES_AREA = {
	Pisao = { nome = "Pisão", tipo = "circulo", raio = 18, aviso = 1.5, dano = 0.15, animacao = "pulo_esmagador" },
	PisaoGigante = { nome = "Pisão Gigante", tipo = "circulo", raio = 30, aviso = 2, dano = 0.3, animacao = "pulo_esmagador" },
	Marcacao = { nome = "Marcação", tipo = "alvo", raio = 8, aviso = 1.2, dano = 0.2, animacao = "rajada" },
	Chuva = { nome = "Chuva", tipo = "chuva", raio = 7, quantidade = 8, aviso = 1.5, dano = 0.15, animacao = "grito" },
	ChuvaForte = { nome = "Tempestade", tipo = "chuva", raio = 8, quantidade = 16, aviso = 1.3, dano = 0.2, animacao = "grito" },
	Investida = { nome = "Investida", tipo = "linha", largura = 10, comprimento = 60, aviso = 1.2, dano = 0.25, animacao = "investida" },
	Onda = { nome = "Onda de Choque", tipo = "onda", raio = 45, velocidade = 25, aviso = 1, dano = 0.2, animacao = "pulo_esmagador" },
	OndaDupla = { nome = "Onda Dupla", tipo = "onda", raio = 55, velocidade = 30, aviso = 0.8, dano = 0.25, repetir = 2, animacao = "pulo_esmagador" },
}
-- dano = fração da vida máxima do jogador/monstro atingido

---------------------------------------------------------------------
-- CHEFES (ordem = progressão do mapa)
---------------------------------------------------------------------
B.LISTA = {
	{
		id = "ReiTorradao", nome = "Rei Torradão", titulo = "o Queimado", area = "Prado", elemento = "Fogo",
		descricao = "Ficou tempo demais na torradeira e agora quer queimar o reino inteiro.",
		nivel = 10, vida = 5000, ataque = 20, defesa = 15, tempoRespawn = 120, tempoLimite = 180, nivelMinimo = 5,
		forma = "objeto", corpo = Vector3.new(3, 3.4, 1.2), escala = 4, rosto = "bravo",
		cores = { corpo = rgb(120, 70, 30), detalhe = rgb(60, 30, 10), extra = rgb(255, 210, 60) },
		acessorios = { "migalhas", "coroa", "capa", "manteiga" },
		fases = {
			{ vidaAte = 1.0, nome = "O Rei acordou!", habilidades = { "Tostada", "PuloCrocante" }, intervaloAtaque = 3,
				ataquesArea = { "Pisao" }, pontosFracos = { quantidade = 1, multDano = 3, duracao = 4 }, corOlhos = rgb(255, 255, 255) },
			{ vidaAte = 0.6, nome = "Manteiga derretida!", habilidades = { "ManteigaQuente", "Tostada" }, intervaloAtaque = 2.5,
				ataquesArea = { "Pisao", "Chuva" }, pontosFracos = { quantidade = 2, multDano = 3, duracao = 3.5 },
				invocar = { monstro = "Torradinho", quantidade = 3 }, corOlhos = rgb(255, 180, 60) },
			{ vidaAte = 0.25, nome = "TORRADA FINAL!", habilidades = { "TorradaFinal", "ManteigaQuente" }, intervaloAtaque = 2,
				ataquesArea = { "PisaoGigante", "Chuva" }, pontosFracos = { quantidade = 3, multDano = 4, duracao = 3 },
				escudo = { cliques = 40 }, corOlhos = rgb(255, 60, 30) },
		},
		recompensas = { moedas = 2500, gemas = 25, xp = 800,
			drops = { { monstro = "MiniTorradao", chance = 0.04 }, { monstro = "Pudim", chance = 0.15 } } },
	},
	{
		id = "Almirante", nome = "Almirante Caranguejão", titulo = "Terror das Marés", area = "Praia", elemento = "Agua",
		descricao = "Comanda a praia com uma pinça de ferro e um chapéu muito grande.",
		nivel = 18, vida = 15000, ataque = 28, defesa = 22, tempoRespawn = 150, tempoLimite = 180, nivelMinimo = 10,
		forma = "quadrupede", escala = 4.2, rosto = "bravo",
		cores = { corpo = rgb(210, 50, 40), detalhe = rgb(255, 230, 200), extra = rgb(30, 50, 110) },
		acessorios = { "pincas", "chapeu_pirata", "tapa_olho", "espinhos" },
		fases = {
			{ vidaAte = 1.0, nome = "Todos a bordo!", habilidades = { "Pincada", "Jato" }, intervaloAtaque = 3,
				ataquesArea = { "Investida" }, pontosFracos = { quantidade = 1, multDano = 3, duracao = 4 }, corOlhos = rgb(255, 255, 255) },
			{ vidaAte = 0.6, nome = "Fogo nos canhões!", habilidades = { "Canhonada", "Pincada" }, intervaloAtaque = 2.5,
				ataquesArea = { "Chuva", "Investida" }, pontosFracos = { quantidade = 2, multDano = 3, duracao = 3.5 },
				invocar = { monstro = "Caranguejo", quantidade = 3 }, corOlhos = rgb(120, 220, 255) },
			{ vidaAte = 0.25, nome = "MARÉ ALTA!", habilidades = { "TsunamiDeCafe", "Canhonada" }, intervaloAtaque = 2,
				ataquesArea = { "Onda", "ChuvaForte" }, pontosFracos = { quantidade = 3, multDano = 4, duracao = 3 },
				escudo = { cliques = 60 }, corOlhos = rgb(40, 120, 255) },
		},
		recompensas = { moedas = 6000, gemas = 40, xp = 1800,
			drops = { { monstro = "MiniAlmirante", chance = 0.04 }, { monstro = "PolvoDJ", chance = 0.12 } } },
	},
	{
		id = "MaeRaiz", nome = "Mãe Raiz", titulo = "a Ranzinza", area = "Floresta", elemento = "Planta",
		descricao = "A árvore mais velha da floresta. Odeia barulho, visitas e segunda-feira.",
		nivel = 26, vida = 40000, ataque = 34, defesa = 32, tempoRespawn = 180, tempoLimite = 200, nivelMinimo = 15,
		forma = "bipede", corpo = Vector3.new(3.8, 4.4, 3), escala = 4.5, rosto = "bravo",
		cores = { corpo = rgb(95, 65, 40), detalhe = rgb(60, 40, 25), extra = rgb(70, 170, 60) },
		acessorios = { "copa_gigante", "bigode", "flor", "folhas" },
		fases = {
			{ vidaAte = 1.0, nome = "Quem está fazendo barulho?", habilidades = { "Raizada", "Espinhada" }, intervaloAtaque = 3,
				ataquesArea = { "Marcacao" }, pontosFracos = { quantidade = 2, multDano = 3, duracao = 4 }, corOlhos = rgb(255, 255, 255) },
			{ vidaAte = 0.6, nome = "Raízes por todo lado!", habilidades = { "Esporos", "Raizada" }, intervaloAtaque = 2.5,
				ataquesArea = { "Marcacao", "Onda" }, pontosFracos = { quantidade = 2, multDano = 3, duracao = 3.5 },
				invocar = { monstro = "Cogumelo", quantidade = 2 }, corOlhos = rgb(150, 255, 120) },
			{ vidaAte = 0.25, nome = "A FLORESTA ACORDOU!", habilidades = { "FlorestaInteira", "PesadeloFloral" }, intervaloAtaque = 2,
				ataquesArea = { "PisaoGigante", "ChuvaForte" }, pontosFracos = { quantidade = 3, multDano = 4, duracao = 3 },
				escudo = { cliques = 80 }, corOlhos = rgb(60, 255, 60) },
		},
		recompensas = { moedas = 14000, gemas = 60, xp = 4000,
			drops = { { monstro = "MiniRaiz", chance = 0.04 }, { monstro = "Coruja", chance = 0.08 } } },
	},
	{
		id = "SapoRei", nome = "Sapo-Rei Engasgado", titulo = "Senhor do Brejo", area = "Pantano", elemento = "Agua",
		descricao = "Engoliu uma coroa inteira. Desde então só fala arrotando.",
		nivel = 34, vida = 90000, ataque = 40, defesa = 36, tempoRespawn = 200, tempoLimite = 200, nivelMinimo = 20,
		forma = "blob", escala = 5, rosto = "doido",
		cores = { corpo = rgb(60, 140, 70), detalhe = rgb(220, 240, 170), extra = rgb(150, 60, 200) },
		acessorios = { "coroa", "gosma", "bolhas", "capa" },
		fases = {
			{ vidaAte = 1.0, nome = "BUUURP!", habilidades = { "Linguada", "Arroto" }, intervaloAtaque = 3,
				ataquesArea = { "Pisao" }, pontosFracos = { quantidade = 2, multDano = 3, duracao = 4 }, corOlhos = rgb(255, 255, 255) },
			{ vidaAte = 0.6, nome = "Chuva de gosma!", habilidades = { "Lamacal", "Arroto" }, intervaloAtaque = 2.5,
				ataquesArea = { "Chuva", "Pisao" }, pontosFracos = { quantidade = 3, multDano = 3, duracao = 3.5 },
				invocar = { monstro = "Mosquito", quantidade = 4 }, corOlhos = rgb(200, 255, 80) },
			{ vidaAte = 0.25, nome = "ARROTO REAL!", habilidades = { "XoteSupremo", "Lamacal" }, intervaloAtaque = 1.8,
				ataquesArea = { "OndaDupla", "ChuvaForte" }, pontosFracos = { quantidade = 3, multDano = 4, duracao = 3 },
				escudo = { cliques = 100 }, corOlhos = rgb(180, 60, 255) },
		},
		recompensas = { moedas = 30000, gemas = 80, xp = 8000,
			drops = { { monstro = "MiniSapoRei", chance = 0.04 }, { monstro = "Caldeirao", chance = 0.1 } } },
	},
	{
		id = "FaraoWifi", nome = "Faraó Sem Sinal", titulo = "o Desconectado", area = "Deserto", elemento = "Terra",
		descricao = "Acordou depois de 4 mil anos e a primeira coisa que perguntou foi a senha do Wi-Fi.",
		nivel = 42, vida = 200000, ataque = 48, defesa = 42, tempoRespawn = 220, tempoLimite = 220, nivelMinimo = 25,
		forma = "bipede", escala = 5, rosto = "serio",
		cores = { corpo = rgb(235, 225, 200), detalhe = rgb(40, 80, 200), extra = rgb(255, 210, 60) },
		acessorios = { "faixas", "coroa_farao", "antena", "capa" },
		fases = {
			{ vidaAte = 1.0, nome = "Procurando sinal...", habilidades = { "Areiada", "SinalForte" }, intervaloAtaque = 3,
				ataquesArea = { "Marcacao", "Investida" }, pontosFracos = { quantidade = 2, multDano = 3, duracao = 4 }, corOlhos = rgb(255, 255, 255) },
			{ vidaAte = 0.6, nome = "Tempestade de areia!", habilidades = { "Maldicao", "Areiada" }, intervaloAtaque = 2.5,
				ataquesArea = { "ChuvaForte", "Investida" }, pontosFracos = { quantidade = 3, multDano = 3, duracao = 3.5 },
				invocar = { monstro = "Cacto", quantidade = 3 }, corOlhos = rgb(80, 160, 255) },
			{ vidaAte = 0.25, nome = "SEM CONEXÃO!", habilidades = { "DancaDosFaraos", "Desconectar" }, intervaloAtaque = 1.8,
				ataquesArea = { "OndaDupla", "ChuvaForte" }, pontosFracos = { quantidade = 4, multDano = 4, duracao = 3 },
				escudo = { cliques = 120 }, corOlhos = rgb(255, 210, 40) },
		},
		recompensas = { moedas = 60000, gemas = 100, xp = 15000,
			drops = { { monstro = "MiniFarao", chance = 0.04 }, { monstro = "Escorpiao", chance = 0.08 } } },
	},
	{
		id = "Grelhador", nome = "Grelhador Supremo", titulo = "Dono do Domingo", area = "Vulcao", elemento = "Fogo",
		descricao = "Uma churrasqueira do tamanho de um prédio. Ninguém sabe quem acendeu.",
		nivel = 52, vida = 450000, ataque = 58, defesa = 50, tempoRespawn = 240, tempoLimite = 220, nivelMinimo = 32,
		forma = "objeto", corpo = Vector3.new(3.6, 2.6, 2.6), escala = 5.5, rosto = "bravo",
		cores = { corpo = rgb(40, 40, 45), detalhe = rgb(255, 110, 20), extra = rgb(255, 230, 120) },
		acessorios = { "grelha", "chapeu_chef", "chamas", "fumaca" },
		fases = {
			{ vidaAte = 1.0, nome = "Acendendo o carvão...", habilidades = { "Brasa", "Espetinho" }, intervaloAtaque = 2.8,
				ataquesArea = { "Pisao", "Marcacao" }, pontosFracos = { quantidade = 2, multDano = 3, duracao = 4 }, corOlhos = rgb(255, 230, 120) },
			{ vidaAte = 0.6, nome = "Tá saindo a picanha!", habilidades = { "Fumaceira", "Espetinho" }, intervaloAtaque = 2.3,
				ataquesArea = { "ChuvaForte", "Pisao" }, pontosFracos = { quantidade = 3, multDano = 3, duracao = 3.5 },
				invocar = { monstro = "Pimentinha", quantidade = 4 }, corOlhos = rgb(255, 140, 30) },
			{ vidaAte = 0.25, nome = "CHURRASCO INFINITO!", habilidades = { "PicanhaDoInfinito", "Explosao" }, intervaloAtaque = 1.6,
				ataquesArea = { "PisaoGigante", "OndaDupla" }, pontosFracos = { quantidade = 4, multDano = 4, duracao = 3 },
				escudo = { cliques = 150 }, corOlhos = rgb(255, 40, 20) },
		},
		recompensas = { moedas = 120000, gemas = 130, xp = 28000,
			drops = { { monstro = "MiniChurrasco", chance = 0.04 }, { monstro = "Dragao", chance = 0.07 } } },
	},
	{
		id = "Freezer", nome = "Freezer Ancestral", titulo = "o Gelo Eterno", area = "Gelo", elemento = "Gelo",
		descricao = "Está ligado há mil anos. A conta de luz da geleira é absurda.",
		nivel = 62, vida = 1000000, ataque = 66, defesa = 62, tempoRespawn = 260, tempoLimite = 240, nivelMinimo = 40,
		forma = "objeto", corpo = Vector3.new(3, 4.6, 2.6), escala = 5.5, rosto = "serio",
		cores = { corpo = rgb(210, 240, 255), detalhe = rgb(80, 160, 255), extra = rgb(255, 255, 255) },
		acessorios = { "porta_geladeira", "cristais", "aura_gelo", "coroa" },
		fases = {
			{ vidaAte = 1.0, nome = "Fechem essa porta!", habilidades = { "Cubinho", "GolpeGelado" }, intervaloAtaque = 2.8,
				ataquesArea = { "Chuva", "Investida" }, pontosFracos = { quantidade = 2, multDano = 3, duracao = 4 }, corOlhos = rgb(255, 255, 255) },
			{ vidaAte = 0.6, nome = "Modo turbo-congelar!", habilidades = { "BolaDeSorvete", "PortaDaGeladeira" }, intervaloAtaque = 2.3,
				ataquesArea = { "ChuvaForte", "Onda" }, pontosFracos = { quantidade = 3, multDano = 3, duracao = 3.5 },
				invocar = { monstro = "Pinguim", quantidade = 4 }, corOlhos = rgb(120, 220, 255) },
			{ vidaAte = 0.25, nome = "ERA DO GELO!", habilidades = { "Congelamento", "AvalancheSundae" }, intervaloAtaque = 1.6,
				ataquesArea = { "PisaoGigante", "OndaDupla", "ChuvaForte" }, pontosFracos = { quantidade = 4, multDano = 4, duracao = 3 },
				escudo = { cliques = 180 }, corOlhos = rgb(40, 140, 255) },
		},
		recompensas = { moedas = 250000, gemas = 160, xp = 50000,
			drops = { { monstro = "MiniFreezer", chance = 0.04 }, { monstro = "Mamute", chance = 0.07 } } },
	},
	{
		id = "Prefeito", nome = "Prefeito Robô Buzina", titulo = "Reeleito à Força", area = "Cidade", elemento = "Eletrico",
		descricao = "Prometeu asfalto. Entregou buzina. Muita buzina.",
		nivel = 72, vida = 2200000, ataque = 76, defesa = 70, tempoRespawn = 280, tempoLimite = 240, nivelMinimo = 50,
		forma = "bipede", corpo = Vector3.new(3.6, 3.6, 2.6), escala = 5.5, rosto = "serio",
		cores = { corpo = rgb(160, 165, 180), detalhe = rgb(255, 200, 30), extra = rgb(255, 50, 50) },
		acessorios = { "antena", "gravata", "cartola", "luzes_rgb" },
		fases = {
			{ vidaAte = 1.0, nome = "Votem em mim!", habilidades = { "Buzinada", "Choquinho" }, intervaloAtaque = 2.6,
				ataquesArea = { "Marcacao", "Investida" }, pontosFracos = { quantidade = 2, multDano = 3, duracao = 3.5 }, corOlhos = rgb(255, 255, 255) },
			{ vidaAte = 0.6, nome = "Horário de pico!", habilidades = { "Lotado", "Buzinada" }, intervaloAtaque = 2.2,
				ataquesArea = { "ChuvaForte", "Investida" }, pontosFracos = { quantidade = 3, multDano = 3, duracao = 3.2 },
				invocar = { monstro = "Hidrante", quantidade = 4 }, corOlhos = rgb(255, 220, 40) },
			{ vidaAte = 0.25, nome = "MANDATO ETERNO!", habilidades = { "ReiniciarTudo", "Speedrun" }, intervaloAtaque = 1.5,
				ataquesArea = { "OndaDupla", "ChuvaForte", "Investida" }, pontosFracos = { quantidade = 4, multDano = 4, duracao = 2.8 },
				escudo = { cliques = 220 }, corOlhos = rgb(255, 40, 40) },
		},
		recompensas = { moedas = 500000, gemas = 200, xp = 90000,
			drops = { { monstro = "MiniPrefeito", chance = 0.04 }, { monstro = "TVFantasma", chance = 0.07 } } },
	},
	{
		id = "PomboImperador", nome = "Pombo Imperador", titulo = "Dono das Nuvens", area = "Ceu", elemento = "Normal",
		descricao = "Começou roubando batata frita. Hoje é dono do céu inteiro.",
		nivel = 85, vida = 5000000, ataque = 88, defesa = 80, tempoRespawn = 300, tempoLimite = 260, nivelMinimo = 60,
		forma = "voador", escala = 6, rosto = "serio",
		cores = { corpo = rgb(170, 170, 190), detalhe = rgb(120, 60, 200), extra = rgb(255, 215, 60) },
		acessorios = { "bico", "coroa", "capa", "aura_ouro" },
		fases = {
			{ vidaAte = 1.0, nome = "Curvem-se, terráqueos!", habilidades = { "Bicada", "Planilha" }, intervaloAtaque = 2.5,
				ataquesArea = { "Chuva", "Marcacao" }, pontosFracos = { quantidade = 3, multDano = 3, duracao = 3.5 }, corOlhos = rgb(255, 255, 255) },
			{ vidaAte = 0.6, nome = "Reunião de emergência!", habilidades = { "Reuniao", "Looping" }, intervaloAtaque = 2,
				ataquesArea = { "ChuvaForte", "Investida" }, pontosFracos = { quantidade = 3, multDano = 3, duracao = 3 },
				invocar = { monstro = "Pombo", quantidade = 5 }, corOlhos = rgb(200, 120, 255) },
			{ vidaAte = 0.25, nome = "DEMISSÃO GERAL!", habilidades = { "DemissaoEmMassa", "BombardeioDeBilhetes" }, intervaloAtaque = 1.4,
				ataquesArea = { "OndaDupla", "ChuvaForte", "Marcacao" }, pontosFracos = { quantidade = 4, multDano = 4, duracao = 2.8 },
				escudo = { cliques = 260 }, corOlhos = rgb(255, 215, 40) },
		},
		recompensas = { moedas = 1000000, gemas = 260, xp = 160000,
			drops = { { monstro = "MiniPombo", chance = 0.04 }, { monstro = "Fenix", chance = 0.03 } } },
	},
	{
		id = "GrandeBug", nome = "O Grande Bug", titulo = "Erro Fatal", area = "Abismo", elemento = "Sombra",
		descricao = "O erro que o jogo tentou apagar. Ele não deixou.",
		nivel = 100, vida = 12000000, ataque = 105, defesa = 95, tempoRespawn = 420, tempoLimite = 300, nivelMinimo = 75,
		forma = "quadrupede", corpo = Vector3.new(3.6, 3, 5), escala = 6.5, rosto = "doido",
		cores = { corpo = rgb(10, 10, 15), detalhe = rgb(0, 255, 120), extra = rgb(255, 0, 200) },
		acessorios = { "pixels", "antena", "chiado", "cubos_orbita", "aura_sombra" },
		fases = {
			{ vidaAte = 1.0, nome = "ERRO: jogador encontrado.", habilidades = { "Glitch", "Teleporte" }, intervaloAtaque = 2.4,
				ataquesArea = { "Marcacao", "Investida", "Chuva" }, pontosFracos = { quantidade = 3, multDano = 3, duracao = 3.2 }, corOlhos = rgb(0, 255, 120) },
			{ vidaAte = 0.6, nome = "ERRO: memória corrompida.", habilidades = { "Travar", "Paradoxo" }, intervaloAtaque = 1.9,
				ataquesArea = { "ChuvaForte", "OndaDupla" }, pontosFracos = { quantidade = 4, multDano = 3, duracao = 3 },
				invocar = { monstro = "Erro404", quantidade = 2 }, corOlhos = rgb(255, 0, 200) },
			{ vidaAte = 0.25, nome = "ERRO FATAL: REINICIANDO MUNDO", habilidades = { "ReiniciarTudo", "Paradoxo" }, intervaloAtaque = 1.3,
				ataquesArea = { "PisaoGigante", "OndaDupla", "ChuvaForte", "Investida" }, pontosFracos = { quantidade = 5, multDano = 4, duracao = 2.5 },
				escudo = { cliques = 350 }, corOlhos = rgb(255, 40, 40) },
		},
		recompensas = { moedas = 3000000, gemas = 500, xp = 400000,
			drops = { { monstro = "MiniBug", chance = 0.02 }, { monstro = "Cubo", chance = 0.05 } } },
	},
	{
		id = "ImperatrizQueijo", nome = "Imperatriz do Queijo", titulo = "Soberana da Lua", area = "Lua", elemento = "Terra",
		descricao = "Governa a Lua inteira de um trono de queijo suíço. Os buracos são de propósito.",
		nivel = 100, vida = 25000000, ataque = 115, defesa = 105, tempoRespawn = 480, tempoLimite = 300, nivelMinimo = 80,
		forma = "blob", corpo = Vector3.new(3.8, 2.8, 3.4), escala = 6.5, rosto = "serio",
		cores = { corpo = rgb(255, 215, 90), detalhe = rgb(200, 150, 255), extra = rgb(255, 245, 200) },
		acessorios = { "crateras", "coroa", "capa", "estrelas", "aura_ouro" },
		fases = {
			{ vidaAte = 1.0, nome = "Ajoelhem-se diante do queijo!", habilidades = { "Queijada", "RaioLunar" }, intervaloAtaque = 2.3,
				ataquesArea = { "Chuva", "Marcacao" }, pontosFracos = { quantidade = 3, multDano = 3, duracao = 3.2 }, corOlhos = rgb(255, 230, 120) },
			{ vidaAte = 0.6, nome = "Gravidade zero!", habilidades = { "GravidadeZero", "ChuvaDeMeteoros" }, intervaloAtaque = 1.8,
				ataquesArea = { "ChuvaForte", "OndaDupla" }, pontosFracos = { quantidade = 4, multDano = 3, duracao = 3 },
				invocar = { monstro = "QueijoLunar", quantidade = 4 }, corOlhos = rgb(200, 150, 255) },
			{ vidaAte = 0.25, nome = "ECLIPSE TOTAL!", habilidades = { "Supernova", "ChuvaDeMeteoros" }, intervaloAtaque = 1.2,
				ataquesArea = { "PisaoGigante", "OndaDupla", "ChuvaForte", "Investida" }, pontosFracos = { quantidade = 5, multDano = 4, duracao = 2.5 },
				escudo = { cliques = 400 }, corOlhos = rgb(255, 80, 60) },
		},
		recompensas = { moedas = 6000000, gemas = 700, xp = 700000,
			drops = { { monstro = "MiniLua", chance = 0.03 }, { monstro = "Satelite", chance = 0.08 } } },
	},
	{
		id = "GrandeVacuo", nome = "O Grande Vácuo", titulo = "Fim de Tudo", area = "Nebulosa", elemento = "Sombra",
		descricao = "Engoliu três galáxias no café da manhã. Ainda está com fome.",
		nivel = 100, vida = 50000000, ataque = 130, defesa = 115, tempoRespawn = 600, tempoLimite = 320, nivelMinimo = 92,
		forma = "voador", corpo = Vector3.new(3, 2.6, 3), escala = 7, rosto = "doido",
		cores = { corpo = rgb(20, 12, 40), detalhe = rgb(130, 70, 255), extra = rgb(80, 255, 240) },
		acessorios = { "anel_planeta", "estrelas", "cubos_orbita", "aureola", "aura_sombra" },
		fases = {
			{ vidaAte = 1.0, nome = "Vocês parecem... saborosos.", habilidades = { "Abducao", "GravidadeZero" }, intervaloAtaque = 2.2,
				ataquesArea = { "Marcacao", "ChuvaForte" }, pontosFracos = { quantidade = 4, multDano = 3, duracao = 3 }, corOlhos = rgb(80, 255, 240) },
			{ vidaAte = 0.6, nome = "Horizonte de eventos!", habilidades = { "BuracoNegro", "Abducao" }, intervaloAtaque = 1.7,
				ataquesArea = { "OndaDupla", "ChuvaForte", "Investida" }, pontosFracos = { quantidade = 4, multDano = 3, duracao = 2.8 },
				invocar = { monstro = "BuracoNegro", quantidade = 2 }, corOlhos = rgb(180, 100, 255) },
			{ vidaAte = 0.25, nome = "TUDO VIRA NADA!", habilidades = { "BuracoNegro", "Supernova" }, intervaloAtaque = 1.1,
				ataquesArea = { "PisaoGigante", "OndaDupla", "ChuvaForte", "Investida", "Marcacao" }, pontosFracos = { quantidade = 6, multDano = 4, duracao = 2.4 },
				escudo = { cliques = 500 }, corOlhos = rgb(255, 40, 120) },
		},
		recompensas = { moedas = 12000000, gemas = 1000, xp = 1200000,
			drops = { { monstro = "MiniVacuo", chance = 0.02 }, { monstro = "Planetinha", chance = 0.01 }, { monstro = "Ovni", chance = 0.08 } } },
	},
}

-- chefes das ilhas novas
for _, c in ipairs(require(script.Parent.MonstrosNovos).CHEFES) do table.insert(B.LISTA, c) end

B.POR_ID = {}
B.POR_AREA = {}
for _, chefe in ipairs(B.LISTA) do
	B.POR_ID[chefe.id] = chefe
	B.POR_AREA[chefe.area] = chefe
end

function B.get(id)
	return B.POR_ID[id]
end

function B.daArea(areaId)
	return B.POR_AREA[areaId]
end

-- Fase atual (1..3) para uma fração de vida (0..1)
function B.faseParaVida(chefe, fracaoVida)
	local fase = 1
	for i, f in ipairs(chefe.fases) do
		if fracaoVida <= f.vidaAte then fase = i end
	end
	return fase
end

return B
