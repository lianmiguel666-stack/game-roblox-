-- Ilhas.lua (ReplicatedStorage.Shared.Ilhas)
-- As 14 áreas do mapa (12 no planeta + 2 no espaço). Os ids são os mesmos usados pelo módulo Monstros.
-- centro = posição do meio da ilha (Y = nível do mar, que é 0). raio = tamanho.

local Ilhas = {}

Ilhas.NIVEL_MAR = 0
Ilhas.TAMANHO_OCEANO = 8400

Ilhas.lista = {
	{ id = "Prado",    nome = "Prado Pão de Queijo",       icone = "🌼", centro = Vector3.new(0, 0, 0), raio = 565, nivel = 1,
		chao = "Grass", beira = "Sand", morro = "Grass", cor = Color3.fromRGB(110, 200, 90), ceu = "dia",
		desc = "A ilha inicial. Loja, ovos e o porto." },
	{ id = "Praia",    nome = "Praia do Chinelo", icone = "🏖️", centro = Vector3.new(2065, 0, -302), raio = 494, nivel = 6,
		chao = "Sand", beira = "Sand", morro = "Sandstone", cor = Color3.fromRGB(245, 220, 140), ceu = "dia" },
	{ id = "Floresta", nome = "Floresta Cochilo",  icone = "🌳", centro = Vector3.new(-1965, 0, -655), raio = 589, nivel = 12,
		chao = "LeafyGrass", beira = "Mud", morro = "Grass", cor = Color3.fromRGB(50, 150, 60), ceu = "dia" },
	{ id = "Pantano",  nome = "Pântano do Arroto",    icone = "🐸", centro = Vector3.new(-1310, 0, 1914), raio = 494, nivel = 18,
		chao = "Mud", beira = "Mud", morro = "Ground", cor = Color3.fromRGB(90, 110, 60), ceu = "nublado" },
	{ id = "Deserto",  nome = "Deserto Sem Sinal",  icone = "🌵", centro = Vector3.new(806, 0, 2166), raio = 565, nivel = 25,
		chao = "Sand", beira = "Sand", morro = "Sandstone", cor = Color3.fromRGB(230, 180, 100), ceu = "tarde" },
	{ id = "Vulcao",   nome = "Vulcão Churrasqueira",      icone = "🌋", centro = Vector3.new(1410, 0, -2368), raio = 542, nivel = 32,
		chao = "Basalt", beira = "Rock", morro = "CrackedLava", cor = Color3.fromRGB(80, 50, 45), ceu = "fogo" },
	{ id = "Gelo",     nome = "Geleira Freezer",         icone = "❄️", centro = Vector3.new(-856, 0, -2469), raio = 565, nivel = 40,
		chao = "Snow", beira = "Glacier", morro = "Ice", cor = Color3.fromRGB(230, 245, 255), ceu = "frio" },
	{ id = "Cidade",   nome = "Cidade Buzina",        icone = "🏙️", centro = Vector3.new(3476, 0, 1310), raio = 589, nivel = 50,
		chao = "Pavement", beira = "Concrete", morro = "Concrete", cor = Color3.fromRGB(150, 150, 160), ceu = "noite" },
	{ id = "Ceu",      nome = "Céu de Algodão",      icone = "☁️", centro = Vector3.new(646, 520, -890), raio = 400, nivel = 60,
		chao = "Cloud", beira = "Cloud", morro = "Cloud", cor = Color3.fromRGB(255, 255, 255), ceu = "ceu", flutuante = true,
		desc = "Chegue pelo Lançador ou escalando o Pé de Feijão do Prado." },
	-- (o Céu ficava em cima da praia do Prado e as colunas de blocos das duas ilhas se misturavam,
	-- virando paredões de nuvem do chão até o céu. Agora fica mais longe, sem encostar no Prado.)
	{ id = "Abismo",   nome = "Abismo do Bug",    icone = "🕳️", centro = Vector3.new(-3476, 0, 806), raio = 542, nivel = 75,
		chao = "Slate", beira = "Basalt", morro = "Slate", cor = Color3.fromRGB(60, 40, 80), ceu = "sombrio" },
	-- ILHAS ESPACIAIS: flutuam bem alto, gravidade baixa. Chega pelo Foguete no Prado.
	-- (a Lua ficava em cima do Pântano: as colunas de blocos viravam paredões do Pântano até a Lua.
	-- Ilhas no alto NÃO podem ficar em cima de outra ilha: confira com tools/checar/teste_colunas.lua)
	{ id = "Lua",      nome = "Lua de Queijo",       icone = "🌙", centro = Vector3.new(-1750, 1100, 3000), raio = 488, nivel = 80,
		chao = "Slate", beira = "Slate", morro = "Slate", cor = Color3.fromRGB(255, 215, 90), ceu = "espaco", flutuante = true, espacial = true,
		desc = "Pegue o Foguete no Prado. Gravidade baixa!" },
	{ id = "Nebulosa", nome = "Nebulosa Neon",       icone = "🌌", centro = Vector3.new(1788, 1400, 2762), raio = 439, nivel = 92,
		chao = "Glass", beira = "Glass", morro = "Glass", cor = Color3.fromRGB(200, 90, 255), ceu = "nebulosa", flutuante = true, espacial = true,
		desc = "Só pelo portal da Lua de Queijo." },
	-- ILHAS NOVAS (no fim da lista de propósito: o índice entra em ovos, prêmios e sementes do mapa)
	{ id = "Pirata",   nome = "Baía Banguela",       icone = "🏴‍☠️", centro = Vector3.new(2900, 0, -1900), raio = 500, nivel = 45,
		chao = "Grass", beira = "Sand", morro = "Rock", cor = Color3.fromRGB(150, 30, 40), ceu = "dia",
		desc = "Navio pirata, farol e a Rocha Caveira." },
	{ id = "Doce",     nome = "Vale Brigadeiro",     icone = "🍬", centro = Vector3.new(-3300, 0, -1500), raio = 520, nivel = 55,
		chao = "Salt", beira = "Limestone", morro = "Brick", cor = Color3.fromRGB(255, 130, 180), ceu = "dia",
		desc = "Tudo aqui é doce. Até os monstros (mas eles mordem)." },
}

Ilhas.porId = {}
for i, ilha in ipairs(Ilhas.lista) do
	ilha.indice = i
	Ilhas.porId[ilha.id] = ilha
end

-- Em qual ilha está esta posição? (nil = mar aberto)
function Ilhas.naPosicao(pos: Vector3)
	for _, ilha in ipairs(Ilhas.lista) do
		local c = ilha.centro
		local dx, dz = pos.X - c.X, pos.Z - c.Z
		local dentro = dx * dx + dz * dz <= (ilha.raio * 1.1) ^ 2
		if dentro then
			if ilha.flutuante then
				if pos.Y > c.Y - 80 and pos.Y < c.Y + 300 then return ilha end
			elseif pos.Y < 300 then
				return ilha
			end
		end
	end
	return nil
end

-- Ponto do porto (doca) de cada ilha: na beira, virado para o Prado
function Ilhas.porto(ilha)
	local c = ilha.centro
	local dir
	if ilha.id == "Prado" then
		dir = Vector3.new(1, 0, 0)
	else
		local v = Vector3.new(-c.X, 0, -c.Z)
		dir = v.Magnitude > 1 and v.Unit or Vector3.new(1, 0, 0)
	end
	return c + dir * (ilha.raio + 10), dir
end

return Ilhas
