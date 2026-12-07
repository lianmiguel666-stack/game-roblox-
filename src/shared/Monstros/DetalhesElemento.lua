--[[
	DetalhesElemento  (ReplicatedStorage.Shared.Monstros.DetalhesElemento)

	Quando o monstro evolui (estágio 2 e 3) ele ganha detalhes do ELEMENTO dele,
	no lugar de só ganhar chifres:
		Água     -> barbatanas, escamas, conchas nos ombros, crista de água e bolhas
		Fogo     -> chamas na cabeça, brasas nas mãos, rachaduras de lava, chifres em brasa
		Planta   -> folhas, cipó, galhos com flor e musgo
		Gelo     -> cristais, geada, coroa de gelo, pingentes e neve caindo
		Elétrico -> antenas de raio, raio no peito, espinhos elétricos e faíscas
		Sombra   -> chifres curvos, fumaça roxa, espinhos neon e asinhas de morcego
		Terra    -> placas de pedra, chifres de rocha e cristais de minério
		Normal   -> tufo de pelo, juba e os chifres de sempre
	E quem VOA (ou tem forma de ave) ganha penas, crista e asas maiores, de qualquer elemento.

	O MonsterBuilder chama DetalhesElemento.aplicar(ctx, estagio) sozinho.
	Para desligar num modelo: opts.detalhesElemento = false.
]]

local D = {}

local V3 = Vector3.new
local rgb = Color3.fromRGB
local ang = CFrame.Angles
local NEON = Enum.Material.Neon

local function clarear(c, f) return c:Lerp(Color3.new(1, 1, 1), f or 0.3) end
local function escurecer(c, f) return c:Lerp(Color3.new(0, 0, 0), f or 0.25) end

-- elementos que trocam os chifres comuns por detalhes próprios
D.TROCA_CHIFRES = { Agua = true, Fogo = true, Planta = true, Gelo = true, Eletrico = true, Sombra = true, Terra = true }

local function forma(ctx) return ctx.spec.forma end
local function deitado(ctx) local f = forma(ctx); return f == "quadrupede" or f == "peixe" end

-- ponto nas costas: topo do corpo (deitados) ou parte de trás (em pé)
local function costas(ctx, f)
	local d = ctx.dim("Corpo")
	if deitado(ctx) then
		return V3(0, d.Y / 2, -d.Z * 0.4 + f * d.Z * 0.8), "cima"
	end
	return V3(0, d.Y * 0.4 - f * d.Y * 0.8, d.Z / 2), "tras"
end

local function topoCabeca(ctx)
	local d = ctx.dim("Cabeca")
	if not d then return nil end
	return d, d.Y / 2
end

local function ombros(ctx)
	local lista = {}
	for _, n in ipairs({ "BracoE", "BracoD" }) do
		local b = ctx.dim(n)
		if b and b.Y > 0.5 and forma(ctx) ~= "voador" and forma(ctx) ~= "peixe" then
			table.insert(lista, { n, b, n == "BracoE" and -1 or 1 })
		end
	end
	return lista
end

local function particulas(ctx, pai, cor, taxa, tam, acel, luz)
	local p = ctx.partes[pai]
	if not p then return end
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "DetalheElemento"
	pe.Color = ColorSequence.new(cor)
	pe.LightEmission = luz or 0.5
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, tam * ctx.s), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0.2, 1)
	pe.Lifetime = NumberRange.new(0.6, 1.4)
	pe.Rate = taxa
	pe.Speed = NumberRange.new(0.5 * ctx.s, 1.5 * ctx.s)
	pe.SpreadAngle = Vector2.new(60, 60)
	pe.Acceleration = (acel or V3(0, 1, 0)) * ctx.s
	pe.Parent = p
end

-- fileira de peças nas costas (espinhos, placas, chamas)
local function fileiraCostas(ctx, n, tam, cor, mat, nome, altoExtra)
	for i = 1, n do
		local f = (n == 1) and 0.5 or (i - 1) / (n - 1)
		local base, dir = costas(ctx, 0.15 + f * 0.7)
		local alto = tam * (0.8 + math.sin(f * math.pi) * (altoExtra or 0.6))
		if dir == "cima" then
			ctx.add("Corpo", V3(tam * 0.55, alto, tam * 0.7), cor, base + V3(0, alto * 0.4, 0), ang(0.35, 0, 0), mat, nome)
		else
			ctx.add("Corpo", V3(tam * 0.55, tam * 0.7, alto), cor, base + V3(0, 0, alto * 0.4), ang(-0.35, 0, 0), mat, nome)
		end
	end
end

-- par de chifres em 2 gomos (para os elementos que têm chifre próprio)
local function chifres(ctx, cor, corPonta, tam, abertura, mat, matPonta, nome)
	local d, t = topoCabeca(ctx)
	if not d then return end
	for _, lado in ipairs({ -1, 1 }) do
		local base = V3(lado * d.X * 0.3, t + tam * 0.35, 0.1)
		ctx.add("Cabeca", V3(tam * 0.6, tam, tam * 0.6), cor, base, ang(0, 0, lado * -abertura), mat, nome)
		ctx.add("Cabeca", V3(tam * 0.4, tam * 0.8, tam * 0.4), corPonta, base + V3(lado * tam * 0.4, tam * 0.75, 0), ang(0, 0, lado * -abertura * 1.6), matPonta or mat, nome)
	end
end

---------------------------------------------------------------------
-- POR ELEMENTO
---------------------------------------------------------------------
local F = {}

F.Agua = function(ctx, e)
	local azul = rgb(80, 180, 255)
	local agua = clarear(azul, 0.35)
	local d, t = topoCabeca(ctx)
	-- barbatanas nas laterais da cabeça
	if d then
		for _, lado in ipairs({ -1, 1 }) do
			for i = 0, e - 1 do
				ctx.add("Cabeca", V3(0.16, 0.9 - i * 0.15, 0.7), (i % 2 == 0) and agua or azul, V3(lado * (d.X / 2 + 0.2 + i * 0.18), 0.1 - i * 0.28, 0.15 + i * 0.25), ang(0, lado * 0.45, lado * -0.55), nil, "BarbatanaCabeca")
			end
		end
	end
	-- barbatana nas costas
	fileiraCostas(ctx, 1, 1.0 + e * 0.35, azul, nil, "Barbatana", 0.2)
	-- escamas nas laterais do corpo
	local c = ctx.dim("Corpo")
	for _, lado in ipairs({ -1, 1 }) do
		for i = 0, 2 do
			ctx.add("Corpo", V3(0.08, 0.32, 0.32), (i % 2 == 0) and agua or clarear(ctx.cores.corpo, 0.3), V3(lado * (c.X / 2 + 0.03), c.Y * (0.15 - i * 0.2), (i - 1) * c.Z * 0.18), ang(math.rad(45), 0, 0), nil, "Escama")
		end
	end
	if e >= 3 then
		-- conchas espirais nos ombros
		for _, o in ipairs(ombros(ctx)) do
			local n, b = o[1], o[2]
			ctx.add(n, V3(b.X * 1.4, 0.5, b.Z * 1.4), rgb(255, 210, 220), V3(0, b.Y / 2, 0), nil, nil, "Concha")
			ctx.add(n, V3(b.X * 1.0, 0.4, b.Z * 1.0), rgb(255, 180, 195), V3(0, b.Y / 2 + 0.35, 0), ang(0, math.rad(30), 0), nil, "Concha")
			ctx.add(n, V3(b.X * 0.55, 0.35, b.Z * 0.55), rgb(255, 240, 245), V3(0, b.Y / 2 + 0.65, 0), ang(0, math.rad(60), 0), nil, "Concha")
		end
		-- crista de água na cabeça
		if d then
			for i = -1, 1 do
				local alto = (i == 0) and 1.5 or 1.0
				ctx.add("Cabeca", V3(0.2, alto, 0.8), (i == 0) and azul or agua, V3(i * 0.35, t + alto / 2, 0.1 + math.abs(i) * 0.2), ang(-0.3, 0, i * 0.3), nil, "CristaAgua")
			end
			ctx.add("Cabeca", V3(0.3, 0.3, 0.3), rgb(150, 230, 255), V3(0, t + 1.6, 0.3), nil, NEON, "Gota")
		end
		particulas(ctx, "Corpo", rgb(190, 235, 255), 4, 0.25, V3(0, 1.5, 0), 0.3)
	end
end

F.Fogo = function(ctx, e)
	local laranja, amarelo, vermelho = rgb(255, 120, 30), rgb(255, 225, 90), rgb(235, 60, 30)
	local d, t = topoCabeca(ctx)
	-- chamas na cabeça
	if d then
		local n = e == 2 and 3 or 5
		for i = 1, n do
			local x = (i - (n + 1) / 2) * d.X * 0.16
			local h = 0.7 + (n - math.abs(i - (n + 1) / 2) * 2) * 0.12
			local cor = (i % 2 == 0) and amarelo or laranja
			ctx.add("Cabeca", V3(0.45, h, 0.45), cor, V3(x, t + h / 2, 0.2), ang(0, 0.4 * i, (i - (n + 1) / 2) * -0.15), NEON, "Chama")
		end
	end
	-- brasas nas mãos
	for _, o in ipairs(ombros(ctx)) do
		local n, b = o[1], o[2]
		ctx.add(n, V3(b.X * 1.15, 0.25, b.Z * 1.15), laranja, V3(0, -b.Y / 2 + 0.35, 0), nil, NEON, "Brasa")
	end
	-- rachaduras de lava no corpo
	local c = ctx.dim("Corpo")
	for i = 1, 2 + e do
		local lado = (i % 2 == 0) and -1 or 1
		ctx.add("Corpo", V3(0.07, 0.18, c.Z * 0.35), (i % 2 == 0) and laranja or vermelho, V3(lado * (c.X / 2 + 0.03), c.Y * (0.3 - i * 0.12), (i % 3 - 1) * c.Z * 0.15), ang(0.6 * ((i % 2) * 2 - 1), 0, 0), NEON, "Lava")
	end
	if e >= 3 then
		chifres(ctx, rgb(60, 40, 40), amarelo, 0.7, 0.3, nil, NEON, "ChifreBrasa")
		fileiraCostas(ctx, 4, 0.7, laranja, NEON, "ChamaCostas", 0.9)
		local f = Instance.new("Fire")
		f.Name = "FogoElemento"
		f.Size = 2.2 * ctx.s
		f.Heat = 5
		f.Color = laranja
		f.SecondaryColor = amarelo
		f.Parent = ctx.partes.Corpo
		particulas(ctx, "Cabeca", amarelo, 6, 0.18, V3(0, 3, 0), 1)
	end
end

F.Planta = function(ctx, e)
	local verde, claro = rgb(70, 170, 60), rgb(130, 220, 90)
	for _, o in ipairs(ombros(ctx)) do
		local n, b, lado = o[1], o[2], o[3]
		ctx.add(n, V3(1.1, 0.15, 0.6), verde, V3(lado * 0.3, b.Y / 2 + 0.1, 0), ang(0, 0, lado * 0.5), Enum.Material.Grass, "Folha")
		ctx.add(n, V3(0.8, 0.15, 0.45), claro, V3(lado * 0.2, b.Y / 2 + 0.2, 0.3), ang(0.3, 0.6, lado * 0.4), Enum.Material.Grass, "Folha")
	end
	-- cipó em volta do corpo
	local c = ctx.dim("Corpo")
	ctx.add("Corpo", V3(c.X * 1.04, 0.22, c.Z * 1.04), escurecer(verde, 0.2), V3(0, -c.Y * 0.05, 0), ang(0, 0, 0.18), Enum.Material.Grass, "Cipo")
	for i = 0, 2 do
		ctx.add("Corpo", V3(0.5, 0.12, 0.35), claro, V3((i - 1) * c.X * 0.35, -c.Y * 0.05 + (i - 1) * 0.18, -c.Z / 2 - 0.08), ang(0, 0, (i - 1) * 0.5), Enum.Material.Grass, "Folha")
	end
	if e >= 3 then
		local d, t = topoCabeca(ctx)
		if d then
			for _, lado in ipairs({ -1, 1 }) do
				local base = V3(lado * d.X * 0.3, t + 0.5, 0)
				ctx.add("Cabeca", V3(0.3, 1.1, 0.3), rgb(120, 80, 45), base, ang(0, 0, lado * -0.3), nil, "Galho")
				ctx.add("Cabeca", V3(0.22, 0.7, 0.22), rgb(120, 80, 45), base + V3(lado * 0.4, 0.55, 0), ang(0, 0, lado * -1.0), nil, "Galho")
				ctx.add("Cabeca", V3(0.7, 0.18, 0.5), claro, base + V3(lado * 0.75, 0.75, 0), ang(0, 0, lado * -0.3), Enum.Material.Grass, "Folha")
				ctx.add("Cabeca", V3(0.6, 0.6, 0.6), verde, base + V3(lado * -0.05, 0.75, 0), nil, Enum.Material.Grass, "Folha")
			end
			ctx.add("Cabeca", V3(0.55, 0.2, 0.55), rgb(255, 120, 170), V3(d.X * 0.3, t + 0.15, -d.Z * 0.25), nil, nil, "Flor")
			ctx.add("Cabeca", V3(0.22, 0.22, 0.22), rgb(255, 230, 80), V3(d.X * 0.3, t + 0.25, -d.Z * 0.25), nil, nil, "Miolo")
		end
		for i = 0, 2 do
			local base, dir = costas(ctx, 0.2 + i * 0.3)
			local off = dir == "cima" and V3(0, 0.1, 0) or V3(0, 0, 0.1)
			ctx.add("Corpo", dir == "cima" and V3(1.0, 0.25, 0.9) or V3(1.0, 0.9, 0.25), (i % 2 == 0) and verde or claro, base + off, nil, Enum.Material.Grass, "Musgo")
		end
	end
end

F.Gelo = function(ctx, e)
	local gelo, branco = rgb(170, 230, 255), rgb(240, 250, 255)
	for _, o in ipairs(ombros(ctx)) do
		local n, b, lado = o[1], o[2], o[3]
		ctx.add(n, V3(0.5, 1.0, 0.5), gelo, V3(lado * 0.15, b.Y / 2 + 0.4, 0), ang(0.2, math.rad(45), lado * -0.3), Enum.Material.Glass, "Cristal")
		ctx.add(n, V3(0.35, 0.65, 0.35), branco, V3(lado * 0.45, b.Y / 2 + 0.2, 0.25), ang(-0.2, math.rad(45), lado * -0.6), Enum.Material.Glass, "Cristal")
	end
	local d, t = topoCabeca(ctx)
	if d then
		ctx.add("Cabeca", V3(d.X * 0.9, 0.18, d.Z * 0.9), branco, V3(0, t + 0.06, 0), nil, Enum.Material.Snow, "Geada")
	end
	if e >= 3 then
		if d then
			for i = -2, 2 do
				local alto = 1.4 - math.abs(i) * 0.3
				ctx.add("Cabeca", V3(0.35, alto, 0.35), (i % 2 == 0) and gelo or branco, V3(i * d.X * 0.18, t + alto / 2 + 0.1, 0), ang(0, math.rad(45), i * -0.18), Enum.Material.Glass, "CoroaGelo")
			end
		end
		local c = ctx.dim("Corpo")
		for i = -1, 1 do
			ctx.add("Corpo", V3(0.22, 0.6, 0.22), gelo, V3(i * c.X * 0.3, -c.Y / 2 - 0.2, -c.Z / 2 + 0.1), nil, Enum.Material.Ice, "Pingente")
		end
		fileiraCostas(ctx, 3, 0.8, gelo, Enum.Material.Glass, "CristalCostas", 0.8)
		particulas(ctx, "Corpo", branco, 5, 0.2, V3(0, -1, 0), 0.4)
	end
end

F.Eletrico = function(ctx, e)
	local amarelo, azul = rgb(255, 235, 70), rgb(120, 220, 255)
	local d, t = topoCabeca(ctx)
	if d then
		for _, lado in ipairs({ -1, 1 }) do
			local base = V3(lado * d.X * 0.28, t, 0)
			ctx.add("Cabeca", V3(0.18, 0.6, 0.18), rgb(70, 70, 80), base + V3(0, 0.3, 0), ang(0, 0, lado * -0.25), nil, "Antena")
			ctx.add("Cabeca", V3(0.18, 0.5, 0.18), rgb(70, 70, 80), base + V3(lado * 0.2, 0.75, 0), ang(0, 0, lado * 0.5), nil, "Antena")
			ctx.add("Cabeca", V3(0.35, 0.35, 0.35), amarelo, base + V3(lado * 0.12, 1.05, 0), nil, NEON, "PontaAntena")
		end
	end
	-- raio no peito/lado
	local c = ctx.dim("Corpo")
	local z = deitado(ctx) and 0 or -c.Z / 2 - 0.05
	local x = deitado(ctx) and (c.X / 2 + 0.05) or 0
	for i = 0, 2 do
		local pos = V3(x + (deitado(ctx) and 0 or (i == 1 and 0.15 or -0.1)), c.Y * (0.25 - i * 0.22), z + (deitado(ctx) and (i - 1) * 0.3 or 0))
		ctx.add("Corpo", deitado(ctx) and V3(0.08, 0.35, 0.18) or V3(0.2, 0.35, 0.08), amarelo, pos, ang(0, 0, (i == 1) and 0.6 or -0.6), NEON, "Raio")
	end
	if e >= 3 then
		fileiraCostas(ctx, 4, 0.75, amarelo, NEON, "EspinhoRaio", 0.6)
		ctx.add("Corpo", deitado(ctx) and V3(c.X * 1.08, 0.12, 0.25) or V3(c.X * 1.08, 0.12, c.Z * 1.08), azul, V3(0, c.Y * 0.1, 0), nil, NEON, "AnelEnergia")
		particulas(ctx, "Cabeca", amarelo, 8, 0.12, V3(0, 0, 0), 1)
	end
end

F.Sombra = function(ctx, e)
	local roxo, escuro = rgb(150, 80, 255), rgb(35, 20, 55)
	chifres(ctx, escuro, roxo, 0.6 + e * 0.1, 0.45, nil, NEON, "ChifreSombra")
	particulas(ctx, "Corpo", rgb(90, 50, 140), 4, 0.5, V3(0, 1, 0), 0)
	if e >= 3 then
		fileiraCostas(ctx, 4, 0.7, roxo, NEON, "EspinhoSombra", 0.7)
		-- asinhas de morcego
		local base = costas(ctx, 0.25)
		local c = ctx.dim("Corpo")
		for _, lado in ipairs({ -1, 1 }) do
			local rot = ang(0, lado * 0.3, lado * 0.5)
			ctx.add("Corpo", V3(1.6, 0.9, 0.12), escuro, base + V3(lado * (c.X * 0.25 + 0.8), 0.6, 0.2), rot, nil, "AsaMorcego")
			ctx.add("Corpo", V3(1.7, 0.15, 0.15), roxo, base + V3(lado * (c.X * 0.25 + 0.8), 1.0, 0.2), rot, NEON, "AsaMorcego")
		end
		for _, p in ipairs(ctx.model:GetChildren()) do
			if p.Name == "OlhoE" or p.Name == "OlhoD" then p.Color = rgb(200, 160, 255) end
		end
	end
end

F.Terra = function(ctx, e)
	local pedra, escura = rgb(150, 135, 120), rgb(100, 90, 80)
	for _, o in ipairs(ombros(ctx)) do
		local n, b = o[1], o[2]
		ctx.add(n, V3(b.X * 1.35, 0.45, b.Z * 1.35), pedra, V3(0, b.Y / 2 - 0.05, 0), ang(0, math.rad(15), 0.1), Enum.Material.Slate, "PlacaPedra")
	end
	fileiraCostas(ctx, 2 + e, 0.8, pedra, Enum.Material.Slate, "PlacaPedra", 0.3)
	if e >= 3 then
		chifres(ctx, escura, pedra, 0.85, 0.25, Enum.Material.Slate, Enum.Material.Slate, "ChifrePedra")
		local base = costas(ctx, 0.5)
		for i = -1, 1 do
			ctx.add("Corpo", V3(0.4, 0.9 - math.abs(i) * 0.25, 0.4), rgb(190, 120, 255), base + V3(i * 0.45, 0.5, 0), ang(0, math.rad(45), i * 0.3), Enum.Material.Glass, "Minerio")
		end
	end
end

F.Normal = function(ctx, e)
	local c = ctx.dim("Corpo")
	local pelo = clarear(ctx.cores.corpo, 0.25)
	if not deitado(ctx) then
		ctx.add("Corpo", V3(c.X * 0.5, c.Y * 0.3, 0.3), pelo, V3(0, c.Y * 0.25, -c.Z / 2 - 0.1), nil, Enum.Material.Fabric, "TufoPeito")
	end
	local d, t = topoCabeca(ctx)
	if d then
		for i = -1, 1 do
			ctx.add("Cabeca", V3(0.4, 0.5 + (i == 0 and 0.25 or 0), 0.4), pelo, V3(i * 0.3, t + 0.2, -d.Z * 0.2), ang(0, 0, i * 0.4), Enum.Material.Fabric, "Topete")
		end
	end
end

-- quem voa: penas, crista e asas maiores
local function detalhesVoo(ctx, e)
	local cor = ctx.cores.detalhe
	local d, t = topoCabeca(ctx)
	if d then
		for i = 0, e do
			ctx.add("Cabeca", V3(0.22, 0.9 - i * 0.12, 0.4), (i % 2 == 0) and cor or ctx.cores.extra, V3(0, t + 0.35, -d.Z * 0.15 + i * 0.35), ang(-0.6 - i * 0.15, 0, 0), nil, "CristaPena")
		end
	end
	if ctx.partes.AsaE and ctx.partes.AsaD then
		-- penas compridas na ponta das asas
		for _, n in ipairs({ "AsaE", "AsaD" }) do
			local a = ctx.dim(n)
			local lado = (n == "AsaE") and -1 or 1
			for i = 0, e do
				ctx.add(n, V3(0.45, 0.25, 1.0 + i * 0.3), (i % 2 == 0) and clarear(cor, 0.15) or escurecer(cor, 0.15), V3(lado * (a.X / 2 + 0.1 - i * 0.4), 0, a.Z / 2 + 0.3 + i * 0.1), ang(0, lado * -0.2 * i, 0), nil, "PenaGrande")
			end
		end
	elseif e >= 3 then
		-- asas de penas nas costas
		local base, dir = costas(ctx, 0.25)
		local c = ctx.dim("Corpo")
		for _, lado in ipairs({ -1, 1 }) do
			local rot = ang(0, lado * 0.3, lado * 0.6)
			local centro = base + V3(lado * (c.X * 0.25 + 1.1), (dir == "cima") and 0.8 or 0.9, 0.3)
			ctx.add("Corpo", V3(2.2, 0.8, 0.3), clarear(cor, 0.1), centro, rot, nil, "AsaPena")
			for i = 0, 3 do
				local p = CFrame.new(centro) * rot * CFrame.new(lado * (-0.8 + i * 0.55), -0.6, 0.02)
				ctx.add("Corpo", V3(0.45, 1.0 + i * 0.2, 0.25), (i % 2 == 0) and cor or escurecer(cor, 0.15), p.Position, rot, nil, "Pena")
			end
		end
	end
	if e >= 3 then
		local c = ctx.dim("Corpo")
		for i = -1, 1 do
			ctx.add("Corpo", V3(0.4, 0.18, 1.4), (i == 0) and ctx.cores.extra or cor, V3(i * 0.3, -c.Y * 0.2, c.Z / 2 + 0.6), ang(-0.3, i * 0.3, 0), nil, "PenaCauda")
		end
	end
end

function D.voa(ctx)
	return ctx.spec.locomocao == "voa" or forma(ctx) == "voador"
end

function D.aplicar(ctx, estagio)
	if estagio < 2 then return end
	local el = ctx.spec.elemento
	local f = el and F[el]
	if f then
		local ok, err = pcall(f, ctx, estagio)
		if not ok then warn("[DetalhesElemento] " .. tostring(el) .. ": " .. tostring(err)) end
	end
	if D.voa(ctx) and forma(ctx) ~= "objeto" then
		local ok, err = pcall(detalhesVoo, ctx, estagio)
		if not ok then warn("[DetalhesElemento] voo: " .. tostring(err)) end
	end
end

return D
