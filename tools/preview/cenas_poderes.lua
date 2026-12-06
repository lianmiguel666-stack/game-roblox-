-- Prévias dos monstros companheiros (andando do lado do jogador) e dos poderes deles.
-- Uso: python3 tools/preview/cena.py tools/preview/cenas_poderes.lua /tmp/poderes.json
--      THREE_JS=/tmp/three/node_modules/three/build/three.min.js node tools/preview/render.js /tmp/poderes.json /tmp/prev-poderes 2
local Builder = require(SRC.shared.Monstros.MonsterBuilder)
local Fx = require(SRC.shared.PoderesFx)
local Poderes = require(SRC.shared.Poderes)
local ang = CFrame.Angles
local rgb = Color3.fromRGB

CENAS = {}
local ESC = 0.55 -- mesmo tamanho dos pets no jogo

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

local function sub(id)
	local d = Poderes.LISTA[id]
	return d.texto
end
local function titulo(id, monstroNome)
	local d = Poderes.LISTA[id]
	return d.icone .. " " .. d.nome .. " · " .. monstroNome
end

-- 1) companheiros do lado do jogador
table.insert(CENAS, { nome = "1-companheiros", titulo = "Monstros andando do lado do jogador",
	sub = "Os dois primeiros ficam bem do lado, os outros em leque logo atrás. Quem voa vai flutuando.",
	grupo = "poderes", camera = { largura = 1500, altura = 900, yaw = 200, alt = 18, alvo = { 0, 2.5, 1.5 }, dist = 44 },
	montar = function(pai)
		gramado(pai, 3)
		local base = CFrame.new(0, 0, 0)
		jogador(pai, base, "anda")
		local lugares = { { 4.5, 0.5, "Pinguim", 2 }, { -4.5, 0.5, "Coruja", 2, 2.5 }, { 8, 3, "LavaGato", 2 }, { -8, 3, "Cogumelo", 2 } }
		for _, l in ipairs(lugares) do
			monstro(pai, l[3], l[4], base * CFrame.new(l[1], l[5] or 0, l[2]))
		end
	end })

-- 2) carona voadora
table.insert(CENAS, { nome = "2-carona-voadora", titulo = titulo("Voo", "Corujão 5G"), sub = sub("Voo") .. " (todos os 27 monstros que voam)",
	grupo = "poderes", chao = "agua", camera = { largura = 1100, altura = 900, yaw = 210, alt = 8, alvo = { 0, 18, 0 }, dist = 46 },
	montar = function(pai)
		local base = CFrame.new(0, 14, 0) * ang(math.rad(-12), 0, 0)
		jogador(pai, base, "bracosCima")
		monstro(pai, "Coruja", 3, base * CFrame.new(0, 5.6, 0.2))
		-- rastro de vento
		for i = 1, 4 do
			parte(pai, "Vento", Vector3.new(0.25, 0.25, 4 + i), base * CFrame.new((i % 2 == 0 and -1 or 1) * (1 + i * 0.5), 4 + i * 0.6, 4 + i * 2), rgb(230, 245, 255), Enum.Material.Neon, 0.35)
		end
	end })

-- 3) caminho de gelo
table.insert(CENAS, { nome = "3-caminho-de-gelo", titulo = titulo("Gelo", "Ursão Polar"), sub = sub("Gelo") .. " O gelo derrete sozinho depois.",
	grupo = "poderes", chao = "agua", camera = { largura = 1400, altura = 900, yaw = 150, alt = 26, alvo = { 4, 1, -6 }, dist = 80 },
	montar = function(pai)
		local L = Fx.LADO_GELO
		local caminho = { { 0, 0 }, { 0, -1 }, { 0, -2 }, { 1, -2 }, { 0, 1 }, { -1, 0 }, { 1, 0 }, { -1, -1 }, { 1, -1 }, { 0, 2 }, { -1, 1 }, { 0, -3 }, { 1, -3 }, { -1, -2 } }
		for _, c in ipairs(caminho) do
			Fx.placaGelo(CFrame.new(c[1] * L + L / 2, 0.3, c[2] * L + L / 2), true).Parent = pai
		end
		local base = CFrame.new(L / 2, 0.3, L / 2) * ang(0, math.rad(10), 0)
		jogador(pai, base, "anda")
		monstro(pai, "Urso", 2, base * CFrame.new(0, 0, -7))
		monstro(pai, "Coruja", 2, base * CFrame.new(-4.5, 2.5, 0.5))
		-- sopro de gelo
		for i = 1, 5 do
			parte(pai, "Sopro", Vector3.new(0.6, 0.6, 0.6), base * CFrame.new((i - 3) * 0.6, 1.2, -11 - i * 0.9) * ang(i, i, 0), rgb(220, 250, 255), Enum.Material.Neon, 0.3)
		end
	end })

-- 4) nado turbo
table.insert(CENAS, { nome = "4-nado-turbo", titulo = titulo("Nado", "Tubarão Havaiano"), sub = sub("Nado") .. " (monstros de Água e os que nadam)",
	grupo = "poderes", chao = "agua", camera = { largura = 1100, altura = 800, yaw = 120, alt = 18, alvo = { 1, 1, 4 }, dist = 46 },
	montar = function(pai)
		local base = CFrame.new(0, 3.2, 0) * ang(0, 0, 0)
		jogador(pai, base * CFrame.new(0, -0.5, 0) * ang(math.rad(-75), 0, 0) * CFrame.new(0, -3, 0), "bracosCima")
		monstro(pai, "TubaraoChinelo", 2, CFrame.new(4, 0.3, 1))
		for i = 1, 5 do
			anel(pai, Vector3.new(0, 0.05, 4 + i * 3), rgb(200, 240, 255), 1.5 + i * 0.9)
		end
		for i = 1, 8 do
			local t = 0.3 + (i % 3) * 0.2
			parte(pai, "Bolha", Vector3.new(t, t, t), CFrame.new(math.sin(i) * 1.5, 0.5 + (i % 4) * 0.4, 3 + i * 1.2), rgb(220, 245, 255), Enum.Material.Glass, 0.3).Shape = Enum.PartType.Ball
		end
	end })

-- 5) jato de fogo
table.insert(CENAS, { nome = "5-jato-de-fogo", titulo = titulo("Jato", "Gatão Magma"), sub = sub("Jato"),
	grupo = "poderes", camera = { largura = 1100, altura = 900, yaw = 250, alt = 8, alvo = { 1, 5, 1 }, dist = 56 },
	montar = function(pai)
		gramado(pai, 3)
		local base = CFrame.new(0, 9, -4) * ang(math.rad(-25), 0, 0)
		jogador(pai, base, "pula")
		local tronco = base * CFrame.new(0, 3, 0)
		Fx.chamas(tronco * CFrame.new(0, 0, 1.6)).Parent = pai
		monstro(pai, "LavaGato", 2, CFrame.new(4, 0, 8))
		anel(pai, Vector3.new(0, 0.1, 6), rgb(255, 140, 40), 9)
	end })

-- 6) lanterna elétrica
table.insert(CENAS, { nome = "6-lanterna-eletrica", titulo = titulo("Lanterna", "Semáforo Confuso"), sub = sub("Lanterna") .. " (a luz sai do monstro, então todo mundo vê)",
	grupo = "poderes", ceu = "abismo", camera = { largura = 1100, altura = 900, yaw = 200, alt = 16, alvo = { 1, 2.5, 0 }, dist = 58 },
	montar = function(pai)
		gramado(pai, 3, rgb(55, 42, 78))
		local base = CFrame.new(0, 0, 0)
		jogador(pai, base, "anda")
		local pos = base * CFrame.new(2.5, 3.5, 1)
		monstro(pai, "Semaforo", 2, pos)
		-- "círculo de luz" no chão e brilho (no jogo é uma PointLight de verdade)
		parte(pai, "Luz", Vector3.new(0.2, 28, 28), CFrame.new(1, 0.05, 0) * ang(0, 0, math.rad(90)), rgb(255, 240, 160), Enum.Material.Neon, 0.7).Shape = Enum.PartType.Cylinder
		parte(pai, "Brilho", Vector3.new(5, 5, 5), pos * CFrame.new(0, 1.2, 0), rgb(255, 245, 170), Enum.Material.Neon, 0.75).Shape = Enum.PartType.Ball
		for i = 1, 6 do
			parte(pai, "Cristal", Vector3.new(1, 3 + i % 3, 1), CFrame.new(math.cos(i) * 18, 1.5, math.sin(i) * 18) * ang(0.2, i, 0.2), rgb(150, 60, 255), Enum.Material.Neon, 0.1)
		end
	end })

-- 7) quebra-tudo
table.insert(CENAS, { nome = "7-quebra-tudo", titulo = titulo("QuebraTudo", "Tatu Strike"), sub = sub("QuebraTudo") .. " Estágio 1: 5 blocos · estágio 2 e 3: 9 blocos (3x3).",
	grupo = "poderes", camera = { largura = 1100, altura = 900, yaw = 200, alt = 32, alvo = { -4, 0, -4 }, dist = 66 },
	montar = function(pai)
		for x = -3, 2 do
			for z = -3, 2 do
				local buraco = x >= -2 and x <= 0 and z >= -3 and z <= -1
				local c = ((x + z) % 2 == 0) and rgb(110, 200, 90) or rgb(100, 186, 82)
				if buraco then
					parte(pai, "Fundo", Vector3.new(8, 4, 8), CFrame.new(x * 8 + 4, -6, z * 8 + 4), rgb(140, 100, 70), Enum.Material.Ground)
				else
					parte(pai, "Chao", Vector3.new(8, 4, 8), CFrame.new(x * 8 + 4, -2, z * 8 + 4), c, Enum.Material.Grass)
				end
			end
		end
		for i = 1, 14 do
			parte(pai, "Pedaco", Vector3.new(1, 1, 1), CFrame.new(-4 + math.sin(i * 2) * 9, 1 + (i % 4) * 1.4, -12 + math.cos(i * 3) * 9) * ang(i, i * 2, 0), (i % 2 == 0) and rgb(140, 100, 70) or rgb(110, 200, 90))
		end
		local base = CFrame.new(-4, 0, 6)
		jogador(pai, base, "pula")
		parte(pai, "CaboPicareta", Vector3.new(0.3, 3, 0.3), base * CFrame.new(1.5, 7, -0.6) * ang(math.rad(-40), 0, 0), rgb(120, 80, 45), Enum.Material.Wood)
		parte(pai, "PontaPicareta", Vector3.new(3, 0.5, 0.5), base * CFrame.new(1.5, 8.2, -1.6) * ang(math.rad(-40), 0, 0), rgb(150, 150, 160), Enum.Material.Slate)
		monstro(pai, "Tatu", 2, base * CFrame.new(5, 0, 0.5))
	end })

-- 8) cogumelo mola
table.insert(CENAS, { nome = "8-cogumelo-mola", titulo = titulo("Mola", "Cogumelão Sonâmbulo"), sub = sub("Mola") .. " Pule nele de novo para subir outra vez.",
	grupo = "poderes", camera = { largura = 1000, altura = 1000, yaw = 210, alt = 10, alvo = { 1, 11, 1 }, dist = 78 },
	montar = function(pai)
		gramado(pai, 3)
		Fx.cogumelo(CFrame.new(0, 0, 0), 1.25).Parent = pai
		jogador(pai, CFrame.new(0, 20, 0), "pula")
		monstro(pai, "Cogumelo", 2, CFrame.new(6, 0, 5))
		anel(pai, Vector3.new(0, 10, 0), rgb(150, 255, 120), 6)
	end })

-- 9) passo sombrio
table.insert(CENAS, { nome = "9-passo-sombrio", titulo = titulo("Sombra", "ET Repórter"), sub = sub("Sombra") .. " Atravessa buracos mas para antes das paredes.",
	grupo = "poderes", ceu = "abismo", camera = { largura = 1300, altura = 800, yaw = 245, alt = 16, alvo = { 1, 2, -2 }, dist = 64 },
	montar = function(pai)
		gramado(pai, 3, rgb(70, 55, 95))
		Fx.fumaca(Vector3.new(0, 3, 10), pai)
		Fx.fumaca(Vector3.new(0, 3, -12), pai)
		for i = 1, 6 do
			parte(pai, "Rastro", Vector3.new(0.4, 0.4, 2.5), CFrame.new(0, 3, 8 - i * 3.3), rgb(150, 90, 240), Enum.Material.Neon, 0.25 + i * 0.08)
		end
		jogador(pai, CFrame.new(0, 0, -14), "anda")
		monstro(pai, "ETFofoqueiro", 2, CFrame.new(4.5, 0, -13.5))
	end })

-- 10) pulo gigante
table.insert(CENAS, { nome = "10-pulo-gigante", titulo = titulo("Pulo", "Coelhão Estourado"), sub = sub("Pulo") .. " (monstros do tipo Normal)",
	grupo = "poderes", camera = { largura = 1000, altura = 1000, yaw = 200, alt = 10, alvo = { 1, 9, 0 }, dist = 70 },
	montar = function(pai)
		gramado(pai, 3)
		jogador(pai, CFrame.new(0, 16, 0), "pula")
		monstro(pai, "CoelhoPipoca", 2, CFrame.new(4.5, 0, 1))
		for i = 1, 3 do anel(pai, Vector3.new(0, 0.2 + i * 2.5, 0), rgb(255, 170, 210), 9 - i * 2) end
	end })
