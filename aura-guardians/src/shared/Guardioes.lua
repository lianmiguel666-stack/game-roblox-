-- Guardioes.lua (ReplicatedStorage.Shared.Guardioes)
-- Os 12 guardiões originais do jogo. Cada um tem visual e poderes próprios.
-- Teclas: Clique = soco, Z = rajada de socos, E e R = poderes, F = ULTIMATE, Q = chamar/guardar.
--
-- Tipos de poder (o servidor sabe fazer cada um, veja Servicos/Combate.lua):
--   projetil  : atira (qtd, espalhar, vel, alcance, raio, efeito)
--   area      : explosão em volta de você ou na frente (raio, frente, empurrao, efeito, ticks)
--   investida : avança batendo em quem estiver no caminho (dist, raio)
--   feixe     : raio reto (alcance, largura, ticks)
--   teleporte : aparece atrás do inimigo mais perto e bate (alcance)
--   escudo    : barreira que reduz o dano (reducao 0..1, duracao)
--   cura      : cura você (e amigos perto) em % da vida (cura, raio)
--   voltar    : volta o tempo: você volta para onde estava e com a vida de 3 s atrás
--   parar     : para o tempo de todo mundo em volta (raio, duracao)
--   puxar     : buraco/redemoinho que puxa e machuca (raio, duracao)
--   chuva     : chuva de meteoros/raios onde você mira (raio, qtd, duracao)
--   veloz     : fica mais rápido (mult, duracao)
-- Efeitos: queimar, lento, atordoar.
-- 'dano' é por acerto (em área com ticks, cada tick dá esse dano). Cresce com Strength e raridade.

local G = {}

G.LISTA = {
	{
		id = "EmberKnight", nome = "Ember Knight", raridade = "Comum", estilo = "cavaleiro",
		cor = Color3.fromRGB(200, 70, 40), corAura = Color3.fromRGB(255, 140, 40),
		desc = "A burning knight that never stops swinging.",
		golpe = 10,
		E = { nome = "Flame Fist", tipo = "projetil", cd = 5, dano = 28, vel = 80, alcance = 70, raio = 3, efeito = "queimar" },
		R = { nome = "Blaze Ring", tipo = "area", cd = 9, dano = 35, raio = 14, efeito = "queimar", empurrao = 30 },
		F = { nome = "Inferno Rush", tipo = "investida", cd = 0, dano = 140, dist = 55, raio = 8, efeito = "queimar" },
	},
	{
		id = "StoneGolem", nome = "Stone Golem", raridade = "Comum", estilo = "golem",
		cor = Color3.fromRGB(130, 105, 85), corAura = Color3.fromRGB(230, 180, 110),
		desc = "Slow, heavy and very hard to knock down.",
		golpe = 12,
		E = { nome = "Ground Slam", tipo = "area", cd = 7, dano = 32, raio = 14, empurrao = 45, efeito = "atordoar" },
		R = { nome = "Pebble Guard", tipo = "escudo", cd = 14, reducao = 0.45, duracao = 5 },
		F = { nome = "Earthquake", tipo = "area", cd = 0, dano = 60, raio = 28, empurrao = 70, efeito = "atordoar", ticks = 3 },
	},
	{
		id = "GaleSprite", nome = "Gale Sprite", raridade = "Comum", estilo = "fada",
		cor = Color3.fromRGB(120, 230, 170), corAura = Color3.fromRGB(200, 255, 230),
		desc = "A tiny spirit of the wind. Fast and slippery.",
		golpe = 9,
		E = { nome = "Gust Dash", tipo = "investida", cd = 4, dano = 20, dist = 35, raio = 6 },
		R = { nome = "Wind Blades", tipo = "projetil", cd = 7, dano = 18, vel = 95, alcance = 75, raio = 3, qtd = 3, espalhar = 14 },
		F = { nome = "Cyclone", tipo = "puxar", cd = 0, dano = 30, raio = 24, duracao = 3.5, frente = 0 },
	},
	{
		id = "FrostWarden", nome = "Frost Warden", raridade = "Raro", estilo = "guerreiro",
		cor = Color3.fromRGB(110, 180, 230), corAura = Color3.fromRGB(190, 240, 255),
		desc = "Guardian of the frozen gate. Everything it hits slows down.",
		golpe = 11,
		E = { nome = "Ice Lance", tipo = "projetil", cd = 5, dano = 34, vel = 100, alcance = 85, raio = 3, efeito = "lento" },
		R = { nome = "Frozen Ground", tipo = "area", cd = 10, dano = 15, raio = 18, efeito = "lento", ticks = 2 },
		F = { nome = "Absolute Zero", tipo = "area", cd = 0, dano = 90, raio = 24, efeito = "atordoar", ticks = 2 },
	},
	{
		id = "VoltFang", nome = "Volt Fang", raridade = "Raro", estilo = "fera",
		cor = Color3.fromRGB(255, 210, 50), corAura = Color3.fromRGB(255, 250, 150),
		desc = "A lightning wolf spirit that strikes before you blink.",
		golpe = 11,
		E = { nome = "Thunder Dash", tipo = "investida", cd = 5, dano = 30, dist = 40, raio = 7, efeito = "atordoar" },
		R = { nome = "Chain Spark", tipo = "projetil", cd = 6, dano = 22, vel = 140, alcance = 90, raio = 3, qtd = 2, espalhar = 8 },
		F = { nome = "Storm Call", tipo = "chuva", cd = 0, dano = 60, raio = 22, qtd = 10, duracao = 3, efeito = "atordoar" },
	},
	{
		id = "ShadeStalker", nome = "Shade Stalker", raridade = "Raro", estilo = "ninja",
		cor = Color3.fromRGB(70, 40, 110), corAura = Color3.fromRGB(170, 90, 255),
		desc = "It hides in your shadow and appears behind your enemy.",
		golpe = 12,
		E = { nome = "Shadow Step", tipo = "teleporte", cd = 6, dano = 40, alcance = 45 },
		R = { nome = "Night Veil", tipo = "veloz", cd = 12, mult = 1.6, duracao = 5 },
		F = { nome = "Thousand Cuts", tipo = "area", cd = 0, dano = 40, raio = 16, ticks = 6 },
	},
	{
		id = "TideOracle", nome = "Tide Oracle", raridade = "Epico", estilo = "mago",
		cor = Color3.fromRGB(40, 170, 180), corAura = Color3.fromRGB(120, 255, 240),
		desc = "Speaks with the ocean. Heals friends and drowns enemies.",
		golpe = 12,
		E = { nome = "Water Bullets", tipo = "projetil", cd = 5, dano = 16, vel = 110, alcance = 80, raio = 2.5, qtd = 5, espalhar = 22 },
		R = { nome = "Healing Spring", tipo = "cura", cd = 15, cura = 0.35, raio = 22 },
		F = { nome = "Tsunami", tipo = "feixe", cd = 0, dano = 200, alcance = 75, largura = 14, empurrao = 90 },
	},
	{
		id = "IronColossus", nome = "Iron Colossus", raridade = "Epico", estilo = "golem",
		cor = Color3.fromRGB(120, 125, 140), corAura = Color3.fromRGB(255, 120, 60),
		desc = "A walking fortress. Its punches shake the ground.",
		golpe = 15,
		E = { nome = "Hammer Drop", tipo = "area", cd = 7, dano = 55, raio = 10, frente = 9, efeito = "atordoar", empurrao = 35 },
		R = { nome = "Iron Skin", tipo = "escudo", cd = 15, reducao = 0.65, duracao = 4 },
		F = { nome = "Titan Breaker", tipo = "area", cd = 0, dano = 260, raio = 30, empurrao = 110 },
	},
	{
		id = "ClockworkSage", nome = "Clockwork Sage", raridade = "Lendario", estilo = "relogio",
		cor = Color3.fromRGB(200, 160, 70), corAura = Color3.fromRGB(255, 230, 140),
		desc = "Made of golden gears. It can stop the clock for a few seconds.",
		golpe = 13,
		E = { nome = "Gear Storm", tipo = "projetil", cd = 5, dano = 24, vel = 100, alcance = 80, raio = 3, qtd = 4, espalhar = 18 },
		R = { nome = "Rewind", tipo = "voltar", cd = 18 },
		F = { nome = "Time Freeze", tipo = "parar", cd = 0, raio = 50, duracao = 4.5 },
	},
	{
		id = "StarWeaver", nome = "Star Weaver", raridade = "Lendario", estilo = "celestial",
		cor = Color3.fromRGB(40, 50, 140), corAura = Color3.fromRGB(150, 190, 255),
		desc = "Sews the night sky together. Calls down falling stars.",
		golpe = 13,
		E = { nome = "Star Bolt", tipo = "projetil", cd = 4, dano = 45, vel = 130, alcance = 95, raio = 4.5 },
		R = { nome = "Gravity Well", tipo = "puxar", cd = 11, dano = 20, raio = 18, duracao = 2.5, frente = 18 },
		F = { nome = "Meteor Shower", tipo = "chuva", cd = 0, dano = 110, raio = 30, qtd = 14, duracao = 3.5 },
	},
	{
		id = "VoidMonarch", nome = "Void Monarch", raridade = "Mitico", estilo = "rei",
		cor = Color3.fromRGB(30, 15, 45), corAura = Color3.fromRGB(255, 50, 200),
		desc = "Ruler of the empty space between stars.",
		golpe = 16,
		E = { nome = "Void Spear", tipo = "feixe", cd = 5, dano = 70, alcance = 80, largura = 5 },
		R = { nome = "Rift Step", tipo = "teleporte", cd = 7, dano = 60, alcance = 60 },
		F = { nome = "Event Horizon", tipo = "puxar", cd = 0, dano = 90, raio = 36, duracao = 4, frente = 14 },
	},
	{
		id = "PrismSeraph", nome = "Prism Seraph", raridade = "Mitico", estilo = "anjo",
		cor = Color3.fromRGB(245, 245, 255), corAura = Color3.fromRGB(255, 200, 255),
		desc = "A six-winged spirit of pure light. Heals and judges.",
		golpe = 15,
		E = { nome = "Prism Beam", tipo = "feixe", cd = 5, dano = 65, alcance = 85, largura = 6, ticks = 2 },
		R = { nome = "Sanctuary", tipo = "cura", cd = 16, cura = 0.6, raio = 26, escudo = 0.3, duracao = 4 },
		F = { nome = "Judgement Light", tipo = "chuva", cd = 0, dano = 160, raio = 26, qtd = 12, duracao = 3 },
	},
}

-- Rajada de socos (tecla Z) igual para todos, muda só a força (golpe do guardião).
G.RAJADA = { nome = "Barrage", cd = 8, duracao = 1.6, intervalo = 0.1, alcance = 9, mult = 0.45 }
G.SOCO = { intervalo = 0.38, alcance = 8, combo = 4, multForte = 2.2 }

G.POR_ID = {}
for i, g in ipairs(G.LISTA) do
	g.ordem = i
	G.POR_ID[g.id] = g
end

function G.get(id)
	return G.POR_ID[id]
end

return G
