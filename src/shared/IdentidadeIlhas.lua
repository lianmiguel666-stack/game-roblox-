--[[
	IdentidadeIlhas  (ReplicatedStorage.Shared.IdentidadeIlhas)

	O "jeito" de cada ilha:
	  cores  = cor dos blocos de cada material NESSA ilha (a grama do Prado é diferente
	           da grama da Baía Banguela, a "pedra" da Lua é amarela de queijo...)
	  relevo = formato do chão (Mapa.lua): colinas, dunas, morros altos, baixada, mesas,
	           rochedos, picos, plano, fendas, falésias, gotinhas de doce, nuvens
	  clima  = partículas em volta do jogador (Controladores/Ambiente.lua)
	  agua   = cor da água em volta da ilha (só no cliente, quando está nela)
]]

local rgb = Color3.fromRGB

local I = {}

I.ILHAS = {
	Prado = {
		relevo = "colinas", clima = "petalas", agua = rgb(40, 170, 220),
		cores = { Grass = rgb(110, 200, 80), Sand = rgb(245, 225, 165), Ground = rgb(125, 85, 50) },
	},
	Praia = {
		relevo = "dunas", clima = "brisa", agua = rgb(30, 200, 210),
		cores = { Sand = rgb(252, 240, 205), Sandstone = rgb(235, 195, 135), Ground = rgb(210, 180, 130) },
	},
	Floresta = {
		relevo = "morros", clima = "folhas", agua = rgb(40, 140, 150),
		cores = { LeafyGrass = rgb(55, 135, 50), Grass = rgb(80, 160, 55), Mud = rgb(95, 72, 45), Ground = rgb(90, 62, 38) },
	},
	Pantano = {
		relevo = "baixada", clima = "vagalumes", agua = rgb(70, 110, 70),
		cores = { Mud = rgb(90, 95, 55), Ground = rgb(75, 68, 45), Grass = rgb(100, 130, 60) },
	},
	Deserto = {
		relevo = "mesas", clima = "areia", agua = rgb(40, 170, 200),
		cores = { Sand = rgb(240, 185, 105), Sandstone = rgb(205, 115, 65), Ground = rgb(170, 100, 55) },
	},
	Vulcao = {
		relevo = "rochedos", clima = "brasas", agua = rgb(90, 60, 60),
		cores = { Basalt = rgb(52, 42, 44), Rock = rgb(90, 72, 70), CrackedLava = rgb(255, 100, 30), Ground = rgb(60, 45, 40) },
	},
	Gelo = {
		relevo = "picos", clima = "neve", agua = rgb(110, 190, 230),
		cores = { Snow = rgb(246, 250, 255), Glacier = rgb(160, 215, 245), Ice = rgb(190, 232, 255), Ground = rgb(120, 130, 150) },
	},
	Cidade = {
		relevo = "plano", clima = "neon", agua = rgb(40, 90, 140),
		cores = { Pavement = rgb(95, 95, 108), Concrete = rgb(165, 165, 178), Grass = rgb(90, 170, 80) },
	},
	Ceu = {
		relevo = "nuvens", clima = "plumas", agua = nil,
		cores = { Cloud = rgb(252, 250, 255) },
	},
	Abismo = {
		relevo = "fendas", clima = "pixels", agua = rgb(40, 20, 70),
		cores = { Slate = rgb(68, 52, 95), Basalt = rgb(40, 30, 58), Ground = rgb(45, 35, 60) },
	},
	Lua = {
		relevo = "crateras", clima = "estrelas", agua = nil,
		cores = { Slate = rgb(245, 210, 95) },
	},
	Nebulosa = {
		relevo = "cristais", clima = "estrelas", agua = nil,
		cores = { Glass = rgb(75, 30, 115) },
	},
	Pirata = {
		relevo = "falesias", clima = "brisa", agua = rgb(20, 150, 170),
		cores = { Grass = rgb(70, 175, 95), Sand = rgb(240, 215, 160), Rock = rgb(115, 108, 100), Ground = rgb(110, 80, 55) },
	},
	Doce = {
		relevo = "gotinhas", clima = "confete", agua = rgb(255, 160, 200),
		cores = { Salt = rgb(255, 190, 222), Limestone = rgb(236, 196, 140), Brick = rgb(120, 70, 45), Ground = rgb(120, 70, 45) },
	},
}

local PADRAO = { relevo = "colinas", clima = nil, cores = {} }

function I.get(id)
	return I.ILHAS[id] or PADRAO
end

-- cor do material nessa ilha (ou nil para usar a cor normal)
function I.cor(id, nomeMaterial)
	local d = I.ILHAS[id]
	return d and d.cores[nomeMaterial] or nil
end

return I
