-- Prévia em VÍDEO das animações dos monstros (roda o MonsterAnimator de verdade, quadro a quadro)
-- Uso: python3 tools/preview/cena.py tools/preview/cenas_anim.lua /tmp/anim.json
--      node tools/preview/anim.js /tmp/anim.json /tmp/quadros && ffmpeg ... (ver LEIAME)
-- ANIM_CENA (global, opcional): "parado" ou "andando"; ANIM_SEG: segundos.
local Builder = require(SRC.shared.Monstros.MonsterBuilder)
local Data = require(SRC.shared.Monstros.MonsterData)
local MA = require(SRC.shared.Animations.MonsterAnimator)
local Styles = require(SRC.shared.Animations.MonsterStyles)
-- sem água nem efeitos de partícula na prévia
require(SRC.shared.Animations.WaterDetector).query = function() return nil end
local Effects = require(SRC.shared.Animations.Effects)
for k, v in pairs(Effects) do if type(v) == "function" then Effects[k] = function() end end end

local FPS = ANIM_FPS or 24
local SEG = ANIM_SEG or 6
local MODO = ANIM_CENA or "parado"

-- um monstro de cada estilo
local QUER = { "passo", "trote", "geleia", "bamboleio", "voo", "peixe", "quica", "saltita", "rasteja" }
local achados, ordem = {}, {}
local function estiloDe(spec)
	local fake = { GetAttribute = function(_, k)
		if k == "Forma" then return spec.forma elseif k == "Locomocao" then return spec.locomocao
		elseif k == "Elemento" then return spec.elemento elseif k == "MonstroId" then return spec.id end
	end, Name = spec.id }
	return Styles.escolher(fake)
end
for _, spec in ipairs(Data.LISTA) do
	local e = estiloDe(spec)
	if not achados[e.andar] and table.find(QUER, e.andar) then
		achados[e.andar] = spec
	end
end
for _, k in ipairs(QUER) do if achados[k] then table.insert(ordem, achados[k]) end end
if ESCOLHA then ordem = {} for _, id in ipairs(ESCOLHA) do table.insert(ordem, Data.LISTA_POR_ID[id]) end end

-- recalcula as posições depois de mexer nos Motor6D (o Roblox faz isso sozinho)
local function propagar(model)
	local motores, soldas, wc = {}, {}, {}
	for _, d in ipairs(model:GetDescendants()) do
		if d.ClassName == "Motor6D" then table.insert(motores, d)
		elseif d.ClassName == "Weld" then table.insert(soldas, d)
		elseif d.ClassName == "WeldConstraint" then table.insert(wc, d) end
	end
	local feito = { [model.PrimaryPart] = true }
	local mudou = true
	while mudou do
		mudou = false
		for _, m in ipairs(motores) do
			if feito[m.Part0] and not feito[m.Part1] then
				m.Part1.CFrame = m.Part0.CFrame * m.C0 * m.C1:Inverse()
				feito[m.Part1] = true; mudou = true
			end
		end
		for _, w in ipairs(soldas) do
			if feito[w.Part0] and not feito[w.Part1] then
				w.Part1.CFrame = w.Part0.CFrame * w.C0 * (w.C1 or CFrame.new()):Inverse()
				feito[w.Part1] = true; mudou = true
			end
		end
		for _, w in ipairs(wc) do
			if feito[w.Part0] and not feito[w.Part1] then
				w.Part1.CFrame = w.Part0.CFrame * w._off
				feito[w.Part1] = true; mudou = true
			end
		end
	end
end

local mons = {}
local COLS = math.min(#ordem, 3)
for i, spec in ipairs(ordem) do
	local col = (i - 1) % COLS
	local lin = math.floor((i - 1) / COLS)
	local x = (col - (COLS - 1) / 2) * 21
	local z = lin * 22
	local cf = CFrame.new(x, 0, z)
	local m = Builder.build(spec.id, 2, cf, { pai = false })
	m:SetAttribute("MonstroId", spec.id)
	for _, d in ipairs(m:GetDescendants()) do
		if d.ClassName == "WeldConstraint" then d._off = d.Part0.CFrame:Inverse() * d.Part1.CFrame end
	end
	local a = MA.new(m)
	if MODO == "andando" then a:SetState("Walk") end
	table.insert(mons, { m = m, a = a, spec = spec, base = cf })
end

local NOMES_ESTILO = { passo = "anda (marcha)", trote = "trota", geleia = "bamboleia (geleia)", bamboleio = "anda de pinguim",
	voo = "voa", peixe = "nada no ar", quica = "quica só andando", saltita = "pula só andando", rasteja = "rasteja" }
ROTULOS = {}
for i, it in ipairs(mons) do
	local p = it.base.Position
	table.insert(ROTULOS, { p.X, -0.5, p.Z - 5, it.spec.nomes[2] .. " · " .. (NOMES_ESTILO[it.a.estilo.andar] or it.a.estilo.andar) })
end
TITULO = (MODO == "andando") and "Andando: cada tipo do seu jeito" or "Parados: respiram e fazem manias"
CENAS = {}
local total = math.floor(SEG * FPS)
local dt = 1 / FPS
for f = 1, total do
	table.insert(CENAS, {
		nome = string.format("q%04d", f), titulo = TITULO or "", grupo = "anim", rotulos = ROTULOS, contorno = true,
		camera = { largura = 1280, altura = 960, yaw = 38, alt = 24, alvo = { 0, 3, 22 }, dist = 114, fov = 30 },
		montar = function(mundo)
			for i, it in ipairs(mons) do
				local a = it.a
				-- monstros parados: força uma mania diferente em cada um, em momentos diferentes
				if MODO == "parado" then
					a.fidgetTimer = math.min(a.fidgetTimer, (f == 1) and (0.3 + i * 0.35) or 99)
					if not a.action and a.estilo and f > 1 then
						a.fidgetTimer = a.fidgetTimer - 0
					end
				else
					-- esteira: finge que andou (velocidade ~7) sem sair do lugar
					a.lastPos = a:_baseCF().Position - Vector3.new(0, 0, -7 * dt)
				end
				a:_update(dt)
				propagar(it.m)
				it.m.Parent = mundo
			end
		end,
	})
end
-- legenda (nomes) para o anim.js
LEGENDA = {}
for i, it in ipairs(mons) do
	LEGENDA[i] = it.spec.nomes[2] .. " — " .. it.a.estilo.andar
	print("MONSTRO", i, it.spec.id, it.spec.forma, it.spec.locomocao, it.spec.elemento, it.a.estilo.andar, it.a.estilo.voo or it.a.estilo.passo or "", "scale=" .. tostring(it.a.scale))
end
