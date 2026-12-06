-- Selvagens.lua — monstros selvagens andando pelas ilhas (para capturar)
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ilhas = require(Shared.Ilhas)
local Monstros = require(Shared.MonstrosAdapter)
local Mapa = require(script.Parent.Mapa)

local Selvagens = {}
local MAX_POR_ILHA = 12
local VIDA_MAXIMA = 240 -- segundos até sumir sozinho
-- DESEMPENHO: só existem monstros nas ilhas que têm jogador perto.
-- Ilha sem ninguém por TEMPO_SEM_JOGADOR segundos perde os monstros (o servidor não fica mexendo neles à toa).
local DISTANCIA_JOGADOR = 450 -- studs além da borda da ilha
local TEMPO_SEM_JOGADOR = 45
local ultimoJogador = {} -- [ilhaId] = os.clock() da última vez que alguém estava perto
local pasta
local porIlha = {}

local function etiqueta(m, info, nivel, brilhante)
	local raiz = m.PrimaryPart
	local bb = Instance.new("BillboardGui")
	bb.Name = "Etiqueta"
	bb.Size = UDim2.fromOffset(200, 52)
	bb.StudsOffset = Vector3.new(0, (m:GetAttribute("Altura") or 8) - raiz.Size.Y / 2 + 2.5, 0)
	bb.MaxDistance = 90
	bb.LightInfluence = 0
	local nome = Instance.new("TextLabel")
	nome.Size = UDim2.fromScale(1, 0.55)
	nome.BackgroundTransparency = 1
	nome.Font = Enum.Font.FredokaOne
	nome.TextScaled = true
	nome.Text = (brilhante and "✨ " or "") .. Monstros.nome(info.id, Monstros.estagioPorNivel(nivel))
	nome.TextColor3 = brilhante and Color3.fromRGB(255, 230, 100) or Color3.new(1, 1, 1)
	nome.TextStrokeTransparency = 0
	nome.Parent = bb
	local rar = Instance.new("TextLabel")
	rar.Size = UDim2.fromScale(1, 0.45)
	rar.Position = UDim2.fromScale(0, 0.55)
	rar.BackgroundTransparency = 1
	rar.Font = Enum.Font.FredokaOne
	rar.TextScaled = true
	local el = Config.ELEMENTOS[info.elemento]
	rar.Text = ("%s %s · Nv. %d"):format(el and el.icone or "", Config.RARIDADES[info.raridade].nome, nivel)
	rar.TextColor3 = Config.RARIDADES[info.raridade].cor
	rar.TextStrokeTransparency = 0
	rar.Parent = bb
	bb.Parent = raiz
end

local function andar(m, ilha)
	local raiz = m.PrimaryPart
	local nascimento = os.clock()
	while m.Parent and os.clock() - nascimento < VIDA_MAXIMA do
		task.wait(math.random(25, 60) / 10)
		if not m.Parent then return end
		if m:GetAttribute("EmCaptura") then
			repeat task.wait(0.5) until not m.Parent or not m:GetAttribute("EmCaptura")
			if not m.Parent then return end
		end
		local atual = m:GetPivot()
		local destinoX = atual.X + math.random(-18, 18)
		local destinoZ = atual.Z + math.random(-18, 18)
		local dx, dz = destinoX - ilha.centro.X, destinoZ - ilha.centro.Z
		if dx * dx + dz * dz < (ilha.raio * 0.85) ^ 2 then
			local y, mat = Mapa.chao(destinoX, destinoZ, ilha.flutuante and ilha.centro.Y + 40 or 300)
			-- nas ilhas flutuantes não deixa "cair" para a ilha lá embaixo
			local alturaOk = y and (not ilha.flutuante or y > ilha.centro.Y - 30)
			if alturaOk and mat ~= Enum.Material.Water then
				local alvo = Vector3.new(destinoX, y, destinoZ)
				local olhar = CFrame.lookAt(atual.Position, Vector3.new(alvo.X, atual.Y, alvo.Z))
				-- vira para o destino e anda (as pernas/asas são animadas no cliente pelo MonsterAnimator)
				m:SetAttribute("AnimState", "Walk")
				local deslocAltura = m:GetAttribute("AjusteY") or 0
				local fimPos = Vector3.new(alvo.X, alvo.Y + deslocAltura, alvo.Z)
				local giro = TweenService:Create(raiz, TweenInfo.new(0.25), { CFrame = CFrame.lookAt(raiz.Position, Vector3.new(fimPos.X, raiz.Position.Y, fimPos.Z)) })
				giro:Play(); giro.Completed:Wait()
				if not m.Parent then return end
				local dist = (fimPos - raiz.Position).Magnitude
				local anda = TweenService:Create(raiz, TweenInfo.new(dist / 7, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(fimPos, fimPos + olhar.LookVector) })
				anda:Play()
				while anda.PlaybackState == Enum.PlaybackState.Playing do
					if not m.Parent then return end
					if m:GetAttribute("EmCaptura") then anda:Cancel() break end
					task.wait(0.1)
				end
				if m.Parent then m:SetAttribute("AnimState", "Idle") end
			end
		end
	end
	if m.Parent and not m:GetAttribute("EmCaptura") then
		Selvagens.remover(m, true)
	end
end

function Selvagens.remover(m, efeito)
	if not m or not m.Parent then return end
	local ilha = m:GetAttribute("Ilha")
	if efeito and m.PrimaryPart then
		local poof = Instance.new("Part")
		poof.Anchored = true
		poof.CanCollide = false
		poof.Transparency = 1
		poof.CFrame = m.PrimaryPart.CFrame
		poof.Parent = workspace
		local pe = Instance.new("ParticleEmitter")
		pe.Rate = 0
		pe.Speed = NumberRange.new(6, 12)
		pe.Lifetime = NumberRange.new(0.4, 0.8)
		pe.Size = NumberSequence.new(2, 0)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = poof
		pe:Emit(25)
		game:GetService("Debris"):AddItem(poof, 1.5)
	end
	if ilha and porIlha[ilha] then porIlha[ilha][m] = nil end
	m:Destroy()
end

local function contar(ilha)
	local n = 0
	for m in pairs(porIlha[ilha.id]) do
		if m.Parent then n += 1 else porIlha[ilha.id][m] = nil end
	end
	return n
end

local function nascer(ilha)
	local pos = Mapa.pontoAleatorio(ilha, 0.3, 0.85)
	if not pos then return end
	local id = Monstros.sortearSpawn(ilha.id)
	local info = Monstros.info(id)
	local nivel = Monstros.nivelSelvagem(ilha.id)
	local brilhante = Monstros.brilhante(1)
	local estagio = Monstros.estagioPorNivel(nivel)
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local ok, m = pcall(Monstros.construir, id, estagio, cf, { brilhante = brilhante })
	if not ok or not m then
		warn("[Selvagens] falha ao construir " .. tostring(id) .. ": " .. tostring(m))
		return
	end
	m.Name = "Selvagem_" .. id
	m:SetAttribute("AjusteY", m.PrimaryPart.Position.Y - pos.Y)
	m:SetAttribute("Selvagem", true)
	m:SetAttribute("Especie", id)
	m:SetAttribute("Nivel", nivel)
	m:SetAttribute("Brilhante", brilhante)
	m:SetAttribute("Ilha", ilha.id)
	m:SetAttribute("Raridade", info.raridade)
	m:SetAttribute("AnimState", "Idle")
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then p.CanQuery = true end
	end
	etiqueta(m, info, nivel, brilhante)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Capturar"
	pp.ObjectText = Monstros.nome(id, estagio)
	pp.MaxActivationDistance = Config.CAPTURA_DISTANCIA
	pp.RequiresLineOfSight = false
	pp.KeyboardKeyCode = Enum.KeyCode.E
	pp:SetAttribute("Acao", "Capturar")
	pp.Parent = m.PrimaryPart
	m.Parent = pasta
	CollectionService:AddTag(m, "Selvagem")
	porIlha[ilha.id][m] = true
	task.spawn(andar, m, ilha)
end

local function temJogadorPerto(ilha)
	for _, pl in ipairs(Players:GetPlayers()) do
		local char = pl.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			local d = hrp.Position - ilha.centro
			local lim = ilha.raio + DISTANCIA_JOGADOR
			if d.X * d.X + d.Z * d.Z < lim * lim and math.abs(d.Y) < 600 then return true end
		end
	end
	return false
end

local function limparIlha(ilha)
	for m in pairs(porIlha[ilha.id]) do
		if m.Parent and not m:GetAttribute("EmCaptura") then Selvagens.remover(m, false) end
	end
end

function Selvagens.iniciar()
	pasta = Instance.new("Folder")
	pasta.Name = "Selvagens"
	pasta.Parent = workspace
	for _, ilha in ipairs(Ilhas.lista) do porIlha[ilha.id] = {} end
	task.spawn(function()
		Mapa.esperarPronto()
		while true do
			local agora = os.clock()
			for _, ilha in ipairs(Ilhas.lista) do
				if temJogadorPerto(ilha) then
					ultimoJogador[ilha.id] = agora
					if contar(ilha) < MAX_POR_ILHA then
						local ok, err = pcall(nascer, ilha)
						if not ok then warn("[Selvagens] " .. tostring(err)) end
					end
				elseif agora - (ultimoJogador[ilha.id] or -math.huge) > TEMPO_SEM_JOGADOR then
					limparIlha(ilha)
				end
			end
			task.wait(3)
		end
	end)
end

return Selvagens
