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
	Tsunami = { nome = "Tsunami!", tipo = "onda", raio = 140, aviso = 2.5, forca = 90, cor = rgb(90, 190, 255) },
	ChuvaTinta = { nome = "Chuva de Tinta", tipo = "chuva", raio = 16, quantidade = 10, aviso = 2, forca = 60, cor = rgb(60, 30, 90) },
	Rodamoinho = { nome = "Rodamoinho", tipo = "puxao", raio = 110, aviso = 2, forca = 70, cor = rgb(60, 140, 220) },
	Jorro = { nome = "Jorro da Baleia", tipo = "chuva", raio = 22, quantidade = 6, aviso = 2.2, forca = 110, cor = rgb(200, 240, 255) },
	Bote = { nome = "Bote da Serpente", tipo = "onda", raio = 100, aviso = 1.8, forca = 120, cor = rgb(40, 200, 170) },
	Mordida = { nome = "Mordida Gigante", tipo = "puxao", raio = 90, aviso = 1.6, forca = 100, cor = rgb(200, 40, 50) },
}

CM.LISTA = {
	{
		id = "PolvoTsunami", nome = "Polvo Tsunami", titulo = "Terror das Profundezas",
		descricao = "Oito tentáculos do tamanho de navios. Quando sobe, o mar inteiro treme.",
		plano = "polvo", escala = 6.5,
		cores = { corpo = rgb(150, 35, 60), detalhe = rgb(255, 175, 160), extra = rgb(70, 255, 220), olho = rgb(255, 230, 60) },
		vidaBase = 4500, vidaPorJogador = 2600, tempoLimite = 300, nivelMinimo = 20,
		ataques = { "Tsunami", "ChuvaTinta", "Rodamoinho" }, intervaloAtaque = 9,
		recompensas = { moedas = 15000, gemas = 60, xp = 3000 },
	},
	{
		id = "BaleiaGinormica", nome = "Baleia Ginórmica", titulo = "Engolidora de Navios",
		descricao = "Tão grande que já foi confundida com uma ilha. Cheia de cicatrizes de batalha.",
		plano = "peixe", tipo = "baleia", escala = 6, altura = 1.2, pose = { inclina = 0.22, desce = 1.6 },
		cores = { corpo = rgb(55, 70, 95), detalhe = rgb(200, 205, 210), extra = rgb(255, 255, 255), olho = rgb(255, 80, 40) },
		vidaBase = 5500, vidaPorJogador = 3000, tempoLimite = 320, nivelMinimo = 30,
		ataques = { "Jorro", "Tsunami", "Mordida" }, intervaloAtaque = 10,
		recompensas = { moedas = 20000, gemas = 80, xp = 4000 },
	},
	{
		id = "SerpenteOceano", nome = "Serpente do Oceano", titulo = "Rainha das Correntes",
		descricao = "Dá a volta no mundo nadando. As corcovas parecem pequenas ilhas no mar.",
		plano = "serpente", escala = 5,
		cores = { corpo = rgb(30, 95, 105), detalhe = rgb(210, 230, 170), extra = rgb(70, 230, 200), olho = rgb(255, 210, 40) },
		vidaBase = 5000, vidaPorJogador = 2800, tempoLimite = 300, nivelMinimo = 25,
		ataques = { "Bote", "Rodamoinho", "Tsunami" }, intervaloAtaque = 8,
		recompensas = { moedas = 18000, gemas = 70, xp = 3500 },
	},
	{
		id = "Megalodonte", nome = "Megalodonte", titulo = "Rei dos Tubarões",
		descricao = "Um tubarão do tempo dos dinossauros. Os dentes dele são do tamanho de uma pessoa.",
		plano = "peixe", tipo = "tubarao", escala = 5.5, altura = 1.4, pose = { inclina = 0.32, desce = 1.4 },
		cores = { corpo = rgb(85, 100, 120), detalhe = rgb(225, 228, 232), extra = rgb(255, 255, 255), olho = rgb(255, 40, 40) },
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

-- monta o modelo do chefe do mar
function CM.construir(id, cframe, opts)
	local c = CM.get(id)
	assert(c, "Chefe do mar inexistente: " .. tostring(id))
	opts = opts or {}
	local p = { tipo = c.tipo, altura = c.altura, cores = table.clone(c.cores) }
	local cf = cframe or CFrame.new()
	-- saindo da água de nariz para cima (baleia e tubarão)
	if c.pose then cf = cf * CFrame.new(0, -c.pose.desce * c.escala, 0) * CFrame.Angles(c.pose.inclina, 0, 0) end
	local model, partes = Anatomia.build(c.plano, p, cf, {
		escala = c.escala * (opts.escala or 1), pai = opts.pai, ancorado = opts.ancorado, nome = "ChefeMar_" .. id,
	})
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
