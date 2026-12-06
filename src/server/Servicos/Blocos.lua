-- Blocos.lua — chão das ilhas feito de BLOCOS quadrados (estilo cubinhos) que os jogadores podem quebrar.
--
-- Como funciona:
--   1) Enquanto o mapa é gerado, o Mapa chama Blocos:FillCylinder / FillBall / FillBlock
--      (mesmos parâmetros do Terrain). Nada aparece ainda: só guardamos, para cada coluna
--      de 4x4 studs, a altura do topo, a base e o material.
--   2) No fim, Blocos.materializar() junta colunas vizinhas iguais em peças maiores
--      (no máximo 4x4 blocos = 16x16 studs) e cria as Parts dentro de workspace.Mapa.Chao.Blocos.
--   3) Com o Pincel o jogador PINTA o bloco de cima (clique) ou QUEBRA 1 bloco por vez
--      (modo quebrar, tecla G): a coluna desce 4 studs. A tinta fica até o servidor reiniciar.
--      O bloco volta sozinho depois de Config.BLOCOS.VOLTA_SEGUNDOS.
--      Praças, arenas, portos, castelos etc. são protegidos (não quebram).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Ilhas = require(Shared.Ilhas)
local Identidade = require(Shared.IdentidadeIlhas)

local Blocos = {}

local B = (Config.BLOCOS and Config.BLOCOS.TAMANHO) or 8 -- largura do bloco (studs)
local H = (Config.BLOCOS and Config.BLOCOS.ALTURA) or 4 -- altura de cada degrau (dá para subir pulando)
local TILE = (Config.BLOCOS and Config.BLOCOS.JUNTAR) or 4 -- peças juntam no máximo TILE x TILE blocos
local M = Enum.Material
local CFG = Config.BLOCOS or {}
local VOLTA = CFG.VOLTA_SEGUNDOS or 90
local FUNDO_MAX = CFG.FUNDO_MAX or 3 -- quantos blocos dá para cavar abaixo do chão original
local ALCANCE = CFG.ALCANCE or 22

-- grade[chave] = { ix, iz, top, base, mat, cor, ref, prot, agua, orig, qt, qb, rect }
Blocos.LARGURA, Blocos.ALTURA = B, H
local grade = {}
Blocos.grade = grade
Blocos.referencia = 6 -- os topos ficam em ref + k*4 (no planeta o platô é Y=6)
Blocos.pronto = false

local pastaBlocos
local rects = {} -- [Part] = rect
local OFF = 60000
local function chave(ix, iz) return (ix + OFF) * 200000 + (iz + OFF) end
local function celIdx(v) return math.floor(v / B) end
local function centro(i) return i * B + B / 2 end

local function quant(y, ref)
	return ref + math.floor((y - ref) / H + 0.5) * H
end

---------------------------------------------------------------------
-- CORES DOS MATERIAIS (as Parts usam a cor; o material dá a textura)
---------------------------------------------------------------------
local CORES = {
	Grass = Color3.fromRGB(95, 185, 70), LeafyGrass = Color3.fromRGB(70, 150, 55), Sand = Color3.fromRGB(240, 215, 150),
	Mud = Color3.fromRGB(95, 80, 55), Snow = Color3.fromRGB(240, 248, 255), Basalt = Color3.fromRGB(55, 45, 50),
	CrackedLava = Color3.fromRGB(255, 90, 30), Slate = Color3.fromRGB(70, 60, 90), Cobblestone = Color3.fromRGB(165, 155, 145),
	Ground = Color3.fromRGB(120, 85, 55), Sandstone = Color3.fromRGB(215, 160, 100), Glacier = Color3.fromRGB(170, 220, 245),
	Salt = Color3.fromRGB(255, 195, 220), Limestone = Color3.fromRGB(230, 190, 130), Brick = Color3.fromRGB(115, 65, 40),
	Rock = Color3.fromRGB(125, 125, 135), Ice = Color3.fromRGB(175, 225, 255), Pavement = Color3.fromRGB(110, 110, 120),
	Concrete = Color3.fromRGB(150, 150, 160), Asphalt = Color3.fromRGB(70, 70, 78), Glass = Color3.fromRGB(60, 25, 95),
	Cloud = Color3.fromRGB(250, 250, 255),
}
Blocos.CORES = CORES
-- materiais de "solo": em cima uma placa colorida (grama/neve/glacê) e embaixo terra
local SOLO = { Grass = M.Ground, LeafyGrass = M.Ground, Snow = M.Ground, Salt = M.Brick }
local MAT_PART = { Cloud = M.SmoothPlastic, Water = M.Sand, Air = M.SmoothPlastic }

local function matParte(mat)
	return MAT_PART[mat.Name] or mat
end

local function hash(a, b)
	local h = math.sin(a * 12.9898 + b * 78.233) * 43758.5453
	return h - math.floor(h)
end

-- cor do material na ilha onde o bloco está (cada ilha tem a sua paleta)
local function corDaIlha(nome, ix, iz, y)
	if not y then return nil end
	local ilha = Ilhas.naPosicao(Vector3.new(ix * B, y, iz * B))
	return ilha and Identidade.cor(ilha.id, nome) or nil
end

local function corDe(mat, cor, ix, iz, y)
	local base = cor or corDaIlha(mat.Name, ix, iz, y) or CORES[mat.Name] or Color3.fromRGB(160, 160, 160)
	-- cada pedaço 4x4 tem um tom um pouquinho diferente: dá o visual de "blocos"
	local v = hash(math.floor(ix / TILE), math.floor(iz / TILE))
	local f = (v - 0.5) * 0.12
	if f > 0 then return base:Lerp(Color3.new(1, 1, 1), f) end
	return base:Lerp(Color3.new(0, 0, 0), -f)
end

---------------------------------------------------------------------
-- ESCREVER NA GRADE (mesma "cara" do Terrain)
---------------------------------------------------------------------
local function aplicar(ix, iz, baixo, alto, mat, cor)
	local k = chave(ix, iz)
	local c = grade[k]
	if mat == M.Air then
		if c and c.top > baixo then
			if c.base >= baixo - 0.01 and alto >= c.top then
				grade[k] = nil
			elseif c.base < baixo then
				c.top = baixo
			end
		end
		return
	end
	if mat == M.Water then
		if not c then
			c = { ix = ix, iz = iz, top = baixo, base = baixo - H, mat = M.Sand, ref = Blocos.referencia }
			grade[k] = c
		elseif c.top > baixo then
			c.top = baixo
			c.mat = M.Sand
			c.cor = nil
		end
		c.agua = math.max(c.agua or -math.huge, alto)
		return
	end
	if not c then
		grade[k] = { ix = ix, iz = iz, top = alto, base = baixo, mat = mat, cor = cor, ref = Blocos.referencia }
		return
	end
	if alto >= c.top - 0.5 then
		c.top = math.max(c.top, alto)
		c.mat = mat
		c.cor = cor
		if c.agua and alto >= c.agua then c.agua = nil end
	end
	if baixo < c.base then c.base = baixo end
end

local function caixa(x0, x1, z0, z1, fn)
	for ix = celIdx(x0), celIdx(x1) do
		local x = centro(ix)
		for iz = celIdx(z0), celIdx(z1) do
			fn(ix, iz, x, centro(iz))
		end
	end
end

function Blocos:FillCylinder(cf, altura, raio, mat, cor)
	local p = cf.Position
	local baixo, alto = p.Y - altura / 2, p.Y + altura / 2
	local r2 = raio * raio
	caixa(p.X - raio, p.X + raio, p.Z - raio, p.Z + raio, function(ix, iz, x, z)
		local dx, dz = x - p.X, z - p.Z
		if dx * dx + dz * dz <= r2 then aplicar(ix, iz, baixo, alto, mat, cor) end
	end)
end

function Blocos:FillBall(pos, raio, mat, cor)
	local r2 = raio * raio
	caixa(pos.X - raio, pos.X + raio, pos.Z - raio, pos.Z + raio, function(ix, iz, x, z)
		local dx, dz = x - pos.X, z - pos.Z
		local d2 = dx * dx + dz * dz
		if d2 <= r2 then
			local h = math.sqrt(r2 - d2)
			aplicar(ix, iz, pos.Y - h, pos.Y + h, mat, cor)
		end
	end)
end

function Blocos:FillBlock(cf, tam, mat, cor)
	local p = cf.Position
	local meio = math.sqrt(tam.X * tam.X + tam.Z * tam.Z) / 2
	local baixo, alto = p.Y - tam.Y / 2, p.Y + tam.Y / 2
	caixa(p.X - meio, p.X + meio, p.Z - meio, p.Z + meio, function(ix, iz, x, z)
		local l = cf:PointToObjectSpace(Vector3.new(x, p.Y, z))
		if math.abs(l.X) <= tam.X / 2 and math.abs(l.Z) <= tam.Z / 2 then
			aplicar(ix, iz, baixo, alto, mat, cor)
		end
	end)
end

-- "barriga" de ilha flutuante: aprofunda a base das colunas que já existem (degraus por baixo)
function Blocos:Barriga(pos, raio, fundo)
	local r2 = raio * raio
	caixa(pos.X - raio, pos.X + raio, pos.Z - raio, pos.Z + raio, function(ix, iz, x, z)
		local c = grade[chave(ix, iz)]
		local dx, dz = x - pos.X, z - pos.Z
		local d2 = dx * dx + dz * dz
		if c and d2 <= r2 then
			local b = pos.Y - fundo * math.sqrt(1 - d2 / r2)
			if b < c.base then c.base = b end
		end
	end)
end

-- marca uma área redonda como protegida (não quebra)
function Blocos.proteger(x, z, raio)
	local r2 = raio * raio
	Blocos._zonas = Blocos._zonas or {}
	table.insert(Blocos._zonas, { x = x, z = z, r2 = r2 })
	caixa(x - raio, x + raio, z - raio, z + raio, function(ix, iz, cx, cz)
		local c = grade[chave(ix, iz)]
		if c and (cx - x) ^ 2 + (cz - z) ^ 2 <= r2 then c.prot = true end
	end)
end

-- altura (já em degraus) e material do topo numa posição; nil se não tem bloco
function Blocos.altura(x, z)
	local c = grade[chave(celIdx(x), celIdx(z))]
	if not c then return nil end
	local y = c.qt or quant(c.top, c.ref)
	if c.agua and c.agua > y then return c.agua, M.Water end
	return y, c.mat
end

---------------------------------------------------------------------
-- CRIAR AS PARTS
---------------------------------------------------------------------
local function novaParte(tam, cf, cor, mat, nome)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat
	p.Name = nome
	-- DESEMPENHO: o chão não precisa avisar "encostou" (Touched) e não faz sombra embaixo da terra
	p.CanTouch = false
	if nome == "Bloco" then p.CastShadow = false end
	p.Parent = pastaBlocos
	return p
end

-- rect = { x0, x1, z0, z1, qt, qb, mat, cor, cavado }
local function construir(r)
	local w, d = (r.x1 - r.x0 + 1) * B, (r.z1 - r.z0 + 1) * B
	local cx, cz = r.x0 * B + w / 2, r.z0 * B + d / 2
	local h = r.qt - r.qb
	local corTopo = corDe(r.mat, r.pint or r.cor, r.x0, r.z0, r.qt)
	local solo = (not r.cavado) and SOLO[r.mat.Name]
	r.partes = {}
	if solo and h > 1.5 then
		local placa = 1.2
		local corpo = novaParte(Vector3.new(w, h - placa, d), CFrame.new(cx, r.qb + (h - placa) / 2, cz),
			corDe(solo, r.mat == M.Salt and Color3.fromRGB(120, 70, 45) or nil, r.x0, r.z0, r.qt), solo, "Bloco")
		local topo = novaParte(Vector3.new(w, placa, d), CFrame.new(cx, r.qt - placa / 2, cz), corTopo, matParte(r.mat), "BlocoTopo")
		r.partes = { corpo, topo }
	else
		local mat = r.cavado and (SOLO[r.mat.Name] or r.mat) or r.mat
		local cor = (r.cavado and not r.pint) and corDe(mat, (r.mat == M.Salt) and Color3.fromRGB(120, 70, 45) or nil, r.x0, r.z0, r.qt) or corTopo
		if r.pint then mat = M.SmoothPlastic end
		r.partes = { novaParte(Vector3.new(w, h, d), CFrame.new(cx, r.qb + h / 2, cz), cor, matParte(mat), "Bloco") }
	end
	for _, p in ipairs(r.partes) do rects[p] = r end
	for ix = r.x0, r.x1 do
		for iz = r.z0, r.z1 do
			local c = grade[chave(ix, iz)]
			if c then c.rect = r end
		end
	end
	return r
end

local function destruir(r)
	for _, p in ipairs(r.partes or {}) do
		rects[p] = nil
		p:Destroy()
	end
	r.partes = {}
end

local function mesmaColuna(a, b)
	return b and a.qt == b.qt and a.qb == b.qb and a.mat == b.mat and a.cor == b.cor and a.pint == b.pint and (a.qt < (a.orig or a.qt)) == (b.qt < (b.orig or b.qt))
end

-- junta as colunas de um pedaço TILE x TILE em retângulos (guloso)
local function juntarTile(tx, tz, feitos)
	for ix = tx, tx + TILE - 1 do
		for iz = tz, tz + TILE - 1 do
			local k = chave(ix, iz)
			local c = grade[k]
			if c and not feitos[k] then
				-- cresce em Z
				local z1 = iz
				while z1 + 1 < tz + TILE do
					local k2 = chave(ix, z1 + 1)
					if feitos[k2] or not mesmaColuna(c, grade[k2]) then break end
					z1 += 1
				end
				-- cresce em X enquanto a faixa inteira for igual
				local x1 = ix
				while x1 + 1 < tx + TILE do
					local ok = true
					for z = iz, z1 do
						local k3 = chave(x1 + 1, z)
						if feitos[k3] or not mesmaColuna(c, grade[k3]) then ok = false break end
					end
					if not ok then break end
					x1 += 1
				end
				for x = ix, x1 do
					for z = iz, z1 do feitos[chave(x, z)] = true end
				end
				construir({ x0 = ix, x1 = x1, z0 = iz, z1 = z1, qt = c.qt, qb = c.qb, mat = c.mat, cor = c.cor, pint = c.pint, cavado = c.qt < (c.orig or c.qt) })
			end
		end
	end
end

-- só para as prévias fora do Studio: começa uma grade nova
function Blocos._reiniciar()
	for k in pairs(grade) do grade[k] = nil end
	for k in pairs(rects) do rects[k] = nil end
	Blocos._zonas = {}
	Blocos.pronto = false
	Blocos.referencia = 6
end

-- aoProgresso(fração 0..1) é opcional: avisa a tela de carregamento
function Blocos.materializar(pastaPai, aoProgresso)
	pastaBlocos = Instance.new("Folder")
	pastaBlocos.Name = "Blocos"
	pastaBlocos.Parent = pastaPai
	Blocos.pasta = pastaBlocos
	-- arredonda alturas para degraus de 4 studs
	local tiles = {}
	for k, c in pairs(grade) do
		if c.ref == 6 and quant(c.top, c.ref) < -6 and not c.agua then grade[k] = nil end
	end
	for _, c in pairs(grade) do
		c.qt = quant(c.top, c.ref)
		if c.ref == 6 then
			-- ilhas do planeta: todas as colunas começam no fundo do mar (assim as vizinhas juntam)
			c.qb = math.min(-30, c.qt - H)
		else
			-- ilhas flutuantes: a barriga desce em degraus de 3 blocos (junta mais peças)
			c.qb = math.min(c.ref + math.floor((c.base - c.ref) / (H * 3)) * H * 3, c.qt - H)
		end
		c.orig = c.qt
		tiles[chave(math.floor(c.ix / TILE), math.floor(c.iz / TILE))] = { math.floor(c.ix / TILE) * TILE, math.floor(c.iz / TILE) * TILE }
	end
	for _, z in ipairs(Blocos._zonas or {}) do
		caixa(z.x - math.sqrt(z.r2), z.x + math.sqrt(z.r2), z.z - math.sqrt(z.r2), z.z + math.sqrt(z.r2), function(ix, iz, cx, cz)
			local c = grade[chave(ix, iz)]
			if c and (cx - z.x) ^ 2 + (cz - z.z) ^ 2 <= z.r2 then c.prot = true end
		end)
	end
	local feitos = {}
	local n, totalTiles = 0, 0
	for _ in pairs(tiles) do totalTiles += 1 end
	for _, t in pairs(tiles) do
		juntarTile(t[1], t[2], feitos)
		n += 1
		if n % 400 == 0 then
			if aoProgresso then pcall(aoProgresso, n / math.max(totalTiles, 1)) end
			task.wait()
		end
	end
	if aoProgresso then pcall(aoProgresso, 1) end
	-- água dos lagos e poças (Terrain, alinhado com os blocos)
	local terrain = workspace.Terrain
	for _, c in pairs(grade) do
		if c.agua and c.agua > c.qt then
			terrain:FillBlock(CFrame.new(centro(c.ix), (c.qt + c.agua) / 2, centro(c.iz)), Vector3.new(B, c.agua - c.qt, B), M.Water)
		end
	end
	local total, celulas, umas = 0, 0, 0
	local vistos = {}
	for _, r in pairs(rects) do
		total += 1
		if not vistos[r] then
			vistos[r] = true
			if r.x0 == r.x1 and r.z0 == r.z1 then umas += 1 end
		end
	end
	for _ in pairs(grade) do celulas += 1 end
	Blocos.estatisticas = { pecas = total, celulas = celulas, sozinhas = umas }
	Blocos.pronto = true
	return total
end

---------------------------------------------------------------------
-- QUEBRAR / VOLTAR
---------------------------------------------------------------------
-- tira a coluna (ix, iz) do retângulo dela, refazendo o resto em até 4 pedaços
local function separar(c)
	local r = c.rect
	if not r then return end
	destruir(r)
	local function sub(x0, x1, z0, z1)
		if x0 <= x1 and z0 <= z1 then
			construir({ x0 = x0, x1 = x1, z0 = z0, z1 = z1, qt = r.qt, qb = r.qb, mat = r.mat, cor = r.cor, pint = r.pint, cavado = r.cavado })
		end
	end
	sub(r.x0, c.ix - 1, r.z0, r.z1)
	sub(c.ix + 1, r.x1, r.z0, r.z1)
	sub(c.ix, c.ix, r.z0, c.iz - 1)
	sub(c.ix, c.ix, c.iz + 1, r.z1)
	c.rect = nil
end

local function refazerColuna(c)
	if c.rect then destruir(c.rect) end
	c.rect = nil
	if c.qt > c.qb then
		construir({ x0 = c.ix, x1 = c.ix, z0 = c.iz, z1 = c.iz, qt = c.qt, qb = c.qb, mat = c.mat, cor = c.cor, pint = c.pint, cavado = c.qt < c.orig })
	end
end

local fila = {} -- colunas cavadas esperando voltar

-- DESEMPENHO: quebrar/pintar separa as peças grandes em pedacinhos. Alguns segundos depois
-- o pedaço (TILE x TILE) é refeito juntando de novo as colunas iguais (menos peças no jogo).
local paraJuntar = {} -- [chave do tile] = { tx, tz, quando }
local function marcarJuntar(c)
	local tx, tz = math.floor(c.ix / TILE) * TILE, math.floor(c.iz / TILE) * TILE
	paraJuntar[chave(tx, tz)] = { tx, tz, os.clock() + 4 }
end
local function reagrupar(tx, tz)
	local vistos = {}
	for ix = tx, tx + TILE - 1 do
		for iz = tz, tz + TILE - 1 do
			local c = grade[chave(ix, iz)]
			if c then
				if c.rect and not vistos[c.rect] then
					vistos[c.rect] = true
					destruir(c.rect)
				end
				c.rect = nil
			end
		end
	end
	juntarTile(tx, tz, {})
end

-- limite de blocos pintados no servidor: os mais antigos voltam à cor original
local MAX_PINTADOS = CFG.MAX_PINTADOS or 2500
local pintados = {} -- fila (mais antigo primeiro)
local inicioPint = 1

function Blocos.podeQuebrar(c)
	if not c or c.prot then return false end
	if c.agua then return false end
	if c.qt - H < c.orig - FUNDO_MAX * H then return false end
	if c.qt - H <= c.qb then return false end
	if c.qt - H < 2 and c.ref <= 6 then return false end -- não cava abaixo do mar
	return true
end

-- quebra o bloco de cima da coluna que contém a posição; devolve a posição do bloco quebrado
function Blocos.quebrarEm(pos)
	local c = grade[chave(celIdx(pos.X), celIdx(pos.Z))]
	if not Blocos.podeQuebrar(c) then return nil end
	local antes = c.qt
	separar(c)
	c.qt -= H
	refazerColuna(c)
	fila[c] = os.clock() + VOLTA
	marcarJuntar(c)
	return Vector3.new(centro(c.ix), antes - H / 2, centro(c.iz)), c.mat
end

-- pinta a coluna que contém a posição (cor = nil volta a cor original); devolve o centro do topo
function Blocos.pintarEm(pos, cor)
	local c = grade[chave(celIdx(pos.X), celIdx(pos.Z))]
	if not c or c.agua or c.qt <= c.qb then return nil end
	if c.pint == cor then return nil end
	separar(c)
	c.pint = cor
	refazerColuna(c)
	marcarJuntar(c)
	if cor then
		table.insert(pintados, c)
		-- passou do limite: a tinta mais antiga sai
		while #pintados - inicioPint + 1 > MAX_PINTADOS do
			local velho = pintados[inicioPint]
			pintados[inicioPint] = nil
			inicioPint += 1
			if velho and velho.pint and velho ~= c then
				separar(velho)
				velho.pint = nil
				refazerColuna(velho)
				marcarJuntar(velho)
			end
		end
	end
	return Vector3.new(centro(c.ix), c.qt, centro(c.iz))
end

function Blocos.parteEhBloco(p)
	return rects[p] ~= nil
end

local function voltarBlocos()
	local agora = os.clock()
	for c, quando in pairs(fila) do
		if agora >= quando then
			-- só volta se ninguém estiver em pé no buraco
			local livre = true
			local pos = Vector3.new(centro(c.ix), c.qt + H / 2, centro(c.iz))
			for _, pl in ipairs(Players:GetPlayers()) do
				local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if hrp and math.abs(hrp.Position.X - pos.X) < B and math.abs(hrp.Position.Z - pos.Z) < B and math.abs(hrp.Position.Y - pos.Y) < 6 then
					livre = false
				end
			end
			if livre then
				c.qt = math.min(c.orig, c.qt + H)
				refazerColuna(c)
				marcarJuntar(c)
				if c.qt >= c.orig then fila[c] = nil else fila[c] = agora + 2 end
			else
				fila[c] = agora + 3
			end
		end
	end
end

function Blocos.iniciar()
	local ultimo = {}
	Net.get("QuebrarBloco").OnServerEvent:Connect(function(player, parte, pos, normal)
		if not Blocos.pronto then return end
		if typeof(parte) ~= "Instance" or typeof(pos) ~= "Vector3" or typeof(normal) ~= "Vector3" then return end
		if not rects[parte] then return end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp or not char:FindFirstChild("Pincel") then return end
		if (hrp.Position - pos).Magnitude > ALCANCE then return end
		local agora = os.clock()
		-- poder Quebra-Tudo (monstro de Terra): bate mais rápido e quebra os vizinhos juntos
		local ateQT = player:GetAttribute("Poder_QuebraTudo")
		local quebraTudo = type(ateQT) == "number" and ateQT > workspace:GetServerTimeNow()
		local intervalo = (CFG.INTERVALO or 0.22) * (quebraTudo and 0.55 or 1)
		if ultimo[player] and agora - ultimo[player] < intervalo then return end
		ultimo[player] = agora
		-- o bloco atingido é o que fica "para dentro" da face clicada
		local dentro = pos - (normal.Magnitude > 0.1 and normal.Unit or Vector3.yAxis) * 0.5
		local alvos = { dentro }
		if quebraTudo then
			local forca = player:GetAttribute("PoderForca_QuebraTudo") or 1
			-- estágio 1: cruz (5 blocos) · estágio 2 e 3: quadrado 3x3 (9 blocos)
			for dx = -1, 1 do
				for dz = -1, 1 do
					if (dx ~= 0 or dz ~= 0) and (forca > 1.2 or dx == 0 or dz == 0) then
						table.insert(alvos, dentro + Vector3.new(dx * B, 0, dz * B))
					end
				end
			end
		end
		for _, alvo in ipairs(alvos) do
			local onde, mat = Blocos.quebrarEm(alvo)
			if onde then
				Net.get("BlocoQuebrado"):FireAllClients(onde, mat and (CORES[mat.Name] or Color3.new(0.6, 0.6, 0.6)) or nil)
			end
		end
	end)
	-- PINCEL: pinta o bloco de cima da coluna (indice 0 = borracha, volta a cor original)
	local ultimoPintar = {}
	Net.get("PintarBloco").OnServerEvent:Connect(function(player, parte, pos, normal, indice)
		if not Blocos.pronto then return end
		if typeof(parte) ~= "Instance" or typeof(pos) ~= "Vector3" or typeof(normal) ~= "Vector3" or type(indice) ~= "number" then return end
		if not rects[parte] then return end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp or not char:FindFirstChild("Pincel") then return end
		if (hrp.Position - pos).Magnitude > ALCANCE then return end
		local agora = os.clock()
		if ultimoPintar[player] and agora - ultimoPintar[player] < (CFG.INTERVALO_PINTAR or 0.12) then return end
		ultimoPintar[player] = agora
		local cor
		if indice ~= 0 then
			local op = Config.CORES_PINCEL and Config.CORES_PINCEL[math.floor(indice)]
			if not op then return end
			cor = op.cor
		end
		local dentro = pos - (normal.Magnitude > 0.1 and normal.Unit or Vector3.yAxis) * 0.5
		local onde = Blocos.pintarEm(dentro, cor)
		if onde then
			Net.get("BlocoPintado"):FireAllClients(onde, cor or Color3.new(1, 1, 1), player.UserId)
		end
	end)
	Players.PlayerRemoving:Connect(function(pl) ultimo[pl] = nil; ultimoPintar[pl] = nil end)

	-- Pincel na mochila de todo mundo (tira a Picareta antiga se ainda existir)
	local SP = game:GetService("StarterPack")
	local velha = SP:FindFirstChild("Picareta")
	if velha then velha:Destroy() end
	local pincel = Blocos.criarPincel()
	pincel.Parent = SP
	for _, pl in ipairs(Players:GetPlayers()) do
		local bp = pl:FindFirstChildOfClass("Backpack")
		if bp then
			local v = bp:FindFirstChild("Picareta")
			if v then v:Destroy() end
			if not bp:FindFirstChild("Pincel") then pincel:Clone().Parent = bp end
		end
	end

	task.spawn(function()
		while true do
			task.wait(1)
			voltarBlocos()
			-- junta de novo os pedaços que ficaram parados alguns segundos (no máximo 30 por segundo)
			local agora, feitos = os.clock(), 0
			for k, t in pairs(paraJuntar) do
				if agora >= t[3] then
					paraJuntar[k] = nil
					local ok, err = pcall(reagrupar, t[1], t[2])
					if not ok then warn("[Blocos] reagrupar: " .. tostring(err)) end
					feitos += 1
					if feitos >= 30 then break end
				end
			end
		end
	end)
end

-- PINCEL quadradão: cabo de madeira, anel de metal e cerdas com tinta na ponta.
-- A ponta "Tinta" muda de cor no cliente quando o jogador escolhe outra cor.
function Blocos.criarPincel()
	local tool = Instance.new("Tool")
	tool.Name = "Pincel"
	tool.ToolTip = "Clique: pinta o bloco  •  G: quebrar"
	tool.CanBeDropped = false
	tool.Grip = CFrame.new(0, -1.2, 0) * CFrame.Angles(0, math.rad(90), 0)
	local cabo = Instance.new("Part")
	cabo.Name = "Handle"
	cabo.Size = Vector3.new(0.45, 3, 0.45)
	cabo.CFrame = CFrame.new()
	cabo.Color = Color3.fromRGB(190, 130, 70)
	cabo.Material = M.Wood
	cabo.CanCollide = false
	cabo.Massless = true
	cabo.Parent = tool
	local function peca(nome, tam, off, cor, mat)
		local p = Instance.new("Part")
		p.Name = nome
		p.Size = tam
		p.CFrame = cabo.CFrame * off
		p.Color = cor
		p.Material = mat
		p.CanCollide = false
		p.Massless = true
		local w = Instance.new("WeldConstraint")
		w.Part0 = cabo
		w.Part1 = p
		w.Parent = p
		p.Parent = tool
		return p
	end
	peca("Ponteira", Vector3.new(0.5, 0.3, 0.5), CFrame.new(0, -1.55, 0), Color3.fromRGB(240, 70, 70), M.SmoothPlastic)
	peca("Anel", Vector3.new(0.75, 0.7, 0.5), CFrame.new(0, 1.8, 0), Color3.fromRGB(200, 205, 215), M.Metal)
	peca("Cerdas", Vector3.new(0.85, 0.7, 0.42), CFrame.new(0, 2.45, 0), Color3.fromRGB(245, 225, 170), M.Fabric)
	peca("Tinta", Vector3.new(0.88, 0.45, 0.45), CFrame.new(0, 2.95, 0), Config.CORES_PINCEL and Config.CORES_PINCEL[1].cor or Color3.fromRGB(240, 70, 70), M.SmoothPlastic)
	return tool
end

return Blocos
