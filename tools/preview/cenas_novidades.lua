-- Prévias de: ilhas com cara própria (cores, relevo), barcos novos, mobs novos e mobs mais bonitos
-- Uso: python3 tools/preview/cena.py tools/preview/cenas_novidades.lua /tmp/nov.json
--      node tools/preview/render.js /tmp/nov.json docs/previa-novidades 2
local Mapa = require(SRC.server.Servicos.Mapa)
local Ilhas = require(SRC.shared.Ilhas)
local Barcos = require(SRC.shared.Barcos)
local Identidade = require(SRC.shared.IdentidadeIlhas)
local Builder = require(SRC.shared.Monstros.MonsterBuilder)
local Data = require(SRC.shared.Monstros.MonsterData)
local Extras = require(SRC.shared.Monstros.MonstrosExtras)
local ang = CFrame.Angles

local function hex(c) return string.format("#%02x%02x%02x", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255)) end

CENAS = {}
local SO = rawget(_G, "SO") -- SO="ilhas" / "barcos" / "mobs" para gerar só uma parte

local CEUS = { Vulcao = "vulcao", Gelo = "gelo", Cidade = "cidade", Abismo = "abismo", Pantano = "pantano", Deserto = "deserto", Doce = "doce", Pirata = "pirata" }
local RELEVO_TXT = { colinas = "colinas redondas", dunas = "dunas baixas e rochas de arenito", morros = "morros altos e cheios", baixada = "baixada com montinhos de lama",
	mesas = "dunas compridas e mesas de cânion", rochedos = "rochedos pontudos de basalto", picos = "picos de gelo em degraus", plano = "chão reto com praças",
	fendas = "fendas fundas no chão", falesias = "falésias de pedra na beira", gotinhas = "gotinhas de bala de goma" }
local CLIMA_TXT = { petalas = "pétalas", brisa = "brisa do mar", folhas = "folhas caindo", vagalumes = "vagalumes", areia = "vento de areia", brasas = "brasas subindo",
	neve = "neve", neon = "chuva neon", pixels = "pixels flutuando", confete = "confete doce" }

if not SO or SO == "ilhas" then
	for _, id in ipairs({ "Prado", "Praia", "Floresta", "Pantano", "Deserto", "Vulcao", "Gelo", "Cidade", "Abismo", "Pirata", "Doce" }) do
		local ilha = Ilhas.porId[id]
		local idt = Identidade.get(id)
		table.insert(CENAS, { nome = "ilha-" .. id, titulo = ilha.icone .. " " .. ilha.nome, grupo = "ilhas",
			sub = "Relevo: " .. (RELEVO_TXT[idt.relevo] or idt.relevo) .. " · clima: " .. (CLIMA_TXT[idt.clima] or "-"),
			chao = "agua", agua = idt.agua and hex(idt.agua) or nil, ceu = CEUS[id] or "dia", contorno = false,
			camera = { largura = 1600, altura = 1000, yaw = 30, alt = 38, margem = 0.95 },
			montar = function(pai) Mapa._previa(pai, { id }) end })
	end
end

if not SO or SO == "barcos" then
	table.insert(CENAS, { nome = "barco-perto", titulo = "Barco novo (Praia do Chinelo)", sub = "Casco em degraus, proa em escada, vela listrada, timão, canhõezinhos e lanternas",
		grupo = "barcos-perto", chao = "agua", agua = "#2ec8d2", camera = { largura = 1400, altura = 900, yaw = 215, alt = 18 },
		montar = function(pai) Barcos.construir(CFrame.new(0, 0.4, 0), { tema = "Praia", ancorado = true }).Parent = pai end })
	table.insert(CENAS, { nome = "barco-vip", titulo = "Barco VIP", sub = "Dourado com vela roxa e coroa no emblema",
		grupo = "barcos-perto", chao = "agua", camera = { largura = 1400, altura = 900, yaw = 140, alt = 16 },
		montar = function(pai) Barcos.construir(CFrame.new(0, 0.4, 0), { vip = true, ancorado = true }).Parent = pai end })
	local ordem = { "Prado", "Praia", "Floresta", "Pantano", "Deserto", "Vulcao", "Gelo", "Cidade", "Ceu", "Abismo", "Lua", "Nebulosa", "Pirata", "Doce" }
	for _, id in ipairs(ordem) do
		local ilha = Ilhas.porId[id]
		table.insert(CENAS, { nome = "barco-" .. id, titulo = ilha.icone .. " Barco de " .. ilha.nome, sub = "Cores da ilha", grupo = "barcos",
			chao = "agua", camera = { largura = 700, altura = 520, yaw = 220, alt = 20 },
			montar = function(pai) Barcos.construir(CFrame.new(0, 0.4, 0), { tema = id, ancorado = true }).Parent = pai end })
	end
end

if not SO or SO == "mobs" then
	for _, m in ipairs(Extras.LISTA) do
		table.insert(CENAS, { nome = "mob-" .. m.id, titulo = m.nomes[1] .. " → " .. m.nomes[3], sub = m.area .. " · " .. m.raridade .. " · " .. m.elemento,
			grupo = "mobs-novos", camera = { largura = 900, altura = 460, yaw = 58, alt = 8 },
			montar = function(pai)
				local x = 10
				for est = 1, 3 do
					Builder.build(m.id, est, CFrame.new(x, 0, x * 0.35) * ang(0, math.rad(-35), 0), { pai = pai, semAura = true })
					x = x - 10
				end
			end })
	end
	-- antes e depois (mesmo monstro sem e com a leva de beleza)
	for _, id in ipairs({ "Vaquinha", "Esquilo", "Jacare", "Urso", "Camelo", "LavaGato" }) do
		local m = Data.LISTA_POR_ID and Data.LISTA_POR_ID[id]
		if not m then for _, x in ipairs(Data.LISTA) do if x.id == id then m = x end end end
		if m then
			table.insert(CENAS, { nome = "antes-depois-" .. id, titulo = m.nomes[2] .. ": antes × depois", sub = "Esquerda: como era · Direita: pelagem, topete e brilho novos",
				grupo = "mobs-antes-depois", camera = { largura = 900, altura = 460, yaw = 58, alt = 8 },
				montar = function(pai)
					Builder.build(id, 2, CFrame.new(7, 0, 2.45) * ang(0, math.rad(-35), 0), { pai = pai, semAura = true, beleza = false })
					Builder.build(id, 2, CFrame.new(-7, 0, -2.45) * ang(0, math.rad(-35), 0), { pai = pai, semAura = true })
				end })
		end
	end
end

local NPCs = require(SRC.shared.NPCs)
if not SO or SO == "npcs" then
	for _, n in ipairs(NPCs.LISTA) do
		table.insert(CENAS, { nome = "npc-" .. n.id, titulo = n.nome, sub = "Antes (esq.) × depois (dir.)", grupo = "npcs",
			camera = { largura = 700, altura = 560, yaw = 25, alt = 8 },
			montar = function(pai)
				NPCs.build(n.id, CFrame.new(2.6, 0, 0), { pai = pai, acabamento = false })
				NPCs.build(n.id, CFrame.new(-2.6, 0, 0), { pai = pai })
			end })
	end
end

if not SO or SO == "lugares" then
	-- porto do Prado: arco de boas-vindas e barco ancorado com as cores da ilha
	table.insert(CENAS, { nome = "porto-Prado", titulo = "Porto novo (Prado)", sub = "Arco de boas-vindas com o nome da ilha e um barco ancorado com as cores dela",
		grupo = "lugares", chao = "agua", camera = { largura = 1600, altura = 1000, yaw = 140, alt = 22, dist = 120 },
		montar = function(pai, cena)
			Mapa._previa(pai, { "Prado" })
			local p = Mapa.dados.Prado.porto.cf.Position
			cena.camera.alvo = { p.X, p.Y + 4, p.Z }
		end })
	table.insert(CENAS, { nome = "porto-Doce", titulo = "Porto novo (Vale Brigadeiro)", sub = "Cada porto tem o barco e o arco na cor da ilha",
		grupo = "lugares", chao = "agua", agua = "#ffa0c8", ceu = "doce", camera = { largura = 1600, altura = 1000, yaw = 140, alt = 22, dist = 120 },
		montar = function(pai, cena)
			Mapa._previa(pai, { "Doce" })
			local p = Mapa.dados.Doce.porto.cf.Position
			cena.camera.alvo = { p.X, p.Y + 4, p.Z }
		end })
	table.insert(CENAS, { nome = "treinador-mascote", titulo = "Treinadores com mascote", sub = "Cada treinador agora tem um monstrinho da ilha do lado",
		grupo = "lugares", chao = "agua", camera = { largura = 1600, altura = 1000, yaw = 0, alt = 12, dist = 28 },
		montar = function(pai, cena)
			Mapa._previa(pai, { "Praia" })
			local t = Mapa.dados.Praia.treinadores[1].cf.Position
			cena.camera.alvo = { t.X, t.Y + 3, t.Z }
		end })
end
