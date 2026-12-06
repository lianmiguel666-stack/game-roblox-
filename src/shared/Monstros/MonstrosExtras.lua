--[[
	MonstrosExtras  (ReplicatedStorage.Shared.Monstros.MonstrosExtras)

	Leva nova de monstros: 19 selvagens espalhados por todas as 14 ilhas e 10 enfeites novos
	(orelhas_coelho, juba, broto, cogumelos_costas, asas_borboleta, nuvem_fofa, colar_flores,
	chifre_unicornio, neve_pingentes, bolinhas_neon).
	Mesmo formato da LISTA do MonsterData. O MonsterData e o MonsterBuilder puxam este
	arquivo sozinhos (no fim de cada um), igual ao MonstrosNovos.
]]

local rgb = Color3.fromRGB
local V3 = Vector3.new

local Extras = {}

local function st(vida, ataque, defesa, velocidade)
	return { vida = vida, ataque = ataque, defesa = defesa, velocidade = velocidade }
end

local function clarear(c, f) return c:Lerp(Color3.new(1, 1, 1), f or 0.25) end
local function escurecer(c, f) return c:Lerp(Color3.new(0, 0, 0), f or 0.25) end

local BRANCO = rgb(255, 255, 255)
local ROSA = rgb(255, 150, 175)
local OURO = rgb(255, 205, 50)
local CORES_FLOR = { rgb(255, 90, 130), rgb(255, 220, 70), rgb(255, 255, 255), rgb(190, 120, 255), rgb(255, 150, 60) }

---------------------------------------------------------------------
-- ENFEITES NOVOS
---------------------------------------------------------------------
local ENFEITES = {}
local function topo(ctx) local d = ctx.dim("Cabeca"); return d, d.Y / 2 end

-- orelhas compridas de coelho (com a parte de dentro rosa) + rabinho de pompom
function ENFEITES.orelhas_coelho(ctx)
	local c, t = topo(ctx)
	for _, lado in ipairs({ -1, 1 }) do
		local x = lado * c.X * 0.24
		local rot = CFrame.Angles(0.1, 0, -lado * 0.14)
		ctx.add("Cabeca", V3(0.65, 2.1, 0.4), ctx.cores.corpo, V3(x, t + 1.0, 0.1), rot, nil, "Orelha")
		ctx.add("Cabeca", V3(0.32, 1.6, 0.08), ROSA, V3(x, t + 1.0, -0.12), rot, nil, "OrelhaDentro")
		-- pontinha caída numa das orelhas (charme)
		if lado == 1 then
			ctx.add("Cabeca", V3(0.62, 0.7, 0.38), ctx.cores.corpo, V3(x + 0.45, t + 2.05, 0.1), CFrame.Angles(0, 0, -1.1), nil, "Orelha")
		else
			ctx.add("Cabeca", V3(0.6, 0.45, 0.38), clarear(ctx.cores.corpo, 0.15), V3(x - 0.05, t + 2.15, 0.1), rot, nil, "Orelha")
		end
	end
	local d = ctx.dim("Corpo")
	ctx.add("Corpo", V3(0.95, 0.95, 0.7), BRANCO, V3(0, -d.Y * 0.25, d.Z / 2 + 0.3), nil, Enum.Material.Fabric, "Pompom")
end

-- juba de leão: moldura de blocos em volta da cabeça
function ENFEITES.juba(ctx)
	local c = ctx.dim("Cabeca")
	local cor = ctx.cores.detalhe
	ctx.add("Cabeca", V3(c.X * 1.3, c.Y * 1.25, 0.6), cor, V3(0, 0.05, c.Z * 0.12), nil, Enum.Material.Fabric, "Juba")
	local n = 10
	for i = 0, n - 1 do
		local a = i * math.pi * 2 / n
		local x, y = math.cos(a) * c.X * 0.66, math.sin(a) * c.Y * 0.64
		local cr = (i % 2 == 0) and escurecer(cor, 0.12) or clarear(cor, 0.1)
		ctx.add("Cabeca", V3(0.9, 0.9, 0.7), cr, V3(x, y + 0.05, c.Z * 0.1), CFrame.Angles(0, 0, a + math.pi / 4), Enum.Material.Fabric, "Juba")
	end
end

-- brotinho com duas folhas no topo da cabeça
function ENFEITES.broto(ctx)
	local _, t = topo(ctx)
	local verde = rgb(90, 200, 80)
	ctx.add("Cabeca", V3(0.2, 0.9, 0.2), escurecer(verde, 0.2), V3(0, t + 0.45, 0), nil, nil, "Talo")
	for _, lado in ipairs({ -1, 1 }) do
		ctx.add("Cabeca", V3(0.95, 0.12, 0.5), verde, V3(lado * 0.45, t + 0.95, 0), CFrame.Angles(0, 0, lado * 0.45), Enum.Material.Grass, "Folha")
		ctx.add("Cabeca", V3(0.5, 0.13, 0.25), clarear(verde, 0.3), V3(lado * 0.5, t + 0.98, -0.05), CFrame.Angles(0, 0, lado * 0.45), nil, "Folha")
	end
end

-- cogumelinhos nascendo nas costas
function ENFEITES.cogumelos_costas(ctx)
	local d = ctx.dim("Corpo")
	local tampa = ctx.cores.extra
	for i, p in ipairs({ { -0.28, 0.32, 1 }, { 0.22, 0.42, 0.75 }, { 0.05, -0.05, 0.6 } }) do
		local a = 0.75
		local base = V3(p[1] * d.X, p[2] * d.Y, d.Z / 2)
		local rot = CFrame.Angles(a, 0, (i - 2) * 0.25)
		local k = p[3]
		local up = V3(0, math.cos(a), math.sin(a))
		ctx.add("Corpo", V3(0.35, 0.6, 0.35) * k, rgb(245, 235, 210), base + up * 0.25 * k, rot, nil, "Talo")
		ctx.add("Corpo", V3(1.1, 0.4, 1.1) * k, tampa, base + up * 0.65 * k, rot, nil, "Cogumelo")
		ctx.add("Corpo", V3(0.75, 0.2, 0.75) * k, clarear(tampa, 0.15), base + up * 0.88 * k, rot, nil, "Cogumelo")
		ctx.add("Corpo", V3(0.22, 0.1, 0.22) * k, BRANCO, base + up * 0.9 * k + V3(0.25 * k, 0, 0), rot, nil, "Pinta")
	end
end

-- asas de borboleta coloridas nas costas (para quem não é voador)
function ENFEITES.asas_borboleta(ctx)
	local d = ctx.dim("Corpo")
	local z = d.Z / 2 + 0.2
	for _, lado in ipairs({ -1, 1 }) do
		local rot = CFrame.Angles(0, -lado * 0.35, 0)
		local xc = lado * (d.X * 0.18 + 1.1)
		ctx.add("Corpo", V3(2.1, 1.9, 0.12), ctx.cores.extra, V3(xc, d.Y * 0.32, z + 0.3), rot, nil, "AsaBorboleta")
		ctx.add("Corpo", V3(1.5, 1.3, 0.12), clarear(ctx.cores.extra, 0.2), V3(xc * 0.85, -d.Y * 0.18, z + 0.25), rot, nil, "AsaBorboleta")
		ctx.add("Corpo", V3(2.2, 0.2, 0.14), escurecer(ctx.cores.extra, 0.35), V3(xc, d.Y * 0.32 + 0.95, z + 0.3), rot, nil, "AsaBorda")
		ctx.add("Corpo", V3(0.7, 0.7, 0.15), ctx.cores.detalhe, V3(xc * 1.08, d.Y * 0.38, z + 0.32), rot, Enum.Material.Neon, "AsaPinta")
		ctx.add("Corpo", V3(0.3, 0.3, 0.16), BRANCO, V3(xc * 0.8, -d.Y * 0.15, z + 0.27), rot, nil, "AsaPinta")
	end
end

-- lã de nuvem: bolotas brancas no corpo e um tufo na cabeça
function ENFEITES.nuvem_fofa(ctx)
	local d = ctx.dim("Corpo")
	local cores = { rgb(252, 252, 255), rgb(236, 240, 252), rgb(245, 245, 255) }
	local k = 0
	-- bolotas por cima (grade 3x3) e dos lados: o corpo fica todo fofinho
	for ix = -1, 1 do
		for iz = -1, 1 do
			k = k + 1
			local alto = d.Y * (0.42 + ((ix + iz) % 2) * 0.1)
			ctx.add("Corpo", V3(d.X * 0.44, alto, d.Z * 0.38), cores[(k % 3) + 1], V3(ix * d.X * 0.32, d.Y * 0.5 + alto * 0.1, iz * d.Z * 0.32), nil, Enum.Material.Fabric, "Nuvem")
		end
	end
	for _, lado in ipairs({ -1, 1 }) do
		for _, fz in ipairs({ -0.28, 0.12, 0.38 }) do
			k = k + 1
			ctx.add("Corpo", V3(d.X * 0.3, d.Y * 0.62, d.Z * 0.32), cores[(k % 3) + 1], V3(lado * d.X * 0.55, d.Y * 0.08, fz * d.Z), nil, Enum.Material.Fabric, "Nuvem")
		end
	end
	ctx.add("Corpo", V3(d.X * 0.7, d.Y * 0.55, d.Z * 0.2), cores[1], V3(0, d.Y * 0.15, d.Z * 0.56), nil, Enum.Material.Fabric, "Nuvem")
	local c, t = topo(ctx)
	ctx.add("Cabeca", V3(c.X * 0.75, 0.8, c.Z * 0.6), cores[1], V3(0, t + 0.25, 0.15), nil, Enum.Material.Fabric, "Nuvem")
	ctx.add("Cabeca", V3(c.X * 0.35, 0.6, c.Z * 0.35), cores[2], V3(c.X * 0.2, t + 0.7, 0.1), nil, Enum.Material.Fabric, "Nuvem")
end

-- colar havaiano de flores
function ENFEITES.colar_flores(ctx)
	local d = ctx.dim("Corpo")
	local y = d.Y / 2 - 0.2
	local i = 0
	local function flor(pos, rot)
		i = i + 1
		ctx.add("Corpo", V3(0.5, 0.5, 0.18), CORES_FLOR[(i % #CORES_FLOR) + 1], pos, (rot or CFrame.identity) * CFrame.Angles(0, 0, math.pi / 4), nil, "Flor")
		ctx.add("Corpo", V3(0.2, 0.2, 0.2), OURO, pos, rot, nil, "Miolo")
	end
	for k = -2, 2 do
		flor(V3(k * d.X * 0.2, y - math.abs(k) * -0.05 - (2 - math.abs(k)) * 0.12, -d.Z / 2 - 0.1))
	end
	for _, lado in ipairs({ -1, 1 }) do
		for k = 0, 1 do
			flor(V3(lado * (d.X / 2 + 0.1), y, -d.Z * 0.2 + k * d.Z * 0.35), CFrame.Angles(0, math.pi / 2, 0))
		end
	end
end

-- chifre em espiral (branco e dourado) na testa
function ENFEITES.chifre_unicornio(ctx)
	local c, t = topo(ctx)
	local base = V3(0, t + 0.2, -c.Z * 0.28)
	local rot = CFrame.Angles(-0.35, 0, 0)
	local dir = V3(0, math.cos(0.35), -math.sin(0.35))
	for k = 0, 3 do
		local tam = 0.7 - k * 0.14
		ctx.add("Cabeca", V3(tam, 0.45, tam), (k % 2 == 0) and rgb(255, 250, 235) or OURO, base + dir * (k * 0.42), rot * CFrame.Angles(0, k * 0.5, 0),
			(k % 2 == 1) and Enum.Material.Metal or nil, "Chifre")
	end
end

-- neve no topo da cabeça e pinguentes de gelo
function ENFEITES.neve_pingentes(ctx)
	local c, t = topo(ctx)
	ctx.add("Cabeca", V3(c.X * 0.92, 0.35, c.Z * 0.92), rgb(245, 250, 255), V3(0, t + 0.15, 0), nil, Enum.Material.Snow, "Neve")
	ctx.add("Cabeca", V3(c.X * 0.5, 0.25, c.Z * 0.5), BRANCO, V3(-c.X * 0.12, t + 0.42, 0.05), nil, Enum.Material.Snow, "Neve")
	for k, x in ipairs({ -0.38, -0.12, 0.2, 0.4 }) do
		local alto = (k % 2 == 0) and 0.6 or 0.4
		local p = ctx.add("Cabeca", V3(0.22, alto, 0.22), rgb(170, 225, 255), V3(x * c.X, t - alto / 2, -c.Z / 2 - 0.12), nil, Enum.Material.Ice, "Pingente")
		if p then p.Transparency = 0.15 end
	end
end

-- bolinhas que brilham (neon) espalhadas no corpo
function ENFEITES.bolinhas_neon(ctx)
	local d = ctx.dim("Corpo")
	for k = 1, 8 do
		local a = k * 2.4
		local cor = (k % 2 == 0) and ctx.cores.extra or ctx.cores.detalhe
		local pos = V3(math.cos(a) * (d.X / 2 + 0.03), (k / 8 - 0.5) * d.Y * 0.8, math.sin(a) * (d.Z / 2 + 0.03))
		ctx.add("Corpo", V3(0.32, 0.32, 0.32), cor, pos, nil, Enum.Material.Neon, "Neon")
	end
end

Extras.ENFEITES = ENFEITES
function Extras.registrarEnfeites(Builder)
	for nome, f in pairs(ENFEITES) do
		if not Builder.ENFEITES[nome] then Builder.ENFEITES[nome] = f end
	end
end

---------------------------------------------------------------------
-- MONSTROS (um ou dois por ilha)
---------------------------------------------------------------------
Extras.LISTA = {
	-- ================= PRADO PÃO DE QUEIJO =================
	{
		id = "CoelhoPipoca", nomes = { "Coelho Pipoca", "Coelhão Estourado", "Coelho Pipoqueiro Supremo" },
		area = "Prado", raridade = "Comum", elemento = "Normal", forma = "bipede", locomocao = "pula",
		base = st(42, 8, 6, 10), habilidades = { "PuloCrocante", "Quique", "Pipoca", "TempestadePipoca" },
		cores = { corpo = rgb(250, 245, 235), detalhe = rgb(255, 200, 120), extra = rgb(255, 120, 150) },
		rosto = "feliz", acessorios = { "orelhas_coelho" }, estagio2 = { "cachecol" }, estagio3 = { "pipocas" },
		descricao = "Cada pulo solta um pipoco. Ninguém consegue dormir perto dele.",
	},
	{
		id = "LeaoRequeijao", nomes = { "Leãozinho Requeijão", "Leão Cremoso", "Rei Leão do Requeijão" },
		area = "Prado", raridade = "Raro", elemento = "Fogo", forma = "quadrupede", locomocao = "anda",
		base = st(60, 13, 8, 9), habilidades = { "Arranhao", "PataQuente", "Birra", "ErupcaoFelina" },
		cores = { corpo = rgb(245, 195, 95), detalhe = rgb(200, 110, 45), extra = rgb(255, 240, 200) },
		rosto = "feliz", acessorios = { "juba", "cauda" }, estagio2 = { "cachecol" }, estagio3 = { "coroa" },
		descricao = "Ruge bem alto, mas foge correndo de pão de queijo quentinho.",
	},
	-- ================= PRAIA DO CHINELO =================
	{
		id = "BaleiaBoia", nomes = { "Baleia Boia", "Baleia Bronzeada", "Baleia Rainha do Verão" },
		area = "Praia", raridade = "Incomum", elemento = "Agua", forma = "blob", locomocao = "pula",
		base = st(60, 9, 11, 7), habilidades = { "Garoa", "Onda", "Enchente", "XoteSupremo" },
		cores = { corpo = rgb(90, 150, 230), detalhe = rgb(220, 235, 255), extra = rgb(255, 120, 160) },
		corpo = V3(3.8, 2.4, 3.4), rosto = "feliz", acessorios = { "colar_flores" }, estagio2 = { "oculos" }, estagio3 = { "coroa" },
		descricao = "Passa o dia boiando na beira da praia. Diz que está trabalhando.",
	},
	{
		id = "GolfinhoSalvaVidas", nomes = { "Golfinho Salva-Vidas", "Golfinho Bombeiro", "Golfinho Herói do Mar" },
		area = "Praia", raridade = "Comum", elemento = "Agua", forma = "peixe", locomocao = "nada",
		base = st(46, 9, 7, 12), habilidades = { "Jato", "Quique", "PuloAlto", "Enchente" },
		cores = { corpo = rgb(120, 170, 210), detalhe = rgb(230, 240, 250), extra = rgb(255, 80, 70) },
		rosto = "feliz", acessorios = { "barbatana" }, estagio2 = { "oculos" }, estagio3 = { "aureola" },
		descricao = "Apita pra todo mundo sair da água. Depois entra correndo.",
	},
	-- ================= FLORESTA COCHILO =================
	{
		id = "OuricoAlmofada", nomes = { "Ouriço Almofada", "Ouriço Travesseiro", "Ouriço Rei do Colchão" },
		area = "Floresta", raridade = "Comum", elemento = "Planta", forma = "quadrupede", locomocao = "anda",
		base = st(56, 9, 11, 6), habilidades = { "Espinhada", "Raizada", "Soneca", "PesadeloFloral" },
		cores = { corpo = rgb(170, 120, 80), detalhe = rgb(240, 215, 180), extra = rgb(230, 60, 60) },
		corpo = V3(2.8, 2.2, 3.4), rosto = "sono", acessorios = { "espinhos", "cogumelos_costas" }, estagio2 = { "travesseiro" }, estagio3 = { "aureola" },
		descricao = "Os espinhos são macios. Ele jura. Ninguém tem coragem de testar.",
	},
	{
		id = "BorboletaPurpurina", nomes = { "Borboleta Purpurina", "Borboleta Glitter", "Imperatriz Purpurina" },
		area = "Floresta", raridade = "Epico", elemento = "Planta", forma = "bipede", locomocao = "voa",
		base = st(70, 14, 10, 13), habilidades = { "SombraFresca", "Esporos", "AriaCurativa", "OperaFinal" },
		cores = { corpo = rgb(170, 120, 230), detalhe = rgb(255, 230, 90), extra = rgb(90, 210, 255) },
		rosto = "feliz", acessorios = { "asas_borboleta", "antena" }, estagio2 = { "flor" }, estagio3 = { "coroa" },
		descricao = "Solta purpurina por onde passa. A floresta inteira brilha.",
	},
	-- ================= PÂNTANO DO ARROTO =================
	{
		id = "PlantaFominha", nomes = { "Planta Fominha", "Planta Comilona", "Planta Devoradora de Marmita" },
		area = "Pantano", raridade = "Incomum", elemento = "Planta", forma = "blob", locomocao = "pula",
		base = st(60, 12, 11, 7), habilidades = { "Gosma", "Esporos", "Lamacal", "FlorestaInteira" },
		cores = { corpo = rgb(110, 190, 80), detalhe = rgb(230, 60, 80), extra = rgb(255, 220, 90) },
		rosto = "doido", acessorios = { "broto", "dentes" }, estagio2 = { "folhas" }, estagio3 = { "flor" },
		descricao = "Come qualquer coisa. Já comeu até a placa do pântano.",
	},
	-- ================= DESERTO SEM SINAL =================
	{
		id = "RaposaOrelhuda", nomes = { "Raposa Orelhuda", "Raposa Antena", "Raposa Radar do Deserto" },
		area = "Deserto", raridade = "Comum", elemento = "Terra", forma = "quadrupede", locomocao = "anda",
		base = st(52, 13, 9, 12), habilidades = { "Atropelo", "Areiada", "Cavar", "DancaDosFaraos" },
		cores = { corpo = rgb(240, 170, 90), detalhe = rgb(255, 240, 215), extra = rgb(120, 70, 40) },
		rosto = "feliz", acessorios = { "orelhas_gato", "cauda" }, estagio2 = { "cachecol" }, estagio3 = { "coroa_farao" },
		descricao = "As orelhas pegam sinal de Wi-Fi a 3 dunas de distância.",
	},
	-- ================= VULCÃO CHURRASQUEIRA =================
	{
		id = "RinoceronteMagma", nomes = { "Rinoceronte Magma", "Rinoceronte Brasa", "Rinoceronte Erupção" },
		area = "Vulcao", raridade = "Epico", elemento = "Fogo", forma = "quadrupede", locomocao = "anda",
		base = st(88, 17, 13, 7), habilidades = { "Brasa", "PataQuente", "Explosao", "PicanhaDoInfinito" },
		cores = { corpo = rgb(85, 75, 80), detalhe = rgb(255, 120, 40), extra = rgb(255, 210, 90) },
		corpo = V3(3.2, 2.6, 4.6), rosto = "bravo", acessorios = { "chifre_unicornio", "rachaduras" }, estagio2 = { "fumaca" }, estagio3 = { "chamas" },
		descricao = "Quando fica bravo, as rachaduras brilham. Fica bravo toda hora.",
	},
	-- ================= GELEIRA FREEZER =================
	{
		id = "FocaPatinadora", nomes = { "Foca Patinadora", "Foca Pirueta", "Foca Campeã Olímpica" },
		area = "Gelo", raridade = "Comum", elemento = "Gelo", forma = "blob", locomocao = "pula",
		base = st(56, 12, 10, 10), habilidades = { "Escorregada", "Cubinho", "BolaDeSorvete", "Congelamento" },
		cores = { corpo = rgb(200, 210, 225), detalhe = rgb(150, 160, 180), extra = rgb(255, 100, 140) },
		rosto = "feliz", acessorios = { "cachecol", "bigode" }, estagio2 = { "neve_pingentes" }, estagio3 = { "coroa" },
		descricao = "Gira no gelo até ficar tonta. Depois aplaude ela mesma.",
	},
	{
		id = "YetiEdredom", nomes = { "Yeti Edredom", "Yeti Cobertor", "Yeti Rei da Nevasca" },
		area = "Gelo", raridade = "Lendario", elemento = "Gelo", forma = "bipede", locomocao = "anda",
		base = st(100, 19, 15, 9), habilidades = { "GolpeGelado", "Cachecolada", "PortaDaGeladeira", "NevascaNinja" },
		cores = { corpo = rgb(235, 245, 255), detalhe = rgb(140, 200, 255), extra = rgb(90, 140, 230) },
		corpo = V3(3.2, 3, 2.4), rosto = "bravo", acessorios = { "fofo", "botas", "neve_pingentes" }, estagio2 = { "cachecol" }, estagio3 = { "cristais" },
		descricao = "Parece bravo, mas só quer alguém pra assistir filme com ele.",
	},
	-- ================= CIDADE BUZINA =================
	{
		id = "GatoDeBone", nomes = { "Gato de Boné", "Gato Skatista", "Gato Rei da Rua" },
		area = "Cidade", raridade = "Incomum", elemento = "Normal", forma = "quadrupede", locomocao = "anda",
		base = st(62, 16, 11, 14), habilidades = { "Arranhao", "Ronronar", "EntregaRapida", "Manobra360" },
		cores = { corpo = rgb(255, 160, 70), detalhe = rgb(255, 235, 210), extra = rgb(60, 110, 230) },
		rosto = "serio", acessorios = { "orelhas_gato", "bone", "cauda" }, estagio2 = { "skate" }, estagio3 = { "oculos" },
		descricao = "Manda na esquina. Cobra pedágio em sardinha.",
	},
	-- ================= CÉU DE ALGODÃO =================
	{
		id = "OvelhaNuvem", nomes = { "Ovelha Nuvem", "Ovelha Algodão", "Ovelha Tempestade" },
		area = "Ceu", raridade = "Comum", elemento = "Normal", forma = "quadrupede", locomocao = "anda",
		base = st(62, 14, 11, 11), habilidades = { "Bocejo", "AlgodaoDoce", "Soneca", "PedidoDeDesejo" },
		cores = { corpo = rgb(90, 85, 110), detalhe = rgb(250, 250, 255), extra = rgb(255, 210, 230) },
		rosto = "sono", acessorios = { "nuvem_fofa" }, estagio2 = { "sinos" }, estagio3 = { "aureola" },
		descricao = "Quando chora, chove. Quando ri, sai arco-íris.",
	},
	{
		id = "PoneiArcoChuva", nomes = { "Pônei Arco-Chuva", "Pônei Relâmpago", "Pônei Celestial" },
		area = "Ceu", raridade = "Epico", elemento = "Eletrico", forma = "quadrupede", locomocao = "anda",
		base = st(70, 18, 9, 17), habilidades = { "Trovaozinho", "SinalForte", "Looping", "BandaLarga" },
		cores = { corpo = rgb(250, 240, 255), detalhe = rgb(255, 120, 200), extra = rgb(120, 220, 255) },
		rosto = "feliz", acessorios = { "chifre_unicornio", "juba", "cauda" }, estagio2 = { "estrelas" }, estagio3 = { "raios" },
		descricao = "Corre tão rápido que deixa um arco-íris atrás. Às vezes um raio também.",
	},
	-- ================= ABISMO DO BUG =================
	{
		id = "BaiacuBugado", nomes = { "Baiacu Bugado", "Baiacu Corrompido", "Baiacu Tela Azul" },
		area = "Abismo", raridade = "Raro", elemento = "Sombra", forma = "peixe", locomocao = "nada",
		base = st(78, 18, 13, 11), habilidades = { "Picada", "Glitch", "Recursao", "Paradoxo" },
		cores = { corpo = rgb(70, 50, 110), detalhe = rgb(140, 90, 220), extra = rgb(120, 255, 230) },
		corpo = V3(3, 3, 3.4), rosto = "doido", acessorios = { "espinhos", "bolinhas_neon" }, estagio2 = { "pixels" }, estagio3 = { "olho_topo" },
		descricao = "Incha quando trava. E trava toda hora.",
	},
	-- ================= LUA DE QUEIJO =================
	{
		id = "CoelhoLunar", nomes = { "Coelho Lunar", "Coelho Astronauta", "Coelho Imperador da Lua" },
		area = "Lua", raridade = "Raro", elemento = "Eletrico", forma = "bipede", locomocao = "pula",
		base = st(76, 21, 12, 15), habilidades = { "RaioLunar", "GravidadeZero", "Abducao", "ChuvaDeMeteoros" },
		cores = { corpo = rgb(230, 230, 245), detalhe = rgb(255, 225, 110), extra = rgb(160, 120, 255) },
		rosto = "feliz", acessorios = { "orelhas_coelho", "estrelas" }, estagio2 = { "mochila_jato" }, estagio3 = { "coroa" },
		descricao = "Diz que fez a Lua de queijo sozinho. Ninguém acredita.",
	},
	-- ================= NEBULOSA NEON =================
	{
		id = "AguaVivaNeon", nomes = { "Água-viva Neon", "Água-viva Balada", "Água-viva Supernova" },
		area = "Nebulosa", raridade = "Epico", elemento = "Eletrico", forma = "blob", locomocao = "voa",
		base = st(88, 22, 13, 15), habilidades = { "Choquinho", "TintaNeon", "Hackear", "RaveEletrica" },
		cores = { corpo = rgb(255, 120, 230), detalhe = rgb(120, 255, 240), extra = rgb(255, 255, 140) },
		rosto = "doido", acessorios = { "tentaculos", "bolinhas_neon" }, estagio2 = { "luzes_rgb" }, estagio3 = { "aureola" },
		descricao = "Brilha tanto que dá pra ver da Terra. Dá choque se abraçar.",
	},
	-- ================= BAÍA BANGUELA =================
	{
		id = "MacacoGrumete", nomes = { "Macaco Grumete", "Macaco Marujo", "Macaco Capitão" },
		area = "Pirata", raridade = "Incomum", elemento = "Normal", forma = "bipede", locomocao = "anda",
		base = st(56, 13, 9, 12), habilidades = { "Jato", "ChineladaVoadora", "Canhonada", "TsunamiDeCafe" },
		cores = { corpo = rgb(140, 90, 55), detalhe = rgb(240, 200, 160), extra = rgb(220, 40, 50) },
		rosto = "doido", acessorios = { "bandana_pirata", "cauda" }, estagio2 = { "tapa_olho" }, estagio3 = { "chapeu_pirata" },
		descricao = "Sobe no mastro pra vigiar o mar. Na verdade é pra roubar banana.",
	},
	-- ================= VALE BRIGADEIRO =================
	{
		id = "BombomNinja", nomes = { "Bombom Ninja", "Bombom Sombra", "Bombom Mestre Trufado" },
		area = "Doce", raridade = "Raro", elemento = "Terra", forma = "bipede", locomocao = "anda",
		base = st(66, 15, 12, 12), habilidades = { "Rolada", "Sumir", "CascaDura", "TerremotoDoce" },
		cores = { corpo = rgb(110, 65, 40), detalhe = rgb(80, 45, 28), extra = rgb(255, 200, 60) },
		rosto = "serio", acessorios = { "faixa_ninja" }, estagio2 = { "granulado" }, estagio3 = { "coroa" },
		descricao = "Some numa nuvem de cacau. Volta com a embalagem dourada brilhando.",
	},
}

return Extras
