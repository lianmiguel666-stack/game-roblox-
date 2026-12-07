-- Prévia dos poderes ANIMADOS: aura com cubinhos em órbita, explosão de pixels, onda de blocos e fantasmas.
-- Como a foto é parada, cada efeito aparece "no meio" da animação (FRACAO).
-- Uso: python3 tools/preview/cena.py tools/preview/cenas_poderes_animados.lua /tmp/pa.json
--      THREE_JS=/tmp/three/node_modules/three/build/three.min.js node tools/preview/render.js /tmp/pa.json /tmp/prev-pa 3
local Builder = require(SRC.shared.Monstros.MonsterBuilder)
local Fx = require(SRC.shared.PoderesFx)
local Poderes = require(SRC.shared.Poderes)
local ang = CFrame.Angles
local rgb = Color3.fromRGB

-- tweens da foto: aplica só uma parte do caminho
local FRACAO = 0.5
local TS = game:GetService("TweenService")
rawget(TS, "_props").Create = function(_, o, info, p)
	return { Play = function()
		for k, v in pairs(p or {}) do
			if k == "CFrame" then o.CFrame = o.CFrame:Lerp(v, FRACAO)
			elseif k == "Size" then o.Size = o.Size + (v - o.Size) * FRACAO
			elseif k == "Transparency" then o.Transparency = (o.Transparency or 0) + (v - (o.Transparency or 0)) * FRACAO end
		end
	end, Cancel = function() end, Completed = { Connect = function() end } }
end
rawget(game:GetService("Debris"), "_props").AddItem = function() end

CENAS = {}
local ESC = 0.55
local function parte(pai, nome, tam, cf, cor, mat, transp)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Transparency = transp or 0
	p.Anchored = true
	p.Parent = pai
	return p
end

-- jogador quadradão (só para a foto). cf = pés no chão, frente = -Z. pose: "anda" | "bracosCima" | "pula"
local function jogador(pai, cf, pose)
	local m = Instance.new("Model")
	m.Name = "Jogador"
	m.Parent = pai
	local pele, camisa, calca = rgb(255, 205, 160), rgb(60, 140, 255), rgb(40, 50, 90)
	local bE, bD = ang(0, 0, 0), ang(0, 0, 0)
	local pE, pD = ang(0, 0, 0), ang(0, 0, 0)
	if pose == "anda" then
		bE, bD = ang(math.rad(30), 0, 0), ang(math.rad(-30), 0, 0)
		pE, pD = ang(math.rad(-25), 0, 0), ang(math.rad(25), 0, 0)
	elseif pose == "bracosCima" then
		bE, bD = ang(math.rad(170), 0, math.rad(-10)), ang(math.rad(170), 0, math.rad(10))
		pE, pD = ang(math.rad(-10), 0, 0), ang(math.rad(15), 0, 0)
	elseif pose == "pula" then
		bE, bD = ang(math.rad(150), 0, math.rad(-25)), ang(math.rad(150), 0, math.rad(25))
		pE, pD = ang(math.rad(-40), 0, 0), ang(math.rad(10), 0, 0)
	end
	local function membro(nome, ombro, rot, cor)
		parte(m, nome, Vector3.new(1, 2, 1), cf * CFrame.new(ombro) * rot * CFrame.new(0, -1, 0), cor)
	end
	parte(m, "Tronco", Vector3.new(2, 2, 1), cf * CFrame.new(0, 3, 0), camisa)
	local cab = parte(m, "Cabeca", Vector3.new(1.3, 1.3, 1.3), cf * CFrame.new(0, 4.65, 0), pele)
	parte(m, "Cabelo", Vector3.new(1.4, 0.45, 1.4), cf * CFrame.new(0, 5.2, 0.05), rgb(90, 55, 30))
	parte(m, "OlhoE", Vector3.new(0.2, 0.25, 0.05), cab.CFrame * CFrame.new(-0.28, 0.1, -0.66), rgb(20, 20, 30))
	parte(m, "OlhoD", Vector3.new(0.2, 0.25, 0.05), cab.CFrame * CFrame.new(0.28, 0.1, -0.66), rgb(20, 20, 30))
	parte(m, "Boca", Vector3.new(0.5, 0.1, 0.05), cab.CFrame * CFrame.new(0, -0.3, -0.66), rgb(120, 40, 40))
	membro("BracoE", Vector3.new(-1.5, 4, 0), bE, pele)
	membro("BracoD", Vector3.new(1.5, 4, 0), bD, pele)
	membro("PernaE", Vector3.new(-0.5, 2, 0), pE, calca)
	membro("PernaD", Vector3.new(0.5, 2, 0), pD, calca)
	return m
end

local function monstro(pai, id, est, cf, escala)
	return Builder.build(id, est, cf, { pai = pai, semAura = true, escala = escala or ESC })
end

local function gramado(pai, lado, cor)
	for x = -lado, lado - 1 do
		for z = -lado, lado - 1 do
			local c = ((x + z) % 2 == 0) and (cor or rgb(110, 200, 90)) or (cor or rgb(110, 200, 90)):Lerp(Color3.new(0, 0, 0), 0.06)
			parte(pai, "Chao", Vector3.new(8, 4, 8), CFrame.new(x * 8 + 4, -2, z * 8 + 4), c, Enum.Material.Grass)
		end
	end
end

local function anel(pai, pos, cor, t)
	parte(pai, "Anel", Vector3.new(0.3, t, t), CFrame.new(pos) * ang(0, 0, math.rad(90)), cor, Enum.Material.Neon, 0.45).Shape = Enum.PartType.Cylinder
end


local function comRaiz(m, cf)
	local r = parte(m, "HumanoidRootPart", Vector3.new(2, 2, 1), cf * CFrame.new(0, 3, 0), rgb(255, 255, 255), nil, 1)
	return r
end

local function titulo(id, monstroNome, est)
	local d = Poderes.LISTA[id]
	return d.icone .. " " .. d.nome .. " · " .. monstroNome .. " (estágio " .. est .. ")"
end

local function auraEm(pai, char, id, forca, t)
	local a = Fx.aura(char, id, forca, pai)
	Fx.atualizarAura(a, t or 0.7)
	return a
end

local function cena(id, monstroNome, monstroId, est, sub, extra, opts)
	opts = opts or {}
	table.insert(CENAS, { nome = "pa-" .. id, titulo = titulo(id, monstroNome, est), sub = sub, grupo = "poderes-animados",
		chao = opts.chao, ceu = opts.ceu,
		camera = opts.camera or { largura = 1000, altura = 900, yaw = 205, alt = 12, alvo = { 1, 4, 0 }, dist = 40 },
		montar = function(pai)
			if opts.chao ~= "agua" then gramado(pai, 3, opts.grama) end
			local base = opts.base or CFrame.new(0, 0, 0)
			local char = jogador(pai, base, opts.pose or "anda")
			comRaiz(char, base)
			local forca = Poderes.LISTA[id].forca and Poderes.LISTA[id].forca[est] or (1 + (est - 1) * 0.25)
			if type(forca) ~= "number" then forca = 1 + (est - 1) * 0.25 end
			auraEm(pai, char, id, forca)
			local est_ = Fx.ESTILO[id]
			if monstroId then Builder.build(monstroId, est, opts.cfMonstro or base * CFrame.new(4.5, 0, 1), { pai = pai, semAura = true, escala = ESC }) end
			if extra then extra(pai, base, char, est_) end
		end })
end

cena("Pulo", "Coelhão Estourado", "CoelhoPipoca", 3, "Ao cair no chão sai uma onda de blocos em anel + explosão de pixels.",
	function(pai, base, char, e)
		Fx.ondaChao(Vector3.new(0, 0.6, 0), e.cores, 12, pai)
		Fx.explosaoPixel(Vector3.new(0, 3, 0), e.cores, 18, 1.1, pai)
	end, { pose = "pula" })

cena("Jato", "Gatão Magma", "LavaGato", 3, "Fantasmas de fogo ficam para trás e soltam brasas em pixel.",
	function(pai, base, char, e)
		for i = 1, 3 do
			local g = jogador(pai, base * CFrame.new(0, -i * 1.6, i * 3.2), "pula")
			Fx.fantasma(g, e.cores[(i % 3) + 1], pai, 0.5)
			g:Destroy()
		end
		Fx.chamas(base * CFrame.new(0, 3, 1.6)).Parent = pai
		Fx.explosaoPixel(base.Position + Vector3.new(0, 2, 3), e.cores, 14, 0.9, pai)
	end, { base = CFrame.new(0, 8, -2) * ang(math.rad(-20), 0, 0), pose = "pula", cfMonstro = CFrame.new(5, 0, 6),
		camera = { largura = 1000, altura = 900, yaw = 250, alt = 8, alvo = { 1, 6, 2 }, dist = 48 } })

cena("Sombra", "ET Repórter", "ETFofoqueiro", 3, "Passo sombrio: deixa cópias roxas do corpo pelo caminho.",
	function(pai, base, char, e)
		for i = 1, 4 do
			local g = jogador(pai, base * CFrame.new(0, 0, i * 3), "anda")
			Fx.fantasma(g, e.cores[1], pai, 0.4 + i * 0.25)
			g:Destroy()
		end
		Fx.fumaca(base.Position + Vector3.new(0, 3, 14), pai)
		Fx.explosaoPixel(base.Position + Vector3.new(0, 3, 0), e.cores, 14, 1, pai)
	end, { grama = rgb(70, 55, 95), ceu = "abismo", camera = { largura = 1100, altura = 850, yaw = 245, alt = 12, alvo = { 1, 3, 5 }, dist = 46 } })

cena("Gelo", "Ursão Polar", "Urso", 3, "Aura de neve e cubos de gelo girando em volta.",
	function(pai, base, char, e)
		local L = Fx.LADO_GELO
		for z = 0, 2 do Fx.placaGelo(CFrame.new(L / 2, 0.3, -z * L + L / 2), true).Parent = pai end
		Fx.explosaoPixel(base.Position + Vector3.new(0, 1, 0), e.cores, 12, 0.8, pai)
	end, { chao = "agua", base = CFrame.new(Fx.LADO_GELO / 2, 0.3, Fx.LADO_GELO / 2) })

cena("Mola", "Cogumelão Sonâmbulo", "Cogumelo", 3, "O cogumelo nasce com estouro de esporos em pixel.",
	function(pai, base, char, e)
		Fx.cogumelo(CFrame.new(-6, 0, -2), 1.1).Parent = pai
		Fx.explosaoPixel(Vector3.new(-6, 4, -2), e.cores, 18, 1.1, pai)
		Fx.ondaChao(Vector3.new(-6, 0.6, -2), e.cores, 9, pai)
	end, { camera = { largura = 1000, altura = 900, yaw = 205, alt = 12, alvo = { -2, 5, 0 }, dist = 50 } })

cena("Voo", "Corujão 5G", "Coruja", 3, "Aura de penas e rastro de vento.", function(pai, base, char, e)
	Fx.explosaoPixel(base.Position + Vector3.new(0, 1, 2), e.cores, 12, 0.9, pai)
end, { chao = "agua", base = CFrame.new(0, 12, 0) * ang(math.rad(-12), 0, 0), pose = "bracosCima",
	cfMonstro = CFrame.new(0, 12, 0) * ang(math.rad(-12), 0, 0) * CFrame.new(0, 5.6, 0.2),
	camera = { largura = 1000, altura = 900, yaw = 210, alt = 6, alvo = { 0, 16, 0 }, dist = 40 } })

cena("Nado", "Tubarão Havaiano", "TubaraoChinelo", 3, "Bolhas azuis e cubos de água em volta.", function(pai, base, char, e)
	Fx.explosaoPixel(base.Position + Vector3.new(0, 0, 2), e.cores, 14, 1, pai)
end, { chao = "agua", base = CFrame.new(0, -1.5, 0), cfMonstro = CFrame.new(4, 0.3, 1) })

cena("Lanterna", "Semáforo Confuso", "Semaforo", 3, "Faíscas amarelas e luz em volta.", function(pai, base, char, e)
	Fx.explosaoPixel(base.Position + Vector3.new(0, 3, 0), e.cores, 12, 0.8, pai)
	parte(pai, "Luz", Vector3.new(0.2, 24, 24), CFrame.new(1, 0.05, 0) * ang(0, 0, math.rad(90)), rgb(255, 240, 160), Enum.Material.Neon, 0.75).Shape = Enum.PartType.Cylinder
end, { grama = rgb(55, 42, 78), ceu = "abismo", cfMonstro = CFrame.new(2.5, 3.5, 1) })

cena("QuebraTudo", "Tatu Strike", "Tatu", 3, "Pó de terra e pedrinhas em pixel quando quebra.", function(pai, base, char, e)
	Fx.explosaoPixel(Vector3.new(0, 1, -5), e.cores, 22, 1.2, pai)
	Fx.ondaChao(Vector3.new(0, 0.6, -5), e.cores, 8, pai)
end, { pose = "pula" })
