--[[
	Habilidades  (ReplicatedStorage.Shared.Monstros.Habilidades)

	Golpes usados nas batalhas de monstros. A batalha é em tempo real:
	cada golpe tem "recarga" em segundos.

	Cada habilidade (depois de montada) fica assim:
	{
		id        = "Tostada",
		nome      = "Tostada",
		elemento  = "Fogo",
		nivel     = 1,          -- 1 básico | 2 especial | 3 forte | 4 supremo
		poder     = 35,         -- 0 = golpe de suporte (cura, escudo, buff)
		recarga   = 1.5,        -- segundos
		precisao  = 1.0,        -- 0..1
		alvo      = "inimigo",  -- "inimigo" ou "si"
		animacao  = "sopro",    -- soco | investida | sopro | giro | pulo_esmagador | grito | rajada | cura | danca
		efeito    = {tipo, chance, duracao, valor} ou nil (ver EFEITOS)
	}

	Fórmula de dano sugerida (ver Monstros.calcularDano):
	  dano = poder * (ataque / defesa) * 0.5 * vantagem de elemento * variação (0.9..1.1)
]]

local H = {}

---------------------------------------------------------------------
-- NÍVEIS: valores padrão de cada nível de golpe
---------------------------------------------------------------------
H.NIVEIS = {
	{ poder = 35, recarga = 1.5, precisao = 1.0 },  -- 1 básico
	{ poder = 55, recarga = 4, precisao = 0.95 },   -- 2 especial
	{ poder = 80, recarga = 7, precisao = 0.9 },    -- 3 forte
	{ poder = 140, recarga = 15, precisao = 0.9 },  -- 4 supremo
}

---------------------------------------------------------------------
-- EFEITOS
-- chance: probabilidade de aplicar | duracao: segundos | valor: força do efeito
---------------------------------------------------------------------
H.EFEITOS = {
	queimar = { nome = "Queimando", icone = "🔥", chance = 0.35, duracao = 3, valor = 0.05, alvo = "inimigo" },     -- 5% da vida máx por segundo
	envenenar = { nome = "Envenenado", icone = "☠️", chance = 0.4, duracao = 5, valor = 0.04, alvo = "inimigo" },   -- 4% da vida máx por segundo
	congelar = { nome = "Congelado", icone = "🧊", chance = 0.25, duracao = 1.5, valor = 0, alvo = "inimigo" },      -- não age
	atordoar = { nome = "Tonto", icone = "💫", chance = 0.25, duracao = 1, valor = 0, alvo = "inimigo" },           -- não age
	sono = { nome = "Dormindo", icone = "💤", chance = 0.3, duracao = 2.5, valor = 0, alvo = "inimigo" },           -- acorda se levar dano
	lentidao = { nome = "Lento", icone = "🐌", chance = 0.5, duracao = 4, valor = 0.3, alvo = "inimigo" },          -- recargas +30%
	debuffAtaque = { nome = "Fraco", icone = "📉", chance = 0.5, duracao = 5, valor = 0.25, alvo = "inimigo" },     -- ataque -25%
	debuffDefesa = { nome = "Exposto", icone = "🛡️", chance = 0.5, duracao = 5, valor = 0.25, alvo = "inimigo" },  -- defesa -25%
	roubarVida = { nome = "Roubo de vida", icone = "🩸", chance = 1, duracao = 0, valor = 0.3, alvo = "si" },       -- cura 30% do dano causado
	buffAtaque = { nome = "Fortão", icone = "💪", chance = 1, duracao = 6, valor = 0.3, alvo = "si" },              -- ataque +30%
	buffVelocidade = { nome = "Rapidinho", icone = "⚡", chance = 1, duracao = 6, valor = 0.3, alvo = "si" },       -- recargas -30%
	curar = { nome = "Cura", icone = "💚", chance = 1, duracao = 0, valor = 0.25, alvo = "si" },                    -- cura 25% da vida máx
	escudo = { nome = "Escudo", icone = "🛡️", chance = 1, duracao = 6, valor = 0.2, alvo = "si" },                 -- absorve 20% da vida máx
	esquiva = { nome = "Esquiva", icone = "💨", chance = 1, duracao = 3, valor = 1, alvo = "si" },                  -- próximo golpe recebido erra
}

-- efeitos que não dão dano (o golpe vira suporte, poder 0)
local SUPORTE = { curar = true, escudo = true, buffAtaque = true, buffVelocidade = true, esquiva = true }

---------------------------------------------------------------------
-- LISTA:  Id = {"Nome", "Elemento", nível, "animação", "efeito"?}
---------------------------------------------------------------------
local L = {
	AbracoApertado = { "Abraço Apertado", "Planta", 2, "investida", "lentidao" },
	AbracoMortal = { "Abraço Eterno", "Planta", 4, "investida", "atordoar" },
	AlgodaoDoce = { "Nuvem de Algodão Doce", "Normal", 2, "sopro", "sono" },
	Ardencia = { "Ardência", "Fogo", 1, "soco", "queimar" },
	ArdenciaInfinita = { "Ardência Infinita", "Fogo", 4, "sopro", "queimar" },
	Areiada = { "Areiada", "Terra", 2, "rajada", "lentidao" },
	AriaCurativa = { "Ária Curativa", "Planta", 3, "cura", "curar" },
	Arranhao = { "Arranhão", "Normal", 1, "soco" },
	Arroto = { "Arroto Sônico", "Normal", 2, "grito", "atordoar" },
	Assombrar = { "Assombrar", "Sombra", 2, "grito", "debuffAtaque" },
	Atropelo = { "Atropelo", "Terra", 1, "investida" },
	Auditoria = { "Auditoria", "Sombra", 3, "rajada", "debuffDefesa" },
	AvalancheSundae = { "Avalanche Sundae", "Gelo", 4, "pulo_esmagador", "congelar" },
	BandaLarga = { "Banda Larga", "Eletrico", 4, "rajada", "atordoar" },
	BanqueteInfernal = { "Banquete Infernal", "Fogo", 4, "sopro", "queimar" },
	Bicada = { "Bicada", "Normal", 1, "soco" },
	Birra = { "Birra", "Normal", 2, "grito", "buffAtaque" },
	Bocejo = { "Bocejo Contagioso", "Normal", 2, "grito", "sono" },
	BolaDeNeve = { "Bola de Neve", "Gelo", 1, "rajada" },
	BolaDeSorvete = { "Bola de Sorvete", "Gelo", 2, "rajada", "congelar" },
	BombardeioDeBilhetes = { "Bombardeio de Bilhetes", "Normal", 4, "rajada", "debuffDefesa" },
	Brasa = { "Brasa", "Fogo", 1, "sopro", "queimar" },
	Bronzeado = { "Bronzeado Perfeito", "Fogo", 3, "cura", "buffAtaque" },
	Buzinada = { "Buzinada", "Normal", 2, "grito", "atordoar" },
	Cachecolada = { "Cachecolada", "Gelo", 2, "giro", "lentidao" },
	CafeQuente = { "Café Quente", "Fogo", 2, "sopro", "queimar" },
	CaldaPegajosa = { "Calda Pegajosa", "Normal", 2, "rajada", "lentidao" },
	Cancelamento = { "Cancelamento", "Sombra", 3, "grito", "debuffAtaque" },
	Canhonada = { "Canhonada", "Agua", 3, "rajada" },
	CascaDura = { "Casca Dura", "Terra", 3, "cura", "escudo" },
	Chiado = { "Chiado", "Eletrico", 1, "grito" },
	ChineladaVoadora = { "Chinelada Voadora", "Normal", 2, "rajada", "atordoar" },
	Choquinho = { "Choquinho", "Eletrico", 1, "soco", "atordoar" },
	ChutaoDeBota = { "Chutão de Bota", "Terra", 2, "soco" },
	ChuvaDeCocos = { "Chuva de Cocos", "Planta", 4, "rajada", "atordoar" },
	Cobertura = { "Cobertura de Chocolate", "Gelo", 3, "cura", "escudo" },
	Cobranca = { "Cobrança", "Agua", 2, "soco", "roubarVida" },
	CocoNaCabeca = { "Coco na Cabeça", "Planta", 1, "rajada" },
	Congelamento = { "Congelamento", "Gelo", 4, "sopro", "congelar" },
	Corcova = { "Corcova Reserva", "Terra", 3, "cura", "curar" },
	Cortezinho = { "Corte de Papel", "Normal", 1, "giro" },
	Cubinho = { "Cubinho de Gelo", "Gelo", 1, "rajada" },
	Cuspida = { "Cuspida", "Normal", 1, "sopro" },
	DancaDosFaraos = { "Dança dos Faraós", "Terra", 4, "danca", "debuffDefesa" },
	DemissaoEmMassa = { "Demissão em Massa", "Normal", 4, "grito", "atordoar" },
	Desconectar = { "Desconectar", "Eletrico", 4, "rajada", "atordoar" },
	DropPesado = { "Drop Pesado", "Eletrico", 3, "pulo_esmagador", "atordoar" },
	Enchente = { "Enchente", "Agua", 3, "rajada", "lentidao" },
	EntregaRapida = { "Entrega Rápida", "Normal", 2, "investida" },
	ErupcaoFelina = { "Erupção Felina", "Fogo", 4, "pulo_esmagador", "queimar" },
	Escorregada = { "Escorregada", "Gelo", 1, "investida" },
	EscuridaoTotal = { "Escuridão Total", "Sombra", 4, "grito", "debuffAtaque" },
	Espetinho = { "Espetinho", "Fogo", 2, "soco", "queimar" },
	Espinhada = { "Espinhada", "Planta", 1, "soco" },
	Esporos = { "Esporos", "Planta", 2, "sopro", "envenenar" },
	Esquentar = { "Esquentar", "Fogo", 3, "cura", "buffAtaque" },
	Explosao = { "Explosão", "Fogo", 3, "pulo_esmagador" },
	Falencia = { "Falência", "Sombra", 4, "rajada", "debuffDefesa" },
	Farol = { "Farol", "Eletrico", 2, "rajada", "lentidao" },
	FeiticoPanela = { "Feitiço da Panela", "Sombra", 4, "rajada", "envenenar" },
	Ferroada = { "Ferroada", "Sombra", 1, "soco", "envenenar" },
	FestaJunina = { "Festa Junina", "Fogo", 4, "danca", "queimar" },
	FimDeTransmissao = { "Fim de Transmissão", "Sombra", 4, "grito", "sono" },
	FlorestaInteira = { "Floresta Inteira", "Planta", 4, "pulo_esmagador", "roubarVida" },
	Fofoca = { "Fofoca", "Normal", 2, "grito", "debuffDefesa" },
	Forrozinho = { "Forrozinho", "Normal", 2, "danca", "lentidao" },
	Fumaceira = { "Fumaceira", "Fogo", 2, "sopro", "lentidao" },
	Garoa = { "Garoa", "Agua", 1, "rajada" },
	Glitch = { "Glitch", "Sombra", 1, "rajada", "atordoar" },
	GolpeGelado = { "Golpe Gelado", "Gelo", 1, "soco", "congelar" },
	Gosma = { "Gosma", "Planta", 1, "rajada", "lentidao" },
	Grave = { "Grave Pesado", "Eletrico", 1, "grito" },
	Hackear = { "Hackear", "Eletrico", 3, "rajada", "debuffDefesa" },
	Imposto = { "Imposto", "Sombra", 2, "soco", "roubarVida" },
	Investida = { "Investida", "Normal", 1, "investida" },
	Jato = { "Jato d'Água", "Agua", 1, "rajada" },
	Juros = { "Juros Compostos", "Agua", 3, "rajada", "roubarVida" },
	Lag = { "Lag", "Eletrico", 2, "grito", "lentidao" },
	Lamacal = { "Lamaçal", "Terra", 3, "pulo_esmagador", "lentidao" },
	LeiteNitro = { "Leite Nitro", "Normal", 4, "investida" },
	Linguada = { "Linguada", "Agua", 1, "soco" },
	Looping = { "Looping", "Normal", 3, "giro" },
	Lotado = { "Lotado", "Terra", 3, "investida", "atordoar" },
	Maldicao = { "Maldição", "Sombra", 2, "grito", "debuffDefesa" },
	Manobra360 = { "Manobra 360", "Normal", 3, "giro" },
	ManteigaQuente = { "Manteiga Quente", "Fogo", 2, "rajada", "queimar" },
	Marmitada = { "Marmitada", "Fogo", 2, "soco" },
	MigalhaReal = { "Migalha Real", "Fogo", 3, "rajada" },
	Mordida = { "Mordida", "Normal", 1, "soco" },
	MordidaAbissal = { "Mordida Abissal", "Agua", 4, "investida", "roubarVida" },
	MudarDeCanal = { "Mudar de Canal", "Eletrico", 3, "giro", "atordoar" },
	MuuuSonico = { "Muuu Sônico", "Normal", 2, "grito", "atordoar" },
	NevascaNinja = { "Nevasca", "Gelo", 4, "sopro", "congelar" },
	NotaAguda = { "Nota Aguda", "Normal", 1, "grito" },
	NuvemDeMosquito = { "Nuvem de Mosquitos", "Sombra", 4, "rajada", "envenenar" },
	Onda = { "Onda", "Agua", 2, "investida" },
	OperaFinal = { "Ópera Final", "Planta", 4, "grito", "atordoar" },
	PalitoNinja = { "Palito Ninja", "Gelo", 3, "rajada" },
	Paradoxo = { "Paradoxo", "Sombra", 4, "rajada", "atordoar" },
	Passinho = { "Passinho", "Terra", 1, "danca" },
	PataQuente = { "Pata Quente", "Fogo", 2, "soco", "queimar" },
	Pave = { "Pavê", "Planta", 3, "cura", "curar" },
	PesadeloFloral = { "Pesadelo Floral", "Planta", 4, "grito", "sono" },
	PiadaRuim = { "Piada Ruim", "Normal", 1, "grito", "debuffAtaque" },
	Picada = { "Picada", "Sombra", 1, "soco", "envenenar" },
	PicanhaDoInfinito = { "Picanha do Infinito", "Fogo", 4, "pulo_esmagador", "queimar" },
	Pincada = { "Pinçada", "Agua", 1, "soco" },
	Pipoca = { "Pipoca Estourada", "Eletrico", 1, "rajada" },
	Pisada = { "Pisada", "Terra", 1, "pulo_esmagador" },
	Planilha = { "Planilha Infinita", "Normal", 2, "rajada", "lentidao" },
	PocaoCura = { "Poção de Cura", "Sombra", 3, "cura", "curar" },
	PontoFinal = { "Ponto Final", "Terra", 4, "investida", "atordoar" },
	PortaDaGeladeira = { "Porta da Geladeira", "Gelo", 3, "cura", "escudo" },
	PuloAlto = { "Pulo Alto", "Agua", 2, "pulo_esmagador" },
	PuloCrocante = { "Pulo Crocante", "Normal", 1, "pulo_esmagador" },
	PureAvalanche = { "Avalanche de Purê", "Terra", 4, "pulo_esmagador", "lentidao" },
	Quique = { "Quique", "Normal", 2, "pulo_esmagador" },
	RageQuit = { "Rage Quit", "Eletrico", 3, "grito", "buffAtaque" },
	RaioNozes = { "Raio de Nozes", "Eletrico", 4, "rajada", "atordoar" },
	Raizada = { "Raizada", "Planta", 2, "pulo_esmagador", "lentidao" },
	RaveEletrica = { "Rave Elétrica", "Eletrico", 4, "danca", "atordoar" },
	Recursao = { "Recursão", "Sombra", 3, "giro" },
	Regar = { "Regar", "Planta", 3, "cura", "curar" },
	ReiniciarTudo = { "Reiniciar Tudo", "Eletrico", 4, "grito", "atordoar" },
	Renascer = { "Renascer", "Fogo", 3, "cura", "curar" },
	Reuniao = { "Reunião Surpresa", "Normal", 3, "grito", "sono" },
	RodeioAbissal = { "Rodeio", "Terra", 4, "giro", "atordoar" },
	Rolada = { "Rolada", "Terra", 1, "investida" },
	Ronronar = { "Ronronar", "Normal", 3, "cura", "curar" },
	Selfie = { "Selfie com Flash", "Normal", 2, "grito", "debuffAtaque" },
	SinalForte = { "Sinal Forte", "Eletrico", 2, "rajada" },
	SombraFresca = { "Sombra Fresca", "Planta", 2, "cura", "curar" },
	Soneca = { "Soneca", "Normal", 3, "cura", "curar" },
	Sopao = { "Sopão", "Sombra", 1, "sopro", "envenenar" },
	Sopro = { "Sopro de Fogo", "Fogo", 1, "sopro", "queimar" },
	Speedrun = { "Speedrun", "Eletrico", 4, "investida" },
	Sumir = { "Bomba de Fumaça", "Sombra", 2, "giro", "esquiva" },
	Teleporte = { "Teleporte", "Sombra", 2, "giro", "esquiva" },
	TempestadePipoca = { "Tempestade de Pipoca", "Eletrico", 4, "rajada", "atordoar" },
	Tentaculada = { "Tentaculada", "Agua", 1, "soco" },
	TerremotoDoce = { "Terremoto Doce", "Terra", 4, "pulo_esmagador", "atordoar" },
	TintaNeon = { "Tinta Neon", "Sombra", 2, "sopro", "debuffAtaque" },
	TorradaFinal = { "Torrada Final", "Fogo", 4, "pulo_esmagador", "queimar" },
	Tostada = { "Tostada", "Fogo", 1, "sopro", "queimar" },
	Travar = { "Travar", "Eletrico", 3, "grito", "atordoar" },
	Tremida = { "Tremida", "Normal", 1, "giro" },
	Trending = { "Trending Topic", "Eletrico", 4, "danca", "debuffDefesa" },
	Trovaozinho = { "Trovãozinho", "Eletrico", 2, "rajada", "atordoar" },
	TsunamiDeCafe = { "Tsunami de Café", "Agua", 4, "investida", "queimar" },
	TsunamiUrbano = { "Tsunami Urbano", "Agua", 4, "investida", "lentidao" },
	Turbo = { "Turbo", "Eletrico", 2, "giro", "buffVelocidade" },
	Verdade = { "Verdade Dolorosa", "Normal", 2, "grito", "debuffDefesa" },
	XoteSupremo = { "Xote Supremo", "Agua", 4, "danca", "atordoar" },
	Zumbido = { "Zumbido", "Sombra", 2, "grito", "lentidao" },
	-- leva 2
	Cavar = { "Cavar", "Terra", 3, "pulo_esmagador", "esquiva" },
	Cocorico = { "Cocoricó", "Normal", 2, "grito", "atordoar" },
	AlarmeInfinito = { "Alarme Infinito", "Eletrico", 4, "grito", "atordoar" },
	RoubarBatata = { "Roubar Batata", "Normal", 2, "investida", "roubarVida" },
	Quack = { "Quack Sônico", "Agua", 1, "grito" },
	Strike = { "Strike", "Terra", 2, "investida", "atordoar" },
	Grudar = { "Grudar", "Fogo", 2, "soco", "lentidao" },
	SinalAmarelo = { "Sinal Amarelo", "Eletrico", 2, "rajada", "lentidao" },
	Estouro = { "Estouro", "Normal", 3, "pulo_esmagador", "atordoar" },
	Queijada = { "Queijada", "Terra", 1, "rajada" },
	GravidadeZero = { "Gravidade Zero", "Sombra", 2, "giro", "esquiva" },
	ChuvaDeMeteoros = { "Chuva de Meteoros", "Fogo", 4, "rajada", "queimar" },
	ContagemRegressiva = { "Contagem Regressiva", "Fogo", 3, "cura", "buffAtaque" },
	Supernova = { "Supernova", "Fogo", 4, "grito", "queimar" },
	Abducao = { "Abdução", "Eletrico", 3, "rajada", "atordoar" },
	RaioLunar = { "Raio Lunar", "Eletrico", 1, "rajada" },
	PedidoDeDesejo = { "Pedido de Desejo", "Normal", 3, "cura", "curar" },
	BuracoNegro = { "Buraco Negro", "Sombra", 4, "giro", "roubarVida" },
}

-- golpes novos das feras (MonstrosFeras.GOLPES)
for id, d in pairs(require(script.Parent.MonstrosFeras).GOLPES) do
	if not L[id] then L[id] = d end
end

---------------------------------------------------------------------
-- Monta a tabela final H.LISTA[id]
---------------------------------------------------------------------
H.LISTA = {}
for id, d in pairs(L) do
	local nivel = d[3]
	local padrao = H.NIVEIS[nivel]
	local efeitoId = d[5]
	local efeito = nil
	if efeitoId then
		local e = H.EFEITOS[efeitoId]
		assert(e, "Efeito inexistente: " .. tostring(efeitoId) .. " em " .. id)
		-- golpes supremos têm mais chance de aplicar o efeito
		local chance = e.chance
		if nivel == 4 then chance = math.min(1, chance * 1.5) end
		efeito = { tipo = efeitoId, chance = chance, duracao = e.duracao, valor = e.valor }
	end
	local suporte = efeitoId ~= nil and SUPORTE[efeitoId] == true
	H.LISTA[id] = {
		id = id,
		nome = d[1],
		elemento = d[2],
		nivel = nivel,
		poder = suporte and 0 or padrao.poder,
		recarga = padrao.recarga,
		precisao = suporte and 1 or padrao.precisao,
		alvo = suporte and "si" or "inimigo",
		animacao = d[4],
		efeito = efeito,
	}
end

function H.get(id)
	return H.LISTA[id]
end

return H
