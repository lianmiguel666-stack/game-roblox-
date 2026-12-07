-- Poderes.lua (ReplicatedStorage.Shared.Poderes)
-- Poderes especiais dos monstros FORA da batalha. Cada monstro da equipe anda ao lado
-- do jogador e empresta um poder que combina com o elemento ou o jeito de andar dele.
--
--   Poderes.LISTA[id]                    -- dados do poder (nome, ícone, cor, texto...)
--   Poderes.ORDEM                         -- ordem dos botões na barra
--   Poderes.escolher(elemento, locomocao) -- id do poder de um monstro
--   Poderes.valores(id, estagio)          -- { duracao, recarga, forca } já ajustados pelo estágio
--
-- Quanto mais evoluído o monstro (estágio 1, 2 ou 3), mais forte e mais longo o poder.

local Poderes = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

-- duracao/recarga em segundos: { estágio 1, estágio 2, estágio 3 }. duracao 0 = poder instantâneo.
Poderes.LISTA = {
	Voo = {
		nome = "Flying Ride", icone = "🪽", cor = rgb(140, 200, 255),
		texto = "Your monster picks you up and flies! Walk to move, Space goes up and Ctrl goes down.",
		duracao = { 8, 13, 20 }, recarga = { 25, 22, 18 }, forca = { 1, 1.25, 1.55 },
	},
	Gelo = {
		nome = "Ice Path", icone = "❄️", cor = rgb(170, 235, 255),
		texto = "Freezes the water under your feet. You can walk on the sea!",
		duracao = { 12, 20, 32 }, recarga = { 20, 18, 15 }, forca = { 1, 1.3, 1.6 },
	},
	Nado = {
		nome = "Turbo Swim", icone = "🌊", cor = rgb(60, 160, 255),
		texto = "You swim way faster and leap when you leave the water.",
		duracao = { 15, 25, 40 }, recarga = { 15, 13, 10 }, forca = { 1, 1.3, 1.6 },
	},
	Jato = {
		nome = "Fire Jet", icone = "🔥", cor = rgb(255, 120, 40),
		texto = "A fire rocket launches you forward and up.",
		duracao = { 0, 0, 0 }, recarga = { 10, 8, 6 }, forca = { 1, 1.25, 1.5 },
	},
	Lanterna = {
		nome = "Electric Lantern", icone = "💡", cor = rgb(255, 235, 90),
		texto = "A bright light around you. Perfect for the dark Abyss!",
		duracao = { 40, 60, 90 }, recarga = { 15, 12, 10 }, forca = { 1, 1.35, 1.7 },
	},
	QuebraTudo = {
		nome = "Smash-All", icone = "⛏️", cor = rgb(200, 150, 90),
		texto = "Your brush (break mode) breaks many blocks at once and hits faster.",
		duracao = { 15, 22, 32 }, recarga = { 30, 26, 22 }, forca = { 1, 1.5, 2 },
	},
	Mola = {
		nome = "Spring Mushroom", icone = "🍄", cor = rgb(120, 220, 100),
		texto = "Grows a giant mushroom that bounces you sky high.",
		duracao = { 0, 0, 0 }, recarga = { 12, 10, 8 }, forca = { 1, 1.25, 1.5 },
	},
	Sombra = {
		nome = "Shadow Step", icone = "🌑", cor = rgb(170, 110, 255),
		texto = "You vanish in smoke and pop up a few steps ahead.",
		duracao = { 0, 0, 0 }, recarga = { 7, 6, 4 }, forca = { 1, 1.3, 1.6 },
	},
	Pulo = {
		nome = "Giant Jump", icone = "🦘", cor = rgb(255, 170, 210),
		texto = "Your jumps get way higher for a while.",
		duracao = { 15, 22, 32 }, recarga = { 18, 15, 12 }, forca = { 1, 1.25, 1.5 },
	},
}

Poderes.ORDEM = { "Voo", "Gelo", "Nado", "Jato", "Lanterna", "QuebraTudo", "Mola", "Sombra", "Pulo" }

local POR_ELEMENTO = {
	Gelo = "Gelo",
	Agua = "Nado",
	Fogo = "Jato",
	Eletrico = "Lanterna",
	Terra = "QuebraTudo",
	Planta = "Mola",
	Sombra = "Sombra",
	Normal = "Pulo",
}

-- Gelo sempre congela a água (mesmo se o monstro voar). Depois vem o jeito de andar:
-- quem voa dá carona voando, quem nada dá o nado turbo. O resto segue o elemento.
function Poderes.escolher(elemento, locomocao)
	if elemento == "Gelo" then return "Gelo" end
	if locomocao == "voa" then return "Voo" end
	if locomocao == "nada" then return "Nado" end
	return POR_ELEMENTO[elemento] or "Pulo"
end

function Poderes.valores(id, estagio)
	local d = Poderes.LISTA[id]
	if not d then return nil end
	local e = math.clamp(math.floor(tonumber(estagio) or 1), 1, 3)
	return { duracao = d.duracao[e], recarga = d.recarga[e], forca = d.forca[e] }
end

-- texto curto para cartões ("❄️ Caminho de Gelo")
function Poderes.rotulo(id)
	local d = Poderes.LISTA[id]
	return d and (d.icone .. " " .. d.nome) or ""
end

return Poderes
