-- Ilhas.lua (ReplicatedStorage.Shared.Ilhas)
-- As 12 áreas do mapa (10 no planeta + 2 no espaço). Os ids são os mesmos usados pelo módulo Monstros.
-- centro = posição do meio da ilha (Y = nível do mar, que é 0). raio = tamanho.

local Ilhas = {}

Ilhas.NIVEL_MAR = 0
Ilhas.TAMANHO_OCEANO = 5600

Ilhas.lista = {
	{ id = "Prado",    nome = "Prado Pão de Queijo",       icone = "🌼", centro = Vector3.new(0, 0, 0),       raio = 348, nivel = 1,
		chao = "Grass", beira = "Sand", morro = "Grass", cor = Color3.fromRGB(110, 200, 90), ceu = "dia",
		desc = "A ilha inicial. Loja, ovos e o porto." },
	{ id = "Praia",    nome = "Praia do Chinelo", icone = "🏖️", centro = Vector3.new(1271, 0, -186),  raio = 304, nivel = 6,
		chao = "Sand", beira = "Sand", morro = "Sandstone", cor = Color3.fromRGB(245, 220, 140), ceu = "dia" },
	{ id = "Floresta", nome = "Floresta Cochilo",  icone = "🌳", centro = Vector3.new(-1209, 0, -403), raio = 362, nivel = 12,
		chao = "LeafyGrass", beira = "Mud", morro = "Grass", cor = Color3.fromRGB(50, 150, 60), ceu = "dia" },
	{ id = "Pantano",  nome = "Pântano do Arroto",    icone = "🐸", centro = Vector3.new(-806, 0, 1178),  raio = 304, nivel = 18,
		chao = "Mud", beira = "Mud", morro = "Ground", cor = Color3.fromRGB(90, 110, 60), ceu = "nublado" },
	{ id = "Deserto",  nome = "Deserto Sem Sinal",  icone = "🌵", centro = Vector3.new(496, 0, 1333),   raio = 348, nivel = 25,
		chao = "Sand", beira = "Sand", morro = "Sandstone", cor = Color3.fromRGB(230, 180, 100), ceu = "tarde" },
	{ id = "Vulcao",   nome = "Vulcão Churrasqueira",      icone = "🌋", centro = Vector3.new(868, 0, -1457),  raio = 334, nivel = 32,
		chao = "Basalt", beira = "Rock", morro = "CrackedLava", cor = Color3.fromRGB(80, 50, 45), ceu = "fogo" },
	{ id = "Gelo",     nome = "Geleira Freezer",         icone = "❄️", centro = Vector3.new(-527, 0, -1519), raio = 348, nivel = 40,
		chao = "Snow", beira = "Glacier", morro = "Ice", cor = Color3.fromRGB(230, 245, 255), ceu = "frio" },
	{ id = "Cidade",   nome = "Cidade Buzina",        icone = "🏙️", centro = Vector3.new(2139, 0, 806),  raio = 362, nivel = 50,
		chao = "Pavement", beira = "Concrete", morro = "Concrete", cor = Color3.fromRGB(150, 150, 160), ceu = "noite" },
	{ id = "Ceu",      nome = "Céu de Algodão",      icone = "☁️", centro = Vector3.new(248, 520, -341), raio = 246, nivel = 60,
		chao = "Cloud", beira = "Cloud", morro = "Cloud", cor = Color3.fromRGB(255, 255, 255), ceu = "ceu", flutuante = true,
		desc = "Só dá para chegar pelo Lançador no Prado." },
	{ id = "Abismo",   nome = "Abismo do Bug",    icone = "🕳️", centro = Vector3.new(-2139, 0, 496), raio = 334, nivel = 75,
		chao = "Slate", beira = "Basalt", morro = "Slate", cor = Color3.fromRGB(60, 40, 80), ceu = "sombrio" },
	-- ILHAS ESPACIAIS: flutuam bem alto, gravidade baixa. Chega pelo Foguete no Prado.
	{ id = "Lua",      nome = "Lua de Queijo",       icone = "🌙", centro = Vector3.new(-900, 1100, 1500), raio = 300, nivel = 80,
		chao = "Slate", beira = "Slate", morro = "Slate", cor = Color3.fromRGB(255, 215, 90), ceu = "espaco", flutuante = true, espacial = true,
		desc = "Pegue o Foguete no Prado. Gravidade baixa!" },
	{ id = "Nebulosa", nome = "Nebulosa Neon",       icone = "🌌", centro = Vector3.new(1100, 1400, 1700), raio = 270, nivel = 92,
		chao = "Glass", beira = "Glass", morro = "Glass", cor = Color3.fromRGB(200, 90, 255), ceu = "nebulosa", flutuante = true, espacial = true,
		desc = "Só pelo portal da Lua de Queijo." },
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
