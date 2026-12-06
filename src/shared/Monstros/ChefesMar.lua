--[[
	ChefesMar  (ReplicatedStorage.Shared.Monstros.ChefesMar)

	Chefes de RAID que aparecem no meio do mar de tempos em tempos. Todo mundo do
	servidor pode ir lá (de barco, voando ou nadando) e bater junto clicando nele.
	Quando ele cai, cada jogador que ajudou ganha moedas, gemas e um OVO DO MAR.

		local ChefesMar = require(ReplicatedStorage.Shared.Monstros.ChefesMar)
		local modelo = ChefesMar.construir("PolvoTsunami", CFrame.new(x, 0, z), { pai = workspace })

	O cframe é o ponto na LINHA DA ÁGUA (Y = 0 no mapa). O modelo é feito pelo Anatomia.
	O servidor (Servicos/RaidMar) cuida de quando aparece, da vida e dos prêmios.
]]

local Anatomia = require(script.Parent.Anatomia)

local rgb = Color3.fromRGB

local CM = {}

-- vida = vidaBase + vidaPorJogador x jogadores no servidor. Cada clique tira o "poder" do
-- monstro líder do jogador (1 a ~10), dobrado com o passe 2x Cliques.

-- ataques do chefe do mar (o servidor faz o aviso no mar e empurra quem estiver perto)
--   tipo: "onda" (anel de água que cresce) | "chuva" (círculos que caem do céu) | "puxao" (puxa para perto)
CM.ATAQUES = {
	Tsunami = { nome = "Tsunami!", tipo = "onda", raio = 170, aviso = 2.5, forca = 90, cor = rgb(90, 190, 255) },
	ChuvaTinta = { nome = "Chuva de Tinta", tipo = "chuva", raio = 16, quantidade = 10, aviso = 2, forca = 60, cor = rgb(60, 30, 90) },
	Rodamoinho = { nome = "Rodamoinho", tipo = "puxao", raio = 140, aviso = 2, forca = 70, cor = rgb(60, 140, 220) },
	Jorro = { nome = "Jorro da Baleia", tipo = "chuva", raio = 22, quantidade = 6, aviso = 2.2, forca = 110, cor = rgb(200, 240, 255) },
	Bote = { nome = "Bote da Serpente", tipo = "onda", raio = 130, aviso = 1.8, forca = 120, cor = rgb(40, 200, 170) },
	Mordida = { nome = "Mordida Gigante", tipo = "puxao", raio = 120, aviso = 1.6, forca = 100, cor = rgb(200, 40, 50) },
}

CM.LISTA = {
	{
		id = "PolvoTsunami", nome = "Polvo Tsunami", titulo = "Terror das Profundezas",
		descricao = "Oito tentáculos do tamanho de navios. Quando sobe, o mar inteiro treme.",
		plano = "polvo", escala = 9,
		cores = { corpo = rgb(150, 35, 60), detalhe = rgb(255, 175, 160), extra = rgb(70, 255, 220), olho = rgb(255, 230, 60) },
		vidaBase = 4500, vidaPorJogador = 2600, tempoLimite = 300, nivelMinimo = 20,
		ataques = { "Tsunami", "ChuvaTinta", "Rodamoinho" }, intervaloAtaque = 9,
		recompensas = { moedas = 15000, gemas = 60, xp = 3000 },
	},
	{
		id = "BaleiaGinormica", nome = "Baleia Ginórmica", titulo = "Engolidora de Navios",
		descricao = "Tão grande que já foi confundida com uma ilha. Cheia de cicatrizes de batalha.",
		plano = "peixe", tipo = "baleia", escala = 8.5, altura = 1.2, olhoTam = 1.7, pose = { inclina = 0.3, desce = 1.1 },
		cores = { corpo = rgb(70, 95, 130), detalhe = rgb(200, 205, 210), extra = rgb(255, 255, 255), olho = rgb(255, 80, 40) },
		vidaBase = 5500, vidaPorJogador = 3000, tempoLimite = 320, nivelMinimo = 30,
		ataques = { "Jorro", "Tsunami", "Mordida" }, intervaloAtaque = 10,
		recompensas = { moedas = 20000, gemas = 80, xp = 4000 },
	},
	{
		id = "SerpenteOceano", nome = "Serpente do Oceano", titulo = "Rainha das Correntes",
		descricao = "Dá a volta no mundo nadando. As corcovas parecem pequenas ilhas no mar.",
		plano = "serpente", escala = 7, olhoTam = 1.25,
		cores = { corpo = rgb(30, 95, 105), detalhe = rgb(210, 230, 170), extra = rgb(70, 230, 200), olho = rgb(255, 210, 40) },
		vidaBase = 5000, vidaPorJogador = 2800, tempoLimite = 300, nivelMinimo = 25,
		ataques = { "Bote", "Rodamoinho", "Tsunami" }, intervaloAtaque = 8,
		recompensas = { moedas = 18000, gemas = 70, xp = 3500 },
	},
	{
		id = "Megalodonte", nome = "Megalodonte", titulo = "Rei dos Tubarões",
		descricao = "Um tubarão do tempo dos dinossauros. Os dentes dele são do tamanho de uma pessoa.",
		plano = "peixe", tipo = "tubarao", escala = 7.5, altura = 1.4, olhoTam = 1.35, pose = { inclina = 0.4, desce = 0.9 },
		cores = { corpo = rgb(105, 125, 150), detalhe = rgb(225, 228, 232), extra = rgb(255, 255, 255), olho = rgb(255, 40, 40) },
		vidaBase = 4800, vidaPorJogador = 2700, tempoLimite = 280, nivelMinimo = 22,
		ataques = { "Mordida", "Tsunami", "Bote" }, intervaloAtaque = 7,
		recompensas = { moedas = 17000, gemas = 65, xp = 3200 },
	},
}

CM.POR_ID = {}
for _, c in ipairs(CM.LISTA) do CM.POR_ID[c.id] = c end

function CM.get(id) return CM.POR_ID[id] end

-- OVO DO MAR: o que pode nascer dele (peso maior = mais comum)
CM.OVO = {
	nome = "Ovo do Mar",
	cor = rgb(60, 170, 255),
	pool = {
		{ id = "CaranguejoAranha", peso = 30 },
		{ id = "TartarugaCouraca", peso = 22 },
		{ id = "ArraiaSombria", peso = 18 },
		{ id = "TubaraoSerrote", peso = 12 },
		{ id = "EnguiaVolt", peso = 9 },
		{ id = "OrcaTrovao", peso = 5 },
		{ id = "DragaoMarinho", peso = 3 },
		{ id = "LulaColossal", peso = 1 },
	},
	-- quem bateu mais (top 3) ganha sorte extra
	sorteTop = { 2.5, 1.8, 1.4 },
}

-- sorteia um monstro do Ovo do Mar. sorte > 1 deixa os raros mais fáceis.
function CM.sortearOvo(sorte, rng)
	sorte = math.max(1, sorte or 1)
	local lista, total = {}, 0
	for i, it in ipairs(CM.OVO.pool) do
		local p = it.peso
		if i > 3 then p = p * sorte end
		total = total + p
		table.insert(lista, { id = it.id, p = p })
	end
	local x = (rng and rng:NextNumber() or math.random()) * total
	for _, it in ipairs(lista) do
		x = x - it.p
		if x <= 0 then return it.id end
	end
	return lista[1].id
end


---------------------------------------------------------------------
-- DETALHES EXTRAS (deixa os gigantes do mar bem mais caprichados)
---------------------------------------------------------------------
local V3 = Vector3.new
local ang = CFrame.Angles
local NEON = Enum.Material.Neon
local BRANCO = Color3.new(1, 1, 1)
local function esc(c, f) return c:Lerp(Color3.new(0, 0, 0), f or 0.25) end
local function cla(c, f) return c:Lerp(BRANCO, f or 0.3) end
local CRACA = rgb(225, 220, 205)
local ALGA = { rgb(40, 120, 60), rgb(70, 150, 70), rgb(30, 95, 70) }
local MADEIRA = rgb(120, 80, 45)
local FERRO = rgb(90, 95, 105)

-- nomes das partes de uma cadeia, em ordem (ex.: "ExtraTent1_" -> ExtraTent1_1, ExtraTent1_2 ...)
local function gomos(k, prefixo)
	local lista = {}
	local i = 1
	while k.partes[prefixo .. i] do
		table.insert(lista, prefixo .. i)
		i += 1
	end
	return lista
end

-- cracas em cachos (bolinhas em 2 camadas)
local function cracas(k, pai, n, faixa)
	local d = k:dim(pai)
	if not d then return end
	local r = k.rng
	for _ = 1, n do
		local x, z = r:NextNumber(-0.45, 0.45) * d.X, r:NextNumber(-0.45, 0.45) * d.Z
		local y = d.Y / 2 + 0.05
		if faixa == "lado" then
			local lado = r:NextNumber() < 0.5 and -1 or 1
			k:add(pai, V3(0.35, 0.5, 0.5), CRACA, V3(lado * (d.X / 2 + 0.1), r:NextNumber(-0.3, 0.3) * d.Y, z), nil, nil, "Craca")
		else
			local t = r:NextNumber(0.35, 0.6)
			k:add(pai, V3(t, t * 0.7, t), CRACA, V3(x, y + t * 0.2, z), nil, nil, "Craca")
			k:add(pai, V3(t * 0.45, t * 0.3, t * 0.45), esc(CRACA, 0.5), V3(x, y + t * 0.55, z), nil, nil, "Craca")
		end
	end
end

-- fios de alga pendurados
local function algas(k, pai, pos, n, comp)
	local r = k.rng
	for i = 1, n do
		local c = ALGA[(i % #ALGA) + 1]
		local l = comp * r:NextNumber(0.6, 1.1)
		local p = pos + V3(r:NextNumber(-0.8, 0.8), 0, r:NextNumber(-0.8, 0.8))
		k:add(pai, V3(0.2, l, 0.12), c, p + V3(0, -l / 2, 0), ang(r:NextNumber(-0.2, 0.2), 0, r:NextNumber(-0.25, 0.25)), nil, "Alga")
		k:add(pai, V3(0.35, 0.25, 0.12), cla(c, 0.15), p + V3(0, -l * 0.6, 0), nil, nil, "Alga")
	end
end

-- arpão espetado com corda
local function arpao(k, pai, pos, rot)
	local base = CFrame.new(pos) * rot
	k:addCF(pai, V3(0.22, 0.22, 4.2), MADEIRA, base * CFrame.new(0, 0, 2.0), nil, "Arpao")
	k:addCF(pai, V3(0.5, 0.5, 0.9), FERRO, base * CFrame.new(0, 0, -0.2), nil, "Arpao")
	k:addCF(pai, V3(0.9, 0.18, 0.3), FERRO, base * CFrame.new(0, 0, 0.2), nil, "Arpao")
	for i = 1, 4 do
		k:addCF(pai, V3(0.14, 0.14, 0.9), rgb(205, 185, 140), base * CFrame.new(0, -0.3 - i * 0.35, 4.0 + i * 0.5) * ang(0.6, 0, 0), nil, "Corda")
	end
end

-- espuma branca na linha da água em volta de uma parte
local function espuma(k, pai, raio, yLocal, n)
	n = n or 18
	local r = k.rng
	for i = 1, n do
		local a = i / n * math.pi * 2
		local rr = raio * r:NextNumber(0.9, 1.15)
		local t = r:NextNumber(0.8, 1.6)
		k:add(pai, V3(t, 0.25, t), (i % 3 == 0) and rgb(200, 235, 255) or BRANCO, V3(math.cos(a) * rr, yLocal, math.sin(a) * rr), ang(0, a, 0), nil, "Espuma")
	end
end

-- navio quebrado (o polvo segura um)
local function navioQuebrado(k, pai, cf)
	local e = 0.6
	local function V(x, y, z) return V3(x, y, z) * e end
	k:addCF(pai, V(2.2, 1.0, 5.0), MADEIRA, cf, Enum.Material.Wood, "Navio")
	k:addCF(pai, V(2.4, 0.3, 5.2), esc(MADEIRA, 0.3), cf * CFrame.new(0 * e, 0.55 * e, 0 * e), Enum.Material.Wood, "Navio")
	k:addCF(pai, V(0.25, 4.2, 0.25), esc(MADEIRA, 0.15), cf * CFrame.new(0 * e, 2.6 * e, -0.4 * e) * ang(0.25, 0, 0.2), Enum.Material.Wood, "Mastro")
	k:addCF(pai, V(2.0, 1.8, 0.1), rgb(235, 225, 200), cf * CFrame.new(0.2 * e, 3.0 * e, -0.2 * e) * ang(0.25, 0, 0.35), nil, "Vela")
	k:addCF(pai, V(0.6, 0.6, 0.1), rgb(30, 30, 35), cf * CFrame.new(0.2 * e, 3.2 * e, -0.28 * e) * ang(0.25, 0, 0.35), nil, "Bandeira")
	k:addCF(pai, V(0.9, 1.0, 0.1), rgb(40, 25, 15), cf * CFrame.new(1.12 * e, 0 * e, 0.8 * e), nil, "Buraco")
end

local DETALHAR = {}

DETALHAR.PolvoTsunami = function(k, c)
	-- tentáculos: pontos que brilham, ganchos nas pontas da frente e cracas
	for i = 1, 8 do
		local lista = gomos(k, "ExtraTent" .. i .. "_")
		for g, nome in ipairs(lista) do
			local d = k:dim(nome)
			if g % 2 == 0 then
				k:add(nome, V3(d.X * 0.3, 0.1, d.X * 0.3), c.extra, V3(0, d.Y / 2 + 0.03, 0), nil, NEON, "Brilho")
			end
			k:add(nome, V3(d.X * 1.02, d.Y * 0.22, d.Z * 0.5), esc(c.corpo, 0.2), V3(0, d.Y * 0.2, 0), nil, nil, "Faixa")
			if i <= 4 and g >= #lista - 2 then
				for s = -1, 1, 2 do
					k:add(nome, V3(0.25, 0.7, 0.25), rgb(240, 235, 215), V3(s * d.X * 0.35, -d.Y / 2 - 0.3, 0), ang(0.5, 0, s * 0.3), nil, "Gancho")
				end
			end
			if g == 2 or g == 3 then cracas(k, nome, 2) end
		end
	end
	-- navio quebrado preso no tentáculo da frente
	local ponta = gomos(k, "ExtraTent2_")
	if #ponta > 0 then navioQuebrado(k, ponta[#ponta], CFrame.new(0, 1.4, -0.6) * ang(-math.pi / 2, 0, 0) * ang(0, 0.5, 0.25)) end
	-- manto: veias e uma coroa de corais/espinhos
	for i = -2, 2 do
		k:add("Cabeca", V3(0.25, 6.2, 0.08), esc(c.corpo, 0.3), V3(i * 1.1, 0, -3.25), ang(0, 0, i * 0.08), nil, "Veia")
	end
	for i = 1, 7 do
		local a = i / 7 * math.pi * 2
		local alto = 1.2 + (i % 3) * 0.5
		k:add("Cabeca", V3(0.5, alto, 0.5), (i % 2 == 0) and rgb(255, 120, 150) or c.extra, V3(math.cos(a) * 1.8, 3.5 + 1.4 + alto / 2, math.sin(a) * 1.8), ang(math.sin(a) * 0.3, 0, math.cos(a) * 0.3), (i % 2 == 1) and NEON or nil, "Coral")
	end
	cracas(k, "Cabeca", 8)
	-- cicatriz no olho
	k:add("Corpo", V3(0.25, 3.2, 0.1), cla(c.corpo, 0.4), V3(-1.8, 1.5, -3.4), ang(0, 0, 0.5), nil, "Cicatriz")
	espuma(k, "Corpo", 5.5, -2.5, 22)
	k:particulas("Cabeca", c.extra, 8, 0.35, { velMin = 0.5, velMax = 1.5, aceleracao = V3(0, 1, 0), luz = 1, nome = "Bioluz" })
end

DETALHAR.BaleiaGinormica = function(k, c)
	local d = k:dim("Corpo")
	local h = k:dim("Cabeca")
	-- sulcos na garganta (listras embaixo)
	for i = -3, 3 do
		k:add("Cabeca", V3(0.15, 0.1, h.Z * 0.8), esc(c.detalhe, 0.25), V3(i * h.X * 0.12, -h.Y * 0.95, 0.2), ang(-0.32, 0, 0), nil, "Sulco")
	end
	for i = -3, 3 do
		k:add("Corpo", V3(0.15, 0.1, d.Z * 0.95), esc(c.detalhe, 0.25), V3(i * d.X * 0.12, -d.Y / 2 - 0.05, 0), nil, nil, "Sulco")
	end
	-- arpões espetados nas costas (já brigou com muitos navios)
	arpao(k, "Corpo", V3(-1.2, d.Y / 2 + 0.2, -1), ang(-0.9, 0.3, 0))
	arpao(k, "Corpo", V3(1.4, d.Y / 2 + 0.2, 1.5), ang(-1.1, -0.4, 0))
	arpao(k, "Cabeca", V3(-h.X / 2 + 0.3, h.Y * 0.3, 0.5), ang(-0.6, 0.9, 0))
	-- cracas em cachos e algas penduradas
	cracas(k, "Corpo", 14)
	cracas(k, "Cabeca", 10)
	cracas(k, "Corpo", 8, "lado")
	for _, b in ipairs({ "BracoE", "BracoD" }) do
		cracas(k, b, 3)
		algas(k, b, V3(0, -0.2, 0.3), 3, 1.6)
	end
	algas(k, "Cabeca", V3(0, -h.Y * 0.9, -h.Z * 0.35), 5, 2.2)
	-- corais crescendo na testa
	for i = 1, 5 do
		k:add("Cabeca", V3(0.45, 1 + (i % 3) * 0.4, 0.45), (i % 2 == 0) and rgb(255, 120, 150) or rgb(255, 190, 80), V3(-1.5 + i * 0.6, h.Y / 2 + 0.6, 1.2 + (i % 2) * 0.6), ang(0, 0, (i - 3) * 0.2), nil, "Coral")
	end
	-- cicatrizes grandes nas laterais do corpo
	for i = 1, 4 do
		local lado = (i % 2 == 0) and 1 or -1
		k:add("Corpo", V3(0.06, 0.35, 2.8), cla(c.corpo, 0.4), V3(lado * (d.X / 2 + 0.04), 0.4 * i - 1, -2 + i * 0.9), ang(0.4 * lado, 0, 0), nil, "Cicatriz")
	end
	-- jato de água do respiro
	local resp = k.model:FindFirstChild("Respiro")
	k:particulas("Corpo", rgb(220, 245, 255), 30, 0.9, { velMin = 6, velMax = 10, abertura = 12, aceleracao = V3(0, -5, 0), luz = 0.2, nome = "Jorro" })
	if resp then resp.Color = rgb(20, 25, 35) end
	espuma(k, "Corpo", d.X * 0.9, -d.Y / 2 + 0.3, 20)
end

DETALHAR.SerpenteOceano = function(k, c)
	-- pontos luminosos dos dois lados do pescoço e das corcovas
	local cadeias = { "ExtraPescoco", "ExtraCorcova1A", "ExtraCorcova2A", "ExtraRabo" }
	for _, pre in ipairs(cadeias) do
		for g, nome in ipairs(gomos(k, pre)) do
			local d = k:dim(nome)
			for s = -1, 1, 2 do
				k:add(nome, V3(0.08, d.Y * 0.18, d.Y * 0.18), c.extra, V3(s * (d.X / 2 + 0.03), d.Y * 0.1, 0), nil, NEON, "Brilho")
				k:add(nome, V3(0.08, d.Y * 0.35, d.Z * 0.7), esc(c.corpo, 0.25), V3(s * (d.X / 2 + 0.02), -d.Y * 0.15, 0), nil, nil, "Escama")
			end
			if g % 2 == 1 then
				k:add(nome, V3(0.2, d.Y * 0.5, d.Z * 0.6), cla(c.extra, 0.4), V3(0, d.Y / 2 + d.Y * 0.35, -d.Z * 0.1), ang(0.6, 0, 0), Enum.Material.Glass, "Vela")
			end
		end
	end
	-- crina de espinhos compridos atrás da cabeça
	local h = k:dim("Cabeca")
	for i = 0, 5 do
		local lado = (i % 2 == 0) and -1 or 1
		k:add("Cabeca", V3(0.35, 2.2 - i * 0.2, 0.35), (i % 2 == 0) and c.extra or cla(c.extra, 0.3), V3(lado * (0.4 + i * 0.12), h.Y / 2 + 0.6, h.Z / 2 - 0.4 + i * 0.25), ang(-0.9, 0, lado * 0.3), nil, "Crina")
	end
	-- testa com placa e joia que brilha
	k:add("Cabeca", V3(h.X * 0.5, 0.3, 1.8), esc(c.corpo, 0.2), V3(0, h.Y / 2 + 0.1, -h.Z * 0.15), nil, nil, "Placa")
	k:add("Cabeca", V3(0.7, 0.7, 0.3), c.extra, V3(0, h.Y * 0.3, -h.Z / 2 - 0.02), ang(0, 0, math.rad(45)), NEON, "Joia")
	cracas(k, "Corpo", 5)
	algas(k, "Cabeca", V3(0, -h.Y / 2, -h.Z * 0.3), 3, 1.4)
	espuma(k, "Corpo", 3, -1, 14)
	k:luz("Cabeca", c.extra, 8, 1)
end

DETALHAR.Megalodonte = function(k, c)
	local d = k:dim("Corpo")
	local h = k:dim("Cabeca")
	-- costas mais escuras (contra-sombra de tubarão) e cicatrizes de briga
	k:add("Corpo", V3(d.X * 1.01, d.Y * 0.3, d.Z * 1.01), esc(c.corpo, 0.25), V3(0, d.Y * 0.36, 0), nil, nil, "Costas")
	k:add("Cabeca", V3(h.X * 1.01, h.Y * 0.3, h.Z * 1.01), esc(c.corpo, 0.25), V3(0, h.Y * 0.36, 0), nil, nil, "Costas")
	for i = 1, 6 do
		local lado = (i % 2 == 0) and 1 or -1
		k:add(i <= 3 and "Cabeca" or "Corpo", V3(0.06, 0.3, 2.2), cla(c.corpo, 0.45), V3(lado * ((i <= 3 and h.X or d.X) / 2 + 0.04), -0.3 + (i % 3) * 0.5, -1 + (i % 3) * 0.8), ang(0.5 * lado, 0, 0), nil, "Cicatriz")
	end
	-- terceira fileira de dentes e dentes quebrados
	k:dentes("Cabeca", CFrame.new(0, -h.Y * 0.5, -h.Z / 2 + 1.3), h.X * 0.6, 6, 0.45, false)
	-- arpão quebrado na barbatana e corrente presa no dente
	arpao(k, "Corpo", V3(0.4, d.Y / 2 + 0.8, 0.6), ang(-0.4, -0.7, 0))
	for i = 1, 5 do
		k:add("Cabeca", V3(0.35, 0.35, 0.5), FERRO, V3(h.X * 0.3 + i * 0.1, -h.Y * 0.6 - i * 0.35, -h.Z / 2 - 0.2), ang(0, 0, (i % 2) * 1.57), Enum.Material.Metal, "Corrente")
	end
	-- peixinhos rêmora grudados na barriga
	for i = 1, 3 do
		local x = (i - 2) * 1.2
		k:add("Corpo", V3(0.6, 0.45, 1.6), rgb(150, 150, 140), V3(x, -d.Y / 2 - 0.25, -1 + i * 0.9), nil, nil, "Remora")
		k:add("Corpo", V3(0.12, 0.12, 0.12), Color3.new(0, 0, 0), V3(x + 0.25, -d.Y / 2 - 0.15, -1.75 + i * 0.9), nil, nil, "Remora")
	end
	-- barbatanas laterais pequenas e cracas
	for _, lado in ipairs({ -1, 1 }) do
		k:add("Corpo", V3(1.6, 0.25, 1), c.corpo, V3(lado * (d.X / 2 + 0.6), -d.Y * 0.35, d.Z * 0.35), ang(0, 0, lado * -0.4), nil, "Pelvica")
	end
	cracas(k, "Corpo", 6)
	cracas(k, "Cabeca", 4)
	k:particulas("Cabeca", rgb(170, 20, 30), 6, 0.4, { velMin = 0.5, velMax = 1.5, aceleracao = V3(0, -4, 0), luz = 0, nome = "Sangue" })
	espuma(k, "Corpo", d.X * 0.9, -d.Y / 2, 18)
end
CM.DETALHAR = DETALHAR

-- monta o modelo do chefe do mar
function CM.construir(id, cframe, opts)
	local c = CM.get(id)
	assert(c, "Chefe do mar inexistente: " .. tostring(id))
	opts = opts or {}
	local p = { tipo = c.tipo, altura = c.altura, olhoTam = c.olhoTam, cores = table.clone(c.cores) }
	local cf = cframe or CFrame.new()
	-- saindo da água de nariz para cima (baleia e tubarão)
	if c.pose then cf = cf * CFrame.new(0, -c.pose.desce * c.escala, 0) * CFrame.Angles(c.pose.inclina, 0, 0) end
	local model, partes, kit = Anatomia.build(c.plano, p, cf, {
		escala = c.escala * (opts.escala or 1), pai = false, ancorado = opts.ancorado, nome = "ChefeMar_" .. id,
	})
	-- detalhes extras (opts.detalhes = false desliga)
	if opts.detalhes ~= false and DETALHAR[id] and kit then
		local ok, err = pcall(DETALHAR[id], kit, p.cores)
		if not ok then warn("[ChefesMar] detalhes " .. id .. ": " .. tostring(err)) end
	end
	local pai = opts.pai
	if pai == nil then pai = workspace end
	if pai then model.Parent = pai end
	model:SetAttribute("ChefeMar", id)
	model:SetAttribute("Elemento", "Agua")
	model:SetAttribute("Raridade", "Secreto")
	model:SetAttribute("Locomocao", "nada")
	model:SetAttribute("Fase", 1)
	return model, partes
end

-- deixa o chefe mais bravo conforme a vida cai (olhos e luz). fase 1, 2 ou 3.
local CORES_FASE = { rgb(255, 230, 80), rgb(255, 140, 40), rgb(255, 40, 40) }
function CM.aplicarFase(model, fase)
	fase = math.clamp(fase or 1, 1, 3)
	if model:GetAttribute("FaseVisual") == fase then return end
	model:SetAttribute("FaseVisual", fase)
	model:SetAttribute("Fase", fase)
	local cor = CORES_FASE[fase]
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and string.sub(d.Name, 1, 9) == "PupilaCor" then
			d.Color = cor
		elseif d:GetAttribute("EfeitoFaseMar") then
			d:Destroy()
		end
	end
	local corpo = model:FindFirstChild("Corpo")
	if corpo and fase >= 2 then
		local escala = model:GetAttribute("Escala") or 1
		local luz = Instance.new("PointLight")
		luz:SetAttribute("EfeitoFaseMar", true)
		luz.Color = cor
		luz.Range = 12 * escala
		luz.Brightness = fase == 3 and 3 or 1.5
		luz.Parent = corpo
		local pe = Instance.new("ParticleEmitter")
		pe:SetAttribute("EfeitoFaseMar", true)
		pe.Color = ColorSequence.new(cor)
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 * escala), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new(0.1, 1)
		pe.Lifetime = NumberRange.new(0.8, 1.6)
		pe.Rate = fase == 3 and 40 or 15
		pe.Speed = NumberRange.new(2 * escala, 5 * escala)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = corpo
	end
end

return CM
