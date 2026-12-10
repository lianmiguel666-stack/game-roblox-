-- Mapa.lua: monta o mapa inteiro por script quando o servidor liga.
-- Praça do Altar, zonas de treino, campo de bonecos, Floresta Oca, arenas dos chefes e ringue de PvP.
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)

local Mapa = {}
local pasta

local function parte(nome, tam, cf, cor, mat, pai, forma)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if forma then p.Shape = forma end
	p.Parent = pai or pasta
	return p
end

-- disco plano (cilindro deitado)
local function disco(nome, centro, raio, altura, cor, mat, pai)
	return parte(nome, Vector3.new(altura, raio * 2, raio * 2), CFrame.new(centro) * CFrame.Angles(0, 0, math.rad(90)), cor, mat, pai, Enum.PartType.Cylinder)
end

local function placa(nome, pos, titulo, sub, cor, pai)
	local poste = parte(nome, Vector3.new(1, 9, 1), CFrame.new(pos + Vector3.new(0, 4.5, 0)), Color3.fromRGB(60, 50, 70), Enum.Material.Wood, pai)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Texto"
	bb.Size = UDim2.fromOffset(260, 80)
	bb.StudsOffset = Vector3.new(0, 6.5, 0)
	bb.MaxDistance = 160
	bb.LightInfluence = 0
	bb.Parent = poste
	local t = Instance.new("TextLabel")
	t.Name = "Titulo"
	t.Size = UDim2.new(1, 0, 0.55, 0)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = titulo
	t.TextColor3 = cor
	t.TextStrokeTransparency = 0
	t.Parent = bb
	local s = Instance.new("TextLabel")
	s.Name = "Sub"
	s.Size = UDim2.new(1, 0, 0.42, 0)
	s.Position = UDim2.fromScale(0, 0.56)
	s.BackgroundTransparency = 1
	s.Font = Enum.Font.GothamBold
	s.TextScaled = true
	s.Text = sub
	s.TextColor3 = Color3.new(1, 1, 1)
	s.TextStrokeTransparency = 0
	s.Parent = bb
	return poste
end

local function arvore(pos, escala, corFolha, pai)
	escala = escala or 1
	local tronco = parte("Tronco", Vector3.new(1.6, 9, 1.6) * escala, CFrame.new(pos + Vector3.new(0, 4.5 * escala, 0)), Color3.fromRGB(90, 60, 45), Enum.Material.Wood, pai)
	tronco.CanCollide = true
	for i = 1, 3 do
		local f = parte("Folhas", Vector3.new(8, 8, 8) * escala * (1 - i * 0.18), CFrame.new(pos + Vector3.new(math.random(-1, 1), (7 + i * 2.2) * escala, math.random(-1, 1))), corFolha, Enum.Material.Grass, pai, Enum.PartType.Ball)
		f.CanCollide = false
	end
end

local function pedra(pos, tam, cor, pai)
	local p = parte("Pedra", tam, CFrame.new(pos + Vector3.new(0, tam.Y * 0.4, 0)) * CFrame.Angles(math.random() * 0.4, math.random() * 6, math.random() * 0.4), cor or Color3.fromRGB(120, 115, 130), Enum.Material.Slate, pai)
	return p
end

local function luz(p, cor, alcance)
	local l = Instance.new("PointLight")
	l.Color = cor
	l.Range = alcance or 14
	l.Brightness = 1.5
	l.Parent = p
end

local function iluminacao()
	Lighting.ClockTime = 16.5
	Lighting.Brightness = 2.2
	Lighting.Ambient = Color3.fromRGB(70, 60, 90)
	Lighting.OutdoorAmbient = Color3.fromRGB(120, 110, 150)
	Lighting.GlobalShadows = true
	local atm = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atm.Density = 0.32
	atm.Color = Color3.fromRGB(200, 170, 230)
	atm.Decay = Color3.fromRGB(110, 80, 160)
	atm.Glare = 0.3
	atm.Haze = 1.2
	atm.Parent = Lighting
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 30
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	local cc = Lighting:FindFirstChild("CorDoJogo") or Instance.new("ColorCorrectionEffect")
	cc.Name = "CorDoJogo"
	cc.Saturation = 0.15
	cc.Contrast = 0.05
	cc.Parent = Lighting
end

function Mapa.iniciar()
	for _, n in ipairs({ "Baseplate", "SpawnLocation" }) do
		local x = Workspace:FindFirstChild(n)
		if x then x:Destroy() end
	end
	pasta = Instance.new("Folder")
	pasta.Name = "Mapa"
	pasta.Parent = Workspace
	iluminacao()

	-- chão e bordas
	parte("Chao", Vector3.new(820, 6, 820), CFrame.new(0, -3, 0), Color3.fromRGB(95, 160, 85), Enum.Material.Grass)
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
		local w = parte("Borda", Vector3.new(d[1] ~= 0 and 4 or 820, 120, d[2] ~= 0 and 4 or 820), CFrame.new(d[1] * 400, 60, d[2] * 400), Color3.new(), nil)
		w.Transparency = 1
	end
	-- montanhas em volta (só enfeite)
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		local h = 60 + (i % 3) * 25
		local m = parte("Montanha", Vector3.new(90, h, 90), CFrame.new(math.cos(a) * 370, h / 2 - 5, math.sin(a) * 370) * CFrame.Angles(0, a, 0), Color3.fromRGB(110, 100, 140), Enum.Material.Rock)
		m.CanCollide = false
	end

	-- caminhos
	local caminho = Color3.fromRGB(205, 185, 150)
	local function trilha(a, b)
		local meio = (a + b) / 2
		local len = (b - a).Magnitude
		local p = parte("Trilha", Vector3.new(9, 0.2, len), CFrame.lookAt(meio, b) * CFrame.new(0, 0.05, 0), caminho, Enum.Material.Sand)
		p.CanCollide = false
	end
	trilha(Vector3.new(0, 0, 0), Vector3.new(0, 0, -130))
	trilha(Vector3.new(0, 0, 0), Config.BONECOS_CENTRO)
	trilha(Vector3.new(0, 0, 0), Config.FLORESTA.centro)
	trilha(Vector3.new(0, 0, 0), Vector3.new(0, 0, 180))
	trilha(Vector3.new(0, 0, 0), Config.PVP.centro)
	trilha(Vector3.new(0, 0, 150), Config.CHEFES[1].arena)
	trilha(Vector3.new(0, 0, 150), Config.CHEFES[3].arena)

	-- PRAÇA DO ALTAR
	local praca = Instance.new("Folder")
	praca.Name = "Praca"
	praca.Parent = pasta
	disco("Praca", Vector3.new(0, 0.1, 10), 36, 0.4, Color3.fromRGB(190, 185, 200), Enum.Material.Pavement, praca)
	disco("Anel", Vector3.new(0, 0.15, 10), 34, 0.45, Color3.fromRGB(150, 110, 220), Enum.Material.Neon, praca).Transparency = 0.6
	disco("Praca2", Vector3.new(0, 0.2, 10), 33, 0.5, Color3.fromRGB(200, 195, 210), Enum.Material.Pavement, praca)
	local a = Config.ALTAR
	disco("BaseAltar", a + Vector3.new(0, 0.8, 0), 8, 1.6, Color3.fromRGB(80, 70, 100), Enum.Material.Marble, praca)
	disco("BaseAltar2", a + Vector3.new(0, 2, 0), 5.5, 1.2, Color3.fromRGB(110, 95, 140), Enum.Material.Marble, praca)
	local cristal = parte("Cristal", Vector3.new(3.5, 8, 3.5), CFrame.new(a + Vector3.new(0, 7.5, 0)) * CFrame.Angles(0, math.rad(45), 0), Color3.fromRGB(190, 120, 255), Enum.Material.Neon, praca)
	cristal.Transparency = 0.15
	luz(cristal, Color3.fromRGB(190, 120, 255), 30)
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "AbrirGuardioes"
	pp.ActionText = "Awaken"
	pp.ObjectText = "Spirit Altar"
	pp.KeyboardKeyCode = Enum.KeyCode.T
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 14
	pp.RequiresLineOfSight = false
	pp.Parent = cristal
	placa("PlacaAltar", a + Vector3.new(9, 0, 4), "SPIRIT ALTAR", "Use shards to awaken a guardian", Color3.fromRGB(210, 150, 255), praca)
	-- loja
	local banca = parte("Loja", Vector3.new(10, 4, 5), CFrame.new(-22, 2, 14), Color3.fromRGB(140, 90, 60), Enum.Material.WoodPlanks, praca)
	parte("Toldo", Vector3.new(12, 0.6, 7), CFrame.new(-22, 8, 14) * CFrame.Angles(math.rad(8), 0, 0), Color3.fromRGB(230, 70, 120), Enum.Material.Fabric, praca)
	for _, x in ipairs({ -27.5, -16.5 }) do
		parte("Poste", Vector3.new(0.6, 8, 0.6), CFrame.new(x, 4, 11.5), Color3.fromRGB(90, 60, 45), Enum.Material.Wood, praca)
	end
	local pl = Instance.new("ProximityPrompt")
	pl.Name = "AbrirLoja"
	pl.ActionText = "Shop"
	pl.ObjectText = "Shard Merchant"
	pl.KeyboardKeyCode = Enum.KeyCode.T -- E é poder do guardião
	pl.HoldDuration = 0
	pl.MaxActivationDistance = 12
	pl.RequiresLineOfSight = false
	pl.Parent = banca
	placa("PlacaLoja", Vector3.new(-22, 0, 20), "SHOP", "Shards & potions", Color3.fromRGB(255, 200, 90), praca)
	-- lanternas da praça
	for i = 0, 7 do
		local ang = i / 8 * math.pi * 2
		local pos = Vector3.new(math.cos(ang) * 31, 0, 10 + math.sin(ang) * 31)
		parte("Lanterna", Vector3.new(0.7, 7, 0.7), CFrame.new(pos + Vector3.new(0, 3.5, 0)), Color3.fromRGB(50, 45, 60), Enum.Material.Metal, praca)
		local bola = parte("Luz", Vector3.new(1.6, 1.6, 1.6), CFrame.new(pos + Vector3.new(0, 7.6, 0)), Color3.fromRGB(255, 210, 140), Enum.Material.Neon, praca, Enum.PartType.Ball)
		luz(bola, Color3.fromRGB(255, 200, 130), 16)
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Nascer"
	spawn.Size = Vector3.new(8, 0.4, 8)
	spawn.CFrame = CFrame.new(Config.SPAWN - Vector3.new(0, 2.6, 0))
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 3
	spawn.Color = Color3.fromRGB(150, 110, 220)
	spawn.Material = Enum.Material.Neon
	spawn.Transparency = 0.5
	spawn.Parent = praca

	-- ZONAS DE TREINO
	local zonas = Instance.new("Folder")
	zonas.Name = "ZonasTreino"
	zonas.Parent = pasta
	local corStat = {}
	for _, s in ipairs(Config.STATS) do
		corStat[s.id] = s
	end
	for i, z in ipairs(Config.ZONAS_TREINO) do
		local s = corStat[z.stat]
		local zf = Instance.new("Folder")
		zf.Name = "Zona" .. i
		zf.Parent = zonas
		disco("Piso", z.pos + Vector3.new(0, 0.2, 0), z.raio, 0.4, Color3.fromRGB(70, 65, 85), Enum.Material.Slate, zf)
		local anel = disco("Anel", z.pos + Vector3.new(0, 0.25, 0), z.raio + 0.8, 0.3, s.cor, Enum.Material.Neon, zf)
		anel.Transparency = 0.3
		disco("Meio", z.pos + Vector3.new(0, 0.3, 0), z.raio - 1, 0.45, Color3.fromRGB(80, 75, 95), Enum.Material.Slate, zf)
		-- enfeite de cada stat
		if z.stat == "Forca" then
			for k = 1, 5 do
				local ang = k / 5 * math.pi * 2
				pedra(z.pos + Vector3.new(math.cos(ang) * (z.raio - 3), 0, math.sin(ang) * (z.raio - 3)), Vector3.new(4, 4, 4) * (z.mult > 3 and 1.6 or 1), nil, zf)
			end
		elseif z.stat == "Defesa" then
			local cor = z.mult > 3 and Color3.fromRGB(255, 110, 40) or Color3.fromRGB(80, 170, 255)
			local cachoeira = parte("Cachoeira", Vector3.new(14, 26, 2), CFrame.new(z.pos + Vector3.new(0, 13, -z.raio - 1)), cor, Enum.Material.Neon, zf)
			cachoeira.Transparency = 0.45
			parte("Rocha", Vector3.new(20, 30, 6), CFrame.new(z.pos + Vector3.new(0, 15, -z.raio - 5)), Color3.fromRGB(90, 85, 100), Enum.Material.Rock, zf)
		elseif z.stat == "Agilidade" then
			for k = -1, 1, 2 do
				local barra = parte("Pista", Vector3.new(1, 0.5, z.raio * 2), CFrame.new(z.pos + Vector3.new(k * 4, 0.6, 0)), Color3.new(1, 1, 1), Enum.Material.Neon, zf)
				barra.CanCollide = false
			end
		elseif z.stat == "Espirito" then
			for k = 1, 4 do
				local ang = k / 4 * math.pi * 2 + math.pi / 4
				local pos = z.pos + Vector3.new(math.cos(ang) * (z.raio - 2), 0, math.sin(ang) * (z.raio - 2))
				parte("Pilar", Vector3.new(1.5, 10, 1.5), CFrame.new(pos + Vector3.new(0, 5, 0)), Color3.fromRGB(230, 225, 240), Enum.Material.Marble, zf)
				local chama = parte("Chama", Vector3.new(1.4, 1.4, 1.4), CFrame.new(pos + Vector3.new(0, 10.8, 0)), s.cor, Enum.Material.Neon, zf, Enum.PartType.Ball)
				luz(chama, s.cor, 12)
			end
		end
		local req = z.poderMin > 0 and ("Needs " .. z.poderMin .. " Power") or "Free for everyone"
		placa("Placa", z.pos + Vector3.new(z.raio + 2, 0, z.raio * 0.5), s.icone .. " " .. z.nome, s.nome .. " x" .. z.mult .. "  •  " .. req, s.cor, zf)
	end
	placa("PlacaTreino", Vector3.new(0, 0, -62), "TRAINING ZONES", "Pick a stat and train inside its zone!", Color3.fromRGB(255, 240, 150), zonas)

	-- CAMPO DE BONECOS
	local bc = Config.BONECOS_CENTRO
	parte("PisoBonecos", Vector3.new(52, 0.4, 34), CFrame.new(bc + Vector3.new(0, 0.2, 0)), Color3.fromRGB(170, 130, 90), Enum.Material.WoodPlanks)
	placa("PlacaBonecos", bc + Vector3.new(-28, 0, -18), "DUMMY FIELD", "Hit dummies to earn coins", Color3.fromRGB(255, 220, 120), pasta)

	-- FLORESTA OCA
	local fl = Instance.new("Folder")
	fl.Name = "Floresta"
	fl.Parent = pasta
	local f = Config.FLORESTA
	disco("ChaoFloresta", f.centro + Vector3.new(0, 0.08, 0), f.raio + 6, 0.2, Color3.fromRGB(60, 80, 70), Enum.Material.Grass, fl)
	for _ = 1, 38 do
		local ang = math.random() * math.pi * 2
		local d = f.raio * (0.25 + math.random() * 0.85)
		local cor = ({ Color3.fromRGB(70, 50, 110), Color3.fromRGB(40, 90, 80), Color3.fromRGB(90, 40, 90) })[math.random(1, 3)]
		arvore(f.centro + Vector3.new(math.cos(ang) * d, 0, math.sin(ang) * d), 0.9 + math.random() * 0.8, cor, fl)
	end
	for _ = 1, 14 do
		local ang = math.random() * math.pi * 2
		local d = math.random() * f.raio
		local cogu = parte("Cogumelo", Vector3.new(1.4, 1.4, 1.4), CFrame.new(f.centro + Vector3.new(math.cos(ang) * d, 0.7, math.sin(ang) * d)), Color3.fromRGB(120, 255, 210), Enum.Material.Neon, fl, Enum.PartType.Ball)
		cogu.CanCollide = false
		luz(cogu, Color3.fromRGB(120, 255, 210), 10)
	end
	placa("PlacaFloresta", f.centro + Vector3.new(f.raio - 4, 0, -10), "HOLLOW WOODS", "Dangerous! Hollows drop coins and shards", Color3.fromRGB(120, 255, 210), fl)

	-- ARENAS DOS CHEFES
	local ar = Instance.new("Folder")
	ar.Name = "Arenas"
	ar.Parent = pasta
	for _, c in ipairs(Config.CHEFES) do
		local R = Config.CHEFE_RAIO_ARENA
		disco("Arena", c.arena + Vector3.new(0, 0.25, 0), R, 0.5, Color3.fromRGB(70, 60, 80), Enum.Material.Cobblestone, ar)
		local borda = disco("Borda", c.arena + Vector3.new(0, 0.2, 0), R + 1.2, 0.45, c.corOlho, Enum.Material.Neon, ar)
		borda.Transparency = 0.3
		for k = 0, 9 do
			local ang = k / 10 * math.pi * 2
			local pos = c.arena + Vector3.new(math.cos(ang) * (R + 3), 0, math.sin(ang) * (R + 3))
			local h = 12 + (k % 2) * 6
			parte("Pilar", Vector3.new(3, h, 3), CFrame.new(pos + Vector3.new(0, h / 2, 0)), Color3.fromRGB(90, 80, 100), Enum.Material.Rock, ar)
			local fogo = parte("Fogo", Vector3.new(2, 2, 2), CFrame.new(pos + Vector3.new(0, h + 1, 0)), c.corOlho, Enum.Material.Neon, ar, Enum.PartType.Ball)
			luz(fogo, c.corOlho, 18)
		end
		local pl2 = placa("Placa_" .. c.id, c.arena + Vector3.new(0, 0, -R - 8), "👹 " .. c.nome, "Recommended: " .. c.poderRecomendado .. " Power", c.corOlho, ar)
		pl2:SetAttribute("Recomendado", c.poderRecomendado)
	end
	placa("PlacaChefes", Vector3.new(0, 0, 140), "BOSS ARENAS", "Team up to defeat the bosses!", Color3.fromRGB(255, 90, 90), ar)

	-- RINGUE DE PVP
	local pv = Instance.new("Folder")
	pv.Name = "PvP"
	pv.Parent = pasta
	local P = Config.PVP
	disco("Ringue", P.centro + Vector3.new(0, P.altura / 2, 0), P.raio, P.altura, Color3.fromRGB(60, 55, 70), Enum.Material.Concrete, pv)
	local bordaP = disco("BordaPvP", P.centro + Vector3.new(0, P.altura / 2 - 0.05, 0), P.raio + 1, P.altura + 0.05, Color3.fromRGB(255, 40, 60), Enum.Material.Neon, pv)
	bordaP.Transparency = 0.2
	for _, k in ipairs({ -1, 1 }) do
		local rampa = parte("Rampa", Vector3.new(10, 1, 10), CFrame.new(P.centro + Vector3.new(k * (P.raio + 4), P.altura / 2 - 0.4, 0)) * CFrame.Angles(0, 0, k * math.rad(-12)), Color3.fromRGB(80, 75, 90), Enum.Material.Concrete, pv)
		rampa.CanCollide = true
	end
	placa("PlacaPvP", P.centro + Vector3.new(-P.raio - 6, 0, -12), "⚔️ PVP RING", "Inside the red ring players can fight!", Color3.fromRGB(255, 70, 90), pv)

	-- enfeites espalhados
	for _ = 1, 40 do
		local x, z = math.random(-330, 330), math.random(-330, 330)
		local p = Vector3.new(x, 0, z)
		local longe = p.Magnitude > 60
			and (p - Config.FLORESTA.centro).Magnitude > Config.FLORESTA.raio + 12
			and (p - Config.PVP.centro).Magnitude > Config.PVP.raio + 12
			and (p - Config.BONECOS_CENTRO).Magnitude > 40
			and not (math.abs(x) < 130 and z < -60 and z > -190)
		for _, c in ipairs(Config.CHEFES) do
			if (p - c.arena).Magnitude < Config.CHEFE_RAIO_ARENA + 12 then longe = false end
		end
		if longe then
			if math.random() < 0.6 then
				arvore(p, 0.8 + math.random() * 0.7, Color3.fromRGB(80, 150, 75), pasta)
			else
				pedra(p, Vector3.new(math.random(3, 7), math.random(2, 5), math.random(3, 7)), nil, pasta)
			end
		end
	end

	-- placas dos chefes mostram quando voltam
	task.spawn(function()
		while true do
			for _, c in ipairs(Config.CHEFES) do
				local p = ar:FindFirstChild("Placa_" .. c.id)
				local volta = p and p:GetAttribute("VoltaEm")
				if p then
					local sub = p.Texto.Sub
					if volta and volta > os.time() then
						sub.Text = "Back in " .. (volta - os.time()) .. "s"
					else
						sub.Text = "Recommended: " .. c.poderRecomendado .. " Power"
					end
				end
			end
			task.wait(1)
		end
	end)
end

return Mapa
