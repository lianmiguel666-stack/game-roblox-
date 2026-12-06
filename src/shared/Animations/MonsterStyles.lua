-- MonsterStyles.lua
-- Cada monstro ganha um JEITO PRÓPRIO de se mexer, escolhido pela forma do corpo,
-- pelo tipo de locomoção, pelo elemento e por um "sorteio" fixo pelo id do monstro.
--
--   Forma / locomoção            ->  andar                    parado
--   bípede                       ->  passo (normal, marcha,   respira, troca o peso de perna,
--                                    gingado ou fofinho)      olha em volta
--   quadrúpede                   ->  trote (galope correndo;  respira, abana o rabo, cheira o chão
--                                    "pesado" nos grandões)
--   blob (geleia)                ->  bamboleia arrastando     treme como gelatina
--                                    os pezinhos
--   objeto                       ->  bamboleio de pinguim     balança e bate a tampa
--   voa                          ->  bate asas, plana ou      flutua fazendo um "8" no ar
--                                    zumbe (inseto)
--   peixe que nada               ->  nada no ar em "S"        flutua mexendo as nadadeiras
--   peixe que anda               ->  rasteja como cobra       respira deitado
--   pula                         ->  só pula QUANDO ANDA      parado fica quietinho
--
-- Manias (de vez em quando, parado): cada forma e cada elemento tem as suas.
-- Fogo espirra faísca, Gelo treme de frio, Elétrico dá choquinho, Planta toma sol,
-- Água se sacode, Sombra afunda no chão, Terra bate o pé... e por aí vai.
--
-- Usado pelo MonsterAnimator (_loopPose e _fidget). Não mexe em posição do modelo:
-- só devolve a pose das juntas e o deslocamento do Corpo.

local RunService = game:GetService("RunService")

local Util = require(script.Parent.Util)
local Effects = require(script.Parent.Effects)

local S = {}

local ang = CFrame.Angles
local V3 = Vector3.new
local TAU = math.pi * 2
local sin, cos, abs = math.sin, math.cos, math.abs
local clamp = math.clamp
local rng = Random.new()

local function noise(x, y)
	return math.noise(x, y or 0)
end

local function hash(str)
	local h = 7
	str = tostring(str or "")
	for i = 1, #str do
		h = (h * 31 + string.byte(str, i)) % 1000003
	end
	return h
end

local function suave(x) -- 0..1 com começo e fim macios
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function janela(a, a0, a1) -- sobe em a0..(meio) e desce até a1 (0 fora)
	if a <= a0 or a >= a1 then
		return 0
	end
	return sin((a - a0) / (a1 - a0) * math.pi)
end

local function perto(anim, dist)
	if not RunService:IsClient() then
		return false
	end
	return anim:_near(dist or 120)
end

--------------------------------------------------------------------------
-- Escolha do estilo
--------------------------------------------------------------------------
local JEITO_ELEMENTO = {
	Fogo = "agitado",
	Gelo = "friorento",
	Eletrico = "eletrico",
	Planta = "balanco",
	Agua = "ondulado",
	Sombra = "sorrateiro",
	Terra = "firme",
	Normal = "tranquilo",
}

function S.escolher(model)
	local forma = model:GetAttribute("Forma")
	local loco = model:GetAttribute("Locomocao") or "anda"
	local elem = model:GetAttribute("Elemento") or "Normal"
	local id = model:GetAttribute("MonstroId") or model.Name
	local h = hash(id)
	local e = { forma = forma or "bipede", loco = loco, elemento = elem, jeito = JEITO_ELEMENTO[elem] or "tranquilo" }

	if loco == "voa" or forma == "voador" then
		local sub = { "batedor", "planador", "batedor", "zumbido" }
		if elem == "Eletrico" or elem == "Sombra" then
			e.voo = (h % 2 == 0) and "zumbido" or "batedor"
		else
			e.voo = sub[h % #sub + 1]
		end
		e.andar = "voo"
	elseif forma == "peixe" then
		e.andar = (loco == "nada") and "peixe" or "rasteja"
	elseif loco == "pula" then
		e.andar = (forma == "blob") and "quica" or "saltita"
	elseif forma == "quadrupede" then
		e.andar = "trote"
		e.pesado = (elem == "Terra" or elem == "Fogo" or (h % 5 == 0))
	elseif forma == "blob" then
		e.andar = "geleia"
	elseif forma == "objeto" then
		e.andar = "bamboleio"
	else
		e.andar = "passo"
		e.passo = ({ "normal", "marcha", "gingado", "fofo" })[h % 4 + 1]
	end
	-- monstros que nadam mas não são peixe: nadam na água, andam pela forma em terra
	e.nadaNaAgua = (loco == "nada")
	-- ritmo próprio (uns mais rápidos, outros mais preguiçosos)
	e.ritmo = 0.85 + (h % 7) * 0.05
	e.h = h
	return e
end

--------------------------------------------------------------------------
-- ANDAR / CORRER
--------------------------------------------------------------------------
local ANDAR = {}

-- Bípede: passo com quadril balançando; 4 personalidades
function ANDAR.passo(a, e, run, ph, dt)
	local s = a.scale
	local sw, cw = sin(ph), cos(ph)
	local pose = {}
	local tipo = e.passo
	local amp = run and 0.95 or 0.62
	local bob = abs(cw) * (run and 0.32 or 0.16) * s
	local lean = run and -0.22 or -0.05
	local roll = sw * 0.05
	local yaw = sw * 0.07
	local armAmp = 0.8
	local armOut = 0.12
	local head = ang(run and 0.12 or 0.04, -sw * 0.06, 0)
	if tipo == "marcha" then
		amp = run and 1.0 or 0.75
		lean = run and -0.15 or 0.06 -- peito estufado
		armAmp = 1.15
		head = ang(0.12, 0, 0)
		-- joelho sobe bem alto na perna da frente
		pose.KneeL = ang(-clamp(sw, 0, 1) * 1.3 - 0.05, 0, 0)
		pose.KneeR = ang(-clamp(-sw, 0, 1) * 1.3 - 0.05, 0, 0)
	elseif tipo == "gingado" then
		roll = sw * 0.14
		yaw = sw * 0.16
		armAmp = 0.55
		armOut = 0.35
		head = ang(0.05, -sw * 0.12, -sw * 0.1)
		bob = abs(cw) * (run and 0.36 or 0.22) * s
	elseif tipo == "fofo" then
		amp = run and 0.6 or 0.4
		roll = sin(ph) * 0.1
		armAmp = 0.35
		armOut = 0.55 + abs(sw) * 0.25 -- bracinhos abertos balançando
		bob = abs(cw) * 0.1 * s
		head = ang(0.05, 0, -sw * 0.08)
	end
	local body = CFrame.new(0, bob, 0) * ang(lean, yaw, roll)
	pose.LegL = ang(sw * amp, 0, 0)
	pose.LegR = ang(-sw * amp, 0, 0)
	pose.ArmL = ang(-sw * amp * armAmp, 0, -armOut)
	pose.ArmR = ang(sw * amp * armAmp, 0, armOut)
	pose.Head = head
	pose.Tail = ang(0.1, sin(ph) * 0.45, 0)
	pose.WingL = ang(0, 0, -0.15 - abs(sw) * 0.15)
	pose.WingR = ang(0, 0, 0.15 + abs(sw) * 0.15)
	return pose, body
end

-- Quadrúpede: trote em diagonal; correndo vira galope; os pesados balançam de lado
function ANDAR.trote(a, e, run, ph, dt)
	local s = a.scale
	local pose = {}
	local body
	if run then
		-- galope: patas da frente juntas, de trás juntas, corpo "cavalinho de balanço"
		local f = sin(ph)
		local b = sin(ph - 1.9)
		pose.ArmL = ang(f * 0.95, 0, 0)
		pose.ArmR = ang(sin(ph - 0.35) * 0.95, 0, 0)
		pose.LegL = ang(b * 0.95, 0, 0)
		pose.LegR = ang(sin(ph - 2.25) * 0.95, 0, 0)
		body = CFrame.new(0, (abs(sin(ph - 0.9)) * 0.45) * s, 0) * ang(sin(ph - 0.6) * 0.14 - 0.06, 0, 0)
		pose.Head = ang(-sin(ph - 0.6) * 0.18 - 0.1, 0, 0)
		pose.Tail = ang(0.5 + sin(ph) * 0.2, sin(ph * 0.5) * 0.3, 0)
	else
		local amp = e.pesado and 0.5 or 0.62
		local sw = sin(ph)
		local sw2 = sin(ph + 0.35) -- patas de trás um pouquinho atrasadas (passo natural)
		pose.ArmL = ang(sw * amp, 0, 0)
		pose.LegR = ang(sw2 * amp, 0, 0)
		pose.ArmR = ang(-sw * amp, 0, 0)
		pose.LegL = ang(-sw2 * amp, 0, 0)
		local roll = e.pesado and sw * 0.09 or sw * 0.03
		body = CFrame.new(0, abs(cos(ph)) * (e.pesado and 0.12 or 0.1) * s, 0) * ang(sin(ph * 2) * 0.025, sw * 0.05, roll)
		-- a cabeça acena no ritmo do passo
		pose.Head = ang(-0.05 - abs(sin(ph)) * 0.08, -sw * 0.08, 0)
		pose.Tail = ang(0.15, sin(ph) * 0.5, 0)
	end
	return pose, body
end

-- Blob: não pula! Arrasta os pezinhos rapidinho e bamboleia como gelatina
function ANDAR.geleia(a, e, run, ph, dt)
	local s = a.scale
	local sw = sin(ph)
	local lag = sin(ph - 0.7)
	local pose = {
		LegL = ang(sw * 0.55, 0, 0),
		LegR = ang(-sw * 0.55, 0, 0),
		ArmL = ang(-sw * 0.5, 0, -0.45 - abs(lag) * 0.35),
		ArmR = ang(sw * 0.5, 0, 0.45 + abs(lag) * 0.35),
		-- cabeça vem atrasada e "afunda" no corpo a cada passo (parece que amassa)
		Head = CFrame.new(0, -abs(sw) * 0.14 * s, 0) * ang(0.04, -lag * 0.08, -lag * 0.14),
		Tail = ang(0.1, lag * 0.5, 0),
	}
	local body = CFrame.new(0, abs(cos(ph)) * 0.06 * s, 0) * ang(run and -0.12 or -0.04, sw * 0.06, sw * 0.13)
	return pose, body
end

-- Objeto: bamboleio de pinguim (tomba de um lado pro outro a cada passo)
function ANDAR.bamboleio(a, e, run, ph, dt)
	local s = a.scale
	local sw = sin(ph)
	local pose = {
		LegL = ang(sw * 0.45, 0, -0.05),
		LegR = ang(-sw * 0.45, 0, 0.05),
		KneeL = ang(-0.05, 0, 0),
		KneeR = ang(-0.05, 0, 0),
		ArmL = ang(-sw * 0.6, 0, -0.35 - abs(sw) * 0.2),
		ArmR = ang(sw * 0.6, 0, 0.35 + abs(sw) * 0.2),
		-- a "tampa" (cabeça do objeto) chacoalha um pouquinho
		Head = CFrame.new(0, abs(sin(ph)) * 0.05 * s, 0) * ang(0, 0, -sw * 0.08),
	}
	local body = CFrame.new(0, abs(cos(ph)) * 0.1 * s, 0) * ang(run and -0.15 or -0.03, sw * 0.1, sw * 0.17)
	return pose, body
end

-- Blob que pula: pula SÓ quando anda, com amassada antes e depois (geleia quicando)
function ANDAR.quica(a, e, run, ph, dt)
	local s = a.scale
	local c = (ph / math.pi) % 1
	local agacha = (c < 0.18) and janela(c, 0, 0.36) or 0
	local ar = janela(c, 0.15, 0.85)
	local pousa = (c > 0.82) and janela(c, 0.64, 1.0) or 0
	local amassa = math.max(agacha, pousa)
	local alt = ar * (run and 1.4 or 0.9) * s
	local pose = {
		LegL = ang(-0.4 * ar, 0, -0.1),
		LegR = ang(-0.4 * ar, 0, 0.1),
		ArmL = ang(0.3 * ar, 0, -0.3 - 0.8 * ar),
		ArmR = ang(0.3 * ar, 0, 0.3 + 0.8 * ar),
		Head = CFrame.new(0, (-amassa * 0.3 + ar * 0.08) * s, 0) * ang(-0.1 * ar + 0.1 * amassa, 0, 0),
		Tail = ang(0.5 * ar, 0, 0),
	}
	local body = CFrame.new(0, alt - amassa * 0.18 * s, 0) * ang(-0.15 * ar + 0.08 * amassa, 0, 0)
	local idx = math.floor(ph / math.pi)
	if idx ~= a.lastStep then
		a.lastStep = idx
		a:_footDust(run and 1.0 or 0.7)
	end
	return pose, body
end

-- Pula como coelho/sapo: as duas pernas juntas, encolhe no ar
function ANDAR.saltita(a, e, run, ph, dt)
	local s = a.scale
	local c = (ph / math.pi) % 1
	local ar = janela(c, 0.12, 0.88)
	local chao = 1 - ar
	local pose = {
		LegL = ang(0.5 * chao - 0.7 * ar, 0, -0.05),
		LegR = ang(0.5 * chao - 0.7 * ar, 0, 0.05),
		KneeL = ang(-0.9 * chao - 0.2 * ar, 0, 0),
		KneeR = ang(-0.9 * chao - 0.2 * ar, 0, 0),
		ArmL = ang(0.6 * ar + 0.2, 0, -0.25),
		ArmR = ang(0.6 * ar + 0.2, 0, 0.25),
		Head = ang(0.1 * ar - 0.05, 0, 0),
		Tail = ang(0.5 * ar, 0, 0),
	}
	local body = CFrame.new(0, (ar * (run and 1.6 or 1.05) - chao * 0.12) * s, 0) * ang(-0.25 * ar + 0.06 * chao, 0, 0)
	local idx = math.floor(ph / math.pi)
	if idx ~= a.lastStep then
		a.lastStep = idx
		a:_footDust(run and 1.0 or 0.6)
	end
	return pose, body
end

-- Voadores: 3 jeitos de voar e inclinam nas curvas
local function asas(pose, abre, flap, tip)
	pose.WingL = ang(0, 0, -abre - flap)
	pose.WingR = ang(0, 0, abre + flap)
	if tip then
		pose.WingTipL = ang(0, 0, -tip)
		pose.WingTipR = ang(0, 0, tip)
	end
end

local function voar(a, e, movendo, run, k)
	local s, t = a.scale, a.t
	local pose = {}
	local alt, sobe = 1.7 * s, 0
	local x, z = 0, 0
	local tipo = e.voo
	local turn = clamp(a.turn or 0, -3, 3)
	if tipo == "zumbido" then
		-- inseto/morcego: asas rapidinhas e pequenos "trancos" no ar
		local f = sin(t * 30)
		asas(pose, 0.2, f * 0.45, nil)
		x = noise(t * 1.6, e.h) * 0.35 * s
		z = noise(e.h, t * 1.4) * 0.25 * s
		sobe = noise(t * 2.1, e.h + 9) * 0.3 * s
	elseif tipo == "planador" then
		-- bate as asas 3 vezes e plana
		local per = movendo and 2.2 or 2.8
		local c = ((t + e.h) % per) / per
		if c < 0.42 then
			local fl = sin(c / 0.42 * 3 * TAU)
			asas(pose, 0.1, fl * 0.85, nil)
			sobe = (c / 0.42) * 0.35 * s
		else
			local g = (c - 0.42) / 0.58
			asas(pose, -0.12 + sin(t * 3) * 0.04, 0, 0.1) -- asas abertas, pontinha pra cima
			sobe = (0.35 - g * 0.35) * s
		end
	else
		local fl = sin(t * (movendo and 12 or 9) * (k == 1 and 1.3 or 1))
		asas(pose, 0.15, fl * 0.8, nil)
		sobe = -cos(t * (movendo and 12 or 9)) * 0.12 * s -- sobe a cada batida para baixo
	end
	local body
	if movendo then
		body = CFrame.new(x, alt + sobe, z) * ang(run and -0.42 or -0.26, 0, clamp(-turn * 0.22, -0.55, 0.55))
		pose.LegL = ang(-0.9, 0, -0.05)
		pose.LegR = ang(-0.85, 0, 0.05)
		pose.ArmL = ang(-0.4, 0, -0.3)
		pose.ArmR = ang(-0.4, 0, 0.3)
		pose.Head = ang(0.25, clamp(turn * 0.1, -0.3, 0.3), 0)
		pose.Tail = ang(0.25 + sin(t * 5) * 0.12, sin(t * 3) * 0.2, 0)
	else
		-- parado: flutua fazendo um "8" bem devagar, perninhas balançando
		local ox = sin(t * 0.7 + e.h) * 0.45 * s + x
		local oz = sin(t * 1.4 + e.h) * 0.22 * s + z
		body = CFrame.new(ox, alt * 0.85 + sobe + sin(t * 1.9) * 0.12 * s, oz)
			* ang(sin(t * 1.4 + e.h) * 0.06 - 0.12 * k, sin(t * 0.7 + e.h) * 0.12, -cos(t * 0.7 + e.h) * 0.08)
		pose.LegL = ang(0.15 + sin(t * 2.3 + 1) * 0.18, 0, -0.06)
		pose.LegR = ang(0.15 + sin(t * 2.3 + 1.6) * 0.18, 0, 0.06)
		pose.ArmL = ang(0.2 + 0.7 * k, 0, -0.25 + sin(t * 2.4) * 0.1)
		pose.ArmR = ang(0.2 + 0.7 * k, 0, 0.25 - sin(t * 2.4) * 0.1)
		pose.Tail = ang(0.1, sin(t * 2) * 0.25, 0)
	end
	return pose, body
end

function ANDAR.voo(a, e, run, ph, dt)
	local p, b = voar(a, e, true, run, 0)
	return p, b
end

-- Peixe: nada no ar em "S" (na água fica na superfície)
local function nadar(a, e, ph, forca, flutua)
	local s, t = a.scale, a.t
	local sw = sin(ph)
	local pose = {
		Head = ang(0, -sin(ph - 0.5) * 0.2 * forca, 0),
		Tail = ang(0, sin(ph + 1.2) * 0.75 * forca, 0),
		ArmL = ang(0, sin(ph) * 0.3, -0.25 - sin(ph * 1.0 + 0.5) * 0.45 * forca),
		ArmR = ang(0, -sin(ph) * 0.3, 0.25 + sin(ph * 1.0 + 0.5) * 0.45 * forca),
	}
	local alt = flutua and (1.1 * s + sin(t * 1.5 + e.h) * 0.22 * s) or (sin(t * 2) * 0.12 * s)
	local body = CFrame.new(0, alt, 0) * ang(sin(t * 1.5 + e.h + 0.8) * 0.06, sw * 0.18 * forca, sw * 0.05)
	return pose, body
end

function ANDAR.peixe(a, e, run, ph, dt)
	local p, b = nadar(a, e, ph, run and 1.2 or 1, not a.inWater)
	return p, b
end

-- Nadador que não é peixe, dentro da água: rema com braços e pernas
function ANDAR.nado(a, e, run, ph, dt)
	local s, t = a.scale, a.t
	local sw = sin(ph)
	local body = CFrame.new(0, sin(t * 2) * 0.12 * s, 0) * ang(-0.25, sin(ph) * 0.15, sin(ph) * 0.06)
	local pose = {
		Tail = ang(0, sin(ph + 1.4) * 0.9, 0),
		ArmL = ang(1.2 + sw * 0.9, 0, -0.4),
		ArmR = ang(1.2 - sw * 0.9, 0, 0.4),
		LegL = ang(-0.3 + sw * 0.5, 0, 0),
		LegR = ang(-0.3 - sw * 0.5, 0, 0),
		Head = ang(0.3, -sin(ph) * 0.12, 0),
	}
	return pose, body
end

-- Rasteja como cobra (peixe em terra / monstros sem pernas)
function ANDAR.rasteja(a, e, run, ph, dt)
	local s = a.scale
	local sw = sin(ph)
	local pose = {
		Head = ang(0.08, -sin(ph - 0.8) * 0.3, 0),
		Tail = ang(0, sin(ph + 1.6) * 0.95, 0),
		ArmL = ang(0, sin(ph) * 0.5, -0.1),
		ArmR = ang(0, sin(ph + math.pi) * 0.5, 0.1),
		LegL = ang(sw * 0.3, 0, 0),
		LegR = ang(-sw * 0.3, 0, 0),
	}
	local body = CFrame.new(sin(ph) * 0.12 * s, abs(sin(ph)) * 0.04 * s, 0) * ang(0, sw * 0.28, sw * 0.08)
	return pose, body
end

--------------------------------------------------------------------------
-- PARADO (e pose de luta quando k = 1)
--------------------------------------------------------------------------
local PARADO = {}

local function respirar(a, e)
	local lento = (e.jeito == "firme") and 0.7 or ((e.jeito == "agitado") and 1.5 or 1)
	return sin(a.t * 2.2 * lento * e.ritmo)
end

-- troca de peso entre as pernas (devagar, de tempos em tempos)
local function pesoPerna(a, e)
	return clamp(noise(a.t * 0.18, e.h * 0.01) * 2.2, -1, 1)
end

function PARADO.passo(a, e, k)
	local s, t = a.scale, a.t
	local br = respirar(a, e)
	local pose, body
	if k == 1 then
		local b = abs(sin(t * 5.5))
		body = CFrame.new(0, b * 0.12 * s - 0.1 * s, 0) * ang(-0.12, 0, sin(t * 2.75) * 0.04)
		pose = {
			ArmL = ang(1.0 + b * 0.15, 0.2, -0.25),
			ArmR = ang(1.0 + (1 - b) * 0.15, -0.2, 0.25),
			ElbowL = ang(1.2, 0, 0),
			ElbowR = ang(1.2, 0, 0),
			LegL = ang(0.3, 0, -0.14),
			LegR = ang(-0.25, 0, 0.14),
			KneeL = ang(-0.5, 0, 0),
			KneeR = ang(-0.25, 0, 0),
		}
	else
		local w = pesoPerna(a, e)
		-- quadril vai para o lado da perna de apoio; a outra dobra o joelho
		body = CFrame.new(w * 0.08 * s, (br * 0.5 + 0.5) * 0.05 * s - abs(w) * 0.03 * s, 0)
			* ang(br * 0.015, w * 0.04, -w * 0.045)
		pose = {
			ArmL = ang(0.05 + br * 0.05, 0, -0.08 - br * 0.05 + w * 0.04),
			ArmR = ang(0.05 + br * 0.05, 0, 0.08 + br * 0.05 + w * 0.04),
			LegL = ang(0.1 * math.max(0, -w), 0, w * 0.04),
			LegR = ang(0.1 * math.max(0, w), 0, w * 0.04),
			KneeL = ang(-0.3 * math.max(0, -w), 0, 0),
			KneeR = ang(-0.3 * math.max(0, w), 0, 0),
		}
		if e.passo == "fofo" then
			-- balança de um lado pro outro, fofinho
			body = body * ang(0, 0, sin(t * 1.6) * 0.05)
			pose.ArmL = ang(0.1, 0, -0.35 - sin(t * 3.2) * 0.08)
			pose.ArmR = ang(0.1, 0, 0.35 + sin(t * 3.2) * 0.08)
		elseif e.passo == "marcha" then
			pose.ArmL = ang(0, 0, -0.05)
			pose.ArmR = ang(0, 0, 0.05)
			body = body * ang(0.05, 0, 0)
		elseif e.passo == "gingado" then
			body = body * ang(0, sin(t * 1.2) * 0.06, sin(t * 2.4) * 0.03)
		end
	end
	pose.WingL = ang(0, 0, -0.1 - sin(t * 2) * 0.12)
	pose.WingR = ang(0, 0, 0.1 + sin(t * 2) * 0.12)
	return pose, body
end

function PARADO.trote(a, e, k)
	local s, t = a.scale, a.t
	local br = respirar(a, e)
	if k == 1 then
		-- abaixa a cabeça e fica pronto para o bote
		local b = sin(t * 4)
		return {
			Head = ang(-0.3 + b * 0.04, 0, 0),
			ArmL = ang(-0.25, 0, -0.08),
			ArmR = ang(-0.25, 0, 0.08),
			LegL = ang(0.25, 0, 0),
			LegR = ang(0.25, 0, 0),
			Tail = ang(0.6, sin(t * 9) * 0.35, 0),
		}, CFrame.new(0, -0.15 * s + b * 0.03 * s, 0) * ang(-0.08, 0, 0)
	end
	local w = pesoPerna(a, e)
	return {
		ArmL = ang(w * 0.04, 0, 0),
		ArmR = ang(-w * 0.04, 0, 0),
		LegL = ang(-w * 0.03, 0, 0),
		LegR = ang(w * 0.03, 0, 0),
		Tail = ang(0.1 + br * 0.04, sin(t * (e.pesado and 1.6 or 2.6)) * 0.4, 0),
	}, CFrame.new(0, br * 0.035 * s, 0) * ang(br * 0.012, 0, w * 0.03)
end

function PARADO.geleia(a, e, k)
	local s, t = a.scale, a.t
	-- treme como gelatina: a cabeça sobe e desce "amassando"
	local j = sin(t * 3.1 * e.ritmo)
	local w = noise(t * 0.5, e.h * 0.01)
	local pose = {
		Head = CFrame.new(0, j * 0.07 * s, 0) * ang(0, w * 0.2, sin(t * 1.7) * 0.06),
		ArmL = ang(0.1 + 0.6 * k, 0, -0.25 - j * 0.12),
		ArmR = ang(0.1 + 0.6 * k, 0, 0.25 + j * 0.12),
		LegL = ang(0, 0, -0.05),
		LegR = ang(0, 0, 0.05),
	}
	local body = CFrame.new(0, -abs(j) * 0.03 * s - 0.08 * s * k, 0) * ang(-0.06 * k, 0, sin(t * 1.7 + 0.5) * 0.05)
	return pose, body
end

function PARADO.bamboleio(a, e, k)
	local s, t = a.scale, a.t
	local r = sin(t * 1.3 * e.ritmo)
	return {
		ArmL = ang(0.1 + 0.7 * k, 0, -0.3 - abs(r) * 0.08),
		ArmR = ang(0.1 + 0.7 * k, 0, 0.3 + abs(r) * 0.08),
		Head = CFrame.new(0, math.max(0, sin(t * 6)) * 0.02 * s, 0) * ang(0, 0, r * 0.05),
		LegL = ang(0, 0, -0.04),
		LegR = ang(0, 0, 0.04),
	}, CFrame.new(0, 0, 0) * ang(-0.06 * k, 0, r * 0.06)
end

function PARADO.quica(a, e, k)
	-- parado: NÃO pula. Só fica "molinho", respirando
	local p, b = PARADO.geleia(a, e, k)
	return p, b
end

function PARADO.saltita(a, e, k)
	local s, t = a.scale, a.t
	local br = respirar(a, e)
	-- agachadinho, pronto para pular, mas parado (só respira e mexe a cabeça)
	return {
		LegL = ang(0.25, 0, -0.05),
		LegR = ang(0.25, 0, 0.05),
		KneeL = ang(-0.45 - br * 0.05, 0, 0),
		KneeR = ang(-0.45 - br * 0.05, 0, 0),
		ArmL = ang(0.2 + 0.7 * k, 0, -0.2),
		ArmR = ang(0.2 + 0.7 * k, 0, 0.2),
	}, CFrame.new(0, -0.1 * s + br * 0.03 * s, 0) * ang(-0.05 - 0.05 * k, 0, 0)
end

function PARADO.voo(a, e, k)
	return voar(a, e, false, false, k)
end

function PARADO.peixe(a, e, k)
	local t = a.t
	-- flutua mexendo as nadadeiras devagarinho
	return nadar(a, e, t * 1.6 * e.ritmo, 0.45 + 0.4 * k, not a.inWater)
end

function PARADO.nado(a, e, k)
	local s, t = a.scale, a.t
	return {
		Tail = ang(0, sin(t * 3) * 0.5, 0),
		ArmL = ang(0.6 + 0.3 * k, 0, -0.3 - sin(t * 3) * 0.3),
		ArmR = ang(0.6 + 0.3 * k, 0, 0.3 + sin(t * 3) * 0.3),
		LegL = ang(sin(t * 2) * 0.2, 0, 0),
		LegR = ang(-sin(t * 2) * 0.2, 0, 0),
	}, CFrame.new(0, sin(t * 1.6) * 0.15 * s, 0) * ang(sin(t * 1.6 + 0.6) * 0.06, sin(t * 0.9) * 0.12, 0)
end

function PARADO.rasteja(a, e, k)
	local s, t = a.scale, a.t
	local br = respirar(a, e)
	return {
		Head = ang(0.05 + 0.15 * k, noise(t * 0.3, e.h) * 0.5, 0),
		Tail = ang(0, sin(t * 1.2) * 0.35, 0),
		ArmL = ang(0, sin(t * 2) * 0.1, -0.1),
		ArmR = ang(0, -sin(t * 2) * 0.1, 0.1),
	}, CFrame.new(0, br * 0.03 * s, 0) * ang(0, sin(t * 0.6) * 0.08, 0)
end

--------------------------------------------------------------------------
-- Toque de personalidade do elemento (bem leve, por cima da pose)
--------------------------------------------------------------------------
local function jeitoElemento(a, e, pose, body, parado)
	local t, s = a.t, a.scale
	local j = e.jeito
	if j == "agitado" then
		body = body * CFrame.new(0, abs(sin(t * 7.5)) * 0.025 * s, 0)
	elseif j == "eletrico" then
		-- tremidinhas rápidas de vez em quando
		local z = noise(t * 0.7, e.h)
		if z > 0.32 then
			body = body * ang(0, sin(t * 45) * 0.03, sin(t * 38) * 0.03)
		end
	elseif j == "balanco" and parado then
		body = body * ang(0, 0, sin(t * 0.9 + e.h) * 0.045)
		pose.Head = (pose.Head or CFrame.identity) * ang(0, 0, sin(t * 0.9 + e.h + 0.6) * 0.06)
	elseif j == "ondulado" and parado then
		body = body * ang(sin(t * 1.1) * 0.025, 0, sin(t * 0.8) * 0.035)
	elseif j == "sorrateiro" then
		body = body * ang(parado and -0.06 or -0.04, 0, 0)
		if parado then
			pose.Head = (pose.Head or CFrame.identity) * ang(-0.05, sin(t * 0.5) * 0.25, 0)
		end
	end
	return pose, body
end

--------------------------------------------------------------------------
-- API usada pelo MonsterAnimator
--------------------------------------------------------------------------
function S.modoAndar(a, e)
	if e.nadaNaAgua and a.inWater and e.andar ~= "peixe" and e.andar ~= "voo" then
		return "nado"
	end
	return e.andar
end

local CADENCIA = { geleia = 1.5, bamboleio = 1.2, quica = 1.1, peixe = 1.3, rasteja = 1.15 }
local PISA = { passo = true, trote = true, geleia = true, bamboleio = true }

-- devolve pose, body para Walk/Run
function S.andar(a, e, run, dt)
	local modo = S.modoAndar(a, e)
	local s = a.scale
	local base = math.clamp(a.speed / (3.2 * math.max(s, 0.3)), 0.8, 4) * (run and 1.15 or 1)
	local f = ANDAR[modo] or ANDAR.passo
	-- a cadência depende do estilo (blob: passinhos rápidos; pesado: devagar)
	local mult = CADENCIA[modo] or 1
	if modo == "trote" and e.pesado then
		mult = 0.75
	end
	a.walkPhase += dt * base * math.pi * mult * e.ritmo
	local pose, body = f(a, e, run, a.walkPhase, dt)
	-- poeirinha nos passos quando corre
	if run and PISA[modo] then
		local idx = math.floor(a.walkPhase / math.pi)
		if idx ~= a.lastStep then
			a.lastStep = idx
			a:_footDust(e.pesado and 1.1 or 0.7)
		end
	end
	return jeitoElemento(a, e, pose, body, false)
end

-- devolve pose, body para Idle (k = 0) ou Battle (k = 1)
function S.parado(a, e, k, dt)
	local modo = S.modoAndar(a, e)
	local f = PARADO[modo] or PARADO.passo
	local pose, body = f(a, e, k)
	-- cabeça olhando em volta (se o estilo não decidiu a cabeça)
	if not pose.Head then
		local t, seed = a.t, a.seed
		pose.Head = ang(
			noise(t * 0.35, seed) * 0.22 - 0.05 * k,
			noise(seed, t * 0.3) * 0.65 * (1 - k * 0.6),
			noise(t * 0.2, seed + 5) * 0.08
		)
	end
	pose.Tail = pose.Tail or ang(0.05, sin(a.t * 2.5) * 0.35, 0)
	if k == 0 then
		return jeitoElemento(a, e, pose, body, true)
	end
	return pose, body
end

--------------------------------------------------------------------------
-- MANIAS (cada uma: duração, função(a, tt) -> pose, body, eventos opcionais)
--------------------------------------------------------------------------
local MANIAS = {}
S.MANIAS = MANIAS

function MANIAS.olhar(a)
	return 1.8, function(x)
		local e = sin(x * math.pi)
		return {
			Head = ang(-0.1 * e, sin(x * TAU) * 0.8, sin(x * TAU) * 0.1),
		}, ang(0, sin(x * TAU) * 0.15, 0)
	end
end

function MANIAS.pulinho(a)
	local s = a.scale
	return 0.75, function(x)
		local sobe = sin(clamp((x - 0.2) / 0.6, 0, 1) * math.pi)
		local agacha = (x < 0.2 and sin(x / 0.2 * math.pi) or 0) + (x > 0.8 and sin((x - 0.8) / 0.2 * math.pi) or 0)
		return {
			LegL = ang(0.3 * agacha - 0.2 * sobe, 0, 0),
			LegR = ang(0.3 * agacha - 0.2 * sobe, 0, 0),
			KneeL = ang(-0.9 * agacha - 0.3 * sobe, 0, 0),
			KneeR = ang(-0.9 * agacha - 0.3 * sobe, 0, 0),
			ArmL = ang(0.4 * sobe, 0, -0.9 * sobe),
			ArmR = ang(0.4 * sobe, 0, 0.9 * sobe),
			Head = ang(-0.25 * sobe, 0, 0),
		}, CFrame.new(0, (sobe * 1.2 - agacha * 0.25) * s, 0) * ang(-0.1 * agacha, 0, 0)
	end
end

function MANIAS.espreguicar(a)
	return 2.0, function(x)
		local e = sin(clamp(x / 0.85, 0, 1) * math.pi)
		return {
			ArmL = ang(2.7 * e, 0, -0.25 * e),
			ArmR = ang(2.7 * e, 0, 0.25 * e),
			ElbowL = ang(0.1, 0, 0),
			ElbowR = ang(0.1, 0, 0),
			Head = ang(0.35 * e, 0, sin(x * 9) * 0.05 * e),
		}, ang(0.12 * e, 0, 0)
	end
end

function MANIAS.danca(a)
	local s = a.scale
	return 2.2, function(x, tt)
		local e = sin(x * math.pi)
		local b = sin(tt * 9)
		return {
			ArmL = ang(1.2 + b * 0.5, 0, -0.5),
			ArmR = ang(1.2 - b * 0.5, 0, 0.5),
			ElbowL = ang(1.0, 0, 0),
			ElbowR = ang(1.0, 0, 0),
			LegL = ang(math.max(0, b) * 0.5, 0, -0.1),
			LegR = ang(math.max(0, -b) * 0.5, 0, 0.1),
			Head = ang(0, 0, b * 0.2),
			Tail = ang(0.2, b * 0.8, 0),
		}, CFrame.new(0, abs(b) * 0.2 * s * e, 0) * ang(0, b * 0.25 * e, b * 0.12 * e)
	end
end

function MANIAS.rabo(a)
	return 1.4, function(x, tt)
		local e = sin(x * math.pi)
		return {
			Tail = ang(0.3 * e, sin(tt * 16) * 0.9 * e, 0),
			Head = ang(0, 0, sin(tt * 8) * 0.15 * e),
		}, ang(0, 0, sin(tt * 8) * 0.05 * e)
	end
end

-- dá tchau com a mão
function MANIAS.acenar(a)
	return 1.9, function(x, tt)
		local e = suave(x / 0.2) * (1 - suave((x - 0.8) / 0.2))
		return {
			ArmR = ang(2.5 * e, 0, (0.35 + sin(tt * 13) * 0.4) * e),
			ElbowR = ang(0.5 * e, 0, 0),
			Head = ang(0.05 * e, 0.2 * e, -0.12 * e),
		}, ang(0, 0.12 * e, -0.04 * e)
	end
end

-- coça a cabeça
function MANIAS.cocar_cabeca(a)
	return 1.8, function(x, tt)
		local e = suave(x / 0.2) * (1 - suave((x - 0.8) / 0.2))
		return {
			ArmL = ang(2.6 * e, 0, -0.5 * e),
			ElbowL = ang((1.3 + sin(tt * 18) * 0.25) * e, 0, 0),
			Head = ang(-0.05 * e, -0.1 * e, 0.18 * e),
		}, ang(0, 0, 0.03 * e)
	end
end

-- bocejo: estica o pescoço, abre os braços e relaxa
function MANIAS.bocejar(a)
	return 2.2, function(x)
		local e = janela(x, 0, 0.8)
		return {
			Head = ang(0.45 * e, 0, sin(x * 6) * 0.04 * e),
			ArmL = ang(0.4 * e, 0, -0.7 * e),
			ArmR = ang(0.4 * e, 0, 0.7 * e),
			ElbowL = ang(0.9 * e, 0, 0),
			ElbowR = ang(0.9 * e, 0, 0),
		}, ang(0.1 * e, 0, 0)
	end
end

-- quadrúpede senta como cachorrinho
function MANIAS.sentar(a)
	local s = a.scale
	return 3.6, function(x, tt)
		local e = suave(x / 0.18) * (1 - suave((x - 0.82) / 0.18))
		return {
			LegL = ang(1.1 * e, 0, -0.1 * e),
			LegR = ang(1.1 * e, 0, 0.1 * e),
			KneeL = ang(-1.4 * e, 0, 0),
			KneeR = ang(-1.4 * e, 0, 0),
			ArmL = ang(-0.45 * e, 0, 0),
			ArmR = ang(-0.45 * e, 0, 0),
			Head = ang(0.15 * e, sin(tt * 1.5) * 0.3 * e, sin(tt * 1.5) * 0.08 * e),
			Tail = ang(-0.2 * e, sin(tt * 10) * 0.6 * e, 0),
		}, CFrame.new(0, -0.45 * s * e, 0.2 * s * e) * ang(0.38 * e, 0, 0)
	end
end

-- cheira o chão
function MANIAS.farejar(a)
	return 2.2, function(x, tt)
		local e = janela(x, 0, 1)
		return {
			Head = ang(-0.65 * e + sin(tt * 20) * 0.05 * e, sin(x * TAU) * 0.35 * e, 0),
			ArmL = ang(-0.1 * e, 0, 0),
			ArmR = ang(-0.1 * e, 0, 0),
			Tail = ang(0.3 * e, sin(tt * 7) * 0.4 * e, 0),
		}, ang(-0.1 * e, 0, 0)
	end
end

-- coça a orelha com a pata de trás
function MANIAS.cocar_orelha(a)
	return 1.8, function(x, tt)
		local e = suave(x / 0.15) * (1 - suave((x - 0.85) / 0.15))
		return {
			LegL = ang((0.9 + sin(tt * 24) * 0.25) * e, 0, -0.35 * e),
			Head = ang(-0.1 * e, -0.25 * e, -0.3 * e),
			Tail = ang(0, sin(tt * 6) * 0.3 * e, 0),
		}, ang(0, 0, 0.1 * e)
	end
end

-- se sacode como cachorro molhado
function MANIAS.sacudir(a)
	local ev = {
		{
			at = 0.5,
			fn = function()
				if perto(a, 120) then
					for _ = 1, 10 do
						Effects.drip(a:_bodyWorld() + V3(rng:NextNumber(-1.5, 1.5), rng:NextNumber(-1, 1), rng:NextNumber(-1.5, 1.5)) * a.scale)
					end
					Effects.spray(a:_bodyWorld(), V3(rng:NextNumber(-1, 1), 0.6, rng:NextNumber(-1, 1)), Color3.fromRGB(150, 215, 255))
				end
			end,
		},
	}
	return 1.4, function(x, tt)
		local e = janela(x, 0.1, 0.95)
		local q = sin(tt * 24) * e
		return {
			Head = ang(0, -q * 0.35, -q * 0.2),
			Tail = ang(0.2, q * 0.8, 0),
			ArmL = ang(0, 0, -q * 0.15),
			ArmR = ang(0, 0, -q * 0.15),
		}, ang(0, q * 0.18, q * 0.12)
	end, ev
end

-- voador arruma as penas
function MANIAS.arrumar_penas(a)
	return 2.0, function(x, tt)
		local e = suave(x / 0.2) * (1 - suave((x - 0.8) / 0.2))
		local lado = (a.seed % 2 < 1) and 1 or -1
		local p = {
			Head = ang(-0.35 * e + sin(tt * 16) * 0.05 * e, 1.1 * e * lado, 0),
		}
		if lado > 0 then
			p.WingL = ang(0.3 * e, 0, -0.6 * e)
		else
			p.WingR = ang(0.3 * e, 0, 0.6 * e)
		end
		return p, ang(0, 0, 0.1 * e * lado)
	end
end

-- cambalhota no ar (voador)
function MANIAS.looping(a)
	local s = a.scale
	return 1.5, function(x)
		local g = suave(clamp((x - 0.1) / 0.8, 0, 1))
		local e = janela(x, 0, 1)
		return {
			WingL = ang(0, 0, -0.6 * e),
			WingR = ang(0, 0, 0.6 * e),
			LegL = ang(-0.8 * e, 0, 0),
			LegR = ang(-0.8 * e, 0, 0),
		}, CFrame.new(0, (1.2 * e + 0.8) * s - 0.8 * s, 0) * CFrame.new(0, 1.2 * s, 0) * ang(-g * TAU, 0, 0) * CFrame.new(0, -1.2 * s, 0)
	end
end

-- piruetinha (inseto)
function MANIAS.pirueta(a)
	return 1.0, function(x)
		local g = suave(x)
		return {}, ang(0, g * TAU, sin(x * math.pi) * 0.3)
	end
end

-- peixe dá uma cambalhota de lado
function MANIAS.cambalhota(a)
	local s = a.scale
	return 1.3, function(x)
		local g = suave(clamp((x - 0.1) / 0.8, 0, 1))
		return {
			Tail = ang(0, sin(x * 30) * 0.6, 0),
		}, CFrame.new(0, sin(x * math.pi) * 0.8 * s, 0) * ang(0, 0, g * TAU)
	end
end

-- peixe solta bolhas
function MANIAS.bolhas(a)
	local ev = {}
	for i = 1, 4 do
		table.insert(ev, {
			at = 0.25 + i * 0.25,
			fn = function()
				if perto(a, 110) then
					Effects.bubbles(a:_mouthWorld(), 2)
				end
			end,
		})
	end
	return 1.6, function(x, tt)
		local e = janela(x, 0, 1)
		return {
			Head = ang(0.15 * e, 0, 0),
			ArmL = ang(0, 0, -0.3 - sin(tt * 14) * 0.5 * e),
			ArmR = ang(0, 0, 0.3 + sin(tt * 14) * 0.5 * e),
		}, ang(0.08 * e, 0, 0)
	end, ev
end

-- blob derrete no chão e volta esticando (com mola)
function MANIAS.derreter(a)
	local s = a.scale
	return 1.8, function(x, tt)
		local desce = suave(x / 0.35) * (1 - suave((x - 0.5) / 0.15))
		local mola = (x > 0.5) and sin((x - 0.5) / 0.5 * math.pi * 3) * (1 - x) * 1.6 or 0
		return {
			Head = CFrame.new(0, (-0.45 * desce + 0.3 * mola) * s, 0),
			ArmL = ang(0, 0, (-1.2 * desce + 0.3 * mola)),
			ArmR = ang(0, 0, (1.2 * desce - 0.3 * mola)),
		}, CFrame.new(0, (-0.25 * desce + 0.12 * mola) * s, 0)
	end
end

-- blob balança como gelatina cutucada
function MANIAS.gelatina(a)
	return 1.4, function(x, tt)
		local w = sin(tt * 15) * (1 - x) * janela(x, 0, 1)
		return {
			Head = ang(0, 0, -w * 0.3),
			ArmL = ang(0, 0, -0.3 - w * 0.4),
			ArmR = ang(0, 0, 0.3 - w * 0.4),
		}, ang(0, 0, w * 0.2)
	end
end

-- objeto gira no lugar
function MANIAS.girar(a)
	return 1.3, function(x)
		local g = suave(x)
		local e = janela(x, 0, 1)
		return {
			ArmL = ang(0, 0, -1.2 * e),
			ArmR = ang(0, 0, 1.2 * e),
		}, ang(0, g * TAU, 0)
	end
end

-- objeto: a tampa pula e cai de volta
function MANIAS.tampa(a)
	local s = a.scale
	return 1.2, function(x)
		local sobe = janela(x, 0.1, 0.6)
		local quica = (x > 0.6) and abs(sin((x - 0.6) / 0.4 * math.pi * 2)) * (1 - x) * 0.6 or 0
		return {
			Head = CFrame.new(0, (sobe * 0.8 + quica * 0.3) * s, 0) * ang(0, sobe * 1.5, sobe * 0.2),
			ArmL = ang(0.6 * sobe, 0, -0.5 * sobe),
			ArmR = ang(0.6 * sobe, 0, 0.5 * sobe),
		}, ang(0, 0, 0)
	end
end

-- objeto quase cai e se equilibra
function MANIAS.tombar(a)
	return 1.8, function(x, tt)
		local lado = (a.seed % 2 < 1) and 1 or -1
		local inc = (x < 0.35) and suave(x / 0.35) * 0.35 or 0.35 * cos((x - 0.35) * 14) * (1 - (x - 0.35) / 0.65)
		return {
			ArmL = ang(0.2, 0, -0.4 - abs(inc) * 3),
			ArmR = ang(0.2, 0, 0.4 + abs(inc) * 3),
			Head = ang(0, 0, -inc * 0.5),
		}, ang(0, 0, inc * lado)
	end
end

-- GELO: treme de frio abraçando o corpo
function MANIAS.tremer(a)
	local s = a.scale
	return 1.6, function(x, tt)
		local e = suave(x / 0.15) * (1 - suave((x - 0.85) / 0.15))
		local q = sin(tt * 48) * e
		return {
			ArmL = ang(1.1 * e, 0.6 * e, 0.5 * e),
			ArmR = ang(1.1 * e, -0.6 * e, -0.5 * e),
			ElbowL = ang(1.2 * e, 0, 0),
			ElbowR = ang(1.2 * e, 0, 0),
			Head = ang(-0.1 * e, q * 0.06, 0),
			KneeL = ang(-0.25 * e, 0, 0),
			KneeR = ang(-0.25 * e, 0, 0),
		}, CFrame.new(q * 0.05 * s, -0.05 * s * e, 0) * ang(-0.05 * e, 0, 0)
	end
end

-- ELÉTRICO: levanta e solta faíscas
function MANIAS.faisca(a)
	local ev = {
		{
			at = 0.35,
			fn = function()
				if perto(a, 120) then
					Effects.sparkles(a:_bodyWorld(), Color3.fromRGB(255, 235, 80), 12, 2.4 * a.scale)
				end
			end,
		},
	}
	return 1.3, function(x, tt)
		local e = janela(x, 0.2, 0.75)
		local q = sin(tt * 55) * e
		return {
			ArmL = ang(0.5 * e, 0, -1.2 * e + q * 0.1),
			ArmR = ang(0.5 * e, 0, 1.2 * e - q * 0.1),
			Head = ang(0.2 * e, q * 0.1, q * 0.1),
			WingL = ang(0, 0, -0.8 * e),
			WingR = ang(0, 0, 0.8 * e),
		}, ang(q * 0.04, q * 0.05, q * 0.05)
	end, ev
end

-- FOGO: espirro de faíscas
function MANIAS.espirro(a)
	local ev = {
		{
			at = 0.62,
			fn = function()
				if perto(a, 120) then
					local cf = a:_baseCF()
					Effects.burst(a:_mouthWorld(), {
						count = 10,
						color = { Color3.fromRGB(255, 120, 40), Color3.fromRGB(255, 210, 80) },
						speed = 9,
						up = 0.3,
						size = 0.35 * math.sqrt(a.scale),
						life = 0.5,
						gravity = -4,
					})
					Effects.particle(a:_mouthWorld(), cf.LookVector * 6 + V3(0, 1, 0), {
						size = 0.8 * math.sqrt(a.scale),
						color = Color3.fromRGB(120, 110, 110),
						transparency = 0.4,
						life = 0.9,
						gravity = -3,
					})
				end
			end,
		},
	}
	return 1.4, function(x)
		local prepara = suave(x / 0.55) * (x < 0.6 and 1 or 0)
		local atchim = janela(x, 0.58, 0.95)
		return {
			Head = ang(0.45 * prepara - 0.55 * atchim, 0, 0),
			ArmL = ang(0.3 * prepara, 0, -0.3 * prepara),
			ArmR = ang(0.3 * prepara, 0, 0.3 * prepara),
		}, ang(0.12 * prepara - 0.18 * atchim, 0, 0)
	end, ev
end

-- PLANTA: toma sol de braços abertos
function MANIAS.fotossintese(a)
	local ev = {
		{
			at = 0.5,
			fn = function()
				if perto(a, 120) then
					Effects.sparkles(a:_partWorld("Head") + V3(0, 1.5 * a.scale, 0), Color3.fromRGB(150, 255, 120), 8, 1.8 * a.scale)
				end
			end,
		},
	}
	return 2.6, function(x, tt)
		local e = suave(x / 0.2) * (1 - suave((x - 0.8) / 0.2))
		return {
			ArmL = ang(2.6 * e, 0, -0.7 * e),
			ArmR = ang(2.6 * e, 0, 0.7 * e),
			Head = ang(0.5 * e, 0, sin(tt * 1.5) * 0.1 * e),
			WingL = ang(0, 0, -0.5 * e),
			WingR = ang(0, 0, 0.5 * e),
		}, ang(0.08 * e, 0, sin(tt * 1.5) * 0.06 * e)
	end, ev
end

-- TERRA: bate o pé no chão (sobe poeira)
function MANIAS.pisotear(a)
	local ev = {
		{
			at = 0.5,
			fn = function()
				if perto(a, 140) then
					Effects.dust(a:_feetWorld(), 1.6 * math.sqrt(a.scale))
				end
			end,
		},
		{
			at = 1.05,
			fn = function()
				if perto(a, 140) then
					Effects.dust(a:_feetWorld(), 1.6 * math.sqrt(a.scale))
				end
			end,
		},
	}
	return 1.5, function(x)
		local p1 = janela(x, 0.05, 0.36)
		local p2 = janela(x, 0.42, 0.72)
		return {
			LegR = ang(0.9 * p1, 0, 0),
			KneeR = ang(-1.1 * p1, 0, 0),
			LegL = ang(0.9 * p2, 0, 0),
			KneeL = ang(-1.1 * p2, 0, 0),
			ArmL = ang(0.5 * (p1 + p2), 0, -0.4 * (p1 + p2)),
			ArmR = ang(0.5 * (p1 + p2), 0, 0.4 * (p1 + p2)),
			Head = ang(-0.15 * (p1 + p2), 0, 0),
		}, ang(0, 0, 0.06 * p1 - 0.06 * p2)
	end, ev
end

-- SOMBRA: afunda no chão e volta (soltando fumacinha roxa)
function MANIAS.sumir(a)
	local s = a.scale
	local ev = {
		{
			at = 0.4,
			fn = function()
				if perto(a, 120) then
					for _ = 1, 8 do
						local p = a:_feetWorld() + V3(rng:NextNumber(-1.5, 1.5), 0.3, rng:NextNumber(-1.5, 1.5)) * math.sqrt(s)
						Effects.particle(p, V3(0, rng:NextNumber(2, 5), 0), {
							size = rng:NextNumber(0.4, 0.8) * math.sqrt(s),
							color = { Color3.fromRGB(120, 60, 200), Color3.fromRGB(40, 20, 70) },
							transparency = 0.3,
							life = rng:NextNumber(0.7, 1.2),
							gravity = -2,
							drag = 2,
						})
					end
				end
			end,
		},
	}
	return 2.0, function(x)
		local e = suave(x / 0.35) * (1 - suave((x - 0.6) / 0.3))
		return {
			Head = ang(-0.2 * e, 0, 0),
			ArmL = ang(0, 0, -0.9 * e),
			ArmR = ang(0, 0, 0.9 * e),
		}, CFrame.new(0, -0.7 * s * e, 0) * ang(0, e * 1.2, 0)
	end, ev
end

-- lista de manias de cada monstro (pela forma + elemento)
function S.manias(a, e)
	local lista = { "olhar" }
	local modo = e.andar
	local function add(...)
		for _, n in ipairs({ ... }) do
			table.insert(lista, n)
		end
	end
	if modo == "voo" then
		add("arrumar_penas", e.voo == "zumbido" and "pirueta" or "looping")
	elseif modo == "peixe" then
		add("cambalhota", "bolhas", "bolhas")
	elseif modo == "rasteja" then
		add("bolhas", "olhar")
	elseif modo == "trote" then
		add("sentar", "farejar", "cocar_orelha")
	elseif modo == "geleia" or modo == "quica" then
		add("derreter", "gelatina")
		if modo == "quica" then
			add("pulinho")
		end
	elseif modo == "bamboleio" then
		add("girar", "tampa", "tombar")
	elseif modo == "saltita" then
		add("pulinho", "espreguicar")
	else
		add("espreguicar", "danca", "acenar", "cocar_cabeca", "bocejar")
	end
	-- mania do elemento (só onde a pose combina com o corpo)
	local el = e.elemento
	local temBracos = (modo == "passo" or modo == "geleia" or modo == "quica" or modo == "bamboleio" or modo == "saltita")
	if el == "Fogo" and modo ~= "peixe" then
		add("espirro", "espirro")
	elseif el == "Gelo" and (temBracos or modo == "trote") then
		add("tremer", "tremer")
	elseif el == "Eletrico" then
		add("faisca", "faisca")
	elseif el == "Planta" and (temBracos or modo == "voo") then
		add("fotossintese", "fotossintese")
	elseif el == "Agua" and (modo == "trote" or temBracos) then
		add("sacudir", "sacudir")
	elseif el == "Sombra" and modo ~= "voo" and modo ~= "peixe" then
		add("sumir", "sumir")
	elseif el == "Terra" and (modo == "passo" or modo == "trote" or modo == "saltita") then
		add("pisotear", "pisotear")
	end
	if a.joints and a.joints.Tail and modo ~= "peixe" then
		add("rabo")
	end
	return lista
end

return S
