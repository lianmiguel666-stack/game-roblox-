-- Sons.lua (ReplicatedStorage.Shared.Sons)
-- LISTA DE MÚSICAS E SONS DO JOGO. Para trocar uma música ou um som, é só trocar o número aqui.
--
-- ▶ Como achar outra música grátis:
--   Roblox Studio > aba "Toolbox" (Caixa de ferramentas) > "Audio" > procure (ex.: "calm", "battle").
--   Clique com o botão direito no áudio > "Copy Asset ID" e cole o número no lugar do antigo.
--   As músicas enviadas pela própria conta "Roblox" funcionam em QUALQUER jogo.
--
-- Cada item tem uma LISTA de ids: se o primeiro não carregar, o jogo tenta o próximo sozinho.
-- "rbxasset://sounds/..." são sons que já vêm dentro do Roblox (sempre funcionam).

local Sons = {}

local function id(n) return "rbxassetid://" .. tostring(n) end
local function interno(arquivo) return "rbxasset://sounds/" .. arquivo end

-- músicas (todas da biblioteca de música do próprio Roblox)
local M = {
	Feliz        = { id(1843403987), "Happy Song" },
	UrsoMadeira  = { id(1844397736), "Wooden Bear" },
	Historia     = { id(1843327118), "Story" },
	Jovem        = { id(1836795190), "Young Forever" },
	Lagostim     = { id(1846270570), "Crawfish Party" },
	Muralha      = { id(1845965754), "Behind The Great Wall" },
	MuayThai     = { id(1837213982), "Muay Thai" },
	Dragao       = { id(1835681466), "Dragon's Flight" },
	Booming      = { id(1845572829), "Booming" },
	Natal        = { id(1841343148), "A Christmas Fantasy" },
	Elise        = { id(1837532419), "Für Elise" },
	Coruja       = { id(1843391637), "Night OwL" },
	Aurora       = { id(1844095741), "Aurora" },
	Sonho        = { id(1842155223), "Träumerei (piano calmo)" },
	Perolas      = { id(1846506678), "Pearl Curtain In The Moon" },
	Eternidade   = { id(1837247756), "Lost in Eternity" },
	Pacientes    = { id(1835337424), "Insane Patients" },
	Monges       = { id(1845929179), "Chanting Monks" },
	Greensleeves = { id(1846350050), "Greensleeves" },
	Entertainer  = { id(1839349413), "The Entertainer" },
	Rosa         = { id(1837485466), "I'm Tickled Pink" },
	Correndo     = { id(1843436418), "Running" },
	Persiga      = { id(1837817522), "Chase This" },
	Mundos       = { id(1837822818), "Creator of Worlds" },
	Trono        = { id(1845862379), "Song Of The Imperial Throne" },
}
Sons.FAIXAS = M

-- música de cada lugar: { faixa principal, reserva, ... }
Sons.MUSICAS = {
	Inicio   = { M.Feliz, M.Jovem },
	Prado    = { M.UrsoMadeira, M.Historia },
	Praia    = { M.Jovem, M.Feliz },
	Floresta = { M.Historia, M.UrsoMadeira },
	Pantano  = { M.Lagostim, M.UrsoMadeira },
	Deserto  = { M.Muralha, M.MuayThai },
	Vulcao   = { M.Dragao, M.Booming },
	Gelo     = { M.Natal, M.Elise },
	Cidade   = { M.Coruja, M.Booming },
	Ceu      = { M.Aurora, M.Sonho },
	Abismo   = { M.Pacientes, M.Monges },
	Lua      = { M.Eternidade, M.Aurora },
	Nebulosa = { M.Aurora, M.Eternidade },
	Pirata   = { M.Greensleeves, M.Entertainer },
	Doce     = { M.Rosa, M.Entertainer },
	-- no mar ou de barco: música calminha para relaxar
	Mar      = { M.Sonho, M.Perolas, M.Aurora },
	-- batalhas
	Batalha  = { M.Correndo, M.Persiga, M.MuayThai },
	Chefe    = { M.Mundos, M.Booming, M.Trono },
}
-- volume de cada lugar (0 a 1). A música calma do mar fica um pouco mais baixinha.
Sons.VOLUME_MUSICA = { Mar = 0.4, Batalha = 0.5, Chefe = 0.6 }
Sons.VOLUME_MUSICA_PADRAO = 0.45

-- efeitos: { ids = {...}, vol = volume, tom = {mín, máx} (velocidade do som; 1 = normal) }
local E = {}
Sons.EFEITOS = E

-- batalha
E.batalha_inicio = { ids = { interno("unsheath.wav"), interno("swoosh.wav") }, vol = 0.8, tom = { 0.9, 0.9 } }
E.chefe_rugido   = { ids = { interno("HalloweenGhost.wav"), interno("bass.wav") }, vol = 1, tom = { 0.45, 0.5 } }
E.chefe_boom     = { ids = { interno("Rocket shot.wav"), interno("collide.wav") }, vol = 0.9, tom = { 0.4, 0.45 } }
E.golpe_clique   = { ids = { interno("swordslash.wav"), interno("clickfast.wav") }, vol = 0.25, tom = { 1.4, 1.8 } }
E.golpe          = { ids = { interno("swordlunge.wav"), interno("swoosh.wav") }, vol = 0.6, tom = { 0.9, 1.1 } }
E.impacto        = { ids = { interno("collide.wav"), interno("Rocket shot.wav"), interno("clickfast.wav") }, vol = 0.6, tom = { 0.9, 1.1 } }
E.especial       = { ids = { interno("Launching rocket.wav"), interno("Rocket whoosh.wav"), interno("swoosh.wav") }, vol = 0.8, tom = { 1, 1.1 } }
E.especial_boom  = { ids = { interno("Rocket shot.wav"), interno("collide.wav") }, vol = 0.9, tom = { 0.7, 0.8 } }
E.desmaio        = { ids = { interno("uuhhh.mp3"), interno("bass.wav") }, vol = 0.6, tom = { 1.2, 1.35 } }
E.vitoria        = { ids = { interno("victory.wav"), interno("electronicpingshort.wav") }, vol = 0.8, tom = { 1, 1 } }
E.derrota        = { ids = { interno("bass.wav"), interno("clickfast.wav") }, vol = 0.8, tom = { 0.55, 0.6 } }

-- ferramentas (pincel, asa delta, barco, lançador)
E.pincel_pintar  = { ids = { interno("splat.wav"), interno("paintball.wav"), interno("clickfast.wav") }, vol = 0.45, tom = { 1.1, 1.4 } }
E.pincel_quebrar = { ids = { interno("Kerplunk.wav"), interno("collide.wav"), interno("clickfast.wav") }, vol = 0.5, tom = { 0.9, 1.2 } }
E.pincel_modo    = { ids = { interno("unsheath.wav"), interno("swoosh.wav") }, vol = 0.4, tom = { 1.3, 1.3 } }
E.asa_abrir      = { ids = { interno("swoosh.wav") }, vol = 0.7, tom = { 0.8, 0.8 } }
E.asa_vento      = { ids = { interno("action_falling.mp3"), interno("swoosh.wav") }, vol = 0.25, tom = { 0.7, 0.7 }, loop = true }
E.barco_entrar   = { ids = { interno("impact_water.mp3"), interno("swoosh.wav") }, vol = 0.6, tom = { 0.9, 0.9 } }
E.barco_agua     = { ids = { interno("action_swim.mp3"), interno("impact_water.mp3") }, vol = 0.3, tom = { 0.8, 0.8 }, loop = true }
E.lancador       = { ids = { interno("Launching rocket.wav"), interno("Rocket whoosh.wav"), interno("swoosh.wav") }, vol = 0.8, tom = { 1, 1 } }

-- poderes dos monstros (fora da batalha)
E.poder_Voo        = { ids = { interno("Rocket whoosh.wav"), interno("swoosh.wav") }, vol = 0.7, tom = { 1.2, 1.2 } }
E.poder_Gelo       = { ids = { interno("glassbreak.wav"), interno("electronicpingshort.wav") }, vol = 0.6, tom = { 1.4, 1.5 } }
E.poder_Nado       = { ids = { interno("impact_water.mp3"), interno("swoosh.wav") }, vol = 0.8, tom = { 1, 1 } }
E.poder_Jato       = { ids = { interno("Rocket shot.wav"), interno("Launching rocket.wav"), interno("swoosh.wav") }, vol = 0.8, tom = { 0.9, 1 } }
E.poder_Lanterna   = { ids = { interno("electronicping.wav"), interno("electronicpingshort.wav") }, vol = 0.6, tom = { 0.8, 0.8 } }
E.poder_QuebraTudo = { ids = { interno("unsheath.wav"), interno("swoosh.wav") }, vol = 0.7, tom = { 0.8, 0.8 } }
E.poder_Mola       = { ids = { interno("short spring sound.wav"), interno("action_jump.mp3") }, vol = 0.8, tom = { 0.8, 0.8 } }
E.poder_Sombra     = { ids = { interno("HalloweenGhost.wav"), interno("swoosh.wav") }, vol = 0.6, tom = { 1.5, 1.6 } }
E.poder_Pulo       = { ids = { interno("action_jump.mp3"), interno("swoosh.wav") }, vol = 0.8, tom = { 1.3, 1.3 } }
E.poder_generico   = { ids = { interno("electronicpingshort.wav") }, vol = 0.6, tom = { 1.2, 1.2 } }

-- outros momentos
E.captura_ok     = { ids = { interno("victory.wav"), interno("electronicpingshort.wav") }, vol = 0.7, tom = { 1.15, 1.15 } }
E.captura_falhou = { ids = { interno("swoosh.wav") }, vol = 0.6, tom = { 0.6, 0.6 } }
E.ovo            = { ids = { interno("glassbreak.wav"), interno("electronicpingshort.wav") }, vol = 0.6, tom = { 1.6, 1.7 } }
E.evolucao       = { ids = { interno("victory.wav"), interno("electronicpingshort.wav") }, vol = 0.8, tom = { 0.9, 0.9 } }
E.ilha_nova      = { ids = { interno("electronicping.wav"), interno("electronicpingshort.wav") }, vol = 0.7, tom = { 0.8, 0.8 } }
E.bau            = { ids = { interno("electronicpingshort.wav") }, vol = 0.6, tom = { 1.6, 1.6 } }
E.moeda          = { ids = { interno("electronicpingshort.wav") }, vol = 0.35, tom = { 1.9, 2.1 } }
E.confete        = { ids = { interno("paintball.wav"), interno("swoosh.wav") }, vol = 0.5, tom = { 1.3, 1.3 } }

-- como começa para quem nunca mexeu nas opções
Sons.PADRAO = { musica = true, volMusica = 0.6, volEfeitos = 0.8 }

return Sons
