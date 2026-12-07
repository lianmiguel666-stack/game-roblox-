--[[
	Anatomia  (ReplicatedStorage.Shared.Monstros.Anatomia)

	Monta criaturas GIGANTES com corpo de bicho de verdade (pernas com coxa, pescoço,
	mandíbula com dentes, barbatanas, tentáculos em gomos...), sempre em blocos (estilo voxel).
	É usado pelos chefes das ilhas (BossBuilder) e pelos chefes do mar (ChefesMar).

		local Anatomia = require(ReplicatedStorage.Shared.Monstros.Anatomia)
		local modelo = Anatomia.build("polvo", { cores = {...}, ... }, CFrame.new(0, 0, 0), { escala = 8, pai = workspace })

	O modelo segue a regra dos monstros: Raiz (ancorada, invisível) + Motor6D "Corpo" e "Cabeca",
	e quando faz sentido BracoE/BracoD, PernaE/PernaD, AsaE/AsaD, Cauda. Pernas, tentáculos e
	gomos a mais viram Motor6D "Extra..." (o MonsterAnimator mexe neles). Os gomos de uma
	corrente (tentáculo, rabo, corpo de serpente) têm o atributo "Onda" = posição na corrente,
	assim o animador faz uma onda passando por eles.
	A frente da criatura é o -Z do cframe. O cframe é o ponto no chão (ou na linha da água).
]]

local Anatomia = {}

local V3 = Vector3.new
local rgb = Color3.fromRGB
local ang = CFrame.Angles
local ID = CFrame.new()
local BRANCO = rgb(255, 255, 255)
local OSSO = rgb(245, 238, 215)
local ESCURO = rgb(25, 20, 30)
local OURO = rgb(255, 200, 50)
local NEON = Enum.Material.Neon

local function escurecer(c, f) return c:Lerp(Color3.new(0, 0, 0), f or 0.25) end
local function clarear(c, f) return c:Lerp(BRANCO, f or 0.3) end
Anatomia.escurecer, Anatomia.clarear = escurecer, clarear

local function novaParte(model, nome, tamanho, cor, material)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tamanho
	p.Color = cor
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = true
	p.Massless = true
	p.Parent = model
	return p
end

---------------------------------------------------------------------
-- KIT: tudo em "unidades" (multiplicadas por k.s)
---------------------------------------------------------------------
local Kit = {}
Kit.__index = Kit

function Kit.new(nome, s, cframe, opts)
	local model = Instance.new("Model")
	model.Name = nome
	local k = setmetatable({ s = s, cf = cframe, model = model, partes = {}, rng = Random.new((opts and opts.semente) or 11), nExtra = 0 }, Kit)
	local raiz = novaParte(model, "Raiz", V3(1, 1, 1) * s, BRANCO)
	raiz.Transparency = 1
	raiz.CanQuery = false
	raiz.Anchored = not (opts and opts.ancorado == false)
	raiz.Massless = false
	raiz.CFrame = cframe
	model.PrimaryPart = raiz
	k.raiz = raiz
	return k
end

function Kit:parteDe(nome)
	if nome == "Raiz" then return self.raiz end
	return self.partes[nome]
end

-- Parte com junta (Motor6D). pivot e centro em coordenadas do modelo (unidades).
function Kit:seg(nome, pai, pivot, tamanho, centro, cor, rot, mat)
	local s = self.s
	local p = novaParte(self.model, nome, tamanho * s, cor, mat)
	p.CFrame = self.cf * CFrame.new(centro * s) * (rot or ID)
	local pp = self:parteDe(pai)
	local piv = self.cf * CFrame.new(pivot * s)
	local m = Instance.new("Motor6D")
	m.Name = nome
	m.Part0 = pp
	m.Part1 = p
	m.C0 = pp.CFrame:Inverse() * piv
	m.C1 = p.CFrame:Inverse() * piv
	m.Parent = pp
	self.partes[nome] = p
	return p, m
end

-- Enfeite soldado, posição LOCAL na parte pai (cfLocal em unidades)
function Kit:addCF(pai, tamanho, cor, cfLocal, mat, nome)
	local pp = self:parteDe(pai)
	if not pp then return nil end
	local s = self.s
	local p = novaParte(self.model, nome or "Detalhe", tamanho * s, cor, mat)
	local pos = cfLocal.Position
	p.CFrame = pp.CFrame * CFrame.new(pos * s) * (cfLocal - pos)
	local w = Instance.new("WeldConstraint")
	w.Part0 = pp
	w.Part1 = p
	w.Parent = p
	return p
end

function Kit:add(pai, tamanho, cor, pos, rot, mat, nome)
	return self:addCF(pai, tamanho, cor, CFrame.new(pos) * (rot or ID), mat, nome)
end

-- tamanho de uma parte em unidades
function Kit:dim(nome)
	local p = self:parteDe(nome)
	return p and p.Size / self.s
end

-- Corrente de gomos (tentáculo, rabo, pescoço). pontos = lista de posições (modelo).
-- Cada gomo i liga pontos[i] -> pontos[i+1]; o primeiro gruda em "pai".
-- larguras[i] = grossura do gomo. Devolve a lista de nomes.
function Kit:cadeia(prefixo, pai, pontos, larguras, cor, opts)
	opts = opts or {}
	local nomes = {}
	local anterior = pai
	for i = 1, #pontos - 1 do
		local a, b = pontos[i], pontos[i + 1]
		local meio = (a + b) / 2
		local len = (b - a).Magnitude
		local w = larguras[i] or larguras[#larguras]
		local alt = w * (opts.achatar or 1)
		local rot = CFrame.lookAt(meio, b, opts.cima or V3(0, 1, 0)) - meio
		local nome = (opts.semExtra and prefixo or ("Extra" .. prefixo)) .. i
		if opts.nomes and opts.nomes[i] then nome = opts.nomes[i] end
		local cr = cor
		if opts.alternar and i % 2 == 0 then cr = escurecer(cor, 0.12) end
		local _, m = self:seg(nome, anterior, a, V3(w, alt, len + w * 0.35), meio, cr, rot, opts.mat)
		m:SetAttribute("Onda", i)
		if opts.amp then m:SetAttribute("OndaAmp", opts.amp) end
		table.insert(nomes, nome)
		if opts.cadaGomo then opts.cadaGomo(nome, i, w, len) end
		anterior = nome
	end
	return nomes
end

-- olho assustador olhando para -Z local: órbita escura, olho amarelado, íris brilhante e pupila de fenda
function Kit:olho(pai, cf, tam, corIris, lado, opts)
	opts = opts or {}
	local t = tam
	self:addCF(pai, V3(t * 1.35, t * 1.1, 0.1), escurecer(opts.corPele or ESCURO, 0.5), cf, nil, "Orbita")
	self:addCF(pai, V3(t, t * 0.78, 0.12), opts.branco or rgb(255, 238, 170), cf * CFrame.new(0, 0, -0.04), nil, "Olho" .. lado)
	self:addCF(pai, V3(t * 0.62, t * 0.66, 0.06), corIris, cf * CFrame.new(0, 0, -0.1), NEON, "PupilaCor" .. lado)
	self:addCF(pai, V3(t * 0.17, t * 0.6, 0.05), ESCURO, cf * CFrame.new(0, 0, -0.14), nil, "Pupila" .. lado)
	self:addCF(pai, V3(t * 0.2, t * 0.2, 0.04), BRANCO, cf * CFrame.new(t * 0.22, t * 0.18, -0.16), nil, "Brilho")
	if opts.sobrancelha ~= false then
		local dir = (lado == "E") and 1 or -1
		self:addCF(pai, V3(t * 1.5, t * 0.3, t * 0.5), escurecer(opts.corPele or ESCURO, 0.3), cf * CFrame.new(0, t * 0.62, 0.1) * ang(0, 0, dir * -0.32), nil, "Sobrancelha")
	end
end

-- fileira de dentes ao longo do X local. paraCima = dentes de baixo.
function Kit:dentes(pai, cf, largura, n, tam, paraCima, cor)
	cor = cor or OSSO
	local sinal = paraCima and 1 or -1
	for i = 0, n - 1 do
		local x = (n == 1) and 0 or (-largura / 2 + largura * i / (n - 1))
		local t = tam * ((i % 2 == 0) and 1 or 0.7)
		self:addCF(pai, V3(t * 0.55, t * 0.6, t * 0.55), cor, cf * CFrame.new(x, sinal * t * 0.3, 0), nil, "Dente")
		self:addCF(pai, V3(t * 0.3, t * 0.5, t * 0.3), clarear(cor, 0.4), cf * CFrame.new(x, sinal * t * 0.78, 0), nil, "Dente")
	end
end

-- espinhos/placas numa linha local (de a até b), apontando para "dir" (local)
function Kit:espinhos(pai, a, b, n, alturaMin, alturaMax, cor, inclinacao, mat)
	for i = 0, n - 1 do
		local f = (n == 1) and 0.5 or i / (n - 1)
		local p = a:Lerp(b, f)
		local alto = alturaMin + (alturaMax - alturaMin) * math.sin(f * math.pi)
		local base = alto * 0.55
		self:add(pai, V3(base * 0.5, alto, base), cor, p + V3(0, alto * 0.4, 0), ang(inclinacao or 0.35, 0, 0), mat, "Espinho")
		self:add(pai, V3(base * 0.3, alto * 0.45, base * 0.55), clarear(cor, 0.2), p + V3(0, alto * 0.95, alto * 0.12), ang((inclinacao or 0.35) + 0.25, 0, 0), mat, "Espinho")
	end
end

-- pontinhos de cor nas faces (textura em pixels)
function Kit:pixels(pai, n, cores, faces)
	local d = self:dim(pai)
	if not d then return end
	local r = self.rng
	faces = faces or { "topo", "lado" }
	for _ = 1, n do
		local face = faces[r:NextInteger(1, #faces)]
		local t = math.min(d.X, d.Y, d.Z) * r:NextNumber(0.1, 0.2) + 0.15
		local cor = cores[r:NextInteger(1, #cores)]
		if face == "topo" then
			self:add(pai, V3(t, 0.06, t), cor, V3(r:NextNumber(-0.4, 0.4) * d.X, d.Y / 2 + 0.02, r:NextNumber(-0.4, 0.4) * d.Z), nil, nil, "Pixel")
		elseif face == "baixo" then
			self:add(pai, V3(t, 0.06, t), cor, V3(r:NextNumber(-0.4, 0.4) * d.X, -d.Y / 2 - 0.02, r:NextNumber(-0.4, 0.4) * d.Z), nil, nil, "Pixel")
		else
			local lado = (r:NextNumber() < 0.5) and -1 or 1
			self:add(pai, V3(0.06, t, t), cor, V3(lado * (d.X / 2 + 0.02), r:NextNumber(-0.35, 0.35) * d.Y, r:NextNumber(-0.4, 0.4) * d.Z), nil, nil, "Pixel")
		end
	end
end

-- borda clara em cima e escura embaixo (efeito voxel)
function Kit:borda(pai, cor)
	local d = self:dim(pai)
	if not d then return end
	self:add(pai, V3(d.X * 1.01, 0.12, d.Z * 1.01), clarear(cor, 0.22), V3(0, d.Y / 2 - 0.05, 0), nil, nil, "Borda")
	self:add(pai, V3(d.X * 1.01, 0.12, d.Z * 1.01), escurecer(cor, 0.25), V3(0, -d.Y / 2 + 0.05, 0), nil, nil, "Borda")
end

-- garra de 2 blocos apontando para -Z/baixo
function Kit:garra(pai, pos, tam, cor, rot)
	cor = cor or OSSO
	local base = CFrame.new(pos) * (rot or ID)
	self:addCF(pai, V3(tam * 0.6, tam * 0.6, tam), cor, base * ang(-0.35, 0, 0), nil, "Garra")
	self:addCF(pai, V3(tam * 0.38, tam * 0.38, tam * 0.7), clarear(cor, 0.25), base * CFrame.new(0, -tam * 0.3, -tam * 0.6) * ang(-0.9, 0, 0), nil, "Garra")
end

-- luz e brilho
function Kit:luz(pai, cor, alcance, brilho)
	local pp = self:parteDe(pai)
	if not pp then return end
	local l = Instance.new("PointLight")
	l.Color = cor
	l.Range = alcance * self.s
	l.Brightness = brilho or 1
	l.Parent = pp
	return l
end

function Kit:particulas(pai, cor, taxa, tamanho, opts)
	local pp = self:parteDe(pai)
	if not pp then return end
	opts = opts or {}
	local pe = Instance.new("ParticleEmitter")
	pe.Name = opts.nome or "Particulas"
	pe.Color = ColorSequence.new(cor)
	pe.LightEmission = opts.luz or 0.6
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, tamanho * self.s), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0.15, 1)
	pe.Lifetime = NumberRange.new(opts.vidaMin or 0.8, opts.vidaMax or 1.6)
	pe.Rate = taxa
	pe.Speed = NumberRange.new((opts.velMin or 1) * self.s, (opts.velMax or 3) * self.s)
	pe.SpreadAngle = Vector2.new(opts.abertura or 180, opts.abertura or 180)
	if opts.aceleracao then pe.Acceleration = opts.aceleracao * self.s end
	pe.Parent = pp
	return pe
end

---------------------------------------------------------------------
-- PEÇAS DE CABEÇA REUSADAS
---------------------------------------------------------------------
-- chifre curvo em 3 gomos (lado = -1/1). dirs = direção de cada gomo (local)
local function chifre(k, pai, base, lado, tam, cor, forma)
	forma = forma or "touro"
	local passos
	if forma == "touro" then
		passos = { V3(lado * 1.0, 0.15, 0), V3(lado * 0.55, 0.65, -0.35), V3(lado * 0.05, 0.75, -0.5) }
	elseif forma == "carneiro" then
		passos = { V3(lado * 0.6, 0.7, 0.3), V3(lado * 0.55, -0.1, 0.65), V3(lado * 0.2, -0.75, 0.2), V3(lado * 0.0, -0.4, -0.55) }
	elseif forma == "tras" then
		passos = { V3(lado * 0.35, 0.55, 0.55), V3(lado * 0.2, 0.35, 0.9), V3(lado * 0.1, 0.1, 0.95) }
	else -- reto para cima
		passos = { V3(lado * 0.2, 1, 0), V3(lado * 0.1, 1, 0.1), V3(0, 0.9, 0.15) }
	end
	local p = base
	for i, dpasso in ipairs(passos) do
		local w = tam * (1 - (i - 1) * 0.24)
		local q = p + dpasso * tam * 1.15
		local meio = (p + q) / 2
		local rot = CFrame.lookAt(meio, q) - meio
		k:addCF(pai, V3(w, w, (q - p).Magnitude + w * 0.4), (i == #passos) and clarear(cor, 0.25) or cor, CFrame.new(meio) * rot, nil, "Chifre")
		p = q
	end
	return p
end
Anatomia.chifre = chifre

-- galhada de cervo com folhinhas
local function galhada(k, pai, base, lado, tam, cor, corFolha)
	local tronco = { V3(lado * 0.5, 1, 0.1), V3(lado * 0.7, 0.9, 0.15), V3(lado * 0.4, 1, 0) }
	local p = base
	for i, dpasso in ipairs(tronco) do
		local q = p + dpasso * tam
		local meio = (p + q) / 2
		local w = tam * 0.32 * (1 - i * 0.15)
		k:addCF(pai, V3(w, w, (q - p).Magnitude + w * 0.3), cor, CFrame.new(meio) * (CFrame.lookAt(meio, q) - meio), nil, "Galho")
		-- ponta lateral
		local r = p + (q - p) * 0.6
		local s2 = r + V3(lado * 0.15, 0.55, -0.55) * tam * 0.8
		local m2 = (r + s2) / 2
		k:addCF(pai, V3(w * 0.7, w * 0.7, (s2 - r).Magnitude), cor, CFrame.new(m2) * (CFrame.lookAt(m2, s2) - m2), nil, "Galho")
		if corFolha then
			k:add(pai, V3(tam * 0.5, tam * 0.18, tam * 0.4), corFolha, s2 + V3(0, 0.05, 0), ang(0.3, 0, lado * 0.4), Enum.Material.Grass, "Folha")
		end
		p = q
	end
	if corFolha then
		k:add(pai, V3(tam * 0.7, tam * 0.4, tam * 0.6), corFolha, p, nil, Enum.Material.Grass, "Folha")
	end
end

-- coroa de blocos
local function coroa(k, pai, pos, largura, cor, gema)
	cor = cor or OURO
	k:add(pai, V3(largura, largura * 0.25, largura * 0.8), cor, pos, nil, Enum.Material.Metal, "Coroa")
	for i = -2, 2 do
		local alto = (i == 0) and largura * 0.45 or largura * 0.3
		k:add(pai, V3(largura * 0.14, alto, largura * 0.14), cor, pos + V3(i * largura * 0.22, largura * 0.12 + alto / 2, -largura * 0.33), nil, Enum.Material.Metal, "Coroa")
		k:add(pai, V3(largura * 0.14, alto, largura * 0.14), cor, pos + V3(i * largura * 0.22, largura * 0.12 + alto / 2, largura * 0.33), nil, Enum.Material.Metal, "Coroa")
	end
	k:add(pai, V3(largura * 0.16, largura * 0.16, 0.08), gema or rgb(255, 60, 90), pos + V3(0, 0, -largura * 0.41), nil, NEON, "Gema")
end
Anatomia.coroa = coroa

---------------------------------------------------------------------
-- PLANOS DE CORPO
-- p.cores = { corpo, detalhe, extra, olho }  (detalhe = barriga/listras, extra = chifres/garras)
---------------------------------------------------------------------
local P = {}
Anatomia.PLANOS = P

-- ===== QUADRÚPEDE GRANDE (touro, mamute, cervo, rata, leão) =====
-- p.tipo: "touro" | "mamute" | "cervo" | "rata" | "felino"
function P.quadrupede(k, p)
	local c = p.cores
	local tipo = p.tipo or "touro"
	local W, H, L = 4.2, 3.6, 7
	local legH = 3.2
	if tipo == "mamute" then W, H, L, legH = 5, 4.6, 7.4, 3.6 end
	if tipo == "rata" then W, H, L, legH = 4.2, 3.4, 7.2, 1.8 end
	if tipo == "cervo" then W, H, L, legH = 3.6, 3.2, 6.6, 3.8 end
	if tipo == "felino" then W, H, L, legH = 3.6, 3.2, 7, 3 end
	local yC = legH + H / 2
	k:seg("Corpo", "Raiz", V3(0, yC, 0), V3(W, H, L), V3(0, yC, 0), c.corpo)
	k:borda("Corpo", c.corpo)
	-- peito largo na frente, ancas atrás, barriga clara
	k:add("Corpo", V3(W * 1.12, H * 1.08, L * 0.38), c.corpo, V3(0, H * 0.06, -L * 0.3), nil, nil, "Peito")
	k:add("Corpo", V3(W * 1.04, H * 0.95, L * 0.3), escurecer(c.corpo, 0.06), V3(0, 0, L * 0.34), nil, nil, "Anca")
	k:add("Corpo", V3(W * 0.7, 0.2, L * 0.75), c.detalhe, V3(0, -H / 2 - 0.08, 0), nil, nil, "Barriga")
	-- costelas/músculos marcados nas laterais
	for i = -1, 1 do
		for _, lado in ipairs({ -1, 1 }) do
			k:add("Corpo", V3(0.1, H * 0.5, 0.35), escurecer(c.corpo, 0.15), V3(lado * (W / 2 + 0.03), -H * 0.05, i * 0.9 - 0.4), nil, nil, "Costela")
		end
	end
	if tipo == "touro" or tipo == "mamute" then
		k:add("Corpo", V3(W * 0.8, H * 0.45, L * 0.32), escurecer(c.corpo, 0.08), V3(0, H * 0.6, -L * 0.24), nil, nil, "Corcova")
	end
	-- pernas: coxa grossa em cima, canela, casco/pata com garras
	for _, n in ipairs({ "Braco", "Perna" }) do
		for _, lado in ipairs({ -1, 1 }) do
			local suf = lado < 0 and "E" or "D"
			local z = (n == "Braco") and (-L / 2 + 1.1) or (L / 2 - 1.1)
			local x = lado * (W / 2 - 0.55)
			local lw = (tipo == "mamute") and 1.6 or 1.15
			local topo = legH + H * 0.25
			local nome = n .. suf
			k:seg(nome, "Corpo", V3(x, topo, z), V3(lw, topo, lw), V3(x, topo / 2, z), escurecer(c.corpo, 0.06))
			-- coxa / ombro
			k:add(nome, V3(lw * 1.45, topo * 0.45, lw * 1.6), c.corpo, V3(lado * 0.1, topo * 0.27, (n == "Perna") and 0.15 or -0.05), nil, nil, "Coxa")
			-- joelho para trás nas pernas de trás (curva de bicho)
			if n == "Perna" and tipo ~= "mamute" then
				k:add(nome, V3(lw * 1.05, topo * 0.22, lw * 1.25), escurecer(c.corpo, 0.1), V3(0, -topo * 0.05, 0.35), nil, nil, "Jarrete")
			end
			if tipo == "touro" or tipo == "cervo" then
				k:add(nome, V3(lw * 1.12, 0.55, lw * 1.2), escurecer(c.extra, 0.45), V3(0, -topo / 2 + 0.27, -0.05), nil, nil, "Casco")
				k:add(nome, V3(0.12, 0.56, lw * 1.22), ESCURO, V3(0, -topo / 2 + 0.27, -0.05), nil, nil, "CascoRacha")
			elseif tipo == "mamute" then
				k:add(nome, V3(lw * 1.15, 0.5, lw * 1.15), clarear(c.corpo, 0.15), V3(0, -topo / 2 + 0.25, 0), nil, nil, "Pata")
				for i = -1, 1 do
					k:add(nome, V3(0.35, 0.3, 0.2), OSSO, V3(i * 0.45, -topo / 2 + 0.2, -lw * 0.6), nil, nil, "Unha")
				end
			else
				k:add(nome, V3(lw * 1.3, 0.55, lw * 1.6), c.corpo, V3(0, -topo / 2 + 0.27, -0.25), nil, nil, "Pata")
				for i = -1, 1 do
					k:garra(nome, V3(i * lw * 0.4, -topo / 2 + 0.3, -lw * 1.05 - 0.15), 0.42, c.extra)
				end
			end
		end
	end
	-- pescoço + cabeça
	local hw, hh, hd = 2.7, 2.5, 2.6
	if tipo == "mamute" then hw, hh, hd = 3.4, 3.2, 2.8 end
	if tipo == "rata" then hw, hh, hd = 2.8, 2.3, 2.8 end
	if tipo == "felino" then hw, hh, hd = 2.8, 2.5, 2.6 end
	local pescoY = yC + H * 0.3
	local pescoZ = -L / 2 - 0.3
	k:add("Corpo", V3(hw * 0.85, hh * 0.9, 1.8), c.corpo, V3(0, H * 0.3, -L / 2 - 0.4), ang(0.35, 0, 0), nil, "Pescoco")
	local cy = pescoY + 0.6
	local cz = pescoZ - hd / 2 - 0.4
	k:seg("Cabeca", "Corpo", V3(0, pescoY, pescoZ), V3(hw, hh, hd), V3(0, cy, cz), c.corpo)
	k:borda("Cabeca", c.corpo)
	local fz = -hd / 2
	-- focinho
	local fw, fh, fl = hw * 0.72, hh * 0.55, 1.4
	if tipo == "rata" then fw, fh, fl = hw * 0.5, hh * 0.5, 2.0 end
	if tipo == "mamute" then fl = 0.8 end
	k:add("Cabeca", V3(fw, fh, fl), clarear(c.corpo, 0.1), V3(0, -hh * 0.2, fz - fl / 2 + 0.1), nil, nil, "Focinho")
	k:add("Cabeca", V3(fw * 0.8, 0.3, fl * 0.6), c.detalhe, V3(0, -hh * 0.2 + fh / 2, fz - fl / 2), nil, nil, "Focinho")
	-- narinas
	for _, lado in ipairs({ -1, 1 }) do
		k:add("Cabeca", V3(0.28, 0.24, 0.1), ESCURO, V3(lado * fw * 0.25, -hh * 0.12, fz - fl + 0.03), nil, nil, "Narina")
	end
	-- mandíbula com dentes (boca aberta: bicho bravo)
	local by = -hh * 0.2 - fh / 2
	k:add("Cabeca", V3(fw * 0.95, 0.45, fl + hd * 0.4), escurecer(c.corpo, 0.08), V3(0, by - 0.35, fz - fl / 2 + 0.5), ang(-0.18, 0, 0), nil, "Mandibula")
	k:add("Cabeca", V3(fw * 0.85, 0.3, fl * 0.8), rgb(120, 30, 40), V3(0, by - 0.05, fz - fl / 2 + 0.2), nil, nil, "Boca")
	if tipo ~= "mamute" then
		k:dentes("Cabeca", CFrame.new(0, by + 0.02, fz - fl + 0.25), fw * 0.75, 5, 0.42, false)
		k:dentes("Cabeca", CFrame.new(0, by - 0.4, fz - fl + 0.55), fw * 0.6, 4, 0.35, true)
	end
	if tipo == "felino" or tipo == "rata" then
		for _, lado in ipairs({ -1, 1 }) do
			k:add("Cabeca", V3(0.25, 0.75, 0.25), OSSO, V3(lado * fw * 0.32, by - 0.25, fz - fl + 0.2), nil, nil, "Presa")
		end
	end
	-- olhos
	for _, lado in ipairs({ -1, 1 }) do
		k:olho("Cabeca", CFrame.new(lado * hw * 0.3, hh * 0.15, fz - 0.06) * ang(0, lado * -0.2, 0), 0.75, c.olho, lado < 0 and "E" or "D", { corPele = c.corpo })
	end
	-- orelhas
	for _, lado in ipairs({ -1, 1 }) do
		if tipo == "mamute" then
			k:add("Cabeca", V3(0.3, hh * 1.0, hd * 0.9), c.corpo, V3(lado * (hw / 2 + 0.4), -hh * 0.05, 0.2), ang(0, lado * 0.5, 0), nil, "Orelha")
			k:add("Cabeca", V3(0.32, hh * 0.7, hd * 0.6), c.detalhe, V3(lado * (hw / 2 + 0.43), -hh * 0.05, 0.1), ang(0, lado * 0.5, 0), nil, "Orelha")
		elseif tipo == "rata" then
			k:add("Cabeca", V3(1.7, 1.7, 0.3), c.corpo, V3(lado * hw * 0.42, hh / 2 + 0.6, 0.3), ang(0, 0, lado * -0.3), nil, "Orelha")
			k:add("Cabeca", V3(1.15, 1.15, 0.32), c.detalhe, V3(lado * hw * 0.42, hh / 2 + 0.6, 0.25), ang(0, 0, lado * -0.3), nil, "Orelha")
		else
			k:add("Cabeca", V3(0.7, 1.0, 0.3), c.corpo, V3(lado * (hw / 2 + 0.2), hh * 0.35, 0.4), ang(0, 0, lado * -0.6), nil, "Orelha")
		end
	end
	-- chifres por tipo
	if tipo == "touro" then
		for _, lado in ipairs({ -1, 1 }) do chifre(k, "Cabeca", V3(lado * hw * 0.42, hh * 0.38, 0.1), lado, 1.15, c.extra, "touro") end
		k:add("Cabeca", V3(0.9, 0.9, 0.15), OURO, V3(0, -hh * 0.33, fz - fl - 0.05), nil, Enum.Material.Metal, "Argola")
		k:add("Cabeca", V3(0.5, 0.5, 0.18), escurecer(c.corpo, 0.2), V3(0, -hh * 0.33, fz - fl - 0.05), nil, nil, "Argola")
	elseif tipo == "cervo" then
		for _, lado in ipairs({ -1, 1 }) do galhada(k, "Cabeca", V3(lado * hw * 0.3, hh / 2, 0.2), lado, 1.5, c.extra, p.corFolha) end
	elseif tipo == "mamute" then
		-- presas curvas e tromba em gomos
		for _, lado in ipairs({ -1, 1 }) do
			local pts = { V3(lado * fw * 0.4, -hh * 0.35, fz - 0.4), V3(lado * fw * 0.55, -hh * 0.75, fz - 1.4),
				V3(lado * fw * 0.6, -hh * 0.75, fz - 2.6), V3(lado * fw * 0.45, -hh * 0.2, fz - 3.3) }
			for i = 1, #pts - 1 do
				local a, b = pts[i], pts[i + 1]
				local m = (a + b) / 2
				k:addCF("Cabeca", V3(0.6 - i * 0.1, 0.6 - i * 0.1, (b - a).Magnitude + 0.3), OSSO, CFrame.new(m) * (CFrame.lookAt(m, b) - m), nil, "Presa")
			end
		end
		local base = k.partes.Cabeca.CFrame
		local function mp(v) return (k.cf:Inverse() * base * CFrame.new(v * k.s)).Position / k.s end
		k:cadeia("Tromba", "Cabeca", { mp(V3(0, -hh * 0.3, fz - 0.3)), mp(V3(0, -hh * 0.75, fz - 0.9)), mp(V3(0, -hh * 1.3, fz - 1.1)),
			mp(V3(0, -hh * 1.8, fz - 1.0)), mp(V3(0, -hh * 2.15, fz - 1.5)) }, { 1.1, 0.95, 0.8, 0.7 }, c.corpo, { alternar = true, amp = 0.15 })
	end
	if p.juba then
		local cj = c.detalhe
		k:add("Cabeca", V3(hw * 1.45, hh * 1.4, 0.9), cj, V3(0, 0.1, 0.5), nil, Enum.Material.Fabric, "Juba")
		for i = 0, 11 do
			local a = i * math.pi * 2 / 12
			k:add("Cabeca", V3(0.9, 0.9, 1.1), (i % 2 == 0) and escurecer(cj, 0.15) or clarear(cj, 0.1),
				V3(math.cos(a) * hw * 0.75, math.sin(a) * hh * 0.72 + 0.1, 0.55), ang(0, 0, a + math.pi / 4), Enum.Material.Fabric, "Juba")
		end
		k:add("Corpo", V3(W * 0.9, H * 0.6, 1.4), cj, V3(0, H * 0.2, -L / 2 + 0.4), nil, Enum.Material.Fabric, "Juba")
	end
	if tipo == "rata" then
		for _, lado in ipairs({ -1, 1 }) do
			for i = -1, 1 do
				k:add("Cabeca", V3(1.6, 0.06, 0.06), rgb(240, 240, 240), V3(lado * (fw / 2 + 0.7), -hh * 0.2 + i * 0.18, fz - fl + 0.4), ang(0, 0, i * lado * 0.15), nil, "Bigode")
			end
		end
		k:add("Cabeca", V3(0.9, 0.6, 0.12), OSSO, V3(0, by - 0.05, fz - fl + 0.03), nil, nil, "Dentuco")
	end
	-- cauda
	local cz0 = L / 2
	if tipo == "rata" then
		k:cadeia("Rabo", "Corpo", { V3(0, yC, cz0), V3(0, yC - 0.6, cz0 + 1.8), V3(0.5, yC - 1.4, cz0 + 3.4), V3(1.4, yC - 1.8, cz0 + 4.8), V3(2.6, yC - 1.6, cz0 + 5.8), V3(3.6, yC - 0.9, cz0 + 6.3) },
			{ 0.7, 0.6, 0.5, 0.42, 0.34 }, c.detalhe, { amp = 0.12 })
		local _, m = k:seg("Cauda", "Corpo", V3(0, yC + 0.2, cz0), V3(0.8, 0.8, 0.6), V3(0, yC + 0.2, cz0 + 0.2), c.corpo)
		m.Name = "Cauda"
	elseif tipo == "mamute" then
		k:seg("Cauda", "Corpo", V3(0, yC + H * 0.2, cz0), V3(0.5, 2, 0.5), V3(0, yC - 0.8, cz0 + 0.3), c.corpo, ang(0.2, 0, 0))
		k:add("Cauda", V3(0.8, 0.8, 0.8), escurecer(c.corpo, 0.3), V3(0, -1, 0), nil, Enum.Material.Fabric, "Tufo")
	else
		k:seg("Cauda", "Corpo", V3(0, yC + H * 0.25, cz0), V3(0.5, 0.5, 3), V3(0, yC + H * 0.05, cz0 + 1.4), c.corpo, ang(0.45, 0, 0))
		k:add("Cauda", V3(0.9, 0.9, 1.0), escurecer(c.corpo, 0.3), V3(0, 0, 1.6), nil, Enum.Material.Fabric, "Tufo")
	end
	k:pixels("Corpo", 26, { escurecer(c.corpo, 0.12), clarear(c.corpo, 0.12) })
	return "Cabeca"
end

-- ===== DRAGÃO =====
function P.dragao(k, p)
	local c = p.cores
	local W, H, L, legH = 4, 3.4, 7.4, 3
	local yC = legH + H / 2
	k:seg("Corpo", "Raiz", V3(0, yC, 0), V3(W, H, L), V3(0, yC, 0), c.corpo)
	k:borda("Corpo", c.corpo)
	k:add("Corpo", V3(W * 1.1, H * 1.08, L * 0.4), c.corpo, V3(0, H * 0.06, -L * 0.28), nil, nil, "Peito")
	-- placas da barriga
	for i = 0, 5 do
		k:add("Corpo", V3(W * 0.66, 0.22, 0.95), (i % 2 == 0) and c.detalhe or escurecer(c.detalhe, 0.1), V3(0, -H / 2 - 0.08, -L * 0.4 + i * 1.15), nil, nil, "Placa")
	end
	-- rachaduras de lava
	if p.lava then
		for i = 1, 8 do
			local lado = (i % 2 == 0) and -1 or 1
			k:add("Corpo", V3(0.08, 0.2 + (i % 3) * 0.25, 1.1), c.extra, V3(lado * (W / 2 + 0.03), (i % 3 - 1) * 0.7, -L * 0.35 + i * 0.7), ang((i % 2) * 0.5, 0, 0), NEON, "Lava")
		end
	end
	k:espinhos("Corpo", V3(0, H / 2, -L * 0.42), V3(0, H / 2, L * 0.45), 7, 0.7, 1.5, c.extra, 0.45)
	-- pernas
	for _, n in ipairs({ "Braco", "Perna" }) do
		for _, lado in ipairs({ -1, 1 }) do
			local suf = lado < 0 and "E" or "D"
			local z = (n == "Braco") and (-L / 2 + 1.2) or (L / 2 - 1.3)
			local x = lado * (W / 2 + 0.1)
			local topo = legH + H * 0.2
			local nome = n .. suf
			k:seg(nome, "Corpo", V3(x, topo, z), V3(1.2, topo, 1.2), V3(x, topo / 2, z), escurecer(c.corpo, 0.06))
			k:add(nome, V3(1.7, topo * 0.5, 1.9), c.corpo, V3(lado * 0.1, topo * 0.25, (n == "Perna") and 0.25 or 0), nil, nil, "Coxa")
			if n == "Perna" then
				k:add(nome, V3(1.25, topo * 0.25, 1.4), escurecer(c.corpo, 0.1), V3(0, -topo * 0.1, 0.4), nil, nil, "Jarrete")
			end
			k:add(nome, V3(1.5, 0.55, 2.0), c.corpo, V3(0, -topo / 2 + 0.27, -0.35), nil, nil, "Pata")
			for i = -1, 1 do
				k:garra(nome, V3(i * 0.5, -topo / 2 + 0.3, -1.45), 0.5, OSSO)
			end
		end
	end
	-- asas de morcego
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		local px = lado * W * 0.35
		local py = yC + H / 2
		local pz = -L * 0.12
		local nome = "Asa" .. suf
		local envergadura = 9
		k:seg(nome, "Corpo", V3(px, py, pz), V3(envergadura, 0.6, 0.7), V3(px + lado * envergadura / 2, py + 2.2, pz), c.corpo, ang(0, 0, lado * 0.45))
		-- dedos (ossos) e membrana
		for i = 0, 3 do
			local fx = lado * (envergadura * (0.25 + i * 0.22)) - lado * envergadura / 2
			local comp = 4.4 - i * 0.55
			k:add(nome, V3(0.32, comp, 0.32), escurecer(c.corpo, 0.15), V3(fx, -comp / 2, 0.1), ang(0, 0, lado * (0.35 - i * 0.12)), nil, "Dedo")
			k:add(nome, V3(envergadura * 0.23, comp * 0.85, 0.14), c.detalhe, V3(fx - lado * envergadura * 0.11, -comp * 0.42, 0.15), nil, nil, "Membrana")
		end
		k:add(nome, V3(0.5, 0.8, 0.5), OSSO, V3(lado * envergadura / 2, 0.4, -0.2), ang(0, 0, lado * -0.5), nil, "Unha")
	end
	-- pescoço em gomos até a cabeça
	local base = V3(0, yC + H * 0.25, -L / 2)
	local pts = { base, base + V3(0, 1.2, -1.2), base + V3(0, 2.6, -1.9), base + V3(0, 3.9, -2.2) }
	k:cadeia("Pescoco", "Corpo", pts, { 2.2, 1.9, 1.7 }, c.corpo, { alternar = true, amp = 0.05, cadaGomo = function(nome, i, w)
		k:add(nome, V3(w * 0.7, 0.2, 1.0), c.detalhe, V3(0, -w / 2 - 0.05, 0), nil, nil, "Placa")
		k:add(nome, V3(0.3, 0.8, 0.6), c.extra, V3(0, w / 2 + 0.35, 0), ang(-0.5, 0, 0), nil, "Espinho")
	end })
	local topoP = pts[#pts]
	local hw, hh, hd = 2.4, 2.1, 3.2
	k:seg("Cabeca", "ExtraPescoco3", topoP, V3(hw, hh, hd), topoP + V3(0, 0.4, -hd / 2 + 0.2), c.corpo)
	k:borda("Cabeca", c.corpo)
	local fz = -hd / 2
	k:add("Cabeca", V3(hw * 0.75, hh * 0.45, 1.8), c.corpo, V3(0, -hh * 0.12, fz - 0.8), nil, nil, "Focinho")
	k:add("Cabeca", V3(hw * 0.7, 0.45, 2.2), escurecer(c.corpo, 0.1), V3(0, -hh * 0.55, fz - 0.6), ang(-0.22, 0, 0), nil, "Mandibula")
	k:add("Cabeca", V3(hw * 0.6, 0.3, 1.6), rgb(150, 30, 20), V3(0, -hh * 0.38, fz - 0.6), nil, NEON, "Garganta")
	k:dentes("Cabeca", CFrame.new(0, -hh * 0.34, fz - 1.55), hw * 0.6, 5, 0.38, false)
	k:dentes("Cabeca", CFrame.new(0, -hh * 0.62, fz - 1.4), hw * 0.5, 4, 0.32, true)
	for _, lado in ipairs({ -1, 1 }) do
		k:add("Cabeca", V3(0.25, 0.2, 0.1), ESCURO, V3(lado * 0.4, -hh * 0.05, fz - 1.72), nil, nil, "Narina")
		k:olho("Cabeca", CFrame.new(lado * hw * 0.38, hh * 0.18, fz + 0.2) * ang(0, lado * -0.5, 0), 0.6, c.olho, lado < 0 and "E" or "D", { corPele = c.corpo })
		chifre(k, "Cabeca", V3(lado * hw * 0.35, hh * 0.45, fz + 1.2), lado, 1.0, c.extra, "tras")
		chifre(k, "Cabeca", V3(lado * hw * 0.48, hh * 0.1, fz + 1.4), lado, 0.6, c.extra, "tras")
	end
	if p.fogo then
		k:particulas("Cabeca", c.extra, 8, 0.25, { velMin = 0.5, velMax = 1.5, aceleracao = V3(0, 2, 0), nome = "Brasas" })
	end
	-- rabo comprido com ponta de lança
	local zt = L / 2
	local rpts = { V3(0, yC + 0.4, zt), V3(0, yC, zt + 2), V3(0.6, yC - 0.8, zt + 3.8), V3(1.6, yC - 1.6, zt + 5.4), V3(2.8, yC - 2, zt + 6.6), V3(4, yC - 2.1, zt + 7.4) }
	local nomes = k:cadeia("Rabo", "Corpo", rpts, { 2.2, 1.8, 1.4, 1.1, 0.8 }, c.corpo, { alternar = true, amp = 0.1, cadaGomo = function(nome, i, w)
		k:add(nome, V3(0.25, 0.5 + w * 0.3, 0.6), c.extra, V3(0, w / 2 + 0.2, 0), ang(0.4, 0, 0), nil, "Espinho")
	end })
	k:add(nomes[#nomes], V3(1.6, 0.3, 1.5), c.extra, V3(0, 0, 1.0), ang(0, math.rad(45), 0), nil, "PontaRabo")
	local _, m = k:seg("Cauda", "Corpo", V3(0, yC, zt), V3(0.6, 0.6, 0.6), V3(0, yC, zt), c.corpo)
	m.Name = "Cauda"
	k:pixels("Corpo", 30, { escurecer(c.corpo, 0.12), clarear(c.corpo, 0.1) })
	return "Cabeca"
end

-- ===== ARTRÓPODES (caranguejo, escorpião, abelha) =====
local function patasArticuladas(k, c, n, W, L, yC, alturaPerna, abertura, cor)
	for i = 1, n do
		for _, lado in ipairs({ -1, 1 }) do
			local suf = lado < 0 and "E" or "D"
			local z = -L * 0.3 + (i - 1) * (L * 0.6) / math.max(1, n - 1)
			local x = lado * W / 2
			local nome = "ExtraPata" .. i .. suf
			-- coxa vai para fora e para cima; canela desce até o chão
			local joelho = V3(x + lado * abertura, yC + 0.7, z + (i - (n + 1) / 2) * 0.35)
			local pe = V3(x + lado * (abertura + 1.4), 0.1, z + (i - (n + 1) / 2) * 0.9)
			local a = V3(x, yC, z)
			local m1 = (a + joelho) / 2
			k:seg(nome, "Corpo", a, V3(1.15, 1.0, (joelho - a).Magnitude + 0.5), m1, cor, CFrame.lookAt(m1, joelho) - m1)
			k:ligar(nome, joelho, pe, 0.9, 0.8, escurecer(cor, 0.1), nil, "Canela")
			k:add(nome, V3(1.25, 1.2, 1.25), clarear(cor, 0.1), k:local_(nome, joelho), nil, nil, "Joelho")
			k:add(nome, V3(0.3, 0.6, 0.3), clarear(cor, 0.3), k:local_(nome, joelho + V3(0, 0.7, 0)), nil, nil, "Espinho")
			k:add(nome, V3(0.4, 0.5, 0.4), OSSO, k:local_(nome, pe), nil, nil, "Ponta")
		end
	end
end

-- converte um ponto do modelo para local de uma parte
function Kit:local_(nome, v)
	return (self:parteDe(nome).CFrame:Inverse() * self.cf * CFrame.new(v * self.s)).Position / self.s
end
-- CFrame local de uma peça que liga a até b (modelo) dentro da parte "nome"
function Kit:ligar(nome, a, b, w, h, cor, mat, nomePeca)
	local m = (a + b) / 2
	local mundo = self.cf * CFrame.new(m * self.s) * (CFrame.lookAt(m, b) - m)
	local loc = self:parteDe(nome).CFrame:Inverse() * mundo
	return self:addCF(nome, V3(w, h or w, (b - a).Magnitude + w * 0.3), cor, loc - loc.Position + loc.Position / self.s, mat, nomePeca)
end

-- pinça grande: braço de 2 gomos + garra com 2 dedos
local function pinca(k, nomeBraco, pai, ombro, cotovelo, mao, tam, cor, corPonta)
	local m1 = (ombro + cotovelo) / 2
	k:seg(nomeBraco, pai, ombro, V3(tam * 0.6, tam * 0.6, (cotovelo - ombro).Magnitude + 0.4), m1, cor, CFrame.lookAt(m1, cotovelo) - m1)
	k:ligar(nomeBraco, cotovelo, mao, tam * 0.7, tam * 0.7, cor, nil, "Antebraco")
	k:add(nomeBraco, V3(tam * 0.9, tam * 0.9, tam * 0.9), clarear(cor, 0.1), k:local_(nomeBraco, cotovelo), nil, nil, "Cotovelo")
	-- palma da pinça
	local dir = (mao - cotovelo).Unit
	local palma = mao + dir * tam * 0.7
	k:ligar(nomeBraco, mao, palma + dir * tam * 0.5, tam * 1.3, tam * 1.0, cor, nil, "Palma")
	local ponta1 = palma + dir * tam * 2.0 + V3(0, tam * 0.45, 0)
	local ponta2 = palma + dir * tam * 1.7 - V3(0, tam * 0.5, 0)
	k:ligar(nomeBraco, palma + V3(0, tam * 0.3, 0), ponta1, tam * 0.55, tam * 0.5, corPonta or cor, nil, "Dedo")
	k:ligar(nomeBraco, palma - V3(0, tam * 0.3, 0), ponta2, tam * 0.45, tam * 0.4, corPonta or cor, nil, "Dedo")
	k:add(nomeBraco, V3(tam * 0.3, tam * 0.3, tam * 0.3), OSSO, k:local_(nomeBraco, ponta1), nil, nil, "Espinho")
end

function P.caranguejo(k, p)
	local c = p.cores
	local W, H, L = 8, 3.2, 6.4
	local yC = 3.6
	k:seg("Corpo", "Raiz", V3(0, yC, 0), V3(W, H, L), V3(0, yC, 0), c.corpo)
	-- carapaça em camadas e serrilhada
	k:add("Corpo", V3(W * 0.85, 0.7, L * 0.85), clarear(c.corpo, 0.08), V3(0, H / 2 + 0.3, 0), nil, nil, "Carapaca")
	k:add("Corpo", V3(W * 0.55, 0.5, L * 0.55), clarear(c.corpo, 0.16), V3(0, H / 2 + 0.85, 0.2), nil, nil, "Carapaca")
	for i = -3, 3 do
		k:add("Corpo", V3(0.6, 0.6, 0.6), escurecer(c.corpo, 0.1), V3(i * W * 0.13, H / 2 + 0.1, -L / 2 - 0.1), ang(0, math.rad(45), 0), nil, "Serra")
	end
	for _, lado in ipairs({ -1, 1 }) do
		k:add("Corpo", V3(1.4, 0.8, 0.8), c.extra, V3(lado * (W / 2 + 0.4), H * 0.2, -L * 0.2), ang(0, lado * 0.4, 0), nil, "Espinho")
	end
	k:add("Corpo", V3(W * 0.7, 0.2, L * 0.7), c.detalhe, V3(0, -H / 2 - 0.08, 0), nil, nil, "Barriga")
	-- cracas
	for i = 1, 7 do
		local r = k.rng
		k:add("Corpo", V3(0.55, 0.4, 0.55), rgb(230, 225, 210), V3(r:NextNumber(-0.4, 0.4) * W, H / 2 + 0.55 + r:NextNumber(0, 0.4), r:NextNumber(-0.35, 0.35) * L), nil, nil, "Craca")
	end
	patasArticuladas(k, c, 3, W * 0.9, L, yC - 0.3, 3, 2.0, escurecer(c.corpo, 0.05))
	-- cabeça (frente) com olhos em antenas
	k:seg("Cabeca", "Corpo", V3(0, yC, -L / 2), V3(3.4, 1.6, 1.2), V3(0, yC + 0.2, -L / 2 - 0.5), c.corpo)
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		k:add("Cabeca", V3(0.4, 1.8, 0.4), c.corpo, V3(lado * 1.0, 1.5, -0.1), ang(0, 0, lado * -0.2), nil, "Haste")
		k:olho("Cabeca", CFrame.new(lado * 1.2, 2.5, -0.3), 0.8, c.olho, suf, { corPele = c.corpo, sobrancelha = false })
		k:add("Cabeca", V3(1.0, 1.0, 0.9), c.corpo, V3(lado * 1.2, 2.5, 0.15), nil, nil, "Bulbo")
	end
	-- boca com mandíbulas
	k:add("Cabeca", V3(2.2, 0.8, 0.3), rgb(110, 20, 30), V3(0, -0.2, -0.62), nil, nil, "Boca")
	k:dentes("Cabeca", CFrame.new(0, 0.18, -0.72), 1.8, 6, 0.3, false)
	k:dentes("Cabeca", CFrame.new(0, -0.6, -0.72), 1.6, 5, 0.28, true)
	-- pinças (uma maior, como caranguejo-violinista bravo)
	pinca(k, "BracoD", "Corpo", V3(W / 2 - 0.5, yC, -L / 2 + 0.8), V3(W / 2 + 1.6, yC + 1.2, -L / 2 - 1.2), V3(W / 2 + 1.2, yC + 2.4, -L / 2 - 3), 1.6, c.corpo, c.extra)
	pinca(k, "BracoE", "Corpo", V3(-W / 2 + 0.5, yC, -L / 2 + 0.8), V3(-W / 2 - 1.3, yC + 0.8, -L / 2 - 1.0), V3(-W / 2 - 1.0, yC + 1.6, -L / 2 - 2.6), 1.2, c.corpo, c.extra)
	k:pixels("Corpo", 30, { escurecer(c.corpo, 0.12), clarear(c.corpo, 0.12) }, { "topo", "lado" })
	return "Cabeca"
end

function P.escorpiao(k, p)
	local c = p.cores
	local W, H, L = 4.4, 2.2, 6
	local yC = 2.6
	k:seg("Corpo", "Raiz", V3(0, yC, 0), V3(W, H, L), V3(0, yC, 0), c.corpo)
	for i = 0, 3 do
		k:add("Corpo", V3(W * 1.04, 0.5, 1.2), (i % 2 == 0) and clarear(c.corpo, 0.08) or escurecer(c.corpo, 0.06), V3(0, H / 2 + 0.15, -L * 0.36 + i * 1.5), nil, nil, "Placa")
	end
	patasArticuladas(k, c, 4, W, L, yC - 0.2, 2.6, 1.2, escurecer(c.corpo, 0.08))
	-- cabeça com cocar de faraó
	local hw, hh, hd = 3.2, 1.8, 2
	k:seg("Cabeca", "Corpo", V3(0, yC, -L / 2), V3(hw, hh, hd), V3(0, yC + 0.1, -L / 2 - hd / 2 + 0.2), c.corpo)
	for i = 0, 3 do
		local lado = (i % 2 == 0) and -1 or 1
		k:olho("Cabeca", CFrame.new(lado * (0.45 + math.floor(i / 2) * 0.75), hh * 0.25, -hd / 2 - 0.05), 0.45, c.olho, i < 2 and (lado < 0 and "E" or "D") or "X", { corPele = c.corpo, sobrancelha = false })
	end
	k:add("Cabeca", V3(2.0, 0.4, 0.3), rgb(110, 20, 30), V3(0, -hh * 0.3, -hd / 2 - 0.1), nil, nil, "Boca")
	k:dentes("Cabeca", CFrame.new(0, -hh * 0.2, -hd / 2 - 0.2), 1.6, 5, 0.3, false)
	if p.farao then
		k:add("Cabeca", V3(hw * 1.15, 0.6, hd * 1.1), OURO, V3(0, hh / 2 + 0.3, 0.1), nil, Enum.Material.Metal, "Nemes")
		for i = 0, 3 do
			for _, lado in ipairs({ -1, 1 }) do
				k:add("Cabeca", V3(0.5, 1.6, 0.9), (i % 2 == 0) and OURO or rgb(40, 80, 200), V3(lado * (hw / 2 + 0.25), -0.1 - i * 0.1, 0.4 - i * 0.05), nil, Enum.Material.Metal, "Nemes")
			end
		end
		k:add("Cabeca", V3(0.4, 0.9, 0.4), OURO, V3(0, hh / 2 + 1.0, -hd / 2 + 0.3), nil, Enum.Material.Metal, "Cobra")
		k:add("Cabeca", V3(0.55, 0.4, 0.55), rgb(40, 80, 200), V3(0, hh / 2 + 1.5, -hd / 2 + 0.2), nil, NEON, "Cobra")
	end
	pinca(k, "BracoE", "Cabeca", V3(-hw / 2, yC, -L / 2 - 0.5), V3(-hw / 2 - 1.8, yC + 0.8, -L / 2 - 1.8), V3(-hw / 2 - 1.2, yC + 1.0, -L / 2 - 4), 1.3, c.corpo, c.extra)
	pinca(k, "BracoD", "Cabeca", V3(hw / 2, yC, -L / 2 - 0.5), V3(hw / 2 + 1.8, yC + 0.8, -L / 2 - 1.8), V3(hw / 2 + 1.2, yC + 1.0, -L / 2 - 4), 1.3, c.corpo, c.extra)
	-- cauda em gomos curvando por cima das costas com ferrão
	local z0 = L / 2
	local pts = { V3(0, yC + 0.3, z0), V3(0, yC + 1.6, z0 + 1.4), V3(0, yC + 3.5, z0 + 2.0), V3(0, yC + 5.4, z0 + 1.6), V3(0, yC + 6.8, z0 + 0.4), V3(0, yC + 7.2, z0 - 1.2) }
	local nomes = k:cadeia("Ferrao", "Corpo", pts, { 1.9, 1.7, 1.5, 1.3, 1.1 }, c.corpo, { alternar = true, amp = 0.06, cadaGomo = function(nome, i, w)
		k:add(nome, V3(w * 1.08, w * 0.3, 0.4), escurecer(c.corpo, 0.2), V3(0, 0, 0), nil, nil, "Anel")
	end })
	local ult = nomes[#nomes]
	k:add(ult, V3(1.4, 1.4, 1.5), c.extra, V3(0, 0, 1.0), nil, nil, "Bulbo")
	k:add(ult, V3(0.5, 0.5, 1.6), OSSO, V3(0, -0.6, 2.0), ang(0.9, 0, 0), nil, "Agulha")
	k:add(ult, V3(0.3, 0.3, 0.3), rgb(150, 255, 90), V3(0, -1.2, 2.5), nil, NEON, "Veneno")
	local _, m = k:seg("Cauda", "Corpo", V3(0, yC, z0), V3(0.6, 0.6, 0.6), V3(0, yC, z0), c.corpo)
	m.Name = "Cauda"
	k:pixels("Corpo", 20, { escurecer(c.corpo, 0.12), clarear(c.corpo, 0.12) })
	return "Cabeca"
end

function P.abelha(k, p)
	local c = p.cores
	local yC = 5
	-- tórax
	k:seg("Corpo", "Raiz", V3(0, yC, 0), V3(3.6, 3.4, 3.4), V3(0, yC, 0), c.corpo)
	k:add("Corpo", V3(3.8, 1.2, 3.6), clarear(c.corpo, 0.3), V3(0, 1.4, 0), nil, Enum.Material.Fabric, "Pelo")
	k:add("Corpo", V3(4.2, 1.4, 1.6), c.extra, V3(0, 1.0, -1.2), nil, Enum.Material.Fabric, "Gola")
	-- cabeça
	local hw, hh, hd = 3.2, 3, 2.6
	k:seg("Cabeca", "Corpo", V3(0, yC + 1, -1.7), V3(hw, hh, hd), V3(0, yC + 1.4, -1.7 - hd / 2), c.corpo)
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		-- olhos compostos enormes
		k:add("Cabeca", V3(1.3, 2.0, 1.6), escurecer(c.olho, 0.55), V3(lado * (hw / 2 - 0.1), 0.2, -0.3), nil, nil, "OlhoComposto")
		k:olho("Cabeca", CFrame.new(lado * (hw / 2 + 0.2), 0.3, -0.5) * ang(0, lado * -1.2, 0), 1.0, c.olho, suf, { corPele = c.corpo })
		for i = 0, 3 do
			k:add("Cabeca", V3(0.3, 0.3, 0.3), clarear(c.olho, 0.3), V3(lado * (hw / 2 + 0.55), -0.4 + i * 0.35, -0.2 - (i % 2) * 0.4), nil, NEON, "Faceta")
		end
		-- antenas
		local base = V3(lado * 0.6, hh / 2, -0.6)
		local meio = base + V3(lado * 0.4, 1.4, -0.4)
		local ponta = meio + V3(lado * 0.9, 0.6, -0.9)
		for _, par in ipairs({ { base, meio }, { meio, ponta } }) do
			local a, b = par[1], par[2]
			local m = (a + b) / 2
			k:addCF("Cabeca", V3(0.22, 0.22, (b - a).Magnitude + 0.1), ESCURO, CFrame.new(m) * (CFrame.lookAt(m, b) - m), nil, "Antena")
		end
		k:add("Cabeca", V3(0.5, 0.5, 0.5), c.extra, ponta, nil, NEON, "Antena")
		-- mandíbulas de pinça
		k:add("Cabeca", V3(0.5, 0.5, 1.4), ESCURO, V3(lado * 0.55, -hh / 2 + 0.2, -hd / 2 - 0.5), ang(0, lado * 0.5, 0), nil, "Mandibula")
		k:add("Cabeca", V3(0.35, 0.35, 0.6), OSSO, V3(lado * 0.2, -hh / 2 + 0.2, -hd / 2 - 1.1), ang(0, lado * 1.0, 0), nil, "Mandibula")
	end
	coroa(k, "Cabeca", V3(0, hh / 2 + 0.35, 0.2), 2.4, p.corCoroa or OURO, rgb(255, 80, 160))
	-- abdômen listrado com ferrão (Cauda)
	k:seg("Cauda", "Corpo", V3(0, yC - 0.3, 1.6), V3(4, 3.6, 5.4), V3(0, yC - 1.0, 4.0), c.detalhe, ang(0.35, 0, 0))
	for i = 0, 3 do
		k:add("Cauda", V3(4.08, 3.68, 0.7), (i % 2 == 0) and c.corpo or c.detalhe, V3(0, 0, -1.8 + i * 1.3), nil, nil, "Listra")
	end
	k:add("Cauda", V3(2.4, 2.2, 1.2), c.corpo, V3(0, 0, 3.0), nil, nil, "PontaAbdomen")
	k:add("Cauda", V3(0.6, 0.6, 2.0), ESCURO, V3(0, -0.2, 4.4), nil, nil, "Ferrao")
	k:add("Cauda", V3(0.3, 0.3, 0.6), OSSO, V3(0, -0.2, 5.6), nil, nil, "Ferrao")
	-- asas (4) de vidro
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		local nome = "Asa" .. suf
		k:seg(nome, "Corpo", V3(lado * 1.4, yC + 1.6, 0.3), V3(5.5, 0.15, 2.6), V3(lado * 4.0, yC + 3.2, 1.2), clarear(c.extra, 0.6), ang(0, lado * -0.35, lado * 0.45), Enum.Material.Glass)
		k.partes[nome].Transparency = 0.35
		k:add(nome, V3(5.5, 0.17, 0.15), escurecer(c.extra, 0.3), V3(0, 0, -1.25), nil, nil, "Nervura")
		k:add(nome, V3(0.15, 0.17, 2.6), escurecer(c.extra, 0.3), V3(0.5, 0, 0), nil, nil, "Nervura")
		local seg = k:add(nome, V3(4, 0.14, 1.9), clarear(c.extra, 0.6), V3(lado * -0.4, -0.1, 2.0), ang(0, lado * 0.3, 0), Enum.Material.Glass, "AsaTras")
		if seg then seg.Transparency = 0.4 end
	end
	-- 6 pernas finas articuladas
	local i = 0
	for _, par in ipairs({ { "Braco", -1.2 }, { "Extra", 0.1 }, { "Perna", 1.3 } }) do
		i = i + 1
		for _, lado in ipairs({ -1, 1 }) do
			local suf = lado < 0 and "E" or "D"
			local nome = (par[1] == "Extra") and ("ExtraPernaMeio" .. suf) or (par[1] .. suf)
			local a = V3(lado * 1.6, yC - 1.4, par[2])
			local joelho = a + V3(lado * 1.6, 0.4, par[2] * 0.4)
			local pe = V3(lado * 3.6, 0.15, par[2] * 1.6)
			local m1 = (a + joelho) / 2
			k:seg(nome, "Corpo", a, V3(0.55, 0.55, (joelho - a).Magnitude + 0.4), m1, ESCURO, CFrame.lookAt(m1, joelho) - m1)
			k:ligar(nome, joelho, pe, 0.45, 0.45, escurecer(c.corpo, 0.3), nil, "Canela")
			k:add(nome, V3(0.7, 0.7, 0.7), c.corpo, k:local_(nome, joelho), nil, Enum.Material.Fabric, "Joelho")
			k:add(nome, V3(0.6, 0.3, 0.8), ESCURO, k:local_(nome, pe), nil, nil, "Pe")
		end
	end
	k:pixels("Corpo", 12, { clarear(c.corpo, 0.15), escurecer(c.corpo, 0.15) })
	return "Cabeca"
end

-- ===== AVE GIGANTE (águia/grifo/fênix) =====
function P.ave(k, p)
	local c = p.cores
	local yC = 5.2
	k:seg("Corpo", "Raiz", V3(0, yC, 0), V3(4.4, 5, 4.8), V3(0, yC, 0), c.corpo, ang(-0.25, 0, 0))
	k:add("Corpo", V3(3.4, 3.4, 1.2), c.detalhe, V3(0, -0.1, -2.4), nil, Enum.Material.Fabric, "Peito")
	for i = 0, 3 do
		k:add("Corpo", V3(3.0 - i * 0.3, 0.5, 0.25), escurecer(c.detalhe, 0.12), V3(0, 1.2 - i * 0.8, -3.0), nil, nil, "PenaPeito")
	end
	-- pescoço e cabeça
	k:add("Corpo", V3(2.6, 2.4, 2.2), c.detalhe, V3(0, 2.4, -1.6), ang(0.4, 0, 0), Enum.Material.Fabric, "Pescoco")
	local hw, hh, hd = 3, 2.7, 3
	k:seg("Cabeca", "Corpo", V3(0, yC + 3.2, -1.9), V3(hw, hh, hd), V3(0, yC + 4.1, -2.6), c.detalhe)
	k:borda("Cabeca", c.detalhe)
	-- bico curvo de rapina
	k:add("Cabeca", V3(1.3, 1.0, 1.4), c.extra, V3(0, -0.1, -hd / 2 - 0.6), nil, nil, "Bico")
	k:add("Cabeca", V3(1.0, 0.8, 0.9), c.extra, V3(0, -0.45, -hd / 2 - 1.4), ang(0.5, 0, 0), nil, "Bico")
	k:add("Cabeca", V3(0.6, 0.6, 0.5), escurecer(c.extra, 0.25), V3(0, -0.85, -hd / 2 - 1.6), ang(0.9, 0, 0), nil, "Bico")
	k:add("Cabeca", V3(1.0, 0.35, 1.0), escurecer(c.extra, 0.15), V3(0, -0.75, -hd / 2 - 0.5), nil, nil, "BicoBaixo")
	for _, lado in ipairs({ -1, 1 }) do
		k:olho("Cabeca", CFrame.new(lado * hw * 0.38, 0.35, -hd / 2 - 0.02) * ang(0, lado * -0.35, 0), 0.7, c.olho, lado < 0 and "E" or "D", { corPele = c.corpo })
	end
	-- crista de penas para trás
	for i = 0, 4 do
		k:add("Cabeca", V3(0.35, 0.4, 1.8 - i * 0.15), (i % 2 == 0) and c.corpo or escurecer(c.corpo, 0.15), V3((i - 2) * 0.45, hh / 2 + 0.2, 0.9 + math.abs(i - 2) * 0.2), ang(0.5, (i - 2) * 0.2, 0), nil, "Crista")
	end
	if p.coroa then coroa(k, "Cabeca", V3(0, hh / 2 + 0.3, -0.2), 1.9, OURO) end
	-- asas abertas para cima (de frente parece um brasão), penas compridas para fora e para baixo
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		local nome = "Asa" .. suf
		local env = 8.5
		k:seg(nome, "Corpo", V3(lado * 1.9, yC + 1.4, 0.4), V3(env, 2.8, 0.6), V3(lado * (1.9 + env / 2 - 0.3), yC + 1.4 + env * 0.32, 0.6), c.corpo, ang(0, lado * -0.25, lado * 0.62))
		k:add(nome, V3(env * 0.95, 1.0, 0.65), clarear(c.corpo, 0.15), V3(0, 1.2, 0), nil, nil, "Coberteira")
		for i = 0, 7 do
			local x = lado * (-env / 2 + 0.5 + i * (env - 0.8) / 7)
			local comp = 2.4 + i * 0.42
			local cor = (i % 2 == 0) and c.corpo or escurecer(c.corpo, 0.12)
			local rot = ang(0, 0, lado * (-0.55 + i * 0.1))
			k:addCF(nome, V3(1.0, comp, 0.4), cor, CFrame.new(x, -1.2 - comp / 2 + 0.3, 0.05) * rot, nil, "Pena")
			k:addCF(nome, V3(0.85, comp * 0.3, 0.42), p.corPonta or escurecer(c.corpo, 0.4), CFrame.new(x, -1.2 - comp + 0.3 + comp * 0.15, 0.05) * rot, nil, "PontaPena")
		end
	end
	-- cauda em leque
	k:seg("Cauda", "Corpo", V3(0, yC - 1.2, 2.2), V3(1.2, 0.4, 1.2), V3(0, yC - 1.4, 2.6), c.corpo)
	for i = -3, 3 do
		k:add("Cauda", V3(0.9, 0.3, 3.4), (i % 2 == 0) and c.corpo or escurecer(c.corpo, 0.12), V3(i * 0.55, -0.1, 1.6), ang(-0.3, i * 0.18, 0), nil, "PenaCauda")
	end
	-- pernas com garras de rapina
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		local nome = "Perna" .. suf
		k:seg(nome, "Corpo", V3(lado * 1.1, yC - 1.5, 0.3), V3(0.8, yC - 1.5, 0.8), V3(lado * 1.1, (yC - 1.5) / 2, 0.3), c.extra)
		k:add(nome, V3(1.5, 1.6, 1.6), c.detalhe, V3(0, (yC - 1.5) / 2 - 0.5, 0), nil, Enum.Material.Fabric, "Calca")
		for i = -1, 1 do
			k:add(nome, V3(0.4, 0.35, 1.5), c.extra, V3(i * 0.5, -(yC - 1.5) / 2 + 0.18, -0.6), ang(0, i * 0.35, 0), nil, "Dedo")
			k:garra(nome, V3(i * 0.75, -(yC - 1.5) / 2 + 0.25, -1.45), 0.45, ESCURO, ang(0, i * 0.35, 0))
		end
		k:add(nome, V3(0.4, 0.35, 1.0), c.extra, V3(0, -(yC - 1.5) / 2 + 0.18, 0.6), nil, nil, "Dedo")
	end
	k:pixels("Corpo", 16, { escurecer(c.corpo, 0.1), clarear(c.corpo, 0.1) })
	return "Cabeca"
end

-- ===== SAPO GIGANTE =====
function P.sapo(k, p)
	local c = p.cores
	local yC = 3.4
	k:seg("Corpo", "Raiz", V3(0, yC, 0), V3(6.4, 4.4, 6.4), V3(0, yC, 0.2), c.corpo, ang(-0.2, 0, 0))
	k:borda("Corpo", c.corpo)
	k:add("Corpo", V3(5.2, 2.4, 0.4), c.detalhe, V3(0, -0.9, -3.2), nil, nil, "Barriga")
	-- papo inflado
	k:add("Corpo", V3(4.2, 2.0, 1.4), clarear(c.detalhe, 0.15), V3(0, -0.4, -3.6), nil, nil, "Papo")
	-- verrugas
	for i = 1, 16 do
		local r = k.rng
		k:add("Corpo", V3(0.5, 0.35, 0.5), r:NextNumber() < 0.5 and escurecer(c.corpo, 0.2) or c.extra, V3(r:NextNumber(-2.8, 2.8), 2.2, r:NextNumber(-2.6, 2.8)), nil, nil, "Verruga")
	end
	-- cabeça larga com boca enorme
	local hw, hh, hd = 6.6, 2.6, 3.4
	k:seg("Cabeca", "Corpo", V3(0, yC + 1.6, -2.2), V3(hw, hh, hd), V3(0, yC + 2.4, -3.4), c.corpo)
	k:add("Cabeca", V3(hw * 1.02, 0.35, hd * 0.9), rgb(110, 20, 40), V3(0, -0.85, -0.2), nil, nil, "Boca")
	k:add("Cabeca", V3(hw * 0.95, 0.9, hd * 1.0), clarear(c.corpo, 0.1), V3(0, -1.3, -0.1), nil, nil, "Mandibula")
	k:dentes("Cabeca", CFrame.new(0, -0.75, -hd / 2 - 0.05), hw * 0.8, 9, 0.38, false)
	-- língua saindo
	k:add("Cabeca", V3(1.2, 0.35, 2.6), rgb(240, 90, 130), V3(0.8, -1.0, -hd / 2 - 1.0), ang(0.25, 0.2, 0), nil, "Lingua")
	k:add("Cabeca", V3(1.6, 0.6, 1.0), rgb(250, 110, 150), V3(1.1, -1.35, -hd / 2 - 2.3), nil, nil, "Lingua")
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		k:add("Cabeca", V3(1.9, 1.7, 1.9), c.corpo, V3(lado * 2.0, hh / 2 + 0.7, -0.4), nil, nil, "Bossa")
		k:olho("Cabeca", CFrame.new(lado * 2.0, hh / 2 + 0.85, -1.4), 1.2, c.olho, suf, { corPele = c.corpo })
		k:add("Cabeca", V3(0.25, 0.2, 0.1), ESCURO, V3(lado * 0.6, 0.3, -hd / 2 - 0.03), nil, nil, "Narina")
	end
	if p.coroa then coroa(k, "Cabeca", V3(0, hh / 2 + 1.4, 0.4), 2.2, OURO) end
	-- braços (frente)
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		local nome = "Braco" .. suf
		k:seg(nome, "Corpo", V3(lado * 2.6, yC, -2.0), V3(1.2, 3.4, 1.2), V3(lado * 3.0, yC - 1.6, -2.4), c.corpo, ang(0, 0, lado * 0.2))
		for i = -1, 1 do
			k:add(nome, V3(0.5, 0.35, 1.5), c.corpo, V3(i * 0.55, -1.7, -0.6), ang(0, i * 0.4, 0), nil, "Dedo")
			k:add(nome, V3(0.6, 0.38, 0.5), clarear(c.corpo, 0.2), V3(i * 0.85, -1.7, -1.25), ang(0, i * 0.4, 0), nil, "Ventosa")
		end
	end
	-- pernas de trás dobradas (coxa enorme + canela + pé de pato)
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		local nome = "Perna" .. suf
		k:seg(nome, "Corpo", V3(lado * 2.8, yC - 0.4, 1.8), V3(2.0, 3.0, 4.2), V3(lado * 3.6, yC - 0.6, 1.4), c.corpo, ang(0.25, 0, lado * 0.1))
		k:add(nome, V3(1.4, 1.2, 3.8), escurecer(c.corpo, 0.08), V3(lado * 0.3, -1.6, -0.6), nil, nil, "Canela")
		k:add(nome, V3(3.2, 0.3, 3.0), c.corpo, V3(lado * 0.6, -2.45, -2.0), nil, nil, "PePato")
		for i = -1, 1 do
			k:add(nome, V3(0.45, 0.4, 1.6), escurecer(c.corpo, 0.1), V3(lado * 0.6 + i * 1.1, -2.4, -3.1), ang(0, i * 0.3, 0), nil, "Dedo")
		end
		for i = 0, 2 do
			k:add(nome, V3(0.08, 0.6 + i * 0.2, 2.0), c.extra, V3(lado * 1.02, 0.2, -1 + i * 0.9), nil, nil, "Listra")
		end
	end
	k:pixels("Corpo", 26, { escurecer(c.corpo, 0.14), clarear(c.corpo, 0.12), c.extra })
	return "Cabeca"
end

-- ===== GORILA ROBÔ =====
function P.gorila(k, p)
	local c = p.cores
	local yC = 6.2
	k:seg("Corpo", "Raiz", V3(0, yC, 0), V3(6, 4.8, 4), V3(0, yC, 0.4), c.corpo, ang(0.25, 0, 0))
	k:borda("Corpo", c.corpo)
	k:add("Corpo", V3(4.2, 3.2, 0.5), c.detalhe, V3(0, 0.2, -2.1), nil, Enum.Material.Metal, "PlacaPeito")
	k:add("Corpo", V3(1.4, 1.4, 0.3), c.olho, V3(0, 0.4, -2.4), nil, NEON, "Nucleo")
	for _, lado in ipairs({ -1, 1 }) do
		for i = -1, 1 do
			k:add("Corpo", V3(0.3, 0.3, 0.15), rgb(220, 220, 230), V3(lado * 1.9, i * 1.2 + 0.2, -2.38), nil, Enum.Material.Metal, "Rebite")
		end
	end
	-- ombros enormes
	for _, lado in ipairs({ -1, 1 }) do
		k:add("Corpo", V3(2.4, 2.2, 3.0), escurecer(c.corpo, 0.1), V3(lado * 3.6, 1.6, 0), nil, Enum.Material.Metal, "Ombro")
	end
	-- buzina no ombro + chaminé
	k:add("Corpo", V3(1, 1, 1.6), OURO, V3(3.6, 3.2, -0.2), ang(-0.6, 0, 0), Enum.Material.Metal, "Buzina")
	k:add("Corpo", V3(1.8, 1.8, 0.6), OURO, V3(3.6, 3.7, -1.0), ang(-0.6, 0, 0), Enum.Material.Metal, "Buzina")
	k:add("Corpo", V3(0.8, 2.2, 0.8), rgb(60, 60, 70), V3(-2.4, 3.0, 1.4), nil, Enum.Material.Metal, "Chamine")
	k:particulas("Corpo", rgb(90, 90, 100), 6, 0.6, { velMin = 1, velMax = 2, aceleracao = V3(0, 1.5, 0), luz = 0, abertura = 15 })
	-- cabeça com mandíbula de gorila
	local hw, hh, hd = 3, 2.6, 2.6
	k:seg("Cabeca", "Corpo", V3(0, yC + 2.2, -1.4), V3(hw, hh, hd), V3(0, yC + 2.6, -2.4), c.corpo)
	k:add("Cabeca", V3(hw * 1.05, 0.6, 0.9), escurecer(c.corpo, 0.25), V3(0, 0.6, -hd / 2 - 0.2), nil, Enum.Material.Metal, "Testa")
	k:add("Cabeca", V3(hw * 0.85, 1.2, 1.2), c.detalhe, V3(0, -0.9, -hd / 2 - 0.3), nil, Enum.Material.Metal, "Focinho")
	k:add("Cabeca", V3(hw * 0.6, 0.3, 0.2), rgb(40, 10, 10), V3(0, -0.9, -hd / 2 - 0.95), nil, nil, "Boca")
	k:dentes("Cabeca", CFrame.new(0, -0.75, -hd / 2 - 1.0), hw * 0.55, 6, 0.3, false, rgb(220, 220, 230))
	k:dentes("Cabeca", CFrame.new(0, -1.1, -hd / 2 - 1.0), hw * 0.45, 5, 0.28, true, rgb(220, 220, 230))
	for _, lado in ipairs({ -1, 1 }) do
		k:olho("Cabeca", CFrame.new(lado * 0.7, 0.15, -hd / 2 - 0.05), 0.65, c.olho, lado < 0 and "E" or "D", { corPele = c.corpo, branco = rgb(40, 40, 50) })
	end
	k:add("Cabeca", V3(0.2, 1.6, 0.2), rgb(200, 200, 210), V3(0.9, hh / 2 + 0.8, 0.4), nil, Enum.Material.Metal, "Antena")
	k:add("Cabeca", V3(0.5, 0.5, 0.5), rgb(255, 60, 60), V3(0.9, hh / 2 + 1.7, 0.4), nil, NEON, "Antena")
	if p.cartola then
		k:add("Cabeca", V3(3.2, 0.3, 3.0), ESCURO, V3(0, hh / 2 + 0.15, 0.2), nil, nil, "Cartola")
		k:add("Cabeca", V3(2.2, 2.0, 2.0), ESCURO, V3(0, hh / 2 + 1.2, 0.2), nil, nil, "Cartola")
		k:add("Cabeca", V3(2.25, 0.4, 2.05), rgb(200, 30, 40), V3(0, hh / 2 + 0.55, 0.2), nil, nil, "Faixa")
	end
	-- braços longos apoiados no chão (nós dos dedos)
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		local nome = "Braco" .. suf
		local x = lado * 3.8
		k:seg(nome, "Corpo", V3(x, yC + 1.4, -0.2), V3(1.9, yC + 1.2, 1.9), V3(x + lado * 0.5, (yC + 1.4) / 2 + 0.2, -1.0), c.corpo, ang(-0.15, 0, lado * 0.08))
		k:add(nome, V3(2.3, 2.0, 2.3), escurecer(c.corpo, 0.1), V3(0, 0.2, 0), nil, Enum.Material.Metal, "Cotovelo")
		k:add(nome, V3(2.6, 1.6, 2.8), c.detalhe, V3(0, -(yC + 1.2) / 2 + 0.8, -0.3), nil, Enum.Material.Metal, "Punho")
		for i = -1, 2 do
			k:add(nome, V3(0.55, 0.6, 0.6), rgb(220, 220, 230), V3(-1.0 + i * 0.68, -(yC + 1.2) / 2 + 0.3, -1.6), nil, Enum.Material.Metal, "Junta")
		end
	end
	-- pernas curtas
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		local nome = "Perna" .. suf
		k:seg(nome, "Corpo", V3(lado * 1.6, yC - 2, 1.4), V3(1.8, yC - 2, 1.8), V3(lado * 1.7, (yC - 2) / 2, 1.4), escurecer(c.corpo, 0.08))
		k:add(nome, V3(2.4, 0.7, 3.0), c.detalhe, V3(0, -(yC - 2) / 2 + 0.35, -0.5), nil, Enum.Material.Metal, "Pe")
		k:add(nome, V3(2.2, 1.6, 2.4), c.corpo, V3(0, (yC - 2) / 2 - 0.8, 0), nil, nil, "Coxa")
	end
	k:pixels("Corpo", 14, { escurecer(c.corpo, 0.15), clarear(c.corpo, 0.1) })
	return "Cabeca"
end

-- ===== PEIXES GRANDES (tubarão, pescador, baleia) =====
-- p.tipo: "tubarao" | "pescador" | "baleia"
function P.peixe(k, p)
	local c = p.cores
	local tipo = p.tipo or "tubarao"
	local W, H, L = 4.2, 4.4, 7
	if tipo == "baleia" then W, H, L = 6.4, 6, 9 end
	if tipo == "pescador" then W, H, L = 5.4, 5.4, 5 end
	local yC = p.altura or (H / 2 + 0.6)
	k:seg("Corpo", "Raiz", V3(0, yC, 0), V3(W, H, L), V3(0, yC, 0), c.corpo)
	k:borda("Corpo", c.corpo)
	k:add("Corpo", V3(W * 0.92, H * 0.38, L * 0.98), c.detalhe, V3(0, -H * 0.32, 0), nil, nil, "Barriga")
	-- cabeça + mandíbula
	local hw, hh, hd = W * 1.02, H * 0.95, (tipo == "baleia") and 6 or 3.6
	if tipo == "pescador" then hw, hh, hd = W * 1.15, H * 1.05, 3 end
	k:seg("Cabeca", "Corpo", V3(0, yC, -L / 2), V3(hw, hh * 0.62, hd), V3(0, yC + hh * 0.17, -L / 2 - hd / 2 + 0.2), c.corpo)
	k:borda("Cabeca", c.corpo)
	local fz = -hd / 2
	-- mandíbula de baixo (aberta)
	local jaw = k:add("Cabeca", V3(hw * 0.94, hh * 0.3, hd * 0.95), escurecer(c.corpo, 0.06), V3(0, -hh * 0.55, 0.2), ang(-0.32, 0, 0), nil, "Mandibula")
	k:add("Cabeca", V3(hw * 0.9, hh * 0.32, hd * 0.85), c.detalhe, V3(0, -hh * 0.62, 0.15), ang(-0.32, 0, 0), nil, "Queixo")
	k:add("Cabeca", V3(hw * 0.84, 0.3, hd * 0.8), rgb(90, 15, 30), V3(0, -hh * 0.36, 0.1), ang(-0.15, 0, 0), nil, "Boca")
	k:add("Cabeca", V3(hw * 0.7, hh * 0.32, 0.2), rgb(50, 5, 15), V3(0, -hh * 0.38, 1.2), nil, nil, "Garganta")
	-- fileiras de dentes (2 fileiras em cima, tubarão = triangulares grandes)
	local nd = (tipo == "baleia") and 9 or 8
	local td = (tipo == "pescador") and 0.95 or ((tipo == "baleia") and 0.75 or 0.6)
	k:dentes("Cabeca", CFrame.new(0, -hh * 0.31, fz + 0.15), hw * 0.85, nd, td, false)
	if tipo ~= "baleia" then k:dentes("Cabeca", CFrame.new(0, -hh * 0.31, fz + 0.75), hw * 0.75, nd - 1, td * 0.7, false) end
	k:dentes("Cabeca", CFrame.new(0, -hh * 0.53, fz - 0.15) * ang(-0.32, 0, 0), hw * 0.8, nd - 1, td * 0.85, true)
	for _, lado in ipairs({ -1, 1 }) do
		for i = 0, 3 do
			k:add("Cabeca", V3(0.25, hh * 0.18, 0.18), escurecer(c.corpo, 0.4), V3(lado * (hw / 2 + 0.02), -0.1 * i, fz + hd * 0.55 + i * 0.22), nil, nil, "Dente") -- dentes laterais (gengiva)
		end
		-- olhos nas laterais
		k:olho("Cabeca", CFrame.new(lado * (hw / 2 + 0.03), hh * 0.12, fz + hd * 0.35) * ang(0, lado * -math.pi / 2, 0), p.olhoTam or ((tipo == "baleia") and 0.9 or 0.75), c.olho, lado < 0 and "E" or "D", { corPele = c.corpo })
		-- guelras
		if tipo ~= "baleia" then
			for i = 0, 3 do
				k:add("Corpo", V3(0.08, H * 0.42, 0.18), escurecer(c.corpo, 0.4), V3(lado * (W / 2 + 0.03), H * 0.05, -L / 2 + 0.5 + i * 0.4), nil, nil, "Guelra")
			end
		end
	end
	if tipo == "tubarao" then
		k:add("Cabeca", V3(hw * 0.7, hh * 0.32, 1.6), c.corpo, V3(0, hh * 0.05, fz - 0.6), ang(0.2, 0, 0), nil, "Focinho")
	end
	if tipo == "pescador" then
		-- isca brilhante numa vara em gomos
		local base = V3(0, yC + hh * 0.48, -L / 2 - 0.6)
		local pts = { base, base + V3(0, 1.8, -0.4), base + V3(0, 3.0, -1.4), base + V3(0, 3.2, -2.8), base + V3(0, 2.4, -3.6) }
		local nomes = k:cadeia("Isca", "Cabeca", pts, { 0.45, 0.4, 0.35, 0.3 }, escurecer(c.corpo, 0.15), { amp = 0.12 })
		k:add(nomes[#nomes], V3(1.5, 1.5, 1.5), c.extra, V3(0, 0, 0.7), nil, NEON, "Lampada")
		local vidro = k:add(nomes[#nomes], V3(2.3, 2.3, 2.3), clarear(c.extra, 0.5), V3(0, 0, 0.7), ang(0, math.rad(45), math.rad(45)), Enum.Material.Glass, "Lampada")
		if vidro then vidro.Transparency = 0.6 end
		k:luz(nomes[#nomes], c.extra, 8, 2)
		for i = 1, 6 do
			k:add("Corpo", V3(0.4, 0.4, 0.4), c.extra, V3((i % 2 == 0) and (W / 2 + 0.05) or -(W / 2 + 0.05), (i % 3 - 1) * 0.9, -L * 0.3 + i * 0.6), nil, NEON, "Pinta")
		end
	end
	if tipo == "baleia" then
		-- cabeça quadrada enorme com cicatrizes e cracas
		k:add("Cabeca", V3(hw * 1.02, hh * 0.15, hd * 0.6), escurecer(c.corpo, 0.12), V3(0, hh * 0.3, 0.6), nil, nil, "Testa")
		for i = 1, 6 do
			local r = k.rng
			k:add("Cabeca", V3(0.06, 0.3, r:NextNumber(1.2, 2.4)), clarear(c.corpo, 0.35), V3((r:NextNumber() < 0.5 and -1 or 1) * (hw / 2 + 0.03), r:NextNumber(-0.2, 1.2), r:NextNumber(-1.5, 1.5)), ang(r:NextNumber(-0.6, 0.6), 0, 0), nil, "Cicatriz")
		end
		for i = 1, 14 do
			local r = k.rng
			k:add(r:NextNumber() < 0.5 and "Cabeca" or "Corpo", V3(0.6, 0.45, 0.6), rgb(225, 220, 205), V3(r:NextNumber(-0.4, 0.4) * W, H * 0.48, r:NextNumber(-0.4, 0.4) * L), nil, nil, "Craca")
		end
		k:add("Corpo", V3(0.8, 0.5, 0.8), ESCURO, V3(0, H / 2 + 0.2, -L / 2 + 0.8), nil, nil, "Respiro")
	end
	-- barbatana dorsal grande
	if tipo == "tubarao" or tipo == "pescador" then
		k:add("Corpo", V3(0.6, 2.4, 2.4), c.corpo, V3(0, H / 2 + 1.0, 0.2), ang(-0.5, 0, 0), nil, "Dorsal")
		k:add("Corpo", V3(0.5, 1.6, 1.4), c.corpo, V3(0, H / 2 + 2.2, 1.0), ang(-0.9, 0, 0), nil, "Dorsal")
		k:add("Corpo", V3(0.4, 0.9, 0.7), escurecer(c.corpo, 0.15), V3(0, H / 2 + 2.9, 1.6), ang(-1.2, 0, 0), nil, "Dorsal")
	else
		k:espinhos("Corpo", V3(0, H / 2, -L * 0.1), V3(0, H / 2, L * 0.45), 5, 0.4, 0.9, escurecer(c.corpo, 0.15), 0.6)
	end
	-- nadadeiras peitorais (BracoE/BracoD)
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		local nome = "Braco" .. suf
		local comp = (tipo == "baleia") and 4.6 or 3.4
		k:seg(nome, "Corpo", V3(lado * W / 2, yC - H * 0.3, -L * 0.2), V3(comp, 0.4, 1.8), V3(lado * (W / 2 + comp / 2 - 0.2), yC - H * 0.45, -L * 0.1), c.corpo, ang(0, lado * -0.4, lado * -0.35))
		k:add(nome, V3(comp * 0.4, 0.42, 1.0), escurecer(c.corpo, 0.15), V3(lado * comp * 0.35, 0, 0.6), nil, nil, "Ponta")
	end
	-- rabo em gomos + nadadeira caudal
	local zt = L / 2
	local pts = { V3(0, yC + 0.2, zt - 0.3), V3(0, yC + 0.3, zt + 2.2), V3(0, yC + 0.5, zt + 4.2), V3(0, yC + 0.8, zt + 5.8) }
	local larg = { H * 0.82, H * 0.6, H * 0.42 }
	local nomes = k:cadeia("Rabo", "Corpo", pts, larg, c.corpo, { achatar = 1, amp = 0.12, nomes = { "Cauda" }, cadaGomo = function(nome, i, w)
		k:add(nome, V3(w * 0.92, w * 0.3, 1.5), c.detalhe, V3(0, -w * 0.38, 0), nil, nil, "Barriga")
	end })
	local ult = nomes[#nomes]
	if tipo == "baleia" then
		for _, lado in ipairs({ -1, 1 }) do
			k:add(ult, V3(4.2, 0.45, 2.2), c.corpo, V3(lado * 2.0, 0, 1.6), ang(0, lado * 0.45, 0), nil, "Caudal")
		end
	else
		k:add(ult, V3(0.5, 3.6, 1.6), c.corpo, V3(0, 1.5, 1.6), ang(-0.6, 0, 0), nil, "Caudal")
		k:add(ult, V3(0.5, 2.6, 1.4), c.corpo, V3(0, -1.2, 1.4), ang(0.6, 0, 0), nil, "Caudal")
	end
	k:pixels("Corpo", 24, { escurecer(c.corpo, 0.12), clarear(c.corpo, 0.1) }, { "topo", "lado" })
	return "Cabeca"
end

-- ===== SERPENTE DO MAR =====
-- O corpo sai da água em arcos (corcovas) e o pescoço sobe até a cabeça de dragão.
function P.serpente(k, p)
	local c = p.cores
	local yA = 0 -- linha da água
	-- Corpo = gomo que sai da água embaixo do pescoço
	k:seg("Corpo", "Raiz", V3(0, yA + 1, 0), V3(3.6, 3.6, 3.6), V3(0, yA + 1, 0), c.corpo)
	k:add("Corpo", V3(3.0, 0.4, 3.4), c.detalhe, V3(0, 0, -1.85), nil, nil, "Barriga")
	-- pescoço subindo em S
	local pts = { V3(0, yA + 1.5, 0), V3(0, yA + 4.5, -0.8), V3(0, yA + 7.8, -0.4), V3(0, yA + 10.8, 0.6), V3(0, yA + 13.4, 0.2), V3(0, yA + 15.2, -1.4) }
	local nomes = k:cadeia("Pescoco", "Corpo", pts, { 3.4, 3.1, 2.8, 2.5, 2.3 }, c.corpo, { alternar = true, amp = 0.05, cadaGomo = function(nome, i, w)
		k:add(nome, V3(w * 0.75, 0.3, w * 1.0), c.detalhe, V3(0, 0, -w / 2 - 0.1) , nil, nil, "Placa")
		k:add(nome, V3(0.4, 1.4, 1.4), c.extra, V3(0, w / 2 + 0.5, 0), ang(0.5, 0, 0), nil, "Barbatana")
		k:add(nome, V3(0.35, 0.8, 0.8), clarear(c.extra, 0.3), V3(0, w / 2 + 1.2, 0.4), ang(0.9, 0, 0), nil, "Barbatana")
	end })
	local topo = pts[#pts]
	local hw, hh, hd = 4.2, 3.2, 5
	k:seg("Cabeca", nomes[#nomes], topo, V3(hw, hh, hd), topo + V3(0, 0.6, -hd / 2 + 0.6), c.corpo)
	k:borda("Cabeca", c.corpo)
	local fz = -hd / 2
	k:add("Cabeca", V3(hw * 0.7, hh * 0.5, 2.0), c.corpo, V3(0, -hh * 0.05, fz - 0.9), nil, nil, "Focinho")
	k:add("Cabeca", V3(hw * 0.68, 0.55, 3.0), escurecer(c.corpo, 0.08), V3(0, -hh * 0.62, fz - 0.4), ang(-0.38, 0, 0), nil, "Mandibula")
	k:add("Cabeca", V3(hw * 0.6, 0.3, 2.2), rgb(90, 10, 40), V3(0, -hh * 0.38, fz - 0.4), nil, nil, "Boca")
	k:dentes("Cabeca", CFrame.new(0, -hh * 0.3, fz - 1.75), hw * 0.62, 6, 0.6, false)
	k:dentes("Cabeca", CFrame.new(0, -hh * 0.75, fz - 1.3) * ang(-0.38, 0, 0), hw * 0.55, 5, 0.5, true)
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		k:add("Cabeca", V3(0.7, 0.9, 0.7), OSSO, V3(lado * hw * 0.24, -hh * 0.55, fz - 1.75), nil, nil, "Presa")
		k:olho("Cabeca", CFrame.new(lado * hw * 0.42, hh * 0.22, fz + 0.4) * ang(0, lado * -0.55, 0), p.olhoTam or 0.75, c.olho, suf, { corPele = c.corpo })
		chifre(k, "Cabeca", V3(lado * hw * 0.32, hh * 0.45, fz + 1.8), lado, 1.3, c.extra, "tras")
		-- babados (leque) nas laterais da cabeça
		for i = 0, 2 do
			k:add("Cabeca", V3(0.25, 1.7 - i * 0.35, 1.0), (i % 2 == 0) and c.extra or clarear(c.extra, 0.25), V3(lado * (hw / 2 + 0.5 + i * 0.35), 0.2 - i * 0.3, fz + 2.6 + i * 0.3), ang(0, lado * 0.5, lado * -0.5 - i * 0.2 * lado), nil, "Babado")
		end
		for i = 0, 1 do
			k:add("Cabeca", V3(1.6, 0.2, 0.2), clarear(c.detalhe, 0.2), V3(lado * (hw * 0.3 + 0.9), -hh * 0.2 - i * 0.3, fz - 1.4), ang(0, lado * -0.3, lado * (0.4 + i * 0.3)), nil, "Bigode")
		end
	end
	-- corcovas saindo da água atrás (cada uma é um arco de gomos)
	local function arco(nome, z0, x0, altura, larg)
		local q = { V3(x0, yA - 1, z0), V3(x0 + 0.4, yA + altura * 0.7, z0 + 1.6), V3(x0 + 0.6, yA + altura, z0 + 3.6), V3(x0 + 0.4, yA + altura * 0.7, z0 + 5.6), V3(x0, yA - 1, z0 + 7.2) }
		k:cadeia(nome, "Corpo", q, { larg, larg * 0.95, larg * 0.95, larg * 0.9 }, c.corpo, { alternar = true, amp = 0.04, cadaGomo = function(n, i, w)
			k:add(n, V3(0.35, 1.2, 1.2), c.extra, V3(0, w / 2 + 0.4, 0), ang(0.4, 0, 0), nil, "Barbatana")
			k:add(n, V3(w * 0.7, 0.3, 1.0), c.detalhe, V3(0, -w / 2 - 0.05, 0), nil, nil, "Placa")
		end })
	end
	arco("Corcova1A", 2.6, 0.4, 4.2, 3.2)
	arco("Corcova2A", 11.4, -0.6, 3.4, 2.8)
	-- ponta do rabo saindo da água
	local rq = { V3(-0.8, yA - 1, 19.6), V3(-0.6, yA + 1.8, 20.6), V3(0, yA + 3.4, 22), V3(0.6, yA + 4.0, 23.6) }
	local rn = k:cadeia("Rabo", "Corpo", rq, { 2.2, 1.8, 1.4 }, c.corpo, { alternar = true, amp = 0.1 })
	k:add(rn[#rn], V3(0.4, 3.0, 2.0), c.extra, V3(0, 0.6, 1.4), ang(-0.4, 0, 0), nil, "Caudal")
	local _, m = k:seg("Cauda", "Corpo", V3(0, yA + 1, 1.6), V3(0.6, 0.6, 0.6), V3(0, yA + 1, 1.6), c.corpo)
	m.Name = "Cauda"
	k:pixels("Cabeca", 10, { escurecer(c.corpo, 0.15), clarear(c.corpo, 0.12) })
	return "Cabeca"
end

-- ===== POLVO / KRAKEN =====
function P.polvo(k, p)
	local c = p.cores
	local yA = 0
	-- cabeça baixa com olhos (Corpo) e manto alto por cima (Cabeca anima balançando)
	k:seg("Corpo", "Raiz", V3(0, yA + 2.6, 0), V3(6.4, 4.4, 6), V3(0, yA + 2.6, 0), c.corpo)
	k:borda("Corpo", c.corpo)
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		k:add("Corpo", V3(2.8, 2.6, 2.0), c.corpo, V3(lado * 1.8, 1.4, -2.2), nil, nil, "Bossa")
		k:olho("Corpo", CFrame.new(lado * 1.8, 1.5, -3.25) * ang(0, lado * -0.2, 0), 2.1, c.olho, suf, { corPele = c.corpo })
	end
	-- bico de papagaio no meio
	k:add("Corpo", V3(1.6, 1.4, 1.2), ESCURO, V3(0, -1.3, -3.0), ang(0.4, 0, 0), nil, "Bico")
	k:add("Corpo", V3(1.0, 0.8, 0.8), rgb(60, 50, 60), V3(0, -1.9, -3.4), ang(0.8, 0, 0), nil, "Bico")
	-- manto
	local mh = 7
	k:seg("Cabeca", "Corpo", V3(0, yA + 4.6, 0.6), V3(6, mh, 6.4), V3(0, yA + 4.6 + mh / 2 - 0.6, 2.4), c.corpo, ang(0.35, 0, 0))
	k:borda("Cabeca", c.corpo)
	k:add("Cabeca", V3(5, 1.6, 5.2), clarear(c.corpo, 0.08), V3(0, mh / 2 + 0.4, 0), nil, nil, "Topo")
	k:add("Cabeca", V3(3.6, 1.0, 3.8), clarear(c.corpo, 0.16), V3(0, mh / 2 + 1.4, 0.2), nil, nil, "Topo")
	for i = 1, 22 do
		local r = k.rng
		k:add("Cabeca", V3(0.5, 0.5, 0.06), r:NextNumber() < 0.6 and c.detalhe or c.extra, V3(r:NextNumber(-2.5, 2.5), r:NextNumber(-2.8, 2.8), -3.22), nil, (i % 4 == 0) and NEON or nil, "Mancha")
		k:add("Cabeca", V3(0.06, 0.5, 0.5), r:NextNumber() < 0.6 and c.detalhe or c.extra, V3((i % 2 == 0) and 3.03 or -3.03, r:NextNumber(-2.8, 2.8), r:NextNumber(-2.8, 2.8)), nil, nil, "Mancha")
	end
	k:luz("Cabeca", c.extra, 10, 0.8)
	-- 8 tentáculos: 4 na frente subindo assustadores, 4 atrás/lados saindo da água
	local formatos = {
		{ ang = -1.0, sobe = 1.25, dist = 0.95 }, { ang = 1.0, sobe = 1.25, dist = 0.95 },
		{ ang = -1.35, sobe = 0.9, dist = 1.1 }, { ang = 1.35, sobe = 0.9, dist = 1.1 },
		{ ang = -1.95, sobe = 0.55, dist = 1.2 }, { ang = 1.95, sobe = 0.55, dist = 1.2 },
		{ ang = -2.5, sobe = 0.35, dist = 1.0 }, { ang = 2.5, sobe = 0.35, dist = 1.0 },
	}
	for i, f in ipairs(formatos) do
		local dir = V3(math.sin(f.ang), 0, -math.cos(f.ang))
		local lateral = V3(dir.Z, 0, -dir.X)
		local base = V3(0, yA - 0.6, 0) + dir * 3.4
		local pts = { base }
		local nGomos = 8
		local enrola = f.sobe >= 0.7
		for g = 1, nGomos do
			local t = g / nGomos
			local raio, alt
			if enrola and t > 0.62 then
				-- ponta enrolando para cima e para dentro (tentáculo assustador)
				local u = (t - 0.62) / 0.38
				raio = (3.4 + 0.62 * 10 - u * 3.2) * f.dist
				alt = yA + 9.5 * f.sobe + u * 6 * f.sobe - (u * u) * 2
			elseif enrola then
				raio = (3.4 + t * 10) * f.dist
				alt = yA + math.sin(t / 0.62 * math.pi / 2) * 9.5 * f.sobe
			else
				raio = (3.4 + t * 10) * f.dist
				alt = yA + math.sin(t * math.pi * 0.9) * 8 * f.sobe - t * 1.5
			end
			local curva = math.sin(t * math.pi) * 1.4 * ((i % 2 == 0) and 1 or -1)
			table.insert(pts, dir * raio + V3(0, alt, 0) + lateral * curva)
		end
		local larg = {}
		for g = 1, nGomos do larg[g] = 2.4 * (1 - (g - 1) / nGomos * 0.78) end
		k:cadeia("Tent" .. i .. "_", "Corpo", pts, larg, c.corpo, { alternar = true, amp = 0.09, cadaGomo = function(nome, g, w, len)
			-- ventosas embaixo
			for s = -1, 1, 2 do
				k:add(nome, V3(w * 0.42, 0.14, w * 0.42), c.detalhe, V3(s * w * 0.22, -w / 2 - 0.05, 0), nil, nil, "Ventosa")
			end
			if g == nGomos then
				k:add(nome, V3(w * 0.6, w * 0.6, 1.2), escurecer(c.corpo, 0.1), V3(0, 0, len / 2 + 0.4), nil, nil, "Ponta")
			end
		end })
	end
	k:particulas("Corpo", rgb(200, 240, 255), 20, 0.6, { velMin = 2, velMax = 5, aceleracao = V3(0, -6, 0), luz = 0.2, nome = "Respingos" })
	return "Corpo"
end

-- ===== RAIA CÓSMICA (manta) =====
function P.manta(k, p)
	local c = p.cores
	local yC = p.altura or 6
	k:seg("Corpo", "Raiz", V3(0, yC, 0), V3(5, 2.4, 6.4), V3(0, yC, 0), c.corpo)
	k:add("Corpo", V3(4.2, 0.8, 5.6), clarear(c.corpo, 0.08), V3(0, 1.4, 0.2), nil, nil, "Dorso")
	k:add("Corpo", V3(2.6, 0.6, 4.0), clarear(c.corpo, 0.16), V3(0, 2.0, 0.4), nil, nil, "Dorso")
	k:add("Corpo", V3(4.6, 0.2, 6.0), c.detalhe, V3(0, -1.25, 0), nil, NEON, "Ventre")
	-- cabeça com chifres cefálicos
	k:seg("Cabeca", "Corpo", V3(0, yC, -3.2), V3(4, 1.4, 1.8), V3(0, yC + 0.1, -3.9), c.corpo)
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		k:add("Cabeca", V3(0.8, 0.8, 2.4), c.corpo, V3(lado * 1.8, -0.1, -1.6), ang(0.1, lado * 0.15, 0), nil, "Cefalico")
		k:add("Cabeca", V3(0.5, 0.5, 1.0), c.extra, V3(lado * 1.95, -0.1, -3.0), nil, NEON, "Cefalico")
		k:olho("Cabeca", CFrame.new(lado * 1.6, 0.25, -0.93), 0.65, c.olho, suf, { corPele = c.corpo })
	end
	k:add("Cabeca", V3(2.8, 0.3, 0.2), rgb(30, 10, 50), V3(0, -0.45, -0.95), nil, nil, "Boca")
	k:dentes("Cabeca", CFrame.new(0, -0.35, -1.0), 2.4, 8, 0.3, false)
	-- asas grandes em 2 gomos (batem)
	for _, lado in ipairs({ -1, 1 }) do
		local suf = lado < 0 and "E" or "D"
		local nome = "Asa" .. suf
		k:seg(nome, "Corpo", V3(lado * 2.4, yC, 0), V3(6, 1.0, 5.4), V3(lado * 5.2, yC + 1.0, 0.4), c.corpo, ang(0, lado * 0.15, lado * 0.3))
		k:add(nome, V3(5.4, 0.25, 4.6), c.detalhe, V3(0, -0.45, 0), nil, NEON, "Ventre")
		k:add(nome, V3(4, 0.7, 3.4), c.corpo, V3(lado * 4.6, 0, 0.8), ang(0, lado * 0.45, lado * 0.12), nil, "Ponta")
		k:add(nome, V3(2.4, 0.6, 1.8), c.corpo, V3(lado * 7.2, 0.1, 1.9), ang(0, lado * 0.8, lado * 0.2), nil, "Ponta")
		-- estrelas nas asas
		for i = 1, 6 do
			local r = k.rng
			k:add(nome, V3(0.35, 0.1, 0.35), (i % 2 == 0) and BRANCO or c.extra, V3(r:NextNumber(-2.6, 2.6) + lado * 0.8, 0.43, r:NextNumber(-2.2, 2.2)), ang(0, math.rad(45), 0), NEON, "Estrela")
		end
	end
	-- rabo-chicote
	local pts = { V3(0, yC, 3.2) }
	for g = 1, 7 do table.insert(pts, V3(math.sin(g * 0.8) * 0.6, yC - g * 0.18, 3.2 + g * 1.6)) end
	local nomes = k:cadeia("Rabo", "Corpo", pts, { 0.8, 0.7, 0.6, 0.5, 0.42, 0.35, 0.3 }, c.corpo, { amp = 0.15 })
	k:add(nomes[#nomes], V3(0.6, 0.6, 1.2), c.extra, V3(0, 0, 1.0), nil, NEON, "Ferrao")
	local _, m = k:seg("Cauda", "Corpo", V3(0, yC, 3.2), V3(0.6, 0.6, 0.6), V3(0, yC, 3.2), c.corpo)
	m.Name = "Cauda"
	for i = 1, 14 do
		local r = k.rng
		k:add("Corpo", V3(0.3, 0.1, 0.3), (i % 3 == 0) and c.extra or BRANCO, V3(r:NextNumber(-2.2, 2.2), 1.22, r:NextNumber(-2.8, 2.8)), ang(0, math.rad(45), 0), NEON, "Estrela")
	end
	k:particulas("Corpo", c.extra, 14, 0.35, { velMin = 0.3, velMax = 1, luz = 1, nome = "PoeiraEstelar" })
	k:luz("Corpo", c.extra, 12, 1.2)
	return "Cabeca"
end

-- ===== TARTARUGA-DRAGÃO =====
function P.tartaruga(k, p)
	local c = p.cores
	local yC = 3.2
	k:seg("Corpo", "Raiz", V3(0, yC, 0), V3(6.6, 2.4, 7.6), V3(0, yC, 0), c.detalhe)
	-- casco em degraus (domo de blocos) com placas
	local casco = c.corpo
	k:add("Corpo", V3(7.4, 1.4, 8.4), casco, V3(0, 1.6, 0), nil, nil, "Casco")
	k:add("Corpo", V3(6.0, 1.3, 7.0), clarear(casco, 0.06), V3(0, 2.9, 0), nil, nil, "Casco")
	k:add("Corpo", V3(4.2, 1.1, 5.0), clarear(casco, 0.12), V3(0, 4.0, 0), nil, nil, "Casco")
	for ix = -1, 1 do
		for iz = -1, 1 do
			k:add("Corpo", V3(1.6, 0.25, 1.8), escurecer(casco, 0.18), V3(ix * 2.0, 3.6 + (ix == 0 and iz == 0 and 1.1 or 0), iz * 2.2), nil, nil, "Placa")
		end
	end
	k:add("Corpo", V3(7.6, 0.4, 8.6), escurecer(casco, 0.3), V3(0, 1.0, 0), nil, nil, "BordaCasco")
	-- espetos no casco
	for i = -2, 2 do
		k:add("Corpo", V3(0.7, 1.6, 0.7), c.extra, V3(0, 5.0, i * 1.0), ang(0.3, 0, 0), nil, "Espinho")
	end
	-- corais crescendo no casco
	local cores = { rgb(255, 110, 140), rgb(255, 170, 80), rgb(160, 110, 255), rgb(90, 220, 200) }
	for i = 1, 9 do
		local r = k.rng
		local x, z = r:NextNumber(-3, 3), r:NextNumber(-3.4, 3.4)
		local cor = cores[(i % #cores) + 1]
		local y = (math.abs(x) < 2 and math.abs(z) < 2.4) and 4.6 or 3.6
		k:add("Corpo", V3(0.4, 1.6, 0.4), cor, V3(x, y + 0.7, z), ang(r:NextNumber(-0.3, 0.3), 0, r:NextNumber(-0.3, 0.3)), nil, "Coral")
		k:add("Corpo", V3(0.35, 0.9, 0.35), cor, V3(x + 0.35, y + 1.1, z), ang(0, 0, -0.6), nil, "Coral")
		k:add("Corpo", V3(0.35, 0.9, 0.35), cor, V3(x - 0.35, y + 1.2, z), ang(0, 0, 0.6), nil, "Coral")
	end
	if p.mastro then
		k:add("Corpo", V3(0.5, 5, 0.5), rgb(110, 70, 40), V3(1.2, 7.0, 1.0), ang(0.1, 0, -0.2), nil, "Mastro")
		k:add("Corpo", V3(3.0, 2.0, 0.12), rgb(30, 30, 35), V3(1.6, 8.0, 1.0), ang(0.1, 0, -0.2), Enum.Material.Fabric, "Bandeira")
		k:add("Corpo", V3(0.7, 0.7, 0.14), BRANCO, V3(1.6, 8.0, 0.92), ang(0.1, 0, -0.2), nil, "Caveira")
	end
	-- pescoço + cabeça de dragão com bico
	k:add("Corpo", V3(2.6, 2.2, 2.6), c.detalhe, V3(0, 0.4, -4.4), ang(0.3, 0, 0), nil, "Pescoco")
	local hw, hh, hd = 3, 2.4, 3
	k:seg("Cabeca", "Corpo", V3(0, yC + 0.8, -5.2), V3(hw, hh, hd), V3(0, yC + 1.4, -6.4), c.detalhe)
	k:borda("Cabeca", c.detalhe)
	k:add("Cabeca", V3(hw * 0.75, hh * 0.5, 1.4), c.detalhe, V3(0, -0.2, -hd / 2 - 0.6), nil, nil, "Focinho")
	k:add("Cabeca", V3(hw * 0.6, 0.8, 0.8), escurecer(c.extra, 0.3), V3(0, -0.3, -hd / 2 - 1.3), ang(0.5, 0, 0), nil, "Bico")
	k:add("Cabeca", V3(hw * 0.7, 0.5, 2.0), escurecer(c.detalhe, 0.1), V3(0, -hh * 0.55, -hd / 2 - 0.2), ang(-0.25, 0, 0), nil, "Mandibula")
	k:dentes("Cabeca", CFrame.new(0, -hh * 0.4, -hd / 2 - 0.9), hw * 0.55, 5, 0.38, false)
	for _, lado in ipairs({ -1, 1 }) do
		k:olho("Cabeca", CFrame.new(lado * hw * 0.38, hh * 0.18, -hd / 2 - 0.03) * ang(0, lado * -0.3, 0), 0.7, c.olho, lado < 0 and "E" or "D", { corPele = c.detalhe })
		chifre(k, "Cabeca", V3(lado * hw * 0.35, hh * 0.45, 0.4), lado, 0.9, c.extra, "tras")
	end
	-- barba de coral/algas
	if p.barba then
		for i = -2, 2 do
			local cor = cores[((i + 3) % #cores) + 1]
			k:add("Cabeca", V3(0.45, 1.6 - math.abs(i) * 0.25, 0.45), cor, V3(i * 0.4, -hh * 0.75 - 0.6, -hd / 2 - 0.1), ang(0.2, 0, i * 0.12), nil, "Barba")
			k:add("Cabeca", V3(0.35, 0.35, 0.35), clarear(cor, 0.3), V3(i * 0.42, -hh * 0.75 - 1.4 + math.abs(i) * 0.12, -hd / 2 - 0.25), nil, NEON, "Barba")
		end
	end
	if p.chapeu then
		k:add("Cabeca", V3(4.2, 0.4, 2.6), ESCURO, V3(0, hh / 2 + 0.3, 0.2), nil, nil, "Chapeu")
		k:add("Cabeca", V3(3.2, 1.3, 1.8), ESCURO, V3(0, hh / 2 + 1.1, 0.2), nil, nil, "Chapeu")
		k:add("Cabeca", V3(0.8, 0.8, 0.1), BRANCO, V3(0, hh / 2 + 1.1, -0.72), nil, nil, "Caveira")
		k:add("Cabeca", V3(4.25, 0.15, 2.65), OURO, V3(0, hh / 2 + 0.52, 0.2), nil, Enum.Material.Metal, "Fita")
	end
	-- nadadeiras-pata
	for _, n in ipairs({ "Braco", "Perna" }) do
		for _, lado in ipairs({ -1, 1 }) do
			local suf = lado < 0 and "E" or "D"
			local nome = n .. suf
			local z = (n == "Braco") and -2.6 or 2.8
			local comp = (n == "Braco") and 4.6 or 3.2
			k:seg(nome, "Corpo", V3(lado * 3.2, yC - 0.4, z), V3(comp, 0.8, 2.0), V3(lado * (3.2 + comp / 2 - 0.4), yC - 1.6, z - (n == "Braco" and 0.6 or -0.4)), c.detalhe, ang(0, lado * ((n == "Braco") and 0.5 or -0.5), lado * -0.45))
			k:add(nome, V3(comp * 0.5, 0.82, 1.6), escurecer(c.detalhe, 0.15), V3(lado * comp * 0.3, 0, 0.1), nil, nil, "Mancha")
			for i = -1, 1 do
				k:garra(nome, V3(lado * comp / 2, -0.2, i * 0.55), 0.45, OSSO, ang(0, lado * -math.pi / 2, 0))
			end
		end
	end
	k:seg("Cauda", "Corpo", V3(0, yC, 3.8), V3(1.2, 1.0, 2.6), V3(0, yC - 0.3, 5.0), c.detalhe, ang(0.3, 0, 0))
	k:add("Cauda", V3(0.4, 0.8, 0.8), c.extra, V3(0, 0.7, 0.6), ang(0.4, 0, 0), nil, "Espinho")
	k:pixels("Corpo", 20, { escurecer(casco, 0.15), clarear(casco, 0.15) }, { "topo" })
	return "Cabeca"
end

---------------------------------------------------------------------
-- ENFEITES DE CHEFE (coroa, chapéu, gelo, musgo) colocados depois do corpo
---------------------------------------------------------------------
local function enfeitesChefe(k, p, plano)
	local c = p.cores
	local d = k:dim("Cabeca")
	if not d then return end
	local temCoroa = { quadrupede = true, ave = false, sapo = false, abelha = false }
	if p.coroa and temCoroa[plano] then
		coroa(k, "Cabeca", V3(0, d.Y / 2 + 0.35, 0.3), math.min(d.X, 2.4) * 0.85, OURO)
	end
	if p.chapeu and plano == "caranguejo" then
		-- chapéu de almirante (bicorne) entre os olhos + dragonas
		k:add("Cabeca", V3(3.0, 0.9, 1.0), ESCURO, V3(0, 1.4, 0.1), nil, nil, "Chapeu")
		k:add("Cabeca", V3(2.0, 0.6, 0.8), ESCURO, V3(0, 2.0, 0.1), nil, nil, "Chapeu")
		k:add("Cabeca", V3(3.05, 0.15, 1.05), OURO, V3(0, 1.0, 0.1), nil, Enum.Material.Metal, "Fita")
		k:add("Cabeca", V3(0.5, 0.5, 0.12), OURO, V3(0, 1.6, -0.45), nil, Enum.Material.Metal, "Ancora")
		local cd = k:dim("Corpo")
		for _, lado in ipairs({ -1, 1 }) do
			k:add("Corpo", V3(1.6, 0.4, 1.4), OURO, V3(lado * cd.X * 0.36, cd.Y / 2 + 0.6, -cd.Z * 0.3), nil, Enum.Material.Metal, "Dragona")
			for i = -1, 1 do
				k:add("Corpo", V3(0.2, 0.7, 0.2), OURO, V3(lado * cd.X * 0.36 + i * 0.5, cd.Y / 2 + 0.25, -cd.Z * 0.3 - 0.7), nil, Enum.Material.Metal, "Franja")
			end
		end
	end
	if p.gelo then
		local cd = k:dim("Corpo")
		local r = k.rng
		for i = 1, 9 do
			local alto = r:NextNumber(1.2, 2.6)
			k:add("Corpo", V3(0.7, alto, 0.7), clarear(c.extra, 0.2), V3(r:NextNumber(-0.35, 0.35) * cd.X, cd.Y / 2 + alto * 0.4, r:NextNumber(-0.4, 0.4) * cd.Z),
				ang(r:NextNumber(-0.4, 0.4), math.rad(45), r:NextNumber(-0.4, 0.4)), Enum.Material.Glass, "Cristal")
		end
		for i = 1, 10 do
			local lado = (i % 2 == 0) and -1 or 1
			k:add("Corpo", V3(0.3, r:NextNumber(0.6, 1.4), 0.3), rgb(220, 245, 255), V3(lado * (cd.X / 2 + 0.05), -cd.Y / 2 - 0.3, -cd.Z * 0.4 + i * cd.Z * 0.08), nil, Enum.Material.Ice, "Pingente")
		end
		k:add("Corpo", V3(cd.X * 0.9, 0.35, cd.Z * 0.85), rgb(245, 250, 255), V3(0, cd.Y / 2 + 0.1, 0), nil, Enum.Material.Snow, "Neve")
		k:particulas("Corpo", rgb(230, 245, 255), 10, 0.25, { velMin = 0.3, velMax = 1, aceleracao = V3(0, -1, 0), luz = 0.3, nome = "Neve" })
	end
	if p.musgo then
		local cd = k:dim("Corpo")
		local r = k.rng
		for i = 1, 8 do
			k:add("Corpo", V3(r:NextNumber(0.8, 1.8), 0.3, r:NextNumber(0.8, 1.8)), (i % 2 == 0) and rgb(80, 170, 60) or rgb(110, 200, 80), V3(r:NextNumber(-0.35, 0.35) * cd.X, cd.Y / 2 + 0.12, r:NextNumber(-0.4, 0.4) * cd.Z), nil, Enum.Material.Grass, "Musgo")
		end
		for i = 1, 4 do
			k:add("Corpo", V3(0.4, 0.8, 0.4), rgb(245, 235, 210), V3(r:NextNumber(-0.3, 0.3) * cd.X, cd.Y / 2 + 0.5, r:NextNumber(-0.35, 0.35) * cd.Z), nil, nil, "Talo")
			k:add("Corpo", V3(1.0, 0.4, 1.0), rgb(230, 60, 60), V3(r:NextNumber(-0.3, 0.3) * cd.X, cd.Y / 2 + 0.95, r:NextNumber(-0.35, 0.35) * cd.Z), nil, nil, "Cogumelo")
		end
		-- cipós pendurados
		for i = 1, 6 do
			local lado = (i % 2 == 0) and -1 or 1
			k:add("Corpo", V3(0.2, r:NextNumber(1, 2.2), 0.2), rgb(70, 150, 60), V3(lado * (cd.X / 2 + 0.05), -0.2, -cd.Z * 0.35 + i * cd.Z * 0.11), nil, Enum.Material.Grass, "Cipo")
		end
	end
end
Anatomia.enfeitesChefe = enfeitesChefe

---------------------------------------------------------------------
-- CONSTRUIR
---------------------------------------------------------------------
-- plano = nome em Anatomia.PLANOS; p = parâmetros (cores...); opts = {escala, pai, ancorado, nome}
function Anatomia.build(plano, p, cframe, opts)
	opts = opts or {}
	local f = P[plano]
	assert(f, "Plano de corpo inexistente: " .. tostring(plano))
	local s = opts.escala or 1
	local k = Kit.new(opts.nome or ("Criatura_" .. plano), s, cframe or CFrame.new(), opts)
	p = p or {}
	p.cores = p.cores or {}
	local c = p.cores
	c.corpo = c.corpo or rgb(120, 120, 130)
	c.detalhe = c.detalhe or clarear(c.corpo, 0.3)
	c.extra = c.extra or OSSO
	c.olho = c.olho or rgb(255, 60, 40)
	local okF, err = pcall(f, k, p)
	if not okF then warn("[Anatomia] " .. plano .. ": " .. tostring(err)) end
	local okE, errE = pcall(enfeitesChefe, k, p, plano)
	if not okE then warn("[Anatomia] enfeites: " .. tostring(errE)) end
	local model = k.model
	model:SetAttribute("Anatomico", true)
	model:SetAttribute("Plano", plano)
	model:SetAttribute("Forma", (plano == "quadrupede" or plano == "dragao") and "quadrupede" or plano)
	model:SetAttribute("Escala", s)
	local pai = opts.pai
	if pai == nil then pai = workspace end
	if pai then model.Parent = pai end
	local okB, _, tam = pcall(function() return model:GetBoundingBox() end)
	if okB and tam then model:SetAttribute("Tamanho", math.floor(tam.Y * 10 + 0.5) / 10) end
	return model, k.partes, k
end

-- quantos studs a criatura passa para a FRENTE (-Z) do cframe dado
function Anatomia.frente(model, cframe)
	local maior = 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and (d.Transparency or 0) < 1 and d.Position and d.Size then
			local loc = cframe:PointToObjectSpace(d.Position)
			local meia = math.max(d.Size.X, d.Size.Y, d.Size.Z) / 2
			maior = math.max(maior, -loc.Z + meia * 0.7)
		end
	end
	return maior
end

Anatomia.Kit = Kit
return Anatomia
