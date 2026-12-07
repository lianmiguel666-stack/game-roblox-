--[[
	CorposChefes  (ReplicatedStorage.Shared.Monstros.CorposChefes)

	O corpo de bicho de verdade de cada chefe de ilha (montado pelo Anatomia).
	O BossBuilder usa isto sozinho: se o chefe estiver aqui, ele vira a criatura;
	se não estiver, continua com o modelo antigo de blocos.

	Cada entrada: plano (corpo), escala (multiplica o tamanho), e os parâmetros do plano.
	Os ids, nomes, vida e ataques continuam no BossData (nada muda na luta).
]]

local rgb = Color3.fromRGB

local C = {}

C.LISTA = {
	-- Prado: Rei Torradão vira um TOURO de brasa, casca de pão torrado e coroa
	ReiTorradao = { plano = "quadrupede", escala = 3.1, tipo = "touro", coroa = true,
		cores = { corpo = rgb(150, 85, 35), detalhe = rgb(240, 200, 120), extra = rgb(255, 225, 150), olho = rgb(255, 120, 30) } },
	-- Praia: Almirante Caranguejão = caranguejo gigante com chapéu de almirante
	Almirante = { plano = "caranguejo", escala = 3.0, chapeu = true,
		cores = { corpo = rgb(205, 55, 40), detalhe = rgb(255, 225, 190), extra = rgb(255, 245, 230), olho = rgb(255, 220, 40) } },
	-- Floresta: Mãe Raiz = cervo ancião com galhada de árvore e musgo
	MaeRaiz = { plano = "quadrupede", escala = 3.2, tipo = "cervo", musgo = true, corFolha = rgb(80, 190, 70),
		cores = { corpo = rgb(110, 75, 45), detalhe = rgb(200, 170, 120), extra = rgb(95, 65, 40), olho = rgb(120, 255, 90) } },
	-- Pântano: sapo gigante com papo e coroa
	SapoRei = { plano = "sapo", escala = 3.3, coroa = true,
		cores = { corpo = rgb(60, 140, 70), detalhe = rgb(220, 240, 170), extra = rgb(150, 60, 200), olho = rgb(255, 200, 30) } },
	-- Deserto: escorpião gigante com cocar de faraó
	FaraoWifi = { plano = "escorpiao", escala = 3.2, farao = true,
		cores = { corpo = rgb(205, 170, 105), detalhe = rgb(240, 220, 170), extra = rgb(120, 70, 30), olho = rgb(60, 140, 255) } },
	-- Vulcão: dragão de lava
	Grelhador = { plano = "dragao", escala = 3.0, lava = true, fogo = true,
		cores = { corpo = rgb(45, 35, 40), detalhe = rgb(120, 40, 25), extra = rgb(255, 120, 20), olho = rgb(255, 200, 40) } },
	-- Gelo: mamute de gelo ancestral
	Freezer = { plano = "quadrupede", escala = 3.4, tipo = "mamute", gelo = true,
		cores = { corpo = rgb(140, 175, 210), detalhe = rgb(225, 245, 255), extra = rgb(200, 240, 255), olho = rgb(80, 220, 255) } },
	-- Cidade: gorila robô com cartola de prefeito e buzina
	Prefeito = { plano = "gorila", escala = 3.3, cartola = true,
		cores = { corpo = rgb(140, 145, 160), detalhe = rgb(255, 200, 30), extra = rgb(255, 50, 50), olho = rgb(255, 40, 40) } },
	-- Céu: águia-pombo imperial gigante
	PomboImperador = { plano = "ave", escala = 3.0, coroa = true, corPonta = rgb(70, 40, 120),
		cores = { corpo = rgb(150, 150, 175), detalhe = rgb(120, 70, 200), extra = rgb(255, 205, 60), olho = rgb(255, 60, 60) } },
	-- Abismo: peixe-pescador abissal bugado
	GrandeBug = { plano = "peixe", escala = 3.4, tipo = "pescador", altura = 4.2,
		cores = { corpo = rgb(35, 40, 80), detalhe = rgb(70, 60, 110), extra = rgb(0, 255, 140), olho = rgb(255, 0, 200) } },
	-- Lua: rata gigante comedora de queijo, com coroa
	ImperatrizQueijo = { plano = "quadrupede", escala = 3.5, tipo = "rata", coroa = true,
		cores = { corpo = rgb(165, 160, 185), detalhe = rgb(255, 175, 200), extra = rgb(255, 215, 90), olho = rgb(200, 150, 255) } },
	-- Nebulosa: raia cósmica
	GrandeVacuo = { plano = "manta", escala = 2.9, altura = 7.5,
		cores = { corpo = rgb(55, 30, 105), detalhe = rgb(130, 70, 255), extra = rgb(80, 255, 240), olho = rgb(80, 255, 240) } },
	-- Pirata: tartaruga-dragão com casco de coral, barba de coral e chapéu
	BarbaCoral = { plano = "tartaruga", escala = 3.2, barba = true, chapeu = true, mastro = true,
		cores = { corpo = rgb(70, 120, 90), detalhe = rgb(255, 140, 120), extra = rgb(255, 205, 50), olho = rgb(255, 220, 40) } },
	-- Doce: abelha-rainha de doce
	RainhaConfeita = { plano = "abelha", escala = 3.3, corCoroa = rgb(255, 215, 80),
		cores = { corpo = rgb(110, 60, 35), detalhe = rgb(255, 170, 205), extra = rgb(255, 120, 190), olho = rgb(255, 60, 150) } },
}

-- que bicho cada chefe virou (para mostrar na tela ou no LEIAME)
C.BICHO = {
	ReiTorradao = "Touro", Almirante = "Caranguejo", MaeRaiz = "Cervo", SapoRei = "Sapo", FaraoWifi = "Escorpião",
	Grelhador = "Dragão", Freezer = "Mamute", Prefeito = "Gorila", PomboImperador = "Águia", GrandeBug = "Peixe-pescador",
	ImperatrizQueijo = "Rata", GrandeVacuo = "Raia cósmica", BarbaCoral = "Tartaruga-dragão", RainhaConfeita = "Abelha-rainha",
}

function C.get(id)
	return C.LISTA[id]
end

return C
