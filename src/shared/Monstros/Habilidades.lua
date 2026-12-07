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
	queimar = { nome = "Burning", icone = "🔥", chance = 0.35, duracao = 3, valor = 0.05, alvo = "inimigo" },     -- 5% da vida máx por segundo
	envenenar = { nome = "Poisoned", icone = "☠️", chance = 0.4, duracao = 5, valor = 0.04, alvo = "inimigo" },   -- 4% da vida máx por segundo
	congelar = { nome = "Frozen", icone = "🧊", chance = 0.25, duracao = 1.5, valor = 0, alvo = "inimigo" },      -- não age
	atordoar = { nome = "Dizzy", icone = "💫", chance = 0.25, duracao = 1, valor = 0, alvo = "inimigo" },           -- não age
	sono = { nome = "Asleep", icone = "💤", chance = 0.3, duracao = 2.5, valor = 0, alvo = "inimigo" },           -- acorda se levar dano
	lentidao = { nome = "Slow", icone = "🐌", chance = 0.5, duracao = 4, valor = 0.3, alvo = "inimigo" },          -- recargas +30%
	debuffAtaque = { nome = "Weak", icone = "📉", chance = 0.5, duracao = 5, valor = 0.25, alvo = "inimigo" },     -- ataque -25%
	debuffDefesa = { nome = "Exposed", icone = "🛡️", chance = 0.5, duracao = 5, valor = 0.25, alvo = "inimigo" },  -- defesa -25%
	roubarVida = { nome = "Life Steal", icone = "🩸", chance = 1, duracao = 0, valor = 0.3, alvo = "si" },       -- cura 30% do dano causado
	buffAtaque = { nome = "Pumped", icone = "💪", chance = 1, duracao = 6, valor = 0.3, alvo = "si" },              -- ataque +30%
	buffVelocidade = { nome = "Speedy", icone = "⚡", chance = 1, duracao = 6, valor = 0.3, alvo = "si" },       -- recargas -30%
	curar = { nome = "Heal", icone = "💚", chance = 1, duracao = 0, valor = 0.25, alvo = "si" },                    -- cura 25% da vida máx
	escudo = { nome = "Shield", icone = "🛡️", chance = 1, duracao = 6, valor = 0.2, alvo = "si" },                 -- absorve 20% da vida máx
	esquiva = { nome = "Dodge", icone = "💨", chance = 1, duracao = 3, valor = 1, alvo = "si" },                  -- próximo golpe recebido erra
}

-- efeitos que não dão dano (o golpe vira suporte, poder 0)
local SUPORTE = { curar = true, escudo = true, buffAtaque = true, buffVelocidade = true, esquiva = true }

---------------------------------------------------------------------
-- LISTA:  Id = {"Nome", "Elemento", nível, "animação", "efeito"?}
---------------------------------------------------------------------
local L = {
	AbracoApertado = { "Tight Hug", "Planta", 2, "investida", "lentidao" },
	AbracoMortal = { "Eternal Hug", "Planta", 4, "investida", "atordoar" },
	AlgodaoDoce = { "Cotton Candy Cloud", "Normal", 2, "sopro", "sono" },
	Ardencia = { "Sting", "Fogo", 1, "soco", "queimar" },
	ArdenciaInfinita = { "Endless Burn", "Fogo", 4, "sopro", "queimar" },
	Areiada = { "Sand Toss", "Terra", 2, "rajada", "lentidao" },
	AriaCurativa = { "Healing Aria", "Planta", 3, "cura", "curar" },
	Arranhao = { "Scratch", "Normal", 1, "soco" },
	Arroto = { "Sonic Burp", "Normal", 2, "grito", "atordoar" },
	Assombrar = { "Haunt", "Sombra", 2, "grito", "debuffAtaque" },
	Atropelo = { "Run Over", "Terra", 1, "investida" },
	Auditoria = { "Audit", "Sombra", 3, "rajada", "debuffDefesa" },
	AvalancheSundae = { "Sundae Avalanche", "Gelo", 4, "pulo_esmagador", "congelar" },
	BandaLarga = { "Broadband", "Eletrico", 4, "rajada", "atordoar" },
	BanqueteInfernal = { "Inferno Feast", "Fogo", 4, "sopro", "queimar" },
	Bicada = { "Peck", "Normal", 1, "soco" },
	Birra = { "Tantrum", "Normal", 2, "grito", "buffAtaque" },
	Bocejo = { "Contagious Yawn", "Normal", 2, "grito", "sono" },
	BolaDeNeve = { "Snowball", "Gelo", 1, "rajada" },
	BolaDeSorvete = { "Ice Cream Scoop", "Gelo", 2, "rajada", "congelar" },
	BombardeioDeBilhetes = { "Ticket Barrage", "Normal", 4, "rajada", "debuffDefesa" },
	Brasa = { "Ember", "Fogo", 1, "sopro", "queimar" },
	Bronzeado = { "Perfect Tan", "Fogo", 3, "cura", "buffAtaque" },
	Buzinada = { "Honk", "Normal", 2, "grito", "atordoar" },
	Cachecolada = { "Scarf Whip", "Gelo", 2, "giro", "lentidao" },
	CafeQuente = { "Hot Coffee", "Fogo", 2, "sopro", "queimar" },
	CaldaPegajosa = { "Sticky Syrup", "Normal", 2, "rajada", "lentidao" },
	Cancelamento = { "Cancel Culture", "Sombra", 3, "grito", "debuffAtaque" },
	Canhonada = { "Cannon Blast", "Agua", 3, "rajada" },
	CascaDura = { "Hard Shell", "Terra", 3, "cura", "escudo" },
	Chiado = { "Static", "Eletrico", 1, "grito" },
	ChineladaVoadora = { "Flying Flip-Flop", "Normal", 2, "rajada", "atordoar" },
	Choquinho = { "Lil Shock", "Eletrico", 1, "soco", "atordoar" },
	ChutaoDeBota = { "Boot Kick", "Terra", 2, "soco" },
	ChuvaDeCocos = { "Coconut Rain", "Planta", 4, "rajada", "atordoar" },
	Cobertura = { "Chocolate Coating", "Gelo", 3, "cura", "escudo" },
	Cobranca = { "Bill Collector", "Agua", 2, "soco", "roubarVida" },
	CocoNaCabeca = { "Coconut Bonk", "Planta", 1, "rajada" },
	Congelamento = { "Deep Freeze", "Gelo", 4, "sopro", "congelar" },
	Corcova = { "Backup Hump", "Terra", 3, "cura", "curar" },
	Cortezinho = { "Paper Cut", "Normal", 1, "giro" },
	Cubinho = { "Ice Cube", "Gelo", 1, "rajada" },
	Cuspida = { "Spit", "Normal", 1, "sopro" },
	DancaDosFaraos = { "Pharaoh Dance", "Terra", 4, "danca", "debuffDefesa" },
	DemissaoEmMassa = { "Mass Layoff", "Normal", 4, "grito", "atordoar" },
	Desconectar = { "Disconnect", "Eletrico", 4, "rajada", "atordoar" },
	DropPesado = { "Heavy Drop", "Eletrico", 3, "pulo_esmagador", "atordoar" },
	Enchente = { "Flood", "Agua", 3, "rajada", "lentidao" },
	EntregaRapida = { "Fast Delivery", "Normal", 2, "investida" },
	ErupcaoFelina = { "Feline Eruption", "Fogo", 4, "pulo_esmagador", "queimar" },
	Escorregada = { "Slip", "Gelo", 1, "investida" },
	EscuridaoTotal = { "Total Darkness", "Sombra", 4, "grito", "debuffAtaque" },
	Espetinho = { "Skewer", "Fogo", 2, "soco", "queimar" },
	Espinhada = { "Thorn Jab", "Planta", 1, "soco" },
	Esporos = { "Spores", "Planta", 2, "sopro", "envenenar" },
	Esquentar = { "Heat Up", "Fogo", 3, "cura", "buffAtaque" },
	Explosao = { "Explosion", "Fogo", 3, "pulo_esmagador" },
	Falencia = { "Bankruptcy", "Sombra", 4, "rajada", "debuffDefesa" },
	Farol = { "Beacon", "Eletrico", 2, "rajada", "lentidao" },
	FeiticoPanela = { "Pot Spell", "Sombra", 4, "rajada", "envenenar" },
	Ferroada = { "Sting Shot", "Sombra", 1, "soco", "envenenar" },
	FestaJunina = { "Barn Dance", "Fogo", 4, "danca", "queimar" },
	FimDeTransmissao = { "End of Broadcast", "Sombra", 4, "grito", "sono" },
	FlorestaInteira = { "Whole Forest", "Planta", 4, "pulo_esmagador", "roubarVida" },
	Fofoca = { "Gossip", "Normal", 2, "grito", "debuffDefesa" },
	Forrozinho = { "Lil Hoedown", "Normal", 2, "danca", "lentidao" },
	Fumaceira = { "Smokescreen", "Fogo", 2, "sopro", "lentidao" },
	Garoa = { "Drizzle", "Agua", 1, "rajada" },
	Glitch = { "Glitch", "Sombra", 1, "rajada", "atordoar" },
	GolpeGelado = { "Frosty Strike", "Gelo", 1, "soco", "congelar" },
	Gosma = { "Goo", "Planta", 1, "rajada", "lentidao" },
	Grave = { "Heavy Bass", "Eletrico", 1, "grito" },
	Hackear = { "Hack", "Eletrico", 3, "rajada", "debuffDefesa" },
	Imposto = { "Tax", "Sombra", 2, "soco", "roubarVida" },
	Investida = { "Tackle", "Normal", 1, "investida" },
	Jato = { "Water Jet", "Agua", 1, "rajada" },
	Juros = { "Compound Interest", "Agua", 3, "rajada", "roubarVida" },
	Lag = { "Lag", "Eletrico", 2, "grito", "lentidao" },
	Lamacal = { "Mud Pit", "Terra", 3, "pulo_esmagador", "lentidao" },
	LeiteNitro = { "Nitro Milk", "Normal", 4, "investida" },
	Linguada = { "Tongue Lash", "Agua", 1, "soco" },
	Looping = { "Loop-the-Loop", "Normal", 3, "giro" },
	Lotado = { "Packed", "Terra", 3, "investida", "atordoar" },
	Maldicao = { "Curse", "Sombra", 2, "grito", "debuffDefesa" },
	Manobra360 = { "360 Trick", "Normal", 3, "giro" },
	ManteigaQuente = { "Hot Butter", "Fogo", 2, "rajada", "queimar" },
	Marmitada = { "Lunchbox Smack", "Fogo", 2, "soco" },
	MigalhaReal = { "Royal Crumb", "Fogo", 3, "rajada" },
	Mordida = { "Bite", "Normal", 1, "soco" },
	MordidaAbissal = { "Abyssal Bite", "Agua", 4, "investida", "roubarVida" },
	MudarDeCanal = { "Change Channel", "Eletrico", 3, "giro", "atordoar" },
	MuuuSonico = { "Sonic Moo", "Normal", 2, "grito", "atordoar" },
	NevascaNinja = { "Blizzard", "Gelo", 4, "sopro", "congelar" },
	NotaAguda = { "High Note", "Normal", 1, "grito" },
	NuvemDeMosquito = { "Mosquito Swarm", "Sombra", 4, "rajada", "envenenar" },
	Onda = { "Wave", "Agua", 2, "investida" },
	OperaFinal = { "Final Opera", "Planta", 4, "grito", "atordoar" },
	PalitoNinja = { "Ninja Stick", "Gelo", 3, "rajada" },
	Paradoxo = { "Paradox", "Sombra", 4, "rajada", "atordoar" },
	Passinho = { "Dance Step", "Terra", 1, "danca" },
	PataQuente = { "Hot Paw", "Fogo", 2, "soco", "queimar" },
	Pave = { "Dad Joke", "Planta", 3, "cura", "curar" },
	PesadeloFloral = { "Floral Nightmare", "Planta", 4, "grito", "sono" },
	PiadaRuim = { "Bad Joke", "Normal", 1, "grito", "debuffAtaque" },
	Picada = { "Bite Sting", "Sombra", 1, "soco", "envenenar" },
	PicanhaDoInfinito = { "Infinity Steak", "Fogo", 4, "pulo_esmagador", "queimar" },
	Pincada = { "Pinch", "Agua", 1, "soco" },
	Pipoca = { "Popcorn Pop", "Eletrico", 1, "rajada" },
	Pisada = { "Stomp", "Terra", 1, "pulo_esmagador" },
	Planilha = { "Endless Spreadsheet", "Normal", 2, "rajada", "lentidao" },
	PocaoCura = { "Healing Potion", "Sombra", 3, "cura", "curar" },
	PontoFinal = { "Full Stop", "Terra", 4, "investida", "atordoar" },
	PortaDaGeladeira = { "Fridge Door", "Gelo", 3, "cura", "escudo" },
	PuloAlto = { "High Jump", "Agua", 2, "pulo_esmagador" },
	PuloCrocante = { "Crunchy Jump", "Normal", 1, "pulo_esmagador" },
	PureAvalanche = { "Mash Avalanche", "Terra", 4, "pulo_esmagador", "lentidao" },
	Quique = { "Bounce", "Normal", 2, "pulo_esmagador" },
	RageQuit = { "Rage Quit", "Eletrico", 3, "grito", "buffAtaque" },
	RaioNozes = { "Nut Beam", "Eletrico", 4, "rajada", "atordoar" },
	Raizada = { "Root Whip", "Planta", 2, "pulo_esmagador", "lentidao" },
	RaveEletrica = { "Electric Rave", "Eletrico", 4, "danca", "atordoar" },
	Recursao = { "Recursion", "Sombra", 3, "giro" },
	Regar = { "Watering", "Planta", 3, "cura", "curar" },
	ReiniciarTudo = { "Reboot All", "Eletrico", 4, "grito", "atordoar" },
	Renascer = { "Rebirth", "Fogo", 3, "cura", "curar" },
	Reuniao = { "Surprise Meeting", "Normal", 3, "grito", "sono" },
	RodeioAbissal = { "Rodeo", "Terra", 4, "giro", "atordoar" },
	Rolada = { "Roll", "Terra", 1, "investida" },
	Ronronar = { "Purr", "Normal", 3, "cura", "curar" },
	Selfie = { "Flash Selfie", "Normal", 2, "grito", "debuffAtaque" },
	SinalForte = { "Strong Signal", "Eletrico", 2, "rajada" },
	SombraFresca = { "Cool Shade", "Planta", 2, "cura", "curar" },
	Soneca = { "Nap", "Normal", 3, "cura", "curar" },
	Sopao = { "Big Soup", "Sombra", 1, "sopro", "envenenar" },
	Sopro = { "Fire Breath", "Fogo", 1, "sopro", "queimar" },
	Speedrun = { "Speedrun", "Eletrico", 4, "investida" },
	Sumir = { "Smoke Bomb", "Sombra", 2, "giro", "esquiva" },
	Teleporte = { "Teleport", "Sombra", 2, "giro", "esquiva" },
	TempestadePipoca = { "Popcorn Storm", "Eletrico", 4, "rajada", "atordoar" },
	Tentaculada = { "Tentacle Slap", "Agua", 1, "soco" },
	TerremotoDoce = { "Sweet Quake", "Terra", 4, "pulo_esmagador", "atordoar" },
	TintaNeon = { "Neon Ink", "Sombra", 2, "sopro", "debuffAtaque" },
	TorradaFinal = { "Final Toast", "Fogo", 4, "pulo_esmagador", "queimar" },
	Tostada = { "Toasty", "Fogo", 1, "sopro", "queimar" },
	Travar = { "Freeze Up", "Eletrico", 3, "grito", "atordoar" },
	Tremida = { "Wobble", "Normal", 1, "giro" },
	Trending = { "Trending Topic", "Eletrico", 4, "danca", "debuffDefesa" },
	Trovaozinho = { "Lil Thunder", "Eletrico", 2, "rajada", "atordoar" },
	TsunamiDeCafe = { "Coffee Tsunami", "Agua", 4, "investida", "queimar" },
	TsunamiUrbano = { "Urban Tsunami", "Agua", 4, "investida", "lentidao" },
	Turbo = { "Turbo", "Eletrico", 2, "giro", "buffVelocidade" },
	Verdade = { "Painful Truth", "Normal", 2, "grito", "debuffDefesa" },
	XoteSupremo = { "Supreme Two-Step", "Agua", 4, "danca", "atordoar" },
	Zumbido = { "Buzz", "Sombra", 2, "grito", "lentidao" },
	-- leva 2
	Cavar = { "Dig", "Terra", 3, "pulo_esmagador", "esquiva" },
	Cocorico = { "Cock-a-doodle-doo", "Normal", 2, "grito", "atordoar" },
	AlarmeInfinito = { "Endless Alarm", "Eletrico", 4, "grito", "atordoar" },
	RoubarBatata = { "Steal Fries", "Normal", 2, "investida", "roubarVida" },
	Quack = { "Sonic Quack", "Agua", 1, "grito" },
	Strike = { "Strike", "Terra", 2, "investida", "atordoar" },
	Grudar = { "Stick", "Fogo", 2, "soco", "lentidao" },
	SinalAmarelo = { "Yellow Light", "Eletrico", 2, "rajada", "lentidao" },
	Estouro = { "Burst", "Normal", 3, "pulo_esmagador", "atordoar" },
	Queijada = { "Cheese Smack", "Terra", 1, "rajada" },
	GravidadeZero = { "Zero Gravity", "Sombra", 2, "giro", "esquiva" },
	ChuvaDeMeteoros = { "Meteor Shower", "Fogo", 4, "rajada", "queimar" },
	ContagemRegressiva = { "Countdown", "Fogo", 3, "cura", "buffAtaque" },
	Supernova = { "Supernova", "Fogo", 4, "grito", "queimar" },
	Abducao = { "Abduction", "Eletrico", 3, "rajada", "atordoar" },
	RaioLunar = { "Moon Beam", "Eletrico", 1, "rajada" },
	PedidoDeDesejo = { "Make a Wish", "Normal", 3, "cura", "curar" },
	BuracoNegro = { "Black Hole", "Sombra", 4, "giro", "roubarVida" },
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
