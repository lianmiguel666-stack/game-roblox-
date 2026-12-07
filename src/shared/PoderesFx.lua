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

---------------------------------------------------------------------
-- EFEITOS ANIMADOS (estilo pixel): explosão de cubinhos, aura que acompanha o jogador,
-- onda de blocos no chão e "fantasma" (rastro do corpo).
---------------------------------------------------------------------
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

-- cores e jeito de cada poder
Fx.ESTILO = {
	Voo = { cores = { rgb(255, 255, 255), rgb(170, 220, 255), rgb(120, 190, 255) }, particula = "pena", rastro = rgb(200, 235, 255) },
	Gelo = { cores = { rgb(200, 245, 255), rgb(130, 210, 255), rgb(255, 255, 255) }, particula = "neve", rastro = rgb(150, 230, 255) },
	Nado = { cores = { rgb(60, 160, 255), rgb(140, 220, 255), rgb(255, 255, 255) }, particula = "bolha", rastro = rgb(80, 180, 255) },
	Jato = { cores = { rgb(255, 230, 90), rgb(255, 140, 40), rgb(235, 60, 30) }, particula = "brasa", rastro = rgb(255, 140, 40) },
	Lanterna = { cores = { rgb(255, 245, 120), rgb(255, 220, 60), rgb(255, 255, 255) }, particula = "faisca", rastro = rgb(255, 235, 90) },
	QuebraTudo = { cores = { rgb(200, 150, 90), rgb(150, 110, 70), rgb(120, 120, 130) }, particula = "po", rastro = rgb(190, 150, 100) },
	Mola = { cores = { rgb(120, 220, 100), rgb(235, 60, 70), rgb(255, 250, 240) }, particula = "esporo", rastro = rgb(140, 230, 110) },
	Sombra = { cores = { rgb(170, 110, 255), rgb(70, 35, 120), rgb(30, 15, 50) }, particula = "fumaca", rastro = rgb(140, 80, 230) },
	Pulo = { cores = { rgb(255, 170, 210), rgb(255, 230, 120), rgb(255, 255, 255) }, particula = "estrela", rastro = rgb(255, 160, 210) },
}

local function cubo(pos, tam, cor, neon)
	return parte({ Name = "Pixel", Size = Vector3.new(tam, tam, tam), CFrame = CFrame.new(pos),
		Material = neon and Enum.Material.Neon or Enum.Material.SmoothPlastic, Color = cor })
end

-- explosão de cubinhos que voam para fora girando e somem
function Fx.explosaoPixel(pos, cores, n, forca, pai)
	forca = forca or 1
	local r = Random.new()
	for i = 1, n or 16 do
		local tam = r:NextNumber(0.35, 0.8) * forca
		local c = cubo(pos, tam, cores[(i % #cores) + 1], i % 3 == 0)
		c.Parent = pai or workspace
		local dir = Vector3.new(r:NextNumber(-1, 1), r:NextNumber(0.2, 1.2), r:NextNumber(-1, 1))
		if dir.Magnitude < 0.01 then dir = Vector3.new(0, 1, 0) end
		local alvo = pos + dir.Unit * r:NextNumber(4, 9) * forca
		local tempo = r:NextNumber(0.45, 0.8)
		TweenService:Create(c, TweenInfo.new(tempo, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(alvo) * CFrame.Angles(r:NextNumber(0, 6), r:NextNumber(0, 6), r:NextNumber(0, 6)),
			Size = Vector3.new(0.05, 0.05, 0.05), Transparency = 0.6,
		}):Play()
		Debris:AddItem(c, tempo + 0.05)
	end
end

-- onda de blocos que pulam do chão em anel (pulo, cogumelo, quebra-tudo)
function Fx.ondaChao(pos, cores, raio, pai)
	raio = raio or 10
	local n = math.floor(raio * 1.6)
	for i = 1, n do
		local a = i / n * math.pi * 2
		local p = pos + Vector3.new(math.cos(a) * raio * 0.35, 0, math.sin(a) * raio * 0.35)
		local c = cubo(p, 1.1, cores[(i % #cores) + 1], i % 4 == 0)
		c.Parent = pai or workspace
		local fim = pos + Vector3.new(math.cos(a) * raio, 1.6, math.sin(a) * raio)
		TweenService:Create(c, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(fim) * CFrame.Angles(0, a, 0.6), Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 0.7,
		}):Play()
		Debris:AddItem(c, 0.55)
	end
end

-- cópia transparente do corpo que fica para trás e some (rastro do passo sombrio / jato)
function Fx.fantasma(char, cor, pai, tempo)
	tempo = tempo or 0.5
	local m = Instance.new("Model")
	m.Name = "Fantasma"
	for _, p in ipairs(char:GetChildren()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 1 then
			local c = parte({ Name = p.Name, Size = p.Size, CFrame = p.CFrame, Material = Enum.Material.Neon, Color = cor, Transparency = 0.45 })
			c.Parent = m
			TweenService:Create(c, TweenInfo.new(tempo), { Transparency = 1, Size = p.Size * 1.15 }):Play()
		end
	end
	m.Parent = pai or workspace
	Debris:AddItem(m, tempo + 0.1)
	return m
end

local function emissor(pai, est, forca)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "AuraPoder"
	local c = est.cores
	pe.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c[1]), ColorSequenceKeypoint.new(0.5, c[2]), ColorSequenceKeypoint.new(1, c[3]) })
	pe.LightEmission = 0.6
	pe.Rate = 18 * forca
	pe.Lifetime = NumberRange.new(0.6, 1.2)
	pe.Speed = NumberRange.new(1, 3)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35 * forca), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0.1, 1)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-120, 120)
	local tipo = est.particula
	if tipo == "neve" or tipo == "pena" then
		pe.Acceleration = Vector3.new(0, -4, 0)
	elseif tipo == "bolha" or tipo == "brasa" or tipo == "esporo" then
		pe.Acceleration = Vector3.new(0, 6, 0)
	elseif tipo == "fumaca" then
		pe.Acceleration = Vector3.new(0, 2, 0)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6 * forca), NumberSequenceKeypoint.new(1, 1.4 * forca) })
		pe.LightEmission = 0
	elseif tipo == "faisca" then
		pe.Speed = NumberRange.new(4, 8)
		pe.Lifetime = NumberRange.new(0.2, 0.45)
		pe.LightEmission = 1
	end
	pe.Parent = pai
	return pe
end

-- aura do poder ligado: partículas, rastro nos pés e cubinhos girando em volta.
-- devolve um objeto; chame Fx.atualizarAura(aura) todo quadro e Fx.pararAura(aura) no fim.
function Fx.aura(char, id, forca, pai)
	local est = Fx.ESTILO[id]
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not est or not hrp then return nil end
	forca = forca or 1
	local a = { hrp = hrp, objs = {}, cubos = {}, t = 0, id = id }
	table.insert(a.objs, emissor(hrp, est, forca))
	-- rastro (Trail) entre dois pontos nos pés
	local a0 = Instance.new("Attachment"); a0.Position = Vector3.new(0, -2.6, 0.6); a0.Parent = hrp
	local a1 = Instance.new("Attachment"); a1.Position = Vector3.new(0, -1.2, 0.6); a1.Parent = hrp
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(est.rastro)
	tr.LightEmission = 0.7
	tr.Lifetime = 0.35
	tr.Transparency = NumberSequence.new(0.2, 1)
	tr.Parent = hrp
	table.insert(a.objs, a0); table.insert(a.objs, a1); table.insert(a.objs, tr)
	-- cubinhos em órbita: 2 no estágio 1, 3 no 2, 4 no 3
	local n = (forca >= 1.45) and 4 or ((forca >= 1.2) and 3 or 2)
	for i = 1, n do
		local c = cubo(hrp.Position, 0.55, est.cores[(i % #est.cores) + 1], true)
		c.Parent = pai or workspace
		table.insert(a.cubos, c)
	end
	return a
end

function Fx.atualizarAura(a, dt)
	if not a or not a.hrp.Parent then return false end
	a.t += dt or 0.016
	local n = #a.cubos
	for i, c in ipairs(a.cubos) do
		local ang = a.t * 3 + i / n * math.pi * 2
		local y = math.sin(a.t * 4 + i) * 0.8
		c.CFrame = CFrame.new(a.hrp.Position + Vector3.new(math.cos(ang) * 3.2, y, math.sin(ang) * 3.2)) * CFrame.Angles(a.t * 2, a.t * 3, 0)
	end
	return true
end

function Fx.pararAura(a)
	if not a then return end
	for _, o in ipairs(a.objs) do
		if o:IsA("ParticleEmitter") then
			o.Enabled = false
			Debris:AddItem(o, 1.3)
		else
			o:Destroy()
		end
	end
	for _, c in ipairs(a.cubos) do
		TweenService:Create(c, TweenInfo.new(0.3), { Size = Vector3.new(0.05, 0.05, 0.05), Transparency = 1 }):Play()
		Debris:AddItem(c, 0.35)
	end
	a.cubos = {}
end

return Fx
