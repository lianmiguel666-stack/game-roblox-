-- PoderesFx.lua (ReplicatedStorage.Shared.PoderesFx)
-- As peças que os poderes criam no mundo: placa de gelo, cogumelo mola, fumaça sombria,
-- chamas do jato e a luz da lanterna. Fica separado para o cliente e as prévias usarem igual.

local Fx = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

local function parte(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = false
	for k, v in pairs(props) do p[k] = v end
	return p
end

Fx.LADO_GELO = 8 -- tamanho de cada placa de gelo (studs), em grade

-- placa de gelo quadradona em cima da água. cf = centro da face de cima.
function Fx.placaGelo(cf, colide)
	local L = Fx.LADO_GELO
	local m = Instance.new("Model")
	m.Name = "PlacaGelo"
	local base = parte({ Name = "Gelo", Size = Vector3.new(L + 0.4, 1.4, L + 0.4), CFrame = cf * CFrame.new(0, -0.7, 0),
		Material = Enum.Material.Ice, Color = rgb(170, 225, 255), Transparency = 0.1, CanCollide = colide == true, CanQuery = colide == true })
	base.Parent = m
	m.PrimaryPart = base
	-- borda de neve por cima, em pedacinhos (fica com cara de bloco congelado)
	local r = Random.new(math.floor(cf.X * 7 + cf.Z * 13))
	for i = 1, 3 do
		local w = r:NextNumber(2, 4.5)
		local d = r:NextNumber(2, 4.5)
		local x = r:NextNumber(-L / 2 + w / 2, L / 2 - w / 2)
		local z = r:NextNumber(-L / 2 + d / 2, L / 2 - d / 2)
		parte({ Name = "Neve" .. i, Size = Vector3.new(w, 0.25, d), CFrame = cf * CFrame.new(x, 0.05, z),
			Material = Enum.Material.Snow, Color = rgb(245, 250, 255) }).Parent = m
	end
	-- cristais pontudos nos cantos
	for i = 1, 2 do
		local x = (r:NextInteger(0, 1) * 2 - 1) * (L / 2 - 0.4)
		local z = (r:NextInteger(0, 1) * 2 - 1) * (L / 2 - 0.4)
		parte({ Name = "Cristal" .. i, Size = Vector3.new(0.7, r:NextNumber(1.2, 2.2), 0.7),
			CFrame = cf * CFrame.new(x, 0.6, z) * CFrame.Angles(math.rad(r:NextNumber(-20, 20)), math.rad(45), math.rad(r:NextNumber(-20, 20))),
			Material = Enum.Material.Glass, Color = rgb(200, 245, 255), Transparency = 0.25 }).Parent = m
	end
	return m
end

-- cogumelo mola: chapéu vermelho com bolinhas e um anel verde de "boing". cf = pé do cogumelo.
function Fx.cogumelo(cf, escala)
	local s = escala or 1
	local m = Instance.new("Model")
	m.Name = "CogumeloMola"
	local caule = parte({ Name = "Caule", Size = Vector3.new(2.6, 3.4, 2.6) * s, CFrame = cf * CFrame.new(0, 1.7 * s, 0),
		Material = Enum.Material.SmoothPlastic, Color = rgb(250, 240, 215), CanCollide = true })
	caule.Parent = m
	local chapeu = parte({ Name = "Chapeu", Size = Vector3.new(8, 2.2, 8) * s, CFrame = cf * CFrame.new(0, 4.4 * s, 0),
		Material = Enum.Material.SmoothPlastic, Color = rgb(235, 60, 70), CanCollide = true, CanQuery = true })
	chapeu.Parent = m
	parte({ Name = "Topo", Size = Vector3.new(5.6, 1, 5.6) * s, CFrame = cf * CFrame.new(0, 5.9 * s, 0),
		Material = Enum.Material.SmoothPlastic, Color = rgb(235, 60, 70) }).Parent = m
	local pintas = { { 2.6, 0.4 }, { -2.4, 1.6 }, { 0.6, -2.7 }, { -1.2, -1.4 }, { 1.4, 2.3 } }
	for i, p in ipairs(pintas) do
		local alto = (math.abs(p[1]) < 2 and math.abs(p[2]) < 2) and 6.45 or 5.55
		parte({ Name = "Pinta" .. i, Size = Vector3.new(1.3, 0.2, 1.3) * s, CFrame = cf * CFrame.new(p[1] * s, alto * s, p[2] * s),
			Material = Enum.Material.SmoothPlastic, Color = rgb(255, 250, 240) }).Parent = m
	end
	-- folhinhas na base
	for i = 1, 4 do
		local a = math.rad(i * 90 + 20)
		parte({ Name = "Folha" .. i, Size = Vector3.new(2.2, 0.3, 1.1) * s,
			CFrame = cf * CFrame.Angles(0, a, 0) * CFrame.new(2 * s, 0.3 * s, 0) * CFrame.Angles(0, 0, math.rad(20)),
			Material = Enum.Material.Grass, Color = rgb(90, 200, 80) }).Parent = m
	end
	local anel = parte({ Name = "Anel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 9.5, 9.5) * s,
		CFrame = cf * CFrame.new(0, 6.6 * s, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Neon, Color = rgb(150, 255, 120), Transparency = 0.55 })
	anel.Parent = m
	m.PrimaryPart = chapeu
	return m
end

-- nuvenzinha de fumaça roxa (some/aparece do passo sombrio)
function Fx.fumaca(pos, pai)
	local m = Instance.new("Model")
	m.Name = "FumacaSombria"
	local r = Random.new()
	for i = 1, 7 do
		local t = r:NextNumber(1.6, 3.2)
		parte({ Name = "Bola" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(t, t, t),
			CFrame = CFrame.new(pos + Vector3.new(r:NextNumber(-1.6, 1.6), r:NextNumber(-2, 2), r:NextNumber(-1.6, 1.6))),
			Material = Enum.Material.SmoothPlastic, Color = (i % 2 == 0) and rgb(60, 30, 100) or rgb(130, 80, 220), Transparency = 0.35 }).Parent = m
	end
	m.Parent = pai
	return m
end

-- chamas saindo das costas (jato de fogo). Devolve o Model já preso ao CFrame dado.
function Fx.chamas(cf)
	local m = Instance.new("Model")
	m.Name = "ChamasJato"
	local cores = { rgb(255, 230, 90), rgb(255, 150, 40), rgb(240, 70, 30) }
	for i = 1, 3 do
		local t = 0.7 + i * 0.35
		parte({ Name = "Chama" .. i, Size = Vector3.new(t * 0.8, t * 0.8, t * 1.5),
			CFrame = cf * CFrame.new(0, 0, (i - 1) * 0.8) * CFrame.Angles(0, 0, math.rad(45 * i)),
			Material = Enum.Material.Neon, Color = cores[i], Transparency = 0.1 + i * 0.12 }).Parent = m
	end
	return m
end

-- luz da lanterna elétrica, presa numa parte (HumanoidRootPart)
function Fx.luz(pai, forca)
	local f = forca or 1
	local l = Instance.new("PointLight")
	l.Name = "LuzLanterna"
	l.Brightness = 2.2 * f
	l.Range = math.min(60, 34 * f)
	l.Color = rgb(255, 245, 200)
	l.Shadows = true
	l.Parent = pai
	return l
end

return Fx
