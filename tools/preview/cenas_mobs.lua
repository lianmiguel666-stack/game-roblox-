-- Prévia dos monstros com ARTICULAÇÕES (joelho, cotovelo, ponta da asa, cauda em pedaços)
-- Mostra cada monstro em 3 poses: parado, andando (joelho e cotovelo dobrados) e uma "mania".
-- Uso: python3 tools/preview/cena.py tools/preview/cenas_mobs.lua /tmp/mobs.json
local Builder = require(SRC.shared.Monstros.MonsterBuilder)
local Data = require(SRC.shared.Monstros.MonsterData)
local ang = CFrame.Angles

local CHAVE = { Corpo = "Body", Cabeca = "Head", BracoE = "ArmL", BracoD = "ArmR", PernaE = "LegL", PernaD = "LegR",
	JoelhoE = "KneeL", JoelhoD = "KneeR", CotoveloE = "ElbowL", CotoveloD = "ElbowR", AsaE = "WingL", AsaD = "WingR",
	DobraE = "WingTipL", DobraD = "WingTipR", Cauda = "Tail", CaudaJunta2 = "Tail2", CaudaJunta3 = "Tail3" }

-- recalcula as posições depois de mexer nos Motor6D (o Roblox faz isso sozinho)
local function posar(model, pose)
	local motores, soldas, wc = {}, {}, {}
	for _, d in ipairs(model:GetDescendants()) do
		if d.ClassName == "Motor6D" then table.insert(motores, d)
		elseif d.ClassName == "Weld" then table.insert(soldas, d)
		elseif d.ClassName == "WeldConstraint" then table.insert(wc, { w = d, off = d.Part0.CFrame:Inverse() * d.Part1.CFrame }) end
	end
	for _, m in ipairs(motores) do
		local k = CHAVE[m.Name]
		if k and pose[k] then m.C0 = m.C0 * pose[k] end
	end
	local feito = { [model.PrimaryPart] = true }
	local mudou = true
	while mudou do
		mudou = false
		for _, m in ipairs(motores) do
			if feito[m.Part0] and not feito[m.Part1] then
				m.Part1.CFrame = m.Part0.CFrame * m.C0 * m.C1:Inverse()
				feito[m.Part1] = true
				mudou = true
			end
		end
		for _, w in ipairs(soldas) do
			if feito[w.Part0] and not feito[w.Part1] then
				w.Part1.CFrame = w.Part0.CFrame * w.C0 * (w.C1 or CFrame.new()):Inverse()
				feito[w.Part1] = true
				mudou = true
			end
		end
		for _, x in ipairs(wc) do
			if feito[x.w.Part0] and not feito[x.w.Part1] then
				x.w.Part1.CFrame = x.w.Part0.CFrame * x.off
				feito[x.w.Part1] = true
				mudou = true
			end
		end
	end
end

local POSES = {
	{ "parado", {} },
	{ "andando", { LegL = ang(0.7, 0, 0), KneeL = ang(-1.1, 0, 0), LegR = ang(-0.55, 0, 0), KneeR = ang(-0.25, 0, 0),
		ArmL = ang(-0.5, 0, -0.1), ElbowL = ang(0.35, 0, 0), ArmR = ang(0.6, 0, 0.1), ElbowR = ang(1.0, 0, 0),
		WingL = ang(0, 0, -0.7), WingTipL = ang(0, 0, -0.6), WingR = ang(0, 0, 0.7), WingTipR = ang(0, 0, 0.6),
		Tail = ang(0, 0.5, 0), Tail2 = ang(0, 0.6, 0), Tail3 = ang(0, 0.7, 0), Body = ang(-0.08, 0, 0) } },
	{ "se espreguiçando", { ArmL = ang(2.7, 0, -0.25), ArmR = ang(2.7, 0, 0.25), ElbowL = ang(0.5, 0, 0), ElbowR = ang(0.5, 0, 0),
		LegL = ang(0.35, 0, 0), KneeL = ang(-0.8, 0, 0), LegR = ang(0.35, 0, 0), KneeR = ang(-0.8, 0, 0), Head = ang(0.35, 0, 0),
		WingL = ang(0, 0, 0.5), WingTipL = ang(0, 0, 0.7), WingR = ang(0, 0, -0.5), WingTipR = ang(0, 0, -0.7),
		Tail = ang(0.4, -0.4, 0), Tail2 = ang(0.3, -0.6, 0), Tail3 = ang(0.3, -0.8, 0) } },
}

-- um de cada forma
local escolhidos, formas = {}, {}
for _, m in ipairs(Data.LISTA) do
	if not formas[m.forma] then formas[m.forma] = true table.insert(escolhidos, m) end
end
-- e alguns com cauda/asas
for _, m in ipairs(Data.LISTA) do
	if #escolhidos >= 8 then break end
	for _, a in ipairs(m.acessorios or {}) do
		if (a == "cauda" or a == "cauda_ferrao") and not table.find(escolhidos, m) then table.insert(escolhidos, m) break end
	end
end

CENAS = {}
for _, m in ipairs(escolhidos) do
	table.insert(CENAS, { nome = "mob-" .. m.id, titulo = m.nomes[2], sub = "parado · andando · se espreguiçando (forma: " .. m.forma .. ")", grupo = "mobs-articulados",
		camera = { largura = 900, altura = 460, yaw = 58, alt = 8 },
		montar = function(pai)
			local x = 10
			for _, p in ipairs(POSES) do
				local mod = Builder.build(m.id, 2, CFrame.new(x, 0, x * 0.35) * ang(0, math.rad(-35), 0), { pai = pai, semAura = true })
				posar(mod, p[2])
				x = x - 10
			end
		end })
end
