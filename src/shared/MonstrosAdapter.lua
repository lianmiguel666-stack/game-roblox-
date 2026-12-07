-- MonstrosAdapter.lua (ReplicatedStorage.Shared.MonstrosAdapter)
-- Ponte entre o jogo e o módulo de monstros (Shared.Monstros) e o de animações
-- (Shared.Animations.MonsterAnimator). Se algum deles não existir ainda, usa uma
-- versão simples de reserva aqui embaixo, para o jogo nunca quebrar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(script.Parent.Config)

local Shared = script.Parent
local A = {}

local function tentarRequire(inst)
	if not inst then return nil end
	local ok, m = pcall(require, inst)
	if ok then return m end
	warn("[MonstrosAdapter] erro ao carregar " .. inst:GetFullName() .. ": " .. tostring(m))
	return nil
end

local pastaMonstros = Shared:FindFirstChild("Monstros")
local M = tentarRequire(pastaMonstros)
local Builder = (M and M.Builder) or (pastaMonstros and tentarRequire(pastaMonstros:FindFirstChild("MonsterBuilder")))
local BossData = (M and M.Bosses) or (pastaMonstros and tentarRequire(pastaMonstros:FindFirstChild("BossData")))
local BossBuilder = (M and M.BossBuilder) or (pastaMonstros and tentarRequire(pastaMonstros:FindFirstChild("BossBuilder")))
local pastaAnim = Shared:FindFirstChild("Animations")
local Animator = pastaAnim and tentarRequire(pastaAnim:FindFirstChild("MonsterAnimator"))

local function campo(t, ...)
	if type(t) ~= "table" then return nil end
	for _, k in ipairs({ ... }) do
		if t[k] ~= nil then return t[k] end
	end
	return nil
end

local function chamar(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, r = pcall(f, ...)
	if ok then return r end
	warn("[MonstrosAdapter] " .. tostring(r))
	return nil
end

---------------------------------------------------------------------
-- RESERVA: roster pequeno e original, 2 por área
---------------------------------------------------------------------
local AREAS = { "Prado", "Praia", "Floresta", "Deserto", "Pantano", "Gelo", "Vulcao", "Cidade", "Abismo", "Ceu" }
local RESERVA = {
	{ id = "TorradaoBigode",  nome = "Mustache Toast",   el = "Terra",    rar = "Comum",    area = "Prado",    cor = Color3.fromRGB(210, 150, 80),  det = Color3.fromRGB(60, 35, 20),  acc = "bigode" },
	{ id = "Gelatino",        nome = "Wise Jelly",      el = "Agua",     rar = "Incomum",  area = "Prado",    cor = Color3.fromRGB(80, 205, 255),  det = Color3.fromRGB(255, 255, 140), acc = "antena" },
	{ id = "ChineloAlado",    nome = "Winged Flip-Flop",       el = "Normal",   rar = "Comum",    area = "Praia",    cor = Color3.fromRGB(60, 140, 255),  det = Color3.fromRGB(255, 255, 255), acc = "asas" },
	{ id = "CocoMarrento",    nome = "Cocky Coconut",       el = "Agua",     rar = "Raro",     area = "Praia",    cor = Color3.fromRGB(120, 80, 50),   det = Color3.fromRGB(90, 200, 90),  acc = "oculos" },
	{ id = "BananaDetetive",  nome = "Detective Banana",     el = "Planta",   rar = "Comum",    area = "Floresta", cor = Color3.fromRGB(255, 225, 60),  det = Color3.fromRGB(110, 80, 50),  acc = "chapeu" },
	{ id = "AbacaxiFortao",   nome = "Buff Pineapple",      el = "Planta",   rar = "Raro",     area = "Floresta", cor = Color3.fromRGB(240, 180, 40),  det = Color3.fromRGB(60, 170, 60),  acc = "folhas" },
	{ id = "Cactaco",         nome = "Cactaco",             el = "Planta",   rar = "Incomum",  area = "Deserto",  cor = Color3.fromRGB(80, 170, 80),   det = Color3.fromRGB(240, 200, 90), acc = "espinhos" },
	{ id = "CafeteiraBrava",  nome = "Angry Coffee Pot",     el = "Fogo",     rar = "Epico",    area = "Deserto",  cor = Color3.fromRGB(70, 70, 80),    det = Color3.fromRGB(255, 120, 40), acc = "chamas" },
	{ id = "SapoPatinete",    nome = "Scooter Frog",    el = "Agua",     rar = "Comum",    area = "Pantano",  cor = Color3.fromRGB(90, 190, 70),   det = Color3.fromRGB(230, 60, 60),  acc = "rodas" },
	{ id = "PolvoPijama",     nome = "Pajama Octopus",     el = "Sombra",   rar = "Raro",     area = "Pantano",  cor = Color3.fromRGB(170, 90, 200),  det = Color3.fromRGB(255, 255, 255), acc = "gorro" },
	{ id = "PinguimGeladeira",nome = "Fridge Penguin",   el = "Gelo",     rar = "Incomum",  area = "Gelo",     cor = Color3.fromRGB(235, 240, 250), det = Color3.fromRGB(30, 30, 40),   acc = "gorro" },
	{ id = "YetiPicole",      nome = "Popsicle Yeti",         el = "Gelo",     rar = "Epico",    area = "Gelo",     cor = Color3.fromRGB(190, 230, 255), det = Color3.fromRGB(255, 120, 170), acc = "chifres" },
	{ id = "Brasinha",        nome = "Lil Ember",            el = "Fogo",     rar = "Incomum",  area = "Vulcao",   cor = Color3.fromRGB(255, 104, 56),  det = Color3.fromRGB(255, 220, 80), acc = "chamas" },
	{ id = "GalinhaFoguete",  nome = "Rocket Hen",     el = "Fogo",     rar = "Lendario", area = "Vulcao",   cor = Color3.fromRGB(255, 250, 240), det = Color3.fromRGB(255, 80, 40),  acc = "asas" },
	{ id = "RatoMicroondas",  nome = "Microwave Rat",    el = "Eletrico", rar = "Incomum",  area = "Cidade",   cor = Color3.fromRGB(160, 160, 170), det = Color3.fromRGB(255, 225, 50), acc = "antena" },
	{ id = "CabritoAntena",   nome = "Antenna Goat",      el = "Eletrico", rar = "Epico",    area = "Cidade",   cor = Color3.fromRGB(240, 240, 240), det = Color3.fromRGB(60, 200, 255), acc = "chifres" },
	{ id = "Dentuco",         nome = "Bucktooth",             el = "Sombra",   rar = "Raro",     area = "Abismo",   cor = Color3.fromRGB(95, 60, 170),   det = Color3.fromRGB(255, 245, 210), acc = "presas" },
	{ id = "FantasminhaWifi", nome = "Wi-Fi Ghostie",   el = "Sombra",   rar = "Lendario", area = "Abismo",   cor = Color3.fromRGB(230, 230, 255), det = Color3.fromRGB(120, 255, 230), acc = "antena" },
	{ id = "Cristalino",      nome = "Crystalline",          el = "Gelo",     rar = "Epico",    area = "Ceu",      cor = Color3.fromRGB(70, 90, 140),   det = Color3.fromRGB(120, 255, 230), acc = "cristais" },
	{ id = "DragaoPapelao",   nome = "Cardboard Dragon",   el = "Fogo",     rar = "Mitico",   area = "Ceu",      cor = Color3.fromRGB(200, 160, 110), det = Color3.fromRGB(255, 80, 60),  acc = "asas" },
}
local RES_POR_ID = {}
for _, r in ipairs(RESERVA) do RES_POR_ID[r.id] = r end

local PESO_RARIDADE = { Comum = 60, Incomum = 28, Raro = 12, Epico = 5, Lendario = 1.2, Mitico = 0.3 }
local MULT_RARIDADE = { Comum = 1, Incomum = 1.15, Raro = 1.35, Epico = 1.6, Lendario = 2, Mitico = 2.6 }

local VANTAGENS = {
	Fogo = { Planta = true, Gelo = true },
	Agua = { Fogo = true, Terra = true },
	Planta = { Agua = true, Terra = true },
	Gelo = { Planta = true, Eletrico = true },
	Eletrico = { Agua = true, Sombra = true },
	Sombra = { Normal = true, Eletrico = true },
	Terra = { Fogo = true, Eletrico = true },
	Normal = {},
}

---------------------------------------------------------------------
-- API
---------------------------------------------------------------------
A.usandoReserva = (M == nil)
A.temAnimador = (Animator ~= nil)
if A.usandoReserva then
	warn("[MonstrosAdapter] Shared.Monstros não encontrado: usando monstros de reserva.")
end

local cacheLista
function A.lista()
	if cacheLista then return cacheLista end
	local l = M and (campo(M, "lista", "Lista", "ids", "ordem") or chamar(M.listar)) or nil
	if type(l) == "table" and #l > 0 then
		local ids = {}
		for _, v in ipairs(l) do
			table.insert(ids, type(v) == "table" and campo(v, "id", "Id") or v)
		end
		cacheLista = ids
	elseif M and type(M.Dados or M.Monstros or M.Species) == "table" then
		local ids = {}
		for id in pairs(M.Dados or M.Monstros or M.Species) do table.insert(ids, id) end
		table.sort(ids)
		cacheLista = ids
	else
		cacheLista = {}
		for _, r in ipairs(RESERVA) do table.insert(cacheLista, r.id) end
	end
	return cacheLista
end

local cacheInfo = {}
function A.info(id: string)
	if cacheInfo[id] then return cacheInfo[id] end
	local d = M and chamar(M.get, id)
	local info
	if d then
		local area = campo(d, "area", "Area", "areas", "Areas")
		if type(area) == "table" then area = area[1] end
		info = {
			id = id,
			nome = campo(d, "nome", "Nome", "name") or id,
			nomesEstagio = campo(d, "nomesEstagio", "estagios", "Estagios", "evolucoes"),
			elemento = campo(d, "elemento", "Elemento", "tipo") or "Normal",
			raridade = campo(d, "raridade", "Raridade") or "Comum",
			area = area or "Prado",
			descricao = campo(d, "descricao", "desc", "Descricao") or "",
			cru = d,
		}
	else
		local r = RES_POR_ID[id] or RESERVA[1]
		info = { id = r.id, nome = r.nome, elemento = r.el, raridade = r.rar, area = r.area, descricao = "" }
	end
	if not Config.RARIDADES[info.raridade] then info.raridade = "Comum" end
	if not Config.ELEMENTOS[info.elemento] then info.elemento = "Normal" end
	cacheInfo[id] = info
	return info
end

-- jeito de andar do monstro: anda | voa | nada | pula
function A.locomocao(id)
	local info = A.info(id)
	local l = info.cru and campo(info.cru, "locomocao", "Locomocao")
	if l then return l end
	if info.cru and campo(info.cru, "forma") == "voador" then return "voa" end
	local r = RES_POR_ID[id]
	if r and r.acc == "asas" then return "voa" end
	return "anda"
end

-- poder especial fora da batalha (ver Shared.Poderes)
local Poderes = require(script.Parent.Poderes)
function A.poder(id)
	local info = A.info(id)
	return Poderes.escolher(info.elemento, A.locomocao(id))
end

function A.existe(id)
	if M then return chamar(M.get, id) ~= nil end
	return RES_POR_ID[id] ~= nil
end

A.NIVEL_EVOLUCAO = (M and campo(M, "NIVEL_EVOLUCAO", "NivelEvolucao")) or Config.EVOLUCAO_PADRAO
A.ESTAGIO_MAX = (M and campo(M, "ESTAGIO_MAX", "EstagioMax")) or 3

function A.estagioPorNivel(nivel: number): number
	local e = 1
	for est = 2, A.ESTAGIO_MAX do
		local req = A.NIVEL_EVOLUCAO[est]
		if req and nivel >= req then e = est end
	end
	return e
end

function A.nome(id, estagio)
	if M and type(M.nome) == "function" then
		local n = chamar(M.nome, id, estagio or 1)
		if type(n) == "string" and n ~= "???" then return n end
	end
	local info = A.info(id)
	local n = info.nomesEstagio
	if type(n) == "table" then
		local v = n[estagio or 1]
		if type(v) == "table" then v = campo(v, "nome", "Nome") end
		if type(v) == "string" then return v end
	end
	local titulos = { "", " Turbo", " Supreme", " Legendary" }
	return info.nome .. (titulos[estagio or 1] or "")
end

function A.stats(id, nivel, estagio, brilhante)
	local s = M and chamar(M.statsNoNivel, id, nivel, estagio, brilhante)
	if type(s) == "table" then
		return {
			vida = campo(s, "vida", "hp", "Vida", "HP") or 100,
			ataque = campo(s, "ataque", "atk", "Ataque") or 10,
			defesa = campo(s, "defesa", "def", "Defesa") or 10,
			velocidade = campo(s, "velocidade", "vel", "Velocidade") or 50,
		}
	end
	local info = A.info(id)
	local m = (MULT_RARIDADE[info.raridade] or 1) * (1 + (estagio - 1) * 0.35) * (brilhante and 1.2 or 1)
	return {
		vida = math.floor((60 + nivel * 14) * m),
		ataque = math.floor((10 + nivel * 3) * m),
		defesa = math.floor((8 + nivel * 2.2) * m),
		velocidade = math.floor(40 + (info.raridade == "Comum" and 0 or 10) + nivel * 0.4),
	}
end

function A.porArea(area: string)
	local ids = {}
	for _, id in ipairs(A.lista()) do
		if A.info(id).area == area then table.insert(ids, id) end
	end
	return ids
end

function A.sortearSpawn(area: string, bonusRaro: number?)
	local id = M and chamar(M.sortearSpawn, area, bonusRaro or 1)
	if type(id) == "table" then id = campo(id, "id", "Id") end
	if type(id) == "string" then return id end
	local ids = A.porArea(area)
	if #ids == 0 then ids = A.lista() end
	local lista = {}
	for _, i in ipairs(ids) do
		local r = A.info(i).raridade
		local p = PESO_RARIDADE[r] or 10
		if r ~= "Comum" and bonusRaro then p *= bonusRaro end
		table.insert(lista, { id = i, peso = p })
	end
	local total = 0
	for _, it in ipairs(lista) do total += it.peso end
	local x = math.random() * total
	for _, it in ipairs(lista) do
		x -= it.peso
		if x <= 0 then return it.id end
	end
	return lista[1].id
end

function A.nivelSelvagem(area: string)
	local n = M and chamar(M.nivelSelvagem, area)
	if type(n) == "number" then return n end
	local okIlhas, Ilhas = pcall(require, Shared:FindFirstChild("Ilhas"))
	local base = (okIlhas and Ilhas.porId[area] and Ilhas.porId[area].nivel) or 1
	return base + math.random(0, 5)
end

function A.brilhante(sorte: number?)
	-- evento ao vivo "Shiny Rush": brilhantes mais comuns
	local okEv, Eventos = pcall(require, Shared:FindFirstChild("Eventos"))
	if okEv and Eventos and Eventos.mult then sorte = (sorte or 1) * Eventos.mult("brilhante") end
	local b = M and chamar(M.sortearBrilhante, sorte or 1)
	if type(b) == "boolean" then return b end
	return math.random() < Config.CHANCE_BRILHANTE * (sorte or 1)
end

-- habilidades (golpes) liberadas: { {nome, animacao, poder, elemento}, ... }
function A.golpes(id: string, estagio: number)
	local lista = M and chamar(M.habilidadesDisponiveis, id, estagio)
	local r = {}
	if type(lista) == "table" then
		for _, h in ipairs(lista) do
			if type(h) == "table" and (h.poder or 0) > 0 then
				table.insert(r, { nome = h.nome or h.id, animacao = h.animacao or "soco", poder = h.poder, elemento = h.elemento })
			end
		end
	end
	if #r == 0 then
		r = { { nome = "Pancada", animacao = "soco", poder = 30 }, { nome = "Investida", animacao = "investida", poder = 40 } }
	end
	return r
end

-- dificuldade do minigame de captura
-- retorna { pontos, tempo (por ponto), tamanho (px), minimo, alvos = {{parte, offset}}?, movem }
function A.captura(id: string, facil: boolean?)
	local info = A.info(id)
	local base = Config.CAPTURA_PADRAO[info.raridade] or Config.CAPTURA_PADRAO.Comum
	local c = { pontos = base.pontos, tempo = base.tempo, tamanho = base.tamanho, minimo = base.minimo }
	local d = M and chamar(M.pontosDeCaptura, id)
	if type(d) == "table" and type(d.quantidade) == "number" then
		-- formato do módulo Monstros: tempo total, tamanho relativo (1 = normal), erros permitidos
		local q = d.quantidade
		c.pontos = q
		c.tempo = math.clamp((d.tempo or 6) / q * 1.1, 0.7, 2.2)
		c.tamanho = math.floor(100 * (d.tamanho or 1))
		c.minimo = math.clamp(q - (d.erros or 1), math.ceil(q * 0.6), q)
		c.movem = d.movem
		if type(d.pontos) == "table" then c.alvos = d.pontos end
	elseif type(d) == "table" then
		c.pontos = campo(d, "pontos", "quantidade", "qtd", "alvos") or c.pontos
		c.tempo = campo(d, "tempo", "janela", "tempoPorPonto", "duracao") or c.tempo
		c.tamanho = campo(d, "tamanho", "raio", "size") or c.tamanho
		c.minimo = campo(d, "minimo", "acertosMinimos", "necessarios") or math.max(1, c.pontos - 1)
	elseif type(d) == "number" then
		c.pontos = d
		c.minimo = math.max(1, d - 1)
	end
	if type(c.pontos) == "table" then -- lista de pontos-alvo
		local n = #c.pontos
		c.pontos = n
		c.minimo = math.min(c.minimo, n)
	end
	if facil then
		c.tempo *= 1.35
		c.tamanho *= 1.3
	end
	return c
end

function A.vantagem(atk: string, def: string): number
	if M and type(M.vantagem) == "function" then
		local v = chamar(M.vantagem, atk, def)
		if type(v) == "number" then return v end
	end
	if VANTAGENS[atk] and VANTAGENS[atk][def] then return 1.5 end
	if VANTAGENS[def] and VANTAGENS[def][atk] then return 0.7 end
	return 1
end

---------------------------------------------------------------------
-- CHEFES
---------------------------------------------------------------------
local CHEFES_RESERVA = {
	Prado = { nome = "King Bucktooth", elemento = "Normal", cor = Color3.fromRGB(150, 40, 120), acc = "coroa" },
	Praia = { nome = "Speaker Crab", elemento = "Agua", cor = Color3.fromRGB(255, 90, 70), acc = "presas" },
	Floresta = { nome = "Gossip Tree", elemento = "Planta", cor = Color3.fromRGB(90, 60, 40), acc = "folhas" },
	Deserto = { nome = "Toast Pharaoh", elemento = "Terra", cor = Color3.fromRGB(240, 200, 90), acc = "coroa" },
	Pantano = { nome = "Big Yawning Frog", elemento = "Agua", cor = Color3.fromRGB(70, 130, 50), acc = "presas" },
	Gelo = { nome = "Crystal Yeti", elemento = "Gelo", cor = Color3.fromRGB(190, 230, 255), acc = "chifres" },
	Vulcao = { nome = "Lava Golem", elemento = "Fogo", cor = Color3.fromRGB(70, 35, 35), acc = "chamas" },
	Cidade = { nome = "Total Breakdown Robot", elemento = "Eletrico", cor = Color3.fromRGB(120, 130, 150), acc = "antena" },
	Abismo = { nome = "Shadow Eye", elemento = "Sombra", cor = Color3.fromRGB(35, 22, 60), acc = "cristais" },
	Ceu = { nome = "Smiling Devourer", elemento = "Fogo", cor = Color3.fromRGB(150, 15, 45), acc = "asas" },
}

-- retorna { id, nome, elemento, nivel, stats = {vida, ataque, defesa, velocidade}, recompensa = {moedas, gemas} }
function A.chefe(area: string)
	local ilhaNivel = 1
	local okIlhas, Ilhas = pcall(require, Shared:FindFirstChild("Ilhas"))
	if okIlhas and Ilhas.porId[area] then ilhaNivel = Ilhas.porId[area].nivel end
	local nivel = ilhaNivel + 8
	local d = M and chamar(M.chefeDaArea, area)
	if not d and BossData then
		d = chamar(BossData.porArea or BossData.get or BossData.getPorArea, area)
		if not d and type(BossData[area]) == "table" then d = BossData[area] end
		if not d and type(BossData.Chefes or BossData.lista) == "table" then
			for k, b in pairs(BossData.Chefes or BossData.lista) do
				if type(b) == "table" and campo(b, "area", "Area") == area then
					d = b
					d.id = d.id or k
					break
				end
			end
		end
	end
	local info = {}
	if type(d) == "table" then
		info.id = campo(d, "id", "Id") or ("Chefe_" .. area)
		info.nome = campo(d, "nome", "Nome") or info.id
		info.elemento = campo(d, "elemento", "Elemento") or "Normal"
		info.nivel = campo(d, "nivel", "Nivel") or nivel
		info.titulo = campo(d, "titulo")
		local st = campo(d, "stats", "status", "Stats")
		local vida = campo(st or d, "vida", "hp", "Vida")
		info.stats = {
			vida = vida or (900 + nivel * 120),
			ataque = campo(st or d, "ataque", "atk", "Ataque") or (25 + nivel * 5),
			defesa = campo(st or d, "defesa", "def", "Defesa") or (20 + nivel * 3),
			velocidade = campo(st or d, "velocidade", "vel", "Velocidade") or (M and 12 or 45),
		}
		info.cru = d
	else
		local r = CHEFES_RESERVA[area] or CHEFES_RESERVA.Prado
		info.id = "Chefe_" .. area
		info.nome = r.nome
		info.elemento = r.elemento
		info.nivel = nivel
		info.stats = { vida = 900 + nivel * 120, ataque = 25 + nivel * 5, defesa = 20 + nivel * 3, velocidade = 45 }
	end
	info.area = area
	info.recompensa = { moedas = math.floor(500 * 1.9 ^ (ilhaNivel / 6)), gemas = 10 + math.floor(ilhaNivel / 2) }
	local rec = type(d) == "table" and campo(d, "recompensas", "recompensa")
	if type(rec) == "table" then
		info.recompensa.moedas = rec.moedas or info.recompensa.moedas
		info.recompensa.gemas = rec.gemas or info.recompensa.gemas
		info.recompensa.drops = rec.drops
	end
	return info
end

---------------------------------------------------------------------
-- CONSTRUÇÃO DOS MODELOS
---------------------------------------------------------------------
local function prepararModelo(m: Model)
	if not m then return nil end
	local raiz = m.PrimaryPart or m:FindFirstChild("Raiz") or m:FindFirstChildWhichIsA("BasePart", true)
	if not raiz then return m end
	m.PrimaryPart = raiz
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = (p == raiz)
			p.CanCollide = false
			p.CanTouch = false
			p.Massless = true
		end
	end
	return m
end

local function bloco(pai, nome, tam, cor, material)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.Color = cor
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.Parent = pai
	return p
end

-- construtor de reserva: monstros quadradões feitos de blocos
local function construirReserva(r, estagio, cf, opts)
	local esc = (opts and opts.escala or 1) * (1 + (estagio - 1) * 0.3)
	local m = Instance.new("Model")
	m.Name = r.nome
	local raiz = bloco(m, "Raiz", Vector3.new(1, 1, 1) * esc, r.cor)
	raiz.Transparency = 1
	raiz.CFrame = cf
	m.PrimaryPart = raiz
	local cor, det = r.cor, r.det
	if opts and opts.brilhante then
		cor = cor:Lerp(Color3.fromRGB(255, 215, 80), 0.45)
	end
	local escuro = Color3.fromRGB(25, 20, 35)
	local function add(nome, tam, pos, c, mat, rot)
		local p = bloco(m, nome, tam * esc, c, mat)
		p.CFrame = cf * CFrame.new(pos * esc) * (rot or CFrame.identity)
		local j = Instance.new("Motor6D")
		j.Part0 = raiz
		j.Part1 = p
		j.C0 = raiz.CFrame:ToObjectSpace(p.CFrame)
		j.Name = nome
		j.Parent = raiz
		return p
	end
	add("Corpo", Vector3.new(3, 2.6, 2.4), Vector3.new(0, 2.1, 0), cor)
	add("Cabeca", Vector3.new(3.4, 3, 3), Vector3.new(0, 4.9, 0), cor)
	add("PernaE", Vector3.new(1, 1.2, 1.2), Vector3.new(-0.8, 0.6, 0), escuro)
	add("PernaD", Vector3.new(1, 1.2, 1.2), Vector3.new(0.8, 0.6, 0), escuro)
	add("BracoE", Vector3.new(0.8, 1.6, 0.8), Vector3.new(-1.95, 2.3, 0), cor)
	add("BracoD", Vector3.new(0.8, 1.6, 0.8), Vector3.new(1.95, 2.3, 0), cor)
	for _, lado in ipairs({ -1, 1 }) do
		add("Olho", Vector3.new(1.1, 1.2, 0.2), Vector3.new(lado * 0.8, 5.2, -1.55), Color3.new(1, 1, 1))
		add("Pupila", Vector3.new(0.5, 0.6, 0.2), Vector3.new(lado * 0.7, 5.1, -1.68), escuro)
	end
	add("Boca", Vector3.new(1.4, 0.3, 0.2), Vector3.new(0, 4, -1.55), escuro)
	local acc = r.acc
	if acc == "bigode" then
		add("Extra1", Vector3.new(2.2, 0.4, 0.3), Vector3.new(0, 4.4, -1.65), det)
	elseif acc == "antena" then
		add("Extra1", Vector3.new(0.25, 1.6, 0.25), Vector3.new(0, 7.2, 0), escuro)
		add("Extra2", Vector3.new(0.7, 0.7, 0.7), Vector3.new(0, 8.2, 0), det, Enum.Material.Neon)
	elseif acc == "asas" then
		add("Extra1", Vector3.new(0.3, 2, 2.6), Vector3.new(-2, 3.2, 1), det, nil, CFrame.Angles(0, 0, 0.5))
		add("Extra2", Vector3.new(0.3, 2, 2.6), Vector3.new(2, 3.2, 1), det, nil, CFrame.Angles(0, 0, -0.5))
	elseif acc == "oculos" then
		add("Extra1", Vector3.new(3, 0.8, 0.25), Vector3.new(0, 5.2, -1.75), escuro)
		add("Extra2", Vector3.new(1.6, 0.8, 1.6), Vector3.new(0, 6.8, 0), det)
	elseif acc == "chapeu" then
		add("Extra1", Vector3.new(4.2, 0.3, 4.2), Vector3.new(0, 6.5, 0), det)
		add("Extra2", Vector3.new(2.6, 1.4, 2.6), Vector3.new(0, 7.3, 0), det)
	elseif acc == "folhas" then
		for i = -1, 1 do
			add("Extra" .. (i + 2), Vector3.new(0.5, 2.2, 0.5), Vector3.new(i * 0.9, 7.3, 0), det, nil, CFrame.Angles(0, 0, -i * 0.35))
		end
	elseif acc == "espinhos" then
		for i = 1, 4 do
			add("Extra" .. i, Vector3.new(0.25, 0.25, 0.8), Vector3.new((i - 2.5) * 0.8, 5 + (i % 2) * 0.8, -1.7), det)
		end
	elseif acc == "chamas" then
		for i = -1, 1 do
			add("Extra" .. (i + 2), Vector3.new(0.8, 1.4 + (i == 0 and 0.8 or 0), 0.8), Vector3.new(i * 1, 7.1, 0), det, Enum.Material.Neon)
		end
	elseif acc == "rodas" then
		add("Extra1", Vector3.new(3.4, 0.3, 1.4), Vector3.new(0, 0.1, 0), det)
	elseif acc == "gorro" then
		add("Extra1", Vector3.new(3.6, 1.2, 3.2), Vector3.new(0, 6.8, 0), det)
		add("Extra2", Vector3.new(0.8, 0.8, 0.8), Vector3.new(0, 7.8, 0.6), Color3.new(1, 1, 1))
	elseif acc == "chifres" then
		add("Extra1", Vector3.new(0.6, 1.8, 0.6), Vector3.new(-1.3, 7, 0), det, nil, CFrame.Angles(0, 0, 0.4))
		add("Extra2", Vector3.new(0.6, 1.8, 0.6), Vector3.new(1.3, 7, 0), det, nil, CFrame.Angles(0, 0, -0.4))
	elseif acc == "presas" then
		add("Extra1", Vector3.new(0.4, 0.8, 0.3), Vector3.new(-0.5, 3.7, -1.65), det)
		add("Extra2", Vector3.new(0.4, 0.8, 0.3), Vector3.new(0.5, 3.7, -1.65), det)
	elseif acc == "cristais" then
		for i = -1, 1 do
			add("Extra" .. (i + 2), Vector3.new(0.7, 2 - math.abs(i) * 0.5, 0.7), Vector3.new(i * 1.2, 7.2, 0), det, Enum.Material.Neon, CFrame.Angles(0, 0.78, 0))
		end
	elseif acc == "coroa" then
		add("Extra1", Vector3.new(3.6, 0.8, 3.6), Vector3.new(0, 6.8, 0), Color3.fromRGB(255, 205, 70), Enum.Material.Neon)
	end
	if estagio >= 2 then
		add("ExtraEstagio2", Vector3.new(3.6, 0.5, 2.8), Vector3.new(0, 3.3, 0), det)
	end
	if estagio >= 3 then
		add("ExtraCoroa", Vector3.new(2.2, 0.6, 2.2), Vector3.new(0, 6.7, 0), Color3.fromRGB(255, 215, 60), Enum.Material.Neon)
		local luz = Instance.new("PointLight")
		luz.Color = det
		luz.Range = 10
		luz.Parent = raiz
	end
	if opts and opts.brilhante then
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Rate = 6
		pe.Lifetime = NumberRange.new(0.8, 1.2)
		pe.Size = NumberSequence.new(0.6, 0)
		pe.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120))
		pe.Parent = raiz
	end
	m:SetAttribute("Altura", 8.5 * esc)
	return m
end

-- coloca o modelo com os "pés" exatamente na altura do cframe pedido
function A._finalizar(m, cf)
	m = prepararModelo(m)
	if m and m.PrimaryPart then
		m:PivotTo(cf)
		local bbCf, tam = m:GetBoundingBox()
		local fundo = bbCf.Position.Y - tam.Y / 2
		local ajuste = cf.Position.Y - fundo
		if math.abs(ajuste) > 0.05 then
			m:PivotTo(cf + Vector3.new(0, ajuste, 0))
		end
		if not m:GetAttribute("Altura") then
			m:SetAttribute("Altura", tam.Y)
		end
	end
	return m
end

function A.construir(id: string, estagio: number, cf: CFrame, opts)
	opts = opts or {}
	local m
	if Builder and type(Builder.build) == "function" then
		m = chamar(Builder.build, id, estagio, cf, opts)
	end
	if not m then
		m = construirReserva(RES_POR_ID[id] or RESERVA[1], estagio or 1, cf, opts)
	end
	return A._finalizar(m, cf)
end

function A.construirChefe(area: string, cf: CFrame)
	local info = A.chefe(area)
	local m
	if BossBuilder and type(BossBuilder.build) == "function" then
		m = chamar(BossBuilder.build, info.id, cf, {})
	end
	if not m then
		local r = CHEFES_RESERVA[area] or CHEFES_RESERVA.Prado
		m = construirReserva({ nome = r.nome, cor = r.cor, det = Color3.fromRGB(255, 220, 80), acc = r.acc }, 3, cf, { escala = 2.2 })
	end
	return A._finalizar(m, cf)
end

---------------------------------------------------------------------
-- ANIMAÇÕES (usa o MonsterAnimator da thread de animações se existir)
---------------------------------------------------------------------
local Reserva = {}
Reserva.__index = Reserva

function Reserva.new(model)
	local self = setmetatable({}, Reserva)
	self.model = model
	self.raiz = model.PrimaryPart
	self.base = self.raiz and self.raiz.CFrame
	return self
end
function Reserva:_tween(cf, t, estilo, dir)
	if not self.raiz or not self.raiz.Parent then return end
	local tw = TweenService:Create(self.raiz, TweenInfo.new(t, estilo or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), { CFrame = cf })
	tw:Play()
	tw.Completed:Wait()
end
function Reserva:PlayIdle()
	self:StopLoop()
	local token = {}
	self.loop = token
	task.spawn(function()
		while self.loop == token and self.raiz and self.raiz.Parent do
			self.base = self.base or self.raiz.CFrame
			self:_tween(self.base * CFrame.new(0, 0.5, 0), 0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			if self.loop ~= token then break end
			self:_tween(self.base, 0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		end
	end)
end
function Reserva:PlayWalk() self:PlayIdle() end
function Reserva:StopLoop() self.loop = nil end
function Reserva:Attack(kind, alvo, opts)
	if opts and opts.onImpact then task.delay(0.3, opts.onImpact) end
	self:StopLoop()
	local base = self.base or self.raiz.CFrame
	local alvoPos = alvo and alvo.PrimaryPart and alvo.PrimaryPart.Position or (base * CFrame.new(0, 0, -6)).Position
	local dir = (alvoPos - base.Position) * Vector3.new(1, 0, 1)
	local perto = base + dir * 0.6
	if kind == "Slam" then
		self:_tween(base * CFrame.new(0, 8, 0), 0.25)
		self:_tween(perto, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	elseif kind == "Spin" then
		self:_tween(perto * CFrame.Angles(0, math.pi, 0), 0.18)
		self:_tween(perto * CFrame.Angles(0, math.pi * 2, 0), 0.18)
	else
		self:_tween(base * CFrame.new(0, 0, 1.5), 0.1)
		self:_tween(perto, 0.12)
	end
	self:_tween(base, 0.25)
	self:PlayIdle()
end
function Reserva:Hit()
	if not self.raiz then return end
	local h = Instance.new("Highlight")
	h.FillColor = Color3.new(1, 1, 1)
	h.FillTransparency = 0.2
	h.OutlineTransparency = 1
	h.Parent = self.model
	game:GetService("Debris"):AddItem(h, 0.12)
	local base = self.base or self.raiz.CFrame
	for i = 1, 3 do
		self.raiz.CFrame = base * CFrame.new((i % 2 == 0 and 1 or -1) * 0.4, 0, 0)
		task.wait(0.04)
	end
	self.raiz.CFrame = base
end
function Reserva:Faint()
	self:StopLoop()
	local base = self.base or self.raiz.CFrame
	self:_tween(base * CFrame.new(0, -1, 0) * CFrame.Angles(0, 0, math.rad(90)), 0.5, Enum.EasingStyle.Bounce)
end
function Reserva:Evolve()
	self:StopLoop()
	local base = self.base or self.raiz.CFrame
	for i = 1, 6 do
		self:_tween(base * CFrame.new(0, 2, 0) * CFrame.Angles(0, math.pi * i / 3, 0), 0.12, Enum.EasingStyle.Linear)
	end
	self:_tween(base, 0.2)
end
function Reserva:CaptureWobble(sucesso)
	self:StopLoop()
	local base = self.base or self.raiz.CFrame
	for _ = 1, 3 do
		self:_tween(base * CFrame.Angles(0, 0, 0.3), 0.12)
		self:_tween(base * CFrame.Angles(0, 0, -0.3), 0.12)
	end
	self:_tween(base, 0.1)
end
function Reserva:Destroy() self.loop = nil end
function Reserva:SetBase(cf) self.base = cf end

function A.animador(model)
	if Animator and type(Animator.new) == "function" then
		local ok, inst = pcall(Animator.new, model)
		if ok and inst then
			-- garante que os métodos existam mesmo se a versão do animador for diferente
			local reserva = Reserva.new(model)
			local wrapper = {}
			-- Attack com callback no momento do golpe
			function wrapper:Attack(kind, alvo, opts)
				local ok2, r = pcall(inst.Attack, inst, kind, alvo, opts)
				if not ok2 then
					warn("[Animator] " .. tostring(r))
					if opts and opts.onImpact then task.delay(0.3, opts.onImpact) end
				end
				return r
			end
			return setmetatable(wrapper, {
				__index = function(_, k)
					local f = inst[k]
					if type(f) == "function" then
						return function(_, ...)
							local ok2, r = pcall(f, inst, ...)
							if not ok2 then warn("[Animator] " .. tostring(r)) end
							return r
						end
					end
					local fr = reserva[k]
					if type(fr) == "function" then
						return function(_, ...) return fr(reserva, ...) end
					end
					return fr
				end,
			})
		end
	end
	return Reserva.new(model)
end

-- reação do monstro a cada clique do minigame ("perfeito" / "bom" / "errou")
function A.efeitoCapturaClique(modelo, qualidade, pos)
	if not Animator or not modelo then return end
	local ok, inst = pcall(function() return (Animator.get and Animator.get(modelo)) or Animator.new(modelo) end)
	if ok and inst and inst.ClickReact then
		pcall(inst.ClickReact, inst, qualidade, pos)
	end
end

return A
