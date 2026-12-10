-- Modelos.lua (ReplicatedStorage.Shared.Modelos)
-- Monta os guardiões, os inimigos e os bonecos de treino com peças (sem malhas de fora).
local Modelos = {}

local function parte(pai, nome, tam, cf, cor, mat, transp, forma)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Transparency = transp or 0
	if forma then p.Shape = forma end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.Anchored = false
	p.CastShadow = false
	p.Parent = pai
	return p
end
Modelos.parte = parte

local function soldar(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
	return w
end
Modelos.soldar = soldar

local function escurecer(c, f)
	return Color3.new(c.R * f, c.G * f, c.B * f)
end

---------------------------------------------------------------------------
-- GUARDIÃO
---------------------------------------------------------------------------
-- Devolve um Model com PrimaryPart "Raiz". Juntas animáveis: "Pescoco", "OmbroE", "OmbroD".
function Modelos.guardiao(def, radiante)
	local m = Instance.new("Model")
	m.Name = "Guardiao"
	m:SetAttribute("Id", def.id)
	m:SetAttribute("Radiante", radiante == true)

	local cor = def.cor
	local aura = radiante and Color3.fromRGB(255, 215, 70) or def.corAura
	local estilo = def.estilo
	local mat = (estilo == "golem") and Enum.Material.Slate or Enum.Material.SmoothPlastic
	local neon = Enum.Material.Neon
	local base = CFrame.new()

	local raiz = parte(m, "Raiz", Vector3.new(1, 1, 1), base, cor, nil, 1)
	m.PrimaryPart = raiz

	local larg = (estilo == "golem") and 2.7 or (estilo == "fada" and 1.5 or 2)
	local alt = (estilo == "golem") and 2.5 or (estilo == "fada" and 1.6 or 2.2)
	local tronco = parte(m, "Tronco", Vector3.new(larg, alt, 1.15), base, cor, mat, 0.05)
	soldar(raiz, tronco)
	local peito = parte(m, "Peito", Vector3.new(larg * 0.55, 0.28, 0.12), base * CFrame.new(0, alt * 0.2, -0.62), aura, neon)
	soldar(tronco, peito)
	local cinto = parte(m, "Cinto", Vector3.new(larg * 1.02, 0.25, 1.2), base * CFrame.new(0, -alt * 0.38, 0), escurecer(cor, 0.6), mat)
	soldar(tronco, cinto)

	-- cabeça (junta "Pescoco")
	local tamCab = (estilo == "fada") and 1.15 or 1.3
	local cabeca = parte(m, "Cabeca", Vector3.new(tamCab, tamCab, tamCab), base * CFrame.new(0, alt / 2 + tamCab / 2 + 0.05, 0), cor, mat)
	local pesc = Instance.new("Weld")
	pesc.Name = "Pescoco"
	pesc.Part0 = tronco
	pesc.Part1 = cabeca
	pesc.C0 = CFrame.new(0, alt / 2, 0)
	pesc.C1 = CFrame.new(0, -tamCab / 2 - 0.05, 0)
	pesc.Parent = tronco
	local cabCF = base * CFrame.new(0, alt / 2 + tamCab / 2 + 0.05, 0)
	for _, lado in ipairs({ -1, 1 }) do
		local olho = parte(m, "Olho", Vector3.new(0.32, 0.14, 0.08), cabCF * CFrame.new(lado * 0.28, 0.1, -tamCab / 2 - 0.02), aura, neon)
		soldar(cabeca, olho)
	end

	-- braços (juntas "OmbroE"/"OmbroD") com punhos
	local tamBraco = (estilo == "golem") and Vector3.new(1.1, 2.1, 1.1) or (estilo == "fada" and Vector3.new(0.55, 1.4, 0.55) or Vector3.new(0.8, 2, 0.8))
	for _, lado in ipairs({ -1, 1 }) do
		local nomeLado = lado < 0 and "E" or "D"
		local ombroPos = Vector3.new(lado * (larg / 2 + tamBraco.X / 2 + 0.05), alt / 2 - 0.25, 0)
		local braco = parte(m, "Braco" .. nomeLado, tamBraco, base * CFrame.new(ombroPos) * CFrame.new(0, -tamBraco.Y / 2 + 0.3, 0), cor, mat, 0.05)
		local j = Instance.new("Weld")
		j.Name = "Ombro" .. nomeLado
		j.Part0 = tronco
		j.Part1 = braco
		j.C0 = CFrame.new(ombroPos)
		j.C1 = CFrame.new(0, tamBraco.Y / 2 - 0.3, 0)
		j.Parent = tronco
		local bracoCF = base * CFrame.new(ombroPos) * CFrame.new(0, -tamBraco.Y / 2 + 0.3, 0)
		local tp = tamBraco.X * 1.3
		local punho = parte(m, "Punho" .. nomeLado, Vector3.new(tp, tp, tp), bracoCF * CFrame.new(0, -tamBraco.Y / 2 - tp * 0.3, 0), escurecer(cor, 0.8), mat)
		soldar(braco, punho)
		local junta = parte(m, "Brilho", Vector3.new(tp * 1.02, tp * 0.25, tp * 1.02), bracoCF * CFrame.new(0, -tamBraco.Y / 2 - tp * 0.05, 0), aura, neon)
		soldar(punho, junta)
		if estilo == "fera" then
			for k = -1, 1 do
				local garra = parte(m, "Garra", Vector3.new(0.12, 0.5, 0.12), bracoCF * CFrame.new(k * 0.3, -tamBraco.Y / 2 - tp * 0.85, -0.3), aura, neon)
				soldar(punho, garra)
			end
		end
	end

	-- cauda de espírito (no lugar das pernas)
	local cauda = {
		{ Vector3.new(larg * 0.8, 1, 0.95), Vector3.new(0, -alt / 2 - 0.45, 0.05), 0.15 },
		{ Vector3.new(larg * 0.55, 0.9, 0.75), Vector3.new(0, -alt / 2 - 1.25, 0.25), 0.3 },
		{ Vector3.new(larg * 0.3, 0.75, 0.5), Vector3.new(0, -alt / 2 - 1.95, 0.5), 0.5 },
	}
	for i, c in ipairs(cauda) do
		local p = parte(m, "Cauda" .. i, c[1], base * CFrame.new(c[2]), i == 3 and aura or cor, i == 3 and neon or mat, c[3])
		soldar(tronco, p)
	end

	-- enfeites de cada estilo
	local function noTronco(nome, tam, off, c, mt, tr, forma)
		local p = parte(m, nome, tam, base * off, c, mt, tr, forma)
		soldar(tronco, p)
		return p
	end
	local function naCabeca(nome, tam, off, c, mt, tr, forma)
		local p = parte(m, nome, tam, cabCF * off, c, mt, tr, forma)
		soldar(cabeca, p)
		return p
	end
	local function asa(lado, tam, y, ang, transp)
		noTronco("Asa", tam, CFrame.new(lado * (larg / 2 + 0.2), y, 0.75) * CFrame.Angles(0, lado * math.rad(30), lado * math.rad(ang)) * CFrame.new(lado * tam.Z * 0.35, 0, 0) * CFrame.Angles(0, math.rad(90), 0), aura, neon, transp)
	end

	if estilo == "cavaleiro" then
		naCabeca("Crista", Vector3.new(0.2, 0.7, 1.5), CFrame.new(0, tamCab / 2 + 0.3, 0.1), aura, neon)
		naCabeca("Viseira", Vector3.new(tamCab * 1.04, 0.3, tamCab * 1.04), CFrame.new(0, 0.1, 0), escurecer(cor, 0.5), mat)
		for _, lado in ipairs({ -1, 1 }) do
			noTronco("Ombreira", Vector3.new(1.2, 0.55, 1.3), CFrame.new(lado * (larg / 2 + 0.45), alt / 2 + 0.05, 0), escurecer(cor, 0.7), Enum.Material.Metal)
		end
	elseif estilo == "golem" then
		for _, lado in ipairs({ -1, 1 }) do
			noTronco("Rocha", Vector3.new(1.5, 1.5, 1.5), CFrame.new(lado * (larg / 2 + 0.55), alt / 2 + 0.2, 0.1), escurecer(cor, 0.85), Enum.Material.Slate, 0, Enum.PartType.Ball)
		end
		noTronco("Nucleo", Vector3.new(0.8, 0.8, 0.8), CFrame.new(0, 0.1, -0.55), aura, neon, 0, Enum.PartType.Ball)
	elseif estilo == "fada" then
		asa(-1, Vector3.new(0.08, 2.2, 1.5), 0.5, 20, 0.35)
		asa(1, Vector3.new(0.08, 2.2, 1.5), 0.5, 20, 0.35)
		for _, lado in ipairs({ -1, 1 }) do
			naCabeca("Antena", Vector3.new(0.1, 0.8, 0.1), CFrame.new(lado * 0.3, tamCab / 2 + 0.35, 0) * CFrame.Angles(0, 0, -lado * 0.4), aura, neon)
		end
	elseif estilo == "guerreiro" then
		for _, lado in ipairs({ -1, 1 }) do
			for k = 0, 1 do
				noTronco("Espinho", Vector3.new(0.3, 1.1 - k * 0.3, 0.3), CFrame.new(lado * (larg / 2 + 0.2 + k * 0.4), alt / 2 + 0.4, 0) * CFrame.Angles(0, 0, -lado * 0.5), aura, Enum.Material.Ice, 0.2)
			end
		end
		naCabeca("Chifre", Vector3.new(0.25, 0.9, 0.25), CFrame.new(0, tamCab / 2 + 0.35, -0.3) * CFrame.Angles(-0.4, 0, 0), aura, Enum.Material.Ice, 0.15)
	elseif estilo == "fera" then
		for _, lado in ipairs({ -1, 1 }) do
			naCabeca("Orelha", Vector3.new(0.35, 0.65, 0.2), CFrame.new(lado * 0.38, tamCab / 2 + 0.25, 0.1) * CFrame.Angles(0, 0, -lado * 0.25), cor, mat)
		end
		naCabeca("Focinho", Vector3.new(0.7, 0.45, 0.5), CFrame.new(0, -0.25, -tamCab / 2 - 0.2), escurecer(cor, 0.85), mat)
		noTronco("Raio", Vector3.new(0.25, 1.5, 0.12), CFrame.new(0, 0, -0.62) * CFrame.Angles(0, 0, 0.5), aura, neon)
	elseif estilo == "ninja" then
		naCabeca("Mascara", Vector3.new(tamCab * 1.05, 0.25, tamCab * 1.05), CFrame.new(0, 0.1, 0), aura, neon, 0.1)
		noTronco("Cachecol", Vector3.new(0.5, 0.3, 2.4), CFrame.new(0.4, alt / 2 - 0.1, 1.4) * CFrame.Angles(0.3, 0, 0), aura, neon, 0.2)
	elseif estilo == "mago" then
		naCabeca("Capuz", Vector3.new(tamCab * 1.25, tamCab * 0.7, tamCab * 1.25), CFrame.new(0, tamCab * 0.35, 0.1), escurecer(cor, 0.7), Enum.Material.Fabric)
		naCabeca("Ponta", Vector3.new(tamCab * 0.6, tamCab * 0.6, tamCab * 0.6), CFrame.new(0, tamCab * 0.85, 0.35), escurecer(cor, 0.7), Enum.Material.Fabric)
		noTronco("Orbe", Vector3.new(1, 1, 1), CFrame.new(0, alt / 2 + 0.2, -1.6), aura, neon, 0.15, Enum.PartType.Ball)
	elseif estilo == "relogio" then
		noTronco("Engrenagem", Vector3.new(0.2, 3.4, 3.4), CFrame.new(0, alt / 2 + 0.8, 0.85) * CFrame.Angles(0, math.rad(90), 0), aura, neon, 0.35, Enum.PartType.Cylinder)
		noTronco("Engrenagem2", Vector3.new(0.25, 2.2, 2.2), CFrame.new(0, alt / 2 + 0.8, 0.8) * CFrame.Angles(0, math.rad(90), 0), escurecer(cor, 0.6), Enum.Material.Metal, 0, Enum.PartType.Cylinder)
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			noTronco("Dente", Vector3.new(0.4, 0.4, 0.3), CFrame.new(math.cos(a) * 1.8, alt / 2 + 0.8 + math.sin(a) * 1.8, 0.85), aura, neon)
		end
	elseif estilo == "celestial" then
		asa(-1, Vector3.new(0.1, 3.2, 2.2), 0.6, 25, 0.3)
		asa(1, Vector3.new(0.1, 3.2, 2.2), 0.6, 25, 0.3)
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			noTronco("Estrela", Vector3.new(0.35, 0.35, 0.35), CFrame.new(math.cos(a) * 1.6, alt / 2 + 1.6 + math.sin(a) * 0.3, math.sin(a) * 1.2), Color3.new(1, 1, 1), neon, 0, Enum.PartType.Ball)
		end
	elseif estilo == "rei" then
		naCabeca("Coroa", Vector3.new(tamCab * 1.1, 0.3, tamCab * 1.1), CFrame.new(0, tamCab / 2 + 0.1, 0), aura, neon)
		for i = -2, 2 do
			naCabeca("PontaCoroa", Vector3.new(0.2, 0.55 - math.abs(i) * 0.1, 0.2), CFrame.new(i * 0.3, tamCab / 2 + 0.45, -tamCab / 2 + 0.05), aura, neon)
		end
		noTronco("Capa", Vector3.new(larg * 1.1, alt + 1.6, 0.12), CFrame.new(0, -0.6, 0.7) * CFrame.Angles(0.15, 0, 0), escurecer(aura, 0.45), Enum.Material.Fabric, 0.1)
	elseif estilo == "anjo" then
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			naCabeca("Aureola", Vector3.new(0.2, 0.2, 0.2), CFrame.new(math.cos(a) * 0.8, tamCab / 2 + 0.55, math.sin(a) * 0.8), Color3.fromRGB(255, 240, 150), neon, 0, Enum.PartType.Ball)
		end
		for k, y in ipairs({ 1.1, 0.3, -0.5 }) do
			local t = Vector3.new(0.08, 2.6 - k * 0.4, 1.8 - k * 0.2)
			asa(-1, t, y, 35 - k * 15, 0.3)
			asa(1, t, y, 35 - k * 15, 0.3)
		end
	end

	-- aura (luz + partículas)
	local luz = Instance.new("PointLight")
	luz.Color = aura
	luz.Range = 10
	luz.Brightness = radiante and 2.5 or 1.5
	luz.Parent = tronco
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Aura"
	pe.Color = ColorSequence.new(aura)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(0.6, 1.2)
	pe.Rate = radiante and 30 or 16
	pe.Speed = NumberRange.new(1, 3)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Parent = tronco
	if radiante then
		local brilho = Instance.new("Sparkles")
		brilho.SparkleColor = Color3.fromRGB(255, 220, 90)
		brilho.Parent = tronco
	end

	return m
end

---------------------------------------------------------------------------
-- INIMIGO (vazio de dentro: "Hollow")
---------------------------------------------------------------------------
-- estilo: nil, "chifres", "coroa", "asas" (chefes)
function Modelos.inimigo(nome, cor, s, estilo, corOlho)
	local m = Instance.new("Model")
	m.Name = nome
	local base = CFrame.new()
	corOlho = corOlho or Color3.fromRGB(255, 40, 40)
	local escuro = Color3.fromRGB(25, 20, 35)

	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Size = Vector3.new(2, 2, 1) * s
	hrp.CFrame = base
	hrp.Transparency = 1
	hrp.CanCollide = true
	hrp.CanQuery = true
	hrp.Parent = m
	m.PrimaryPart = hrp

	local function p(nm, tam, off, c, mat, tr, forma)
		local x = parte(m, nm, tam * s, base * CFrame.new(off * s), c, mat, tr, forma)
		x.CanQuery = true
		soldar(hrp, x)
		return x
	end
	p("Tronco", Vector3.new(2.2, 2.2, 1.3), Vector3.new(0, 0, 0), escuro, Enum.Material.SmoothPlastic)
	p("Veia", Vector3.new(0.3, 1.8, 0.1), Vector3.new(0, 0, -0.68), cor, Enum.Material.Neon)
	local cab = p("Head", Vector3.new(1.5, 1.5, 1.5), Vector3.new(0, 1.85, 0), escuro, Enum.Material.SmoothPlastic)
	cab.Name = "Head"
	p("Mascara", Vector3.new(1.35, 1.2, 0.2), Vector3.new(0, 1.85, -0.78), Color3.fromRGB(235, 230, 220), Enum.Material.SmoothPlastic)
	for _, lado in ipairs({ -1, 1 }) do
		p("Olho", Vector3.new(0.3, 0.25, 0.1), Vector3.new(lado * 0.3, 1.95, -0.9), corOlho, Enum.Material.Neon)
		p("Braco", Vector3.new(0.8, 2.2, 0.8), Vector3.new(lado * 1.55, -0.1, 0), escuro, Enum.Material.SmoothPlastic)
		p("Garra", Vector3.new(0.95, 0.6, 0.95), Vector3.new(lado * 1.55, -1.35, 0), cor, Enum.Material.Neon)
		p("Perna", Vector3.new(0.9, 2, 0.9), Vector3.new(lado * 0.55, -2.05, 0), escuro, Enum.Material.SmoothPlastic)
	end
	if estilo == "chifres" then
		for _, lado in ipairs({ -1, 1 }) do
			p("Chifre", Vector3.new(0.35, 1.2, 0.35), Vector3.new(lado * 0.6, 2.9, 0), cor, Enum.Material.Neon)
		end
		p("Boca", Vector3.new(1, 0.25, 0.1), Vector3.new(0, 1.45, -0.9), corOlho, Enum.Material.Neon)
	elseif estilo == "coroa" then
		for i = -2, 2 do
			p("Gelo", Vector3.new(0.3, 0.9 - math.abs(i) * 0.15, 0.3), Vector3.new(i * 0.3, 2.85, -0.4), cor, Enum.Material.Ice, 0.1)
		end
		for _, lado in ipairs({ -1, 1 }) do
			p("Espinho", Vector3.new(0.5, 1.4, 0.5), Vector3.new(lado * 1.4, 1.3, 0.2), cor, Enum.Material.Ice, 0.1)
		end
	elseif estilo == "asas" then
		for _, lado in ipairs({ -1, 1 }) do
			p("Asa", Vector3.new(3.5, 2.8, 0.15), Vector3.new(lado * 2.6, 0.9, 0.8), cor, Enum.Material.Neon, 0.25)
		end
		p("Aureola", Vector3.new(2, 0.2, 2), Vector3.new(0, 3, 0), corOlho, Enum.Material.Neon, 0.2)
	end

	local hum = Instance.new("Humanoid")
	hum.HipHeight = 2 * s + 0.05
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.HealthDisplayDistance = 60
	hum.NameDisplayDistance = 60
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	hum.BreakJointsOnDeath = false
	hum.Parent = m

	local luz = Instance.new("PointLight")
	luz.Color = cor
	luz.Range = 8 * s
	luz.Brightness = 1
	luz.Parent = hrp
	return m
end

---------------------------------------------------------------------------
-- BONECO DE TREINO (parado, nunca morre)
---------------------------------------------------------------------------
function Modelos.boneco(cf, forte)
	local m = Instance.new("Model")
	m.Name = forte and "Iron Dummy" or "Training Dummy"
	local madeira = Color3.fromRGB(150, 105, 65)
	local saco = forte and Color3.fromRGB(120, 125, 135) or Color3.fromRGB(220, 190, 140)
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Size = Vector3.new(2.4, 3, 1.6)
	hrp.CFrame = cf * CFrame.new(0, 3.5, 0)
	hrp.Color = saco
	hrp.Material = forte and Enum.Material.Metal or Enum.Material.Fabric
	hrp.Anchored = true
	hrp.Parent = m
	m.PrimaryPart = hrp
	local poste = Instance.new("Part")
	poste.Name = "Poste"
	poste.Size = Vector3.new(0.6, 2, 0.6)
	poste.CFrame = cf * CFrame.new(0, 1, 0)
	poste.Color = madeira
	poste.Material = Enum.Material.Wood
	poste.Anchored = true
	poste.Parent = m
	local cab = Instance.new("Part")
	cab.Name = "Head"
	cab.Size = Vector3.new(1.5, 1.5, 1.5)
	cab.Shape = Enum.PartType.Ball
	cab.CFrame = cf * CFrame.new(0, 5.8, 0)
	cab.Color = saco
	cab.Material = hrp.Material
	cab.Anchored = true
	cab.Parent = m
	local alvo = Instance.new("Part")
	alvo.Name = "Alvo"
	alvo.Size = Vector3.new(1.2, 1.2, 0.1)
	alvo.CFrame = cf * CFrame.new(0, 3.6, -0.82)
	alvo.Color = Color3.fromRGB(230, 50, 50)
	alvo.Material = Enum.Material.Neon
	alvo.Anchored = true
	alvo.CanCollide = false
	alvo.Parent = m
	local hum = Instance.new("Humanoid")
	hum.MaxHealth = 1e9
	hum.Health = 1e9
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	hum.Parent = m
	return m
end

return Modelos
